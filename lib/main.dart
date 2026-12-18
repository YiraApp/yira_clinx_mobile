import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:yiraclinics/core/services/medication_popup_service.dart';
import 'package:flutter/services.dart';
import 'package:yiraclinics/di/dependency_injection.dart';
import 'core/api/base_api_configuration.dart';
import 'core/local/global_session.dart';
import 'core/services/notification_services/notification_services.dart';
import 'features/app_gate_way/app_gate_way.dart';
import 'features/presentation/patient/documents/share_into_yira.dart';
import 'features/presentation/patient/share/shared_profile_links.dart';
import 'package:yiraclinics/features/presentation/patient/doctors/doctor_links.dart';
import 'package:yiraclinics/features/presentation/patient/lab_packages/package_links.dart';
import 'features/presentation/medication_popup/medication_popup_overlay.dart';

/// Entry point for the floating medicine reminder shown over other apps
/// (Android). flutter_overlay_window runs it in its own engine.
@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MedicationPopupApp());
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  EnvironmentService.setEnvironment(EnvironmentService.buildEnvironment);
  await EnvironmentService.autoDetectLocalHost();
  debugPrint('[Environment] Initialized base URL: ${EnvironmentService.config.accountBaseUrl}');

  try {
    await Future.wait([
      Firebase.initializeApp(),
      NotificationService.instance.registerBackgroundHandler(),
    ]);
    await init();
    GlobalSession.instance.initializePlatformTelemetry();
    // PDFs and photos shared into Yira from other apps.
    unawaited(ShareIntoYira.instance.start());
    // "Share my profile" links tapped in other apps.
    SharedProfileLinks.instance.start();
    // Doctor QR / Share QR links (connect with the doctor).
    DoctorLinks.instance.start();
    PackageLinks.instance.start();
    runApp(const AppGateway());
    // Saved for the floating medicine popup, whose engine cannot read it.
    WidgetsBinding.instance.addPostFrameCallback((_) => MedicationPopupService.cacheScreenMetrics());
  } catch (e) {
    debugPrint('Initialization error: $e');
    GlobalSession.instance.initializePlatformTelemetry();
    unawaited(ShareIntoYira.instance.start());
    SharedProfileLinks.instance.start();
    // Doctor QR / Share QR links (connect with the doctor).
    DoctorLinks.instance.start();
    PackageLinks.instance.start();
    runApp(const AppGateway());
  }
}