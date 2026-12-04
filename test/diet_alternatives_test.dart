import 'package:flutter_test/flutter_test.dart';
import 'package:yiraclinics/features/data/models/diet/patient_diet_plan_model.dart';
import 'package:yiraclinics/features/presentation/doctor/diet/doctor_prescribe_diet_sheet.dart' show DoctorMealItemInput;
import 'package:yiraclinics/features/presentation/patient/diet/diet_alternatives.dart';

TodayDietMealItem _meal(int id, String name, num kcal, {int day = 1, String slot = 'Breakfast', int? group, num? protein}) {
  return TodayDietMealItem.fromJson({
    'Id': id,
    'DayNumber': day,
    'MealSlot': slot,
    'FoodName': name,
    'Quantity': 1,
    'Unit': 'serving',
    'Calories': kcal,
    'ProteinG': protein,
    'AlternativeGroup': group,
  });
}

void main() {
  group('dietGroupKey', () {
    test('is day, trimmed lower-case slot and group', () {
      expect(dietGroupKeyOf(2, ' Breakfast ', 3), '2|breakfast|3');
      expect(dietGroupKey(_meal(1, 'Idli', 100, day: 4, slot: 'LUNCH', group: 1)), '4|lunch|1');
    });

    test('is null for an ordinary food', () {
      expect(dietGroupKeyOf(1, 'Lunch', null), isNull);
      expect(dietGroupKeyOf(1, 'Lunch', 0), isNull);
      expect(dietGroupKey(_meal(1, 'Dal', 120)), isNull);
    });
  });

  group('dietSlotEntries', () {
    test('keeps the options of an OR choice together, where the first one was', () {
      final entries = dietSlotEntries([
        _meal(1, 'Idli', 116, group: 1),
        _meal(2, 'Coconut Chutney', 60),
        _meal(3, 'Plain Dosa', 168, group: 1),
        _meal(4, 'Tea', 40),
      ]);
      expect(entries.map((e) => e.options.map((m) => m.foodName).join(' OR ')).toList(),
          ['Idli OR Plain Dosa', 'Coconut Chutney', 'Tea']);
      expect(entries.first.isChoice, isTrue);
      expect(entries.first.groupKey, '1|breakfast|1');
      expect(entries[1].isChoice, isFalse);
      expect(entries[1].groupKey, isNull);
    });

    test('matches the slot without case or spaces, but not other days or slots', () {
      final entries = dietSlotEntries([
        _meal(1, 'Idli', 116, slot: 'Breakfast', group: 1),
        _meal(2, 'Dosa', 168, slot: ' breakfast', group: 1),
        _meal(3, 'Upma', 200, slot: 'Breakfast', day: 2, group: 1),
        _meal(4, 'Poha', 180, slot: 'Lunch', group: 1),
      ]);
      expect(entries.map((e) => e.options.length).toList(), [2, 1, 1]);
    });

    test('a group of one food is an ordinary food', () {
      final entries = dietSlotEntries([_meal(1, 'Idli', 116, group: 1), _meal(2, 'Tea', 40)]);
      expect(entries.length, 2);
      expect(entries.every((e) => !e.isChoice), isTrue);
    });
  });

  group('dietSumRange', () {
    test('adds ordinary foods plus the lowest and highest option of each choice', () {
      final items = [
        _meal(1, 'Idli', 116, group: 1),
        _meal(2, 'Plain Dosa', 168, group: 1),
        _meal(3, 'Chutney', 60),
        _meal(4, 'Chapati', 240, slot: 'Lunch', group: 1),
        _meal(5, 'Steamed White Rice', 205, slot: 'Lunch', group: 1),
        _meal(6, 'Upma', 300, slot: 'Lunch', group: 1),
        _meal(7, 'Dal', 150, slot: 'Lunch'),
      ];
      final range = dietSumRange(items, (m) => m.effectiveCalories);
      expect(range.min, 116 + 60 + 205 + 150);
      expect(range.max, 168 + 60 + 300 + 150);
    });

    test('is a single value without OR choices, and treats missing values as 0', () {
      final items = [_meal(1, 'Dal', 150, protein: 9), _meal(2, 'Rice', 205)];
      expect(dietSumRange(items, (m) => m.effectiveCalories), const DietRange(355, 355));
      expect(dietSumRange(items, (m) => m.proteinG), const DietRange(9, 9));
      expect(dietSumRange(<TodayDietMealItem>[], (m) => m.effectiveCalories), DietRange.zero);
    });

    test('works for the doctor builder foods too', () {
      DoctorMealItemInput food(String name, int kcal, int? group) =>
          DoctorMealItemInput(mealSlot: 'Dinner', mealTime: '08:00 PM', foodName: name, quantity: 1, unit: 'serving', calories: kcal, alternativeGroup: group);
      final range = dietSumRange([food('Roti', 120, 2), food('Rice', 205, 2), food('Dal', 150, null)], (m) => m.calories);
      expect(range, const DietRange(270, 355));
    });
  });

  group('dietRangeText', () {
    test('shows one number when the ends match, else both with an en dash', () {
      expect(dietRangeText(const DietRange(1450, 1620)), '1,450–1,620');
      expect(dietRangeText(const DietRange(1450, 1450)), '1,450');
      expect(dietRangeText(const DietRange(320.4, 320.2)), '320');
      expect(dietRangeText(DietRange.zero), '0');
    });

    test('takes a format for each end', () {
      String grams(double v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
      expect(dietRangeText(const DietRange(12, 15.5), format: grams), '12–15.5');
      expect(dietRangeText(const DietRange(9, 9), format: grams), '9');
    });
  });

  group('DietRange', () {
    test('adds ends and never goes below 0 when used up', () {
      expect(const DietRange(100, 200) + const DietRange(10, 20), const DietRange(110, 220));
      expect(const DietRange(100, 200).remainingAfter(150), const DietRange(0, 50));
    });
  });

  group('OR group numbers', () {
    test('the next group number is one past the highest in that day and slot', () {
      final items = [
        _meal(1, 'Idli', 116, group: 1),
        _meal(2, 'Dosa', 168, group: 1),
        _meal(3, 'Poha', 180, slot: 'Lunch', group: 5),
        _meal(4, 'Upma', 200, day: 2, group: 7),
      ];
      expect(dietNextGroupNumber(items, 1, 'breakfast'), 2);
      expect(dietNextGroupNumber(items, 1, 'Dinner'), 1);
    });

    test('finds choices left with a single food', () {
      final items = [_meal(1, 'Idli', 116, group: 1), _meal(2, 'Poha', 180, group: 2), _meal(3, 'Upma', 200, group: 2)];
      expect(dietLoneGroupKeys(items), {'1|breakfast|1'});
    });
  });
}
