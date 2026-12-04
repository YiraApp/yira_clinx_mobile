import 'package:flutter_test/flutter_test.dart';
import 'package:yiraclinics/features/presentation/doctor/diet/diet_food_picker_sheet.dart';

void main() {
  test('food suggestions follow the plan diet type', () {
    expect(dietAllowsFood('Veg', 'Veg'), isTrue);
    expect(dietAllowsFood('Veg', 'Vegan'), isTrue);
    expect(dietAllowsFood('Veg', 'Egg'), isFalse);
    expect(dietAllowsFood('Veg', 'Non-Veg'), isFalse);
    expect(dietAllowsFood('Eggetarian', 'Egg'), isTrue);
    expect(dietAllowsFood('Eggetarian', 'Non-Veg'), isFalse);
    expect(dietAllowsFood('Vegan', 'Veg'), isFalse); // dairy
    expect(dietAllowsFood('Vegan', 'Vegan'), isTrue);
    expect(dietAllowsFood('Non-Veg', 'Non-Veg'), isTrue);
    expect(dietAllowsFood(null, 'Non-Veg'), isTrue);
    expect(dietAllowsFood('Veg', ''), isTrue);
  });

  test('a Jain plan only takes Jain-friendly veg or vegan foods', () {
    // A Jain-friendly veg food (e.g. idli) and vegan food fit.
    expect(dietAllowsFood('Jain', 'Veg', jainFriendly: true), isTrue);
    expect(dietAllowsFood('jain', 'Vegan', jainFriendly: true), isTrue);
    // A veg food with onion, garlic or root vegetables (e.g. aloo paratha) doesn't.
    expect(dietAllowsFood('Jain', 'Veg', jainFriendly: false), isFalse);
    expect(dietAllowsFood('Jain', 'Veg'), isFalse);
    // Egg and non-veg foods never fit, even when marked Jain-friendly.
    expect(dietAllowsFood('Jain', 'Egg', jainFriendly: true), isFalse);
    expect(dietAllowsFood('Jain', 'Egg', jainFriendly: false), isFalse);
    expect(dietAllowsFood('Jain', 'Non-Veg', jainFriendly: true), isFalse);
    // A food with no type isn't known to be vegetarian.
    expect(dietAllowsFood('Jain', '', jainFriendly: true), isFalse);
  });

  test('Mixed and Non-Veg plans allow every food', () {
    for (final diet in ['Mixed', 'Non-Veg']) {
      expect(dietAllowsFood(diet, 'Veg', jainFriendly: true), isTrue, reason: diet);
      expect(dietAllowsFood(diet, 'Veg', jainFriendly: false), isTrue, reason: diet);
      expect(dietAllowsFood(diet, 'Egg'), isTrue, reason: diet);
      expect(dietAllowsFood(diet, 'Non-Veg'), isTrue, reason: diet);
      expect(dietAllowsFood(diet, 'Vegan'), isTrue, reason: diet);
    }
  });

  test('the Jain flag does not change the other diet types', () {
    expect(dietAllowsFood('Veg', 'Veg', jainFriendly: false), isTrue);
    expect(dietAllowsFood('Eggetarian', 'Egg', jainFriendly: false), isTrue);
    expect(dietAllowsFood('Vegan', 'Veg', jainFriendly: true), isFalse);
  });

  test('the plan offers six diet types', () {
    expect(dietPlanTypes, ['Veg', 'Non-Veg', 'Mixed', 'Eggetarian', 'Vegan', 'Jain']);
  });

  test('a food that does not fit the plan gets a short warning', () {
    expect(dietMismatchWarning('Jain', 'Veg', jainFriendly: false), 'Not Jain: may have onion, garlic or root vegetables.');
    expect(dietMismatchWarning('Jain', 'Egg', jainFriendly: true), 'Not Jain: may have onion, garlic or root vegetables.');
    expect(dietMismatchWarning('Jain', 'Veg', jainFriendly: true), isNull);
    // Without the food's Jain flag (a custom food, or one being edited) nothing can be told.
    expect(dietMismatchWarning('Jain', 'Veg'), isNull);
    expect(dietMismatchWarning('Veg', 'Egg'), "Doesn't fit a Veg plan (Egg food).");
    expect(dietMismatchWarning('Mixed', 'Non-Veg'), isNull);
    expect(dietMismatchWarning('Veg', ''), isNull);
    expect(dietMismatchWarning(null, 'Non-Veg'), isNull);
  });
}
