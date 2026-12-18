import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:yiraclinics/config/app_route/app_routes.dart';
import 'package:yiraclinics/core/global_scaffold_key/global_scaffold_key.dart';
import 'package:yiraclinics/core/navigation_services/navigation_services.dart';
import 'package:yiraclinics/core/services/doctor_link/doctor_link.dart';
import 'package:yiraclinics/features/presentation/patient/doctors/doctor_connect.dart';
import 'package:yiraclinics/features/presentation/patient/documents/share_into_yira.dart';

/// Opens a doctor's QR code or Share QR link
/// (`https://clinix.yira.ai/book-appointment/<hospitalId>?doctorId=<id>`) in the app
/// when it is installed: the patient is asked to connect with the doctor, as after
/// Scan doctor QR, and lands on My Doctors. Without the app the link opens the
/// web booking page.
///
/// Connecting needs a signed-in patient, so a link that arrives before sign-in,
/// or in a doctor workspace, waits (with a hint) until a patient reaches home.
class DoctorLinks {
  DoctorLinks({
    Stream<Uri>? links,
    ShareReadiness Function()? readiness,
    Future<void> Function(DoctorLink link)? open,
    void Function(String message)? tell,
    this.settle = const Duration(milliseconds: 400),
  })  : _links = links,
        _readiness = readiness ?? ShareIntoYira.currentReadiness,
        _open = open ?? openConnect,
        _tell = tell ?? _snack;

  static final DoctorLinks instance = DoctorLinks();

  final Stream<Uri>? _links;
  final ShareReadiness Function() _readiness;
  final Future<void> Function(DoctorLink link) _open;
  final void Function(String message) _tell;

  /// How long a new screen gets to settle before the doctor opens over it.
  final Duration settle;

  DoctorLink? _pending;
  bool _opening = false;
  bool _started = false;
  ShareReadiness? _told;
  Timer? _timer;
  StreamSubscription<Uri>? _subscription;

  /// The doctor link waiting for a signed-in patient, if any.
  DoctorLink? get pending => _pending;

  /// Starts listening for links: the one that started the app, and any that
  /// arrive while it runs. Call it next to SharedProfileLinks.start(), before the
  /// first frame, so both hear the link that started the app.
  void start() {
    if (_started) return;
    _started = true;
    try {
      _subscription = (_links ?? AppLinks().uriLinkStream).listen(
        receive,
        onError: (Object e) => debugPrint('[DoctorLinks] Link failed: $e'),
      );
    } catch (e) {
      debugPrint('[DoctorLinks] Opening doctor links in the app is unavailable: $e');
    }
  }

  /// Takes a link; anything but a doctor link is ignored.
  void receive(Uri uri) {
    final link = doctorLinkFromAppLink(uri);
    if (link == null) return;
    _pending = link;
    _told = null;
    check();
  }

  /// Opens the waiting doctor if a patient is signed in. Runs when a link
  /// arrives and on every new screen (see the navigator observer in AppGateway).
  void check() {
    if (_pending == null) return;
    _timer?.cancel();
    _timer = Timer(settle, _checkNow);
  }

  void _checkNow() {
    final link = _pending;
    if (link == null || _opening) return;
    switch (_readiness()) {
      case ShareReadiness.ready:
        _pending = null;
        _told = null;
        _opening = true;
        _open(link).catchError((Object e) {
          debugPrint('[DoctorLinks] Could not open the doctor link: $e');
        }).whenComplete(() {
          _opening = false;
          check();
        });
      case ShareReadiness.signIn:
        _hint(ShareReadiness.signIn, 'Sign in to connect with this doctor.');
      case ShareReadiness.notPatient:
        _hint(ShareReadiness.notPatient, 'Switch to your patient profile to connect with this doctor.');
      case ShareReadiness.wait:
        break;
    }
  }

  void _hint(ShareReadiness readiness, String message) {
    if (_told == readiness) return;
    _told = readiness;
    _tell(message);
  }

  static void _snack(String message) {
    Globals.scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 6)),
    );
  }

  /// The doctor in a QR code in [photoPaths] (a doctor's Share QR image opened
  /// with Yira Health), or null. Reading a photo needs no camera.
  static Future<DoctorLink?> doctorInPhotos(Iterable<String> photoPaths) async {
    MobileScannerController? scanner;
    try {
      scanner = MobileScannerController(autoStart: false);
      for (final path in photoPaths) {
        final capture = await scanner.analyzeImage(path, formats: const [BarcodeFormat.qrCode]);
        for (final barcode in capture?.barcodes ?? const <Barcode>[]) {
          final link = doctorLinkFromSharedQr(barcode.rawValue ?? '');
          if (link != null) return link;
        }
      }
    } catch (e) {
      debugPrint('[DoctorLinks] Reading a QR code in the shared photo failed: $e');
    } finally {
      await scanner?.dispose();
    }
    return null;
  }

  /// Finds the doctor, asks the patient to connect (the doctor gets access to
  /// their records), connects and opens My Doctors.
  static Future<void> openConnect(DoctorLink link) async {
    final navigator = NavigationService.navigatorKey.currentState;
    if (navigator == null) return;

    final Map<String, dynamic>? doctor;
    try {
      doctor = await DoctorConnect.findDoctor(link);
    } catch (e) {
      debugPrint('[DoctorLinks] Finding the doctor failed: $e');
      _snack("Couldn't reach Yira to find this doctor. Open the link again.");
      return;
    }
    if (doctor == null) {
      _snack("This doctor wasn't found. Ask the doctor for their QR code again.");
      return;
    }
    if (!navigator.mounted) return;

    final name = (doctor['name'] ?? 'this doctor').toString();
    final hospital = (doctor['hospitalName'] ?? '').toString().trim();
    final connect = await showDialog<bool>(
      context: navigator.context,
      builder: (ctx) => AlertDialog(
        title: Text('Connect with $name?'),
        content: Text(
          '$name${hospital.isNotEmpty ? ' at $hospital' : ''} will be added to My Doctors '
          'and can see your health records for 30 days.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Connect')),
        ],
      ),
    );
    if (connect != true) return;

    await DoctorConnect.connect(doctor);
    unawaited(navigator.pushNamed(AppRoutes.patientMyDoctors));
    _snack('Connected with $name.');
  }

  @visibleForTesting
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
  }
}
