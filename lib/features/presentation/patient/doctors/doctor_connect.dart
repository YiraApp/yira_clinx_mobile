import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yiraclinics/core/api/api_client.dart';
import 'package:yiraclinics/core/local/global_session.dart';
import 'package:yiraclinics/core/services/doctor_link/doctor_link.dart';
import 'package:yiraclinics/core/urls/urls.dart';
import 'package:yiraclinics/di/dependency_injection.dart';

/// Finds a doctor from their QR code and connects the signed-in patient with
/// them. Used by the in-app scanner (Scan doctor QR) and by doctor links that
/// open the app.
class DoctorConnect {
  DoctorConnect._();

  /// The doctor in [link], as My Doctors keeps them, or null when the clinic
  /// records have no such doctor. Throws when the server can't be reached.
  static Future<Map<String, dynamic>?> findDoctor(DoctorLink link) async {
    final currentUser = GlobalSession.instance.userNotifier.value;
    final token = currentUser?.data?.accessToken ?? '';
    final orgId = currentUser?.data?.latestOrgId ?? 9;
    // The doctor's hospital from their link; a bare id or an older code has none.
    final hospitalId = link.hospitalId ?? currentUser?.data?.latestHospitalId ?? 11;

    final response = await sl<ApiClient>().account(showSuccessSnack: false).post(
      '/v1/api/auth/provider/profile',
      data: {
        "doctorId": link.doctorId,
        "hospitalId": hospitalId,
        "orgId": orgId,
      },
      options: Options(
        headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
      ),
    );
    if (response.statusCode != 200 || response.data == null) return null;

    final resData = response.data;
    final docData = resData['data'] is Map<String, dynamic> ? resData['data'] : (resData is Map<String, dynamic> ? resData : null);
    if (docData == null) return null;

    final doctorUserId = (docData['userId'] ?? docData['doctorId'] ?? link.doctorId).toString().trim();
    final doctorHospId = (docData['hospitalId'] != null && docData['hospitalId'] != 0) ? docData['hospitalId'] : hospitalId;
    final doctorOrgId = (docData['orgId'] != null && docData['orgId'] != 0) ? docData['orgId'] : orgId;

    final photoUrl = (docData['imagePath'] ?? docData['ImagePath'] ?? docData['photoUrl'] ?? docData['photo'] ?? docData['profilePicture'] ?? docData['profilePhoto'] ?? docData['avatar'] ?? '').toString().trim();

    return {
      'id': doctorUserId,
      'doctorId': doctorUserId,
      'name': docData['displayName'] ?? docData['name'] ?? 'Dr. ${docData['firstName'] ?? ''} ${docData['lastName'] ?? ''}'.trim(),
      'specialty': docData['specialty'] ?? 'Specialist',
      'department': docData['department'] ?? 'General Outpatient',
      'hospitalName': docData['hospitalName'] ?? 'Yira Clinx Medical Center',
      'hospitalId': doctorHospId,
      'orgId': doctorOrgId,
      'qualification': docData['qualification'] ?? 'MBBS',
      'experience': docData['experience'] ?? '',
      'consultationFee': docData['consultationFee'] ?? 500,
      'phoneNumber': docData['phoneNumber'] ?? docData['phone'] ?? '',
      'email': docData['email'] ?? '',
      'imagePath': photoUrl,
      'photo': photoUrl,
      'isLinked': true,
      'linkedAt': DateTime.now().toIso8601String(),
    };
  }

  /// Connects the signed-in patient with [doctor] (from [findDoctor]): kept for
  /// My Doctors on this phone, and on the server, which gives the doctor access
  /// to the patient's records for 30 days. A server failure is logged, not thrown.
  static Future<void> connect(Map<String, dynamic> doctor) async {
    await _saveDoctorLocally(doctor);

    final currentUser = GlobalSession.instance.userNotifier.value;
    final token = currentUser?.data?.accessToken ?? '';
    try {
      await sl<ApiClient>().account(showSuccessSnack: false).post(
        URLs.patientAccessConnectByQrUrl,
        data: {
          "doctorId": doctor['doctorId'],
          "hospitalId": doctor['hospitalId'],
          "orgId": doctor['orgId'],
          "patientUserId": currentUser?.data?.id,
        },
        options: Options(
          headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
        ),
      );
      debugPrint("[DoctorConnect] Patient successfully linked with doctor on backend DB.");
    } catch (e) {
      debugPrint("[DoctorConnect] Background sync connecting patient to doctor on backend: $e");
    }
  }

  static Future<void> _saveDoctorLocally(Map<String, dynamic> doctor) async {
    try {
      final currentUser = GlobalSession.instance.userNotifier.value;
      final patientId = (currentUser?.data?.id ?? '').toString().trim();
      final linkedStorageKey = patientId.isNotEmpty ? 'patient_linked_doctors_$patientId' : 'patient_linked_doctors';
      final unlinkedStorageKey = patientId.isNotEmpty ? 'patient_unlinked_doctors_$patientId' : 'patient_unlinked_doctors';

      final prefs = await SharedPreferences.getInstance();
      final existingStr = prefs.getString(linkedStorageKey) ?? '[]';
      final List<dynamic> list = jsonDecode(existingStr);
      list.removeWhere((item) => item['doctorId'] == doctor['doctorId'] || item['id'] == doctor['id']);
      list.insert(0, doctor);
      await prefs.setString(linkedStorageKey, jsonEncode(list));

      // Remove from user's unlinked blacklist so re-scanned doctor displays properly
      final unlinkedList = prefs.getStringList(unlinkedStorageKey) ?? [];
      final docId = (doctor['doctorId'] ?? doctor['id'] ?? '').toString().trim();
      final docName = (doctor['name'] ?? '').toString().trim();
      unlinkedList.removeWhere((item) => item == docId || item == docName);
      await prefs.setStringList(unlinkedStorageKey, unlinkedList);
    } catch (_) {}
  }
}
