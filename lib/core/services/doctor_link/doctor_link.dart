import 'package:yiraclinics/core/services/shared_profile_link/shared_profile_link.dart';

/// A doctor to connect with, read from the doctor's QR code or Share QR link.
class DoctorLink {
  const DoctorLink(this.doctorId, {this.hospitalId});

  final String doctorId;

  /// The doctor's hospital, when the link names it.
  final int? hospitalId;

  @override
  bool operator ==(Object other) => other is DoctorLink && other.doctorId == doctorId && other.hospitalId == hospitalId;

  @override
  int get hashCode => Object.hash(doctorId, hospitalId);

  @override
  String toString() => 'DoctorLink($doctorId, hospital: $hospitalId)';
}

/// What the in-app scanner read, or the patient typed: the doctor's booking link
/// (`https://clinix.yira.ai/book-appointment/<hospitalId>?doctorId=<id>`, what the
/// doctor's QR code shows), the older `.../doctor/<id>` code, or a bare doctor id.
/// Null when there is no doctor in it.
DoctorLink? doctorLinkFromCode(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  final isWebLink = uri != null && uri.hasScheme && uri.host.isNotEmpty;
  if (isWebLink) {
    final booking = _bookingPageDoctor(uri);
    if (booking != null) return booking;
  }
  if (text.contains('/doctor/')) {
    final id = text.split('/doctor/')[1].split('?')[0].split('/')[0].trim();
    return id.isEmpty ? null : DoctorLink(id);
  }
  if (isWebLink) return null;
  final id = text.replaceAll(RegExp(r'^[/#]+|[/#]+$'), '');
  return id.isEmpty ? null : DoctorLink(id);
}

/// A doctor link that opened the app (tapped in WhatsApp or scanned with the
/// phone camera): our website's booking page with a doctor chosen. Null for any
/// other link, a hospital's booking page with no doctor included.
DoctorLink? doctorLinkFromAppLink(Uri uri) {
  if (uri.scheme.toLowerCase() != 'https' || !isAppLinkHost(uri.host)) return null;
  return _bookingPageDoctor(uri);
}

/// A doctor link in a QR code found in a photo shared into Yira (a doctor's
/// Share QR image opened with Yira Health). Only our own links count: the
/// booking page with a doctor, or the older `yiraclinics.com/doctor/<id>` code. A
/// QR code printed on a lab report is not a doctor, and that photo is uploaded.
DoctorLink? doctorLinkFromSharedQr(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null || !uri.hasScheme) return null;
  final link = doctorLinkFromAppLink(uri);
  if (link != null) return link;
  if (uri.host.toLowerCase() == 'yiraclinics.com' && uri.path.startsWith('/doctor/')) return doctorLinkFromCode(raw);
  return null;
}

DoctorLink? _bookingPageDoctor(Uri uri) {
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isEmpty || (segments.first != 'book-appointment' && segments.first != 'book')) return null;
  final doctorId = (uri.queryParameters['doctorId'] ?? '').trim();
  if (doctorId.isEmpty) return null;
  final hospitalId = segments.length > 1 ? int.tryParse(segments[1]) : int.tryParse(uri.queryParameters['hospitalId'] ?? '');
  return DoctorLink(doctorId, hospitalId: hospitalId);
}
