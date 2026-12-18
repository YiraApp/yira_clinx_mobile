import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';
import 'package:yiraclinics/core/api/api_client.dart';
import 'package:yiraclinics/core/local/global_session.dart';
import 'package:yiraclinics/core/urls/urls.dart';
import 'package:yiraclinics/core/services/medication_reminder_service.dart';
import 'package:yiraclinics/features/data/models/prescriptions/lab_test_model.dart';
import 'package:yiraclinics/features/domain/entities/medication/medication_entity.dart';
import 'package:yiraclinics/features/use_cases/ge_prescription_use_case.dart';

part 'prescription_event.dart';
part 'prescription_state.dart';

/// Whether the patient added this prescription themself: no doctor is attached
/// to it. A doctor can issue a prescription without an appointment; that one is
/// still the doctor's, so the patient can't remove it.
bool isPatientAddedPrescription(Map<String, dynamic> p) {
  final doc = p['Doctor'];
  final doctorId = p['DoctorId']?.toString().trim() ?? '';
  return doc is! Map ||
      doctorId.isEmpty ||
      p['isManual'] == true ||
      p['IsManual'] == true ||
      p['isPatientManual'] == true ||
      p['IsPatientManual'] == true;
}

class MedicationBloc extends Bloc<MedicationEvent, MedicationState> {
  final GetPrescriptionUseCase getMedicationSummary;
  final ApiClient _apiClient = ApiClient();

  MedicationBloc({required this.getMedicationSummary}) : super(const MedicationState()) {
    on<LoadMedicationData>(_onLoadMedicationData);
    on<FilterByStatus>(_onFilterByStatus);
    on<LoadPrescriptionDetails>(_onLoadPrescriptionDetails);
    on<AddManualPrescription>(_onAddManualPrescription);
    on<DeletePrescription>(_onDeletePrescription);
  }

  Future<void> _onDeletePrescription(DeletePrescription event, Emitter<MedicationState> emit) async {
    await deletePrescription(event.prescriptionId);
  }

  Future<bool> deletePrescription(String prescriptionId) async {
    try {
      final currentUser = GlobalSession.instance.userNotifier.value;
      final token = currentUser?.data?.accessToken ?? '';

      final response = await _apiClient.account(showSuccessSnack: true).delete(
        '${URLs.prescriptionsUrl}/$prescriptionId',
        options: Options(
          headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 204) {
        await MedicationReminderService.instance.deletePrescriptionReminders(prescriptionId);
        add(LoadMedicationData());
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[MedicationBloc] deletePrescription error: $e');
      return false;
    }
  }

  Future<void> _onAddManualPrescription(AddManualPrescription event, Emitter<MedicationState> emit) async {
    await addManualPrescription(event.payload);
  }

  Future<bool> addManualPrescription(Map<String, dynamic> payload) async {
    try {
      final currentUser = GlobalSession.instance.userNotifier.value;
      final userId = currentUser?.data?.id ?? '';
      final token = currentUser?.data?.accessToken ?? '';

      final completePayload = Map<String, dynamic>.from(payload);
      if (!completePayload.containsKey('patientId') || (completePayload['patientId'] as String?)?.isEmpty == true) {
        completePayload['patientId'] = userId;
      }

      final response = await _apiClient.account(showSuccessSnack: true).post(
        URLs.prescriptionsUrl,
        data: completePayload,
        options: Options(
          headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        add(LoadMedicationData());
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> _onLoadMedicationData(LoadMedicationData event, Emitter<MedicationState> emit) async {
    emit(state.copyWith(status: MedicationStatus.loading));
    try {
      // The summary and the list below don't depend on each other, so the summary is
      // asked for now and only awaited where it is used.
      final summaryRequest = getMedicationSummary();

      final currentUser = GlobalSession.instance.userNotifier.value;
      final userId = currentUser?.data?.id ?? '';
      final token = currentUser?.data?.accessToken ?? '';

      final List<Map<String, dynamic>> realList = [];

      if (userId.isNotEmpty) {
        final response = await _apiClient.account(showSuccessSnack: false).get(
          '${URLs.prescriptionsUrl}/patient/$userId',
          options: Options(
            headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
          ),
        );

        if (response.data != null && response.data is Map<String, dynamic>) {
          final mapData = response.data as Map<String, dynamic>;
          final items = mapData['data'] ?? mapData['result'] ?? mapData['payload'];
          if (items is List) {
            for (var p in items) {
              if (p is Map<String, dynamic>) {
                final doc = p['Doctor'];
                String docName = 'Consulting Physician';
                String specialty = 'General Medicine';

                if (doc != null && doc is Map) {
                  docName = 'Dr. ${doc['FirstName'] ?? ''} ${doc['LastName'] ?? ''}'.trim();
                  specialty = (doc['Specialty'] ?? 'General Medicine').toString();
                } else if (p['CreatedBy'] != null &&
                    p['CreatedBy'].toString().trim().isNotEmpty &&
                    p['CreatedBy'].toString().toLowerCase() != 'doctor') {
                  final createdByStr = p['CreatedBy'].toString().trim();
                  if (createdByStr.contains(' - ')) {
                    final parts = createdByStr.split(' - ');
                    docName = parts[0].trim();
                    specialty = parts.length > 1 ? parts[1].trim() : 'External Healthcare';
                  } else {
                    docName = createdByStr;
                    specialty = 'External Healthcare';
                  }
                  if (!docName.toLowerCase().startsWith('dr.') && !docName.toLowerCase().startsWith('dr ')) {
                    docName = 'Dr. $docName';
                  }
                }

                String doctorPhoto = '';
                if (doc != null && doc is Map) {
                  doctorPhoto = (doc['ImagePath'] ??
                                 doc['imagePath'] ??
                                 doc['Photo'] ??
                                 doc['photo'] ??
                                 doc['PhotoUrl'] ??
                                 doc['photoUrl'] ??
                                 doc['ProfilePhoto'] ??
                                 doc['profilePhoto'] ??
                                 '').toString().trim();
                }
                if (doctorPhoto.isEmpty) {
                  doctorPhoto = (p['DoctorPhoto'] ??
                                 p['doctorPhoto'] ??
                                 p['DoctorImagePath'] ??
                                 p['doctorImagePath'] ??
                                 '').toString().trim();
                }
                final diags = p['Diagnoses'] ?? p['diagnoses'];
                String condition = 'General Consultation';
                if (diags is List && diags.isNotEmpty) {
                  // Every diagnosis, cleaned of stray separators (",viral pyrexia" -> "viral pyrexia").
                  final names = <String>[];
                  for (final d in diags) {
                    final raw = (d is Map ? (d['Diagnosis'] ?? d['name'] ?? d['diagnosis']) : d)?.toString() ?? '';
                    for (final part in raw.split(RegExp(r'[,;]'))) {
                      final clean = part.trim();
                      if (clean.isNotEmpty && !names.any((n) => n.toLowerCase() == clean.toLowerCase())) {
                        names.add(clean);
                      }
                    }
                  }
                  if (names.isNotEmpty) condition = names.join(', ');
                }

                final medsRaw = p['Medications'] ?? p['medications'] ?? [];
                final List<Map<String, dynamic>> medList = [];
                if (medsRaw is List) {
                  for (var m in medsRaw) {
                    if (m is Map<String, dynamic>) {
                      final name = (m['Medication'] ?? m['medication'] ?? m['name'] ?? '').toString();
                      final dosage = (m['Dosage'] ?? m['dosage'] ?? '').toString();
                      final freq = (m['FrequencyType'] ?? m['frequency'] ?? '').toString();
                      final inst = (m['Instructions'] ?? m['instructions'] ?? '').toString();
                      final rawDurVal = m['DurationValue'] ?? m['durationValue'];
                      final rawDurUnit = (m['DurationUnit'] ?? m['durationUnit'] ?? '').toString().trim();
                      String durationStr = '';
                      if (rawDurVal != null && rawDurVal.toString().trim().isNotEmpty && rawDurVal.toString().trim() != '0') {
                        final valStr = rawDurVal.toString().trim();
                        durationStr = rawDurUnit.isNotEmpty ? "$valStr $rawDurUnit" : "$valStr Days";
                      } else if (m['duration'] != null && m['duration'].toString().trim().isNotEmpty) {
                        durationStr = m['duration'].toString().trim();
                      }
                      medList.add({
                        "name": name,
                        "code": (m['ConceptId'] ?? m['conceptId'] ?? '').toString(),
                        "dosage": dosage.isNotEmpty ? "$dosage${freq.isNotEmpty ? ' - $freq' : ''}" : freq,
                        "instructions": inst.isNotEmpty ? inst : 'Take as directed by doctor',
                        "duration": durationStr,
                        "frequency": freq,
                        "needRefill": true,
                      });
                    }
                  }
                }

                final createdAt = p['CreatedAt'] ?? p['createdAt'];
                String dateStr = 'Recent';
                if (createdAt != null) {
                  try {
                    final dt = DateTime.parse(createdAt.toString());
                    dateStr = DateFormat('yyyy-MM-dd').format(dt);
                  } catch (_) {}
                }

                final pdfUrl = (p['PdfUrl'] ?? p['pdfUrl'] ?? '').toString();

                final bool isSelf = isPatientAddedPrescription(p);

                realList.add({
                  "id": (p['Id'] ?? p['id'] ?? '').toString(),
                  "title": "Prescription for $condition",
                  "condition": condition,
                  "doctor": "$docName - $specialty",
                  "doctorName": docName,
                  "doctorPhoto": doctorPhoto,
                  "specialty": specialty,
                  "date": dateStr,
                  "status": "Active",
                  "pharmacy": "Yira Clinx E-Pharmacy",
                  "notes": (p['Notes'] ?? p['notes'] ?? 'Follow-up as advised. Take medicines as prescribed.').toString(),
                  "medications": medList,
                  "labTests": PrescribedLabTestModel.listFromJson(p['LabTests'] ?? p['labTests']),
                  "pdfUrl": pdfUrl,
                  "needRefill": medList.isNotEmpty,
                  "isSelf": isSelf,
                });
              }
            }
          }
        }
      }

      final int totalPrescriptions = realList.length;
      final int activeMeds = realList.where((p) => p['status'].toString().toLowerCase() == 'active').length;
      final int totalMedications = realList.fold<int>(0, (sum, p) => sum + ((p['medications'] as List?)?.length ?? 0));
      final int needRefill = realList.where((p) => p['needRefill'] == true && p['status'].toString().toLowerCase() == 'active').length;

      final summaryData = await summaryRequest;
      final dynamicSummary = MedicationEntity(
        totalPrescriptions: totalPrescriptions > 0 ? totalPrescriptions : (summaryData.totalPrescriptions),
        activeMeds: activeMeds > 0 ? activeMeds : (summaryData.activeMeds),
        totalMedications: totalMedications > 0 ? totalMedications : (summaryData.totalMedications),
        needRefill: needRefill > 0 ? needRefill : (summaryData.needRefill),
      );

      emit(state.copyWith(
        status: MedicationStatus.success,
        summary: dynamicSummary,
        allPrescriptions: realList,
        filteredPrescriptions: realList,
        selectedStatus: "All",
      ));
    } catch (e) {
      emit(state.copyWith(status: MedicationStatus.failure, error: e.toString()));
    }
  }

  void _onFilterByStatus(FilterByStatus event, Emitter<MedicationState> emit) {
    List<Map<String, dynamic>> filtered;
    final status = event.status.trim().toLowerCase();

    if (status == "all") {
      filtered = state.allPrescriptions;
    } else if (status == "refill" || status == "need refill") {
      filtered = state.allPrescriptions.where((p) => p['needRefill'] == true && p['status'].toString().toLowerCase() == 'active').toList();
    } else {
      filtered = state.allPrescriptions.where((p) => p['status'].toString().toLowerCase() == status).toList();
    }

    emit(state.copyWith(selectedStatus: event.status, filteredPrescriptions: filtered));
  }

  Future<void> _onLoadPrescriptionDetails(LoadPrescriptionDetails event, Emitter<MedicationState> emit) async {
    emit(state.copyWith(status: MedicationStatus.loading));

    if (state.allPrescriptions.isEmpty) {
      await _onLoadMedicationData(LoadMedicationData(), emit);
    }

    final match = state.allPrescriptions.firstWhere(
      (p) => p['id'].toString() == event.prescriptionId.toString(),
      orElse: () => state.allPrescriptions.isNotEmpty ? state.allPrescriptions.first : {},
    );

    if (match.isNotEmpty) {
      emit(state.copyWith(status: MedicationStatus.success, selectedPrescriptionDetail: match));
    } else {
      emit(state.copyWith(status: MedicationStatus.success, selectedPrescriptionDetail: null));
    }
  }
}
