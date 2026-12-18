import 'package:yiraclinics/core/api/base_api_configuration.dart';
import 'package:yiraclinics/core/services/shared_profile_link/shared_profile_link.dart';

/// A lab package's link: the website's package page,
/// `https://clinix.yira.ai/patient/packages/<id>`. Shared from the package's page in
/// the app; it opens the package in the app when the app is installed, and on the
/// website when it isn't.
String labPackageLink(Object id, {String? webBaseUrl}) =>
    '${webBaseUrl ?? EnvironmentService.webBaseUrl}/patient/packages/${Uri.encodeComponent(id.toString())}';

/// The lab package id in a link that opened the app, or null when it isn't a
/// package link. The website's booking page for a package
/// (`/patient/packages/<id>/book`) opens the package too.
String? labPackageIdFromAppLink(Uri uri) {
  if (uri.scheme != 'https' || !isAppLinkHost(uri.host)) return null;
  final segments = [for (final s in uri.pathSegments) if (s.isNotEmpty) s];
  if (segments.length < 3 || segments.length > 4) return null;
  if (segments[0] != 'patient' || segments[1] != 'packages') return null;
  if (segments.length == 4 && segments[3] != 'book') return null;
  return RegExp(r'^[0-9]+$').hasMatch(segments[2]) ? segments[2] : null;
}
