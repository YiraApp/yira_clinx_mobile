import 'dart:io';
import 'dart:ui' as ui;

import 'package:yiraclinics/core/widgets/ios_icons.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:yiraclinics/core/api/base_api_configuration.dart';
import 'package:yiraclinics/core/common_size_helpers/common_size_helpers.dart';
import 'package:yiraclinics/core/constants/constants.dart';
import 'package:yiraclinics/features/domain/entities/provider_profile/provider_profile_entity.dart';

/// The public booking page for this doctor at their hospital, on the website that uses
/// the same server as the app (production: clinix.yira.ai), with the doctor chosen.
String doctorBookingLink(int? hospitalId, String doctorId, {String? webBaseUrl}) {
  final base = webBaseUrl ?? EnvironmentService.webBaseUrl;
  final hospital = hospitalId != null ? '/$hospitalId' : '';
  return '$base/book-appointment$hospital?doctorId=${Uri.encodeQueryComponent(doctorId)}';
}

class DoctorQrCodeSheet extends StatelessWidget {
  final ProviderProfileEntity profile;

  const DoctorQrCodeSheet({super.key, required this.profile});

  static Future<void> show(BuildContext context, ProviderProfileEntity profile) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DoctorQrCodeSheet(profile: profile),
    );
  }

  /// Opens the phone's share menu (WhatsApp, Gmail, SMS and other apps) with
  /// the profile text. If the menu can't open, copies the text instead.
  static Future<void> _share(BuildContext buttonContext, String text, String qrData) async {
    final messenger = ScaffoldMessenger.maybeOf(buttonContext);
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
    try {
      // The QR picture goes with the text: where the link can't open the app (Teams,
      // a computer), the patient scans it in Yira or opens it with Yira Health.
      final qrImage = await _qrImage(qrData);
      await SharePlus.instance.share(ShareParams(
        text: text,
        subject: 'Doctor profile',
        files: qrImage == null ? null : [qrImage],
        sharePositionOrigin: origin,
      ));
    } catch (e) {
      debugPrint('[DoctorQrCodeSheet] Share failed: $e');
      await Clipboard.setData(ClipboardData(text: text));
      messenger?.showSnackBar(const SnackBar(
        content: Text("Couldn't open sharing. The profile link is copied instead."),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  /// The QR code as a PNG on white, so it scans on any chat background.
  static Future<XFile?> _qrImage(String data) async {
    try {
      const qrSize = 640.0;
      const margin = 56.0;
      const full = qrSize + margin * 2;
      final painter = QrPainter(
        data: data,
        version: QrVersions.auto,
        gapless: true,
        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF121212)),
        dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Color(0xFF121212)),
      );
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(const Rect.fromLTWH(0, 0, full, full), Paint()..color = Colors.white);
      canvas.translate(margin, margin);
      painter.paint(canvas, const Size(qrSize, qrSize));
      final image = await recorder.endRecording().toImage(full.toInt(), full.toInt());
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) return null;
      final file = File('${(await getTemporaryDirectory()).path}/yira_doctor_qr.png');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      return XFile(file.path, mimeType: 'image/png', name: 'yira_doctor_qr.png');
    } catch (e) {
      debugPrint('[DoctorQrCodeSheet] Could not make the QR picture: $e');
      return null;
    }
  }

  String _getInitials(String name) {
    final clean = name.replaceAll(RegExp(r'^Dr\.\s*|^Dr\s*', caseSensitive: false), '').trim();
    final parts = clean.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'DR';
    if (parts.length > 1) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts[0].length > 1 ? parts[0].substring(0, 2).toUpperCase() : parts[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.primaryColor;
    final isTab = isTablet(context);

    final String doctorName = profile.name?.isNotEmpty == true
        ? profile.name!
        : "${profile.firstName ?? 'Dr.'} ${profile.lastName ?? 'Practitioner'}".trim();
    final String initials = _getInitials(doctorName);
    final String specialty = profile.specialty?.isNotEmpty == true ? profile.specialty! : "General Physician";
    final String hospitalName = profile.hospitalName?.isNotEmpty == true ? profile.hospitalName! : "Healthcare Facility";
    final String? photoUrl = profile.profileImageUrl ?? profile.imagePath;

    // Unique Doctor Profile Payload
    final String doctorUniqueId = profile.userId ??
        profile.id?.toString() ??
        profile.registrationNumber ??
        doctorName.replaceAll(' ', '_');
    final String qrPayload = doctorBookingLink(profile.hospitalId, doctorUniqueId);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF232323) : Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 18),

          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: isDark ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      IosIcons.qr_code_2_rounded,
                      size: 20,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "Doctor QR Code",
                    style: TextStyle(
                      fontFamily: appPoppinFont,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF121212),
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(IosIcons.close_rounded),
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // QR Display Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF121212) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark ? const Color(0xFF3A3A3A) : const Color(0xFFE2E8F0),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withValues(alpha: isDark ? 0.1 : 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Doctor Mini Monogram / Header
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: primaryColor.withValues(alpha: 0.15),
                      child: photoUrl != null && photoUrl.isNotEmpty
                          ? ClipOval(
                              child: CachedNetworkImage(
                                imageUrl: photoUrl,
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                                errorWidget: (context, url, error) => Text(
                                  initials,
                                  style: TextStyle(
                                    fontFamily: appPoppinFont,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            )
                          : Text(
                              initials,
                              style: TextStyle(
                                fontFamily: appPoppinFont,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: primaryColor,
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doctorName,
                            style: TextStyle(
                              fontFamily: appPoppinFont,
                              fontSize: isTab ? 16 : 14.5,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : const Color(0xFF121212),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "$specialty • $hospitalName",
                            style: TextStyle(
                              fontFamily: appPoppinFont,
                              fontSize: isTab ? 12 : 11,
                              fontWeight: FontWeight.w500,
                              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Scannable QR Code with Clean Background
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: QrImageView(
                    data: qrPayload,
                    version: QrVersions.auto,
                    size: isTab ? 220.0 : 190.0,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Color(0xFF121212),
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Color(0xFF121212),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Caption
                Text(
                  "Scan with phone camera to view profile & book appointment",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: appPoppinFont,
                    fontSize: isTab ? 12 : 11,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Action Buttons: Copy Link + Share
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: qrPayload));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Doctor profile link copied to clipboard"),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(IosIcons.copy_rounded, size: 16),
                  label: const Text("Copy Link"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? Colors.white : const Color(0xFF121212),
                    side: BorderSide(
                      color: isDark ? const Color(0xFF3A3A3A) : const Color(0xFFCBD5E1),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                // Builder: the share menu on iPad opens from this button.
                child: Builder(
                  builder: (buttonContext) => ElevatedButton.icon(
                    onPressed: () => _share(
                      buttonContext,
                      "Doctor: $doctorName\nSpecialty: $specialty\nProfile: $qrPayload\n"
                          "To add the doctor in the Yira app, tap the link or scan this QR code in Yira.",
                      qrPayload,
                    ),
                    icon: const Icon(IosIcons.share_rounded, size: 16),
                    label: const Text("Share QR"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
