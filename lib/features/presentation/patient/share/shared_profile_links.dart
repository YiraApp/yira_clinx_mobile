import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:yiraclinics/config/app_route/app_routes.dart';
import 'package:yiraclinics/core/navigation_services/navigation_services.dart';
import 'package:yiraclinics/core/services/shared_profile_link/shared_profile_link.dart';
import 'package:yiraclinics/features/presentation/patient/share/shared_health_record_screen.dart';

/// Opens "Share my profile" web links (https://clinix.yira.ai/shared-profile/...)
/// tapped in WhatsApp, Gmail or any other app, in the Shared health record
/// screen. Like the web page, the link needs no sign-in: it opens for a signed-in
/// patient or doctor and for someone who isn't signed in at all. It only waits
/// while the app starts or shows a blocking notice (update, maintenance).
///
/// Android and iOS send the link here only when the app is installed and the
/// website lists it (/.well-known/assetlinks.json, apple-app-site-association);
/// otherwise the link opens the web page as before.
class SharedProfileLinks {
  SharedProfileLinks({
    Stream<Uri>? links,
    bool Function()? canOpen,
    Future<void> Function(String token)? open,
    this.settle = const Duration(milliseconds: 400),
  })  : _links = links,
        _canOpen = canOpen ?? canOpenNow,
        _open = open ?? openRecord;

  static final SharedProfileLinks instance = SharedProfileLinks();

  final Stream<Uri>? _links;
  final bool Function() _canOpen;
  final Future<void> Function(String token) _open;

  /// How long a new screen gets to settle before the record opens over it.
  final Duration settle;

  String? _pending;
  bool _opening = false;
  bool _started = false;
  Timer? _timer;
  StreamSubscription<Uri>? _subscription;

  /// The link token waiting for the app to finish starting, if any.
  String? get pending => _pending;

  /// Starts listening for links: the one that started the app, and any that
  /// arrive while it runs.
  void start() {
    if (_started) return;
    _started = true;
    try {
      _subscription = (_links ?? AppLinks().uriLinkStream).listen(
        receive,
        onError: (Object e) => debugPrint('[SharedProfileLinks] Link failed: $e'),
      );
    } catch (e) {
      debugPrint('[SharedProfileLinks] Opening links in the app is unavailable: $e');
    }
  }

  /// Takes a link; anything but a share link is ignored.
  void receive(Uri uri) {
    final token = sharedProfileToken(uri);
    if (token == null) return;
    _pending = token;
    check();
  }

  /// Opens the waiting record if the app can show it. Runs when a link arrives
  /// and on every new screen (see the navigator observer in AppGateway).
  void check() {
    if (_pending == null) return;
    _timer?.cancel();
    _timer = Timer(settle, _checkNow);
  }

  void _checkNow() {
    final token = _pending;
    if (token == null || _opening || !_canOpen()) return;
    _pending = null;
    _opening = true;
    _open(token).catchError((Object e) {
      debugPrint('[SharedProfileLinks] Could not open the shared record: $e');
    }).whenComplete(() {
      _opening = false;
      check();
    });
  }

  /// Screens a record must not open over: the splash screen (it clears the
  /// screen stack when it moves on) and the app's blocking notices.
  static const Set<String> _waitOn = {
    AppRoutes.initial,
    AppRoutes.forceUpdateScreen,
    AppRoutes.softUpdateScreen,
    AppRoutes.maintenanceScreen,
    AppRoutes.serverDown,
    AppRoutes.sessionExpired,
    AppRoutes.logOutScreen,
  };

  static bool canOpenNow() =>
      canOpenOver(NavigationService.currentRoute, hasNavigator: NavigationService.navigatorKey.currentState != null);

  /// Whether a record can open over [route] (null for a screen or dialog pushed
  /// without a name). Sign-in, sign-up and every screen after them can: a
  /// shared record needs no account.
  @visibleForTesting
  static bool canOpenOver(String? route, {required bool hasNavigator}) => hasNavigator && !_waitOn.contains(route);

  static Future<void> openRecord(String token) async {
    final navigator = NavigationService.navigatorKey.currentState;
    if (navigator == null) return;
    // Not awaited: a second link can open over this one.
    unawaited(navigator.push(MaterialPageRoute<void>(
      settings: const RouteSettings(name: SharedHealthRecordScreen.routeName),
      builder: (_) => SharedHealthRecordScreen(token: token),
    )));
  }

  @visibleForTesting
  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
  }
}
