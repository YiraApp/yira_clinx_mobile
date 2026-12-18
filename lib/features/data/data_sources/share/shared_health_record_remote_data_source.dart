import 'package:dio/dio.dart';
import 'package:yiraclinics/core/api/api_client.dart';
import 'package:yiraclinics/core/urls/urls.dart';
import 'package:yiraclinics/di/dependency_injection.dart';
import 'package:yiraclinics/features/data/data_sources/patient_history/past_records_remote_data_source.dart';

DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

String? _text(dynamic v) {
  final s = v?.toString().trim() ?? '';
  return s.isEmpty || s.toLowerCase() == 'null' ? null : s;
}

num? _num(dynamic v) => v is num ? v : num.tryParse('${v ?? ''}');

List<Map<String, dynamic>> _list(dynamic v) =>
    v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [];

List<String> _strings(dynamic v) =>
    v is List ? v.map(_text).whereType<String>().toList() : const [];

/// The patient's own details in a shared record.
class SharedPatient {
  SharedPatient(Map<String, dynamic> j)
      : name = _text(j['name']) ?? 'Patient',
        gender = _text(j['gender']),
        dateOfBirth = _date(j['dateOfBirth']),
        bloodGroup = _text(j['bloodGroup']),
        phone = _text(j['phone']),
        email = _text(j['email']),
        photoUrl = (_text(j['photoUrl']) ?? '').startsWith('http') ? _text(j['photoUrl']) : null,
        heightCm = _num(j['heightCm']),
        weightKg = _num(j['weightKg']),
        bmi = _num(j['bmi']),
        address = _text(j['address']),
        emergencyName = j['emergencyContact'] is Map ? _text(j['emergencyContact']['name']) : null,
        emergencyRelation = j['emergencyContact'] is Map ? _text(j['emergencyContact']['relation']) : null,
        emergencyPhone = j['emergencyContact'] is Map ? _text(j['emergencyContact']['phone']) : null,
        insurances = _list(j['insurances'])
            .map((i) => [_text(i['provider']), _text(i['number'])].whereType<String>().join(' · '))
            .where((s) => s.isNotEmpty)
            .toList();

  final String name;
  final String? gender, bloodGroup, phone, email, photoUrl, address;
  final String? emergencyName, emergencyRelation, emergencyPhone;
  final DateTime? dateOfBirth;
  final num? heightCm, weightKg, bmi;
  final List<String> insurances;

  int? get age {
    final dob = dateOfBirth;
    if (dob == null) return null;
    final now = DateTime.now();
    var years = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) years--;
    return years >= 0 && years < 130 ? years : null;
  }

  String get initials {
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }
}

/// One visit's medical record, with everything the doctor wrote down.
class SharedMedicalRecord {
  SharedMedicalRecord(Map<String, dynamic> j)
      : date = _date(j['date']),
        type = _text(j['type']),
        complaint = _text(j['chiefComplaint']),
        symptoms = _text(j['symptoms']),
        examination = _text(j['examination']),
        diagnosis = _text(j['diagnosis']),
        treatment = _text(j['treatment']),
        followUpDate = _date(j['followUpDate']),
        doctor = _text(j['doctor']),
        hospital = _text(j['hospital']),
        vitals = [
          for (final (key, label) in const [
            ('bloodPressure', 'BP'),
            ('heartRate', 'Pulse'),
            ('spo2', 'SpO2'),
            ('temperature', 'Temp'),
            ('weight', 'Weight'),
            ('height', 'Height'),
          ])
            if (j['vitals'] is Map && _text(j['vitals'][key]) != null) (label, _text(j['vitals'][key])!),
        ];

  final DateTime? date, followUpDate;
  final String? type, complaint, symptoms, examination, diagnosis, treatment, doctor, hospital;
  final List<(String, String)> vitals;
}

/// A medicine the patient takes, from their reminders.
class SharedMedicine {
  SharedMedicine(Map<String, dynamic> j)
      : name = _text(j['name']) ?? 'Medicine',
        dosage = _text(j['dosage']),
        instructions = _text(j['instructions']),
        mealRelation = _text(j['mealRelation']),
        times = _strings(j['times']),
        startDate = _date(j['startDate']),
        endDate = _date(j['endDate']),
        continuous = j['continuous'] == true,
        condition = _text(j['condition']),
        doctor = _text(j['doctor']),
        active = j['active'] == true;

  final String name;
  final String? dosage, instructions, mealRelation, condition, doctor;
  final List<String> times;
  final DateTime? startDate, endDate;
  final bool continuous, active;
}

/// A doctor's note, or a piece of advice with an optional file.
class SharedNote {
  SharedNote.note(Map<String, dynamic> j)
      : date = _date(j['date']),
        title = null,
        text = _text(j['note']) ?? '',
        fileUrl = null,
        fileName = null,
        doctor = _text(j['doctor']),
        hospital = _text(j['hospital']);

  SharedNote.advice(Map<String, dynamic> j)
      : date = _date(j['date']),
        title = _text(j['title']),
        text = _text(j['description']) ?? '',
        fileUrl = (_text(j['fileUrl']) ?? '').startsWith('http') ? _text(j['fileUrl']) : null,
        fileName = _text(j['fileName']),
        doctor = _text(j['doctor']),
        hospital = _text(j['hospital']);

  final DateTime? date;
  final String? title, fileUrl, fileName, doctor, hospital;
  final String text;
}

class SharedMeal {
  SharedMeal(Map<String, dynamic> j)
      : day = _num(j['day'])?.toInt() ?? 1,
        slot = _text(j['slot']),
        time = _text(j['time']),
        food = _text(j['food']) ?? '',
        quantity = _num(j['quantity']),
        unit = _text(j['unit']),
        calories = _num(j['calories']);

  final int day;
  final String? slot, time, unit;
  final String food;
  final num? quantity, calories;
}

class SharedDietPlan {
  SharedDietPlan(Map<String, dynamic> j)
      : name = _text(j['name']) ?? 'Diet plan',
        condition = _text(j['condition']),
        status = _text(j['status']),
        dietType = _text(j['dietType']),
        startDate = _date(j['startDate']),
        endDate = _date(j['endDate']),
        targetCalories = _num(j['targetCalories']),
        targetProteinG = _num(j['targetProteinG']),
        targetCarbsG = _num(j['targetCarbsG']),
        targetFatG = _num(j['targetFatG']),
        doctorNotes = _text(j['doctorNotes']),
        foodsToAvoid = _strings(j['foodsToAvoid']),
        foodsToPrefer = _strings(j['foodsToPrefer']),
        madeByPatient = j['madeByPatient'] == true,
        doctor = _text(j['doctor']),
        hospital = _text(j['hospital']),
        meals = _list(j['meals']).map(SharedMeal.new).where((m) => m.food.isNotEmpty).toList();

  final String name;
  final String? condition, status, dietType, doctorNotes, doctor, hospital;
  final DateTime? startDate, endDate;
  final num? targetCalories, targetProteinG, targetCarbsG, targetFatG;
  final List<String> foodsToAvoid, foodsToPrefer;
  final bool madeByPatient;
  final List<SharedMeal> meals;
}

/// One day of synced fitness data. Missing readings are null.
class SharedFitnessDay {
  SharedFitnessDay(Map<String, dynamic> j)
      : date = _date(j['date']),
        steps = _num(j['steps']),
        distanceKm = _num(j['distanceKm']),
        calories = _num(j['calories']),
        sleepMinutes = _num(j['sleepMinutes']),
        heartRateAvg = _num(j['heartRateAvg']),
        restingHeartRate = _num(j['restingHeartRate']),
        bloodOxygen = _num(j['bloodOxygen']),
        bloodPressure = _text(j['bloodPressure']),
        weightKg = _num(j['weightKg']),
        bloodGlucose = _num(j['bloodGlucose']);

  final DateTime? date;
  final num? steps, distanceKm, calories, sleepMinutes, heartRateAvg, restingHeartRate, bloodOxygen, weightKg, bloodGlucose;
  final String? bloodPressure;

  bool get hasReadings =>
      (steps ?? 0) > 0 ||
      (sleepMinutes ?? 0) > 0 ||
      (heartRateAvg ?? 0) > 0 ||
      (restingHeartRate ?? 0) > 0 ||
      (bloodOxygen ?? 0) > 0 ||
      bloodPressure != null ||
      (weightKg ?? 0) > 0 ||
      (bloodGlucose ?? 0) > 0;
}

/// What a "Share my profile" link shows: the patient's details and history,
/// read only, until the link expires or the patient turns it off.
class SharedHealthRecord {
  SharedHealthRecord.fromJson(Map<String, dynamic> j)
      : sharedAt = _date(j['sharedAt']),
        expiresAt = _date(j['expiresAt']),
        patient = SharedPatient(j['patient'] is Map ? Map<String, dynamic>.from(j['patient']) : const {}),
        history = PastRecords.fromJson(j),
        records = _list(j['medicalRecords']).map(SharedMedicalRecord.new).toList(),
        medicines = _list(j['medicines']).map(SharedMedicine.new).toList(),
        notes = [
          ..._list(j['doctorNotes']).map(SharedNote.note).where((n) => n.text.isNotEmpty),
          ..._list(j['suggestions']).map(SharedNote.advice).where((n) => n.text.isNotEmpty || n.title != null),
        ]..sort((a, b) => (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0))),
        dietPlans = _list(j['dietPlans']).map(SharedDietPlan.new).toList(),
        fitness = _list(j['fitness']).map(SharedFitnessDay.new).where((d) => d.hasReadings).toList();

  final DateTime? sharedAt, expiresAt;
  final SharedPatient patient;

  /// Visits, prescriptions, documents and latest vitals, read the same way as
  /// a doctor's past-records view.
  final PastRecords history;
  final List<SharedMedicalRecord> records;
  final List<SharedMedicine> medicines;

  /// Doctors' notes and advice, newest first.
  final List<SharedNote> notes;
  final List<SharedDietPlan> dietPlans;
  final List<SharedFitnessDay> fitness;
}

/// Loads a shared record by its link token. The endpoint is public: the link
/// itself is the permission.
class SharedHealthRecordRemoteDataSource {
  Future<SharedHealthRecord> fetch(String token) async {
    final res = await sl<ApiClient>().account(showSuccessSnack: false).get(
          '${URLs.sharedProfileUrl}/${Uri.encodeComponent(token)}',
          // The screen says what went wrong (expired, turned off), not a snackbar.
          options: Options(extra: {'suppressErrorSnack': true, 'suppressSessionExpired': true}),
        );
    final data = res.data is Map ? res.data['data'] : null;
    if (data is Map) return SharedHealthRecord.fromJson(Map<String, dynamic>.from(data));
    throw const FormatException('This link could not be opened.');
  }
}
