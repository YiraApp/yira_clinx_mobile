import 'package:flutter_test/flutter_test.dart';
import 'package:yiraclinics/features/presentation/user_prescription/prescription_bloc/prescription_bloc.dart';

void main() {
  const doctor = {'FirstName': 'WASA', 'LastName': 'Provider'};

  group('isPatientAddedPrescription', () {
    test("a doctor's prescription with an appointment is the doctor's", () {
      expect(isPatientAddedPrescription({'DoctorId': 'd1', 'Doctor': doctor, 'AppointmentId': 'a1'}), isFalse);
    });

    test("a doctor's prescription without an appointment is still the doctor's", () {
      expect(isPatientAddedPrescription({'DoctorId': 'd1', 'Doctor': doctor, 'AppointmentId': null}), isFalse);
      expect(isPatientAddedPrescription({'DoctorId': 'd1', 'Doctor': doctor, 'AppointmentId': ''}), isFalse);
    });

    test('a prescription with no doctor attached was added by the patient', () {
      expect(isPatientAddedPrescription({'DoctorId': null, 'Doctor': null, 'CreatedBy': 'Dr. Outside Clinic - External Clinic'}), isTrue);
      expect(isPatientAddedPrescription({'DoctorId': ' ', 'Doctor': doctor}), isTrue);
      expect(isPatientAddedPrescription({'DoctorId': 'd1'}), isTrue);
    });

    test('a manual flag marks it as added by the patient', () {
      expect(isPatientAddedPrescription({'DoctorId': 'd1', 'Doctor': doctor, 'isPatientManual': true}), isTrue);
      expect(isPatientAddedPrescription({'DoctorId': 'd1', 'Doctor': doctor, 'IsManual': true}), isTrue);
    });
  });
}
