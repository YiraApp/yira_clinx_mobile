import 'package:flutter_test/flutter_test.dart';
import 'package:yiraclinics/features/presentation/patient/documents/patient_documents_screen.dart';

void main() {
  group('health record filter chips', () {
    test('known categories go to their own chip', () {
      expect(healthRecordFilterOf('Prescription'), 'Prescription');
      expect(healthRecordFilterOf('Lab Report'), 'Lab Report');
      expect(healthRecordFilterOf('Lab'), 'Lab Report');
      expect(healthRecordFilterOf('Health Camp Report'), 'Lab Report');
      expect(healthRecordFilterOf('Scan / Imaging'), 'Scan / Imaging');
      expect(healthRecordFilterOf('Scan/Imaging'), 'Scan / Imaging');
      expect(healthRecordFilterOf('Radiology'), 'Scan / Imaging');
      expect(healthRecordFilterOf('X-Ray'), 'Scan / Imaging');
      expect(healthRecordFilterOf('Discharge Summary'), 'Discharge Summary');
      expect(healthRecordFilterOf('Insurance Card'), 'Insurance Card');
      expect(healthRecordFilterOf('Other'), 'Other');
    });

    test('categories with no chip of their own go to Other', () {
      for (final c in ['Clinical', 'Diet Plan', 'Health Checkup', 'General', '']) {
        expect(healthRecordFilterOf(c), 'Other', reason: c);
      }
    });

    test('each record is in exactly one chip, so the chips add up to All', () {
      const chips = ['Lab Report', 'Prescription', 'Scan / Imaging', 'Discharge Summary', 'Insurance Card', 'Other'];
      // The categories on the dev database, plus odd ones that used to match two chips
      const records = ['Clinical', 'Prescription', 'Lab', 'Lab Report', 'Diet Plan', 'Health Checkup', 'Scan / Imaging',
          'Scan/Imaging', 'General', '', 'Scan Report', 'Discharge Summary Report', 'Insurance Card'];
      final perChip = {for (final chip in chips) chip: records.where((r) => healthRecordFilterOf(r) == chip).length};
      expect(perChip.values.fold<int>(0, (a, b) => a + b), records.length);
      expect(records.every((r) => chips.contains(healthRecordFilterOf(r))), isTrue);
    });
  });
}
