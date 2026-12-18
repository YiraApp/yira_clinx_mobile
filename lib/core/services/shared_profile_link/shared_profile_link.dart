import 'package:yiraclinics/core/api/base_api_configuration.dart';

/// Web hosts whose "Share my profile" and doctor links open in the app. Android and
/// iOS send only these to the app: keep in step with OpenSharedLinkActivity in
/// AndroidManifest.xml and the associated domains in ios/Runner/Runner.entitlements.
const Set<String> sharedProfileLinkHosts = {'clinix.yira.ai'};

/// Whether links on [host] open in the app: the production website, and the
/// website of the server this build talks to (the dev website in a dev build,
/// whose links reach the app through android/app/src/debug/AndroidManifest.xml).
bool isAppLinkHost(String host) {
  final h = host.toLowerCase();
  return sharedProfileLinkHosts.contains(h) || h == Uri.parse(EnvironmentService.webBaseUrl).host.toLowerCase();
}

/// The server makes 43-character base64url tokens and refuses any under 20 or
/// over 100 characters.
final RegExp _token = RegExp(r'^[A-Za-z0-9_-]{20,100}$');

/// The token in a "Share my profile" link
/// (`https://clinix.yira.ai/shared-profile/<token>`), or null for any other link.
String? sharedProfileToken(Uri uri) {
  if (uri.scheme.toLowerCase() != 'https') return null;
  if (!isAppLinkHost(uri.host)) return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.length != 2 || segments.first != 'shared-profile') return null;
  final token = segments.last;
  return _token.hasMatch(token) ? token : null;
}
