import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:yiraclinics/core/global_scaffold_key/global_scaffold_key.dart';
import 'package:yiraclinics/core/navigation_services/navigation_services.dart';
import 'package:yiraclinics/core/services/package_link/package_link.dart';
import 'package:yiraclinics/features/presentation/patient/documents/share_into_yira.dart';
import 'package:yiraclinics/features/presentation/patient/lab_packages/patient_lab_packages_screen.dart';

/// Opens a shared lab package link (`https://clinix.yira.ai/patient/packages/<id>`)
/// in the app when it is installed: the package's page opens, as from the
/// Packages tab, ready to book. Without the app the link opens the website's
/// package page.
///
/// Packages are shown to a signed-in patient, so a link that arrives before
/// sign-in, or in a doctor workspace, waits (with a hint) until a patient
/// reaches home.
class PackageLinks {
  PackageLinks({
    Stream<Uri>? links,
    ShareReadiness Function()? readiness,
    Future<void> Function(String packageId)? open,
    void Function(String message)? tell,
    this.settle = const Duration(milliseconds: 400),
  })  : _links = links,
        _readiness = readiness ?? ShareIntoYira.currentReadiness,
        _open = open ?? openPackage,
        _tell = tell ?? _snack;

  static final PackageLinks instance = PackageLinks();

  final Stream<Uri>? _links;
  final ShareReadiness Function() _readiness;
  final Future<void> Function(String packageId) _open;
  final void Function(String message) _tell;

  /// How long a new screen gets to settle before the package opens over it.
  final Duration settle;

  String? _pending;
  bool _opening = false;
  bool _started = false;
  ShareReadiness? _told;
  Timer? _timer;
  StreamSubscription<Uri>? _subscription;

  /// The package waiting for a signed-in patient, if any.
  String? get pending => _pending;

  /// Starts listening for links: the one that started the app, and any that
  /// arrive while it runs. Call it next to SharedProfileLinks.start(), before the
  /// first frame, so all of them hear the link that started the app.
  void start() {
    if (_started) return;
    _started = true;
    try {
      _subscription = (_links ?? AppLinks().uriLinkStream).listen(
        receive,
        onError: (Object e) => debugPrint('[PackageLinks] Link failed: $e'),
      );
    } catch (e) {
      debugPrint('[PackageLinks] Opening package links in the app is unavailable: $e');
    }
  }

  /// Takes a link; anything but a package link is ignored.
  void receive(Uri uri) {
    final id = labPackageIdFromAppLink(uri);
    if (id == null) return;
    _pending = id;
    _told = null;
    check();
  }

  /// Opens the waiting package if a patient is signed in. Runs when a link
  /// arrives and on every new screen (see the navigator observer in AppGateway).
  void check() {
    if (_pending == null) return;
    _timer?.cancel();
    _timer = Timer(settle, _checkNow);
  }

  void _checkNow() {
    final id = _pending;
    if (id == null || _opening) return;
    switch (_readiness()) {
      case ShareReadiness.ready:
        _pending = null;
        _told = null;
        _opening = true;
        _open(id).catchError((Object e) {
          debugPrint('[PackageLinks] Could not open the package link: $e');
        }).whenComplete(() {
          _opening = false;
          check();
        });
      case ShareReadiness.signIn:
        _hint(ShareReadiness.signIn, 'Sign in to see this lab package.');
      case ShareReadiness.notPatient:
        _hint(ShareReadiness.notPatient, 'Switch to your patient profile to see this lab package.');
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

  /// Finds the package and opens its page.
  static Future<void> openPackage(String packageId) async {
    final navigator = NavigationService.navigatorKey.currentState;
    if (navigator == null) return;

    final messenger = Globals.scaffoldMessengerKey.currentState;
    messenger?.showSnackBar(const SnackBar(
      content: Text('Opening the lab package…'),
      behavior: SnackBarBehavior.floating,
      duration: Duration(seconds: 30),
    ));
    final LabPackageMatch? found;
    try {
      found = await findLabPackage(packageId);
    } catch (e) {
      debugPrint('[PackageLinks] Finding the package failed: $e');
      messenger?.hideCurrentSnackBar();
      _snack("Couldn't reach Yira to open this lab package. Open the link again.");
      return;
    }
    messenger?.hideCurrentSnackBar();
    if (found == null) {
      _snack("This lab package isn't available any more. See the Packages tab for what is.");
      return;
    }
    if (!navigator.mounted) return;
    if (found.package['hospitalCount']?.toString() == '0') {
      _snack("This lab package can't be booked in your area yet.");
    }

    // Done once the page is open, not when it closes: a link that comes in while
    // this page shows opens its package straight away.
    unawaited(openLabPackagePage(navigator, found.package, pincode: found.pincode).then((booked) {
      if (booked != null) {
        _snack(booked.isNotEmpty ? 'Payment successful. Order $booked is booked.' : 'Payment successful. Your lab package is booked.');
      }
    }));
  }

  @visibleForTesting
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
  }
}
