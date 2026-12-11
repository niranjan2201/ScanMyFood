import 'package:flutter_test/flutter_test.dart';
import 'package:read_the_label/core/constants/app_constants.dart';
import 'package:read_the_label/models/food_item.dart';
import 'package:read_the_label/models/food_nutrient.dart';
import 'package:read_the_label/models/quantity.dart';
import 'package:read_the_label/models/user_profile.dart';
import 'package:read_the_label/viewmodels/daily_intake_view_model.dart';

void main() {
  group('FoodItem.copyWithQuantityAndState', () {
    test('scales nutrients accurately when changing gram weight (200g -> 150g)', () {
      final jeeraRice = FoodItem(
        name: 'Jeera Rice',
        canonicalName: 'cooked_jeera_rice',
        preparationState: 'COOKED',
        quantity: Quantity(value: 200, unit: 'g'),
        nutrientsPer100g: [
          FoodNutrient(
            name: AppConstants.calories,
            quantity: Quantity(value: 168.0, unit: 'kcal'),
          ),
          FoodNutrient(
            name: AppConstants.protein,
            quantity: Quantity(value: 3.1, unit: 'g'),
          ),
          FoodNutrient(
            name: AppConstants.totalCarbohydrate,
            quantity: Quantity(value: 30.5, unit: 'g'),
          ),
        ],
        nutrients: [
          FoodNutrient(
            name: AppConstants.calories,
            quantity: Quantity(value: 336.0, unit: 'kcal'),
          ),
          FoodNutrient(
            name: AppConstants.protein,
            quantity: Quantity(value: 6.2, unit: 'g'),
          ),
          FoodNutrient(
            name: AppConstants.totalCarbohydrate,
            quantity: Quantity(value: 61.0, unit: 'g'),
          ),
        ],
      );

      final updated = jeeraRice.copyWithQuantityAndState(150);

      expect(updated.quantity.value, 150.0);
      expect(updated.preparationState, 'COOKED');
      expect(
        updated.nutrients
            .firstWhere((n) => n.name == AppConstants.calories)
            .quantity
            .value,
        252.0,
      );
      expect(
        updated.nutrients
            .firstWhere((n) => n.name == AppConstants.protein)
            .quantity
            .value,
        4.65,
      );
    });

    test('switches Raw <-> Cooked state and updates canonicalName & density', () {
      final chicken = FoodItem(
        name: 'Chicken Breast',
        canonicalName: 'raw_chicken_breast',
        preparationState: 'RAW',
        quantity: Quantity(value: 100, unit: 'g'),
        nutrientsPer100g: [
          FoodNutrient(
            name: AppConstants.calories,
            quantity: Quantity(value: 120.0, unit: 'kcal'),
          ),
          FoodNutrient(
            name: AppConstants.protein,
            quantity: Quantity(value: 22.5, unit: 'g'),
          ),
        ],
        nutrients: [
          FoodNutrient(
            name: AppConstants.calories,
            quantity: Quantity(value: 120.0, unit: 'kcal'),
          ),
          FoodNutrient(
            name: AppConstants.protein,
            quantity: Quantity(value: 22.5, unit: 'g'),
          ),
        ],
      );

      final cooked = chicken.copyWithQuantityAndState(
        100,
        newPreparationState: 'COOKED',
      );

      expect(cooked.preparationState, 'COOKED');
      expect(cooked.canonicalName, 'cooked_chicken_breast');
      expect(
        cooked.nutrients
            .firstWhere((n) => n.name == AppConstants.calories)
            .quantity
            .value,
        162.0, // 120 * 1.35 moisture loss concentration
      );

      final backToRaw = cooked.copyWithQuantityAndState(
        100,
        newPreparationState: 'RAW',
      );
      expect(backToRaw.preparationState, 'RAW');
      expect(backToRaw.canonicalName, 'raw_chicken_breast');
    });
  });

  group('DailyIntakeViewModel.computePersonalizedGoals', () {
    test('calculates weight-loss vs muscle-gain calorie & protein targets from profile', () {
      final lossProfile = UserProfile(
        userId: 'u1',
        email: 'a@b.com',
        displayName: 'Test',
        isOnboardingComplete: true,
        heightFeet: 5,
        heightInches: 9,
        weightKg: 75.0,
        goal: 'WEIGHT_LOSS',
        healthConditions: const [],
      );

      final gainProfile = UserProfile(
        userId: 'u2',
        email: 'a@b.com',
        displayName: 'Test',
        isOnboardingComplete: true,
        heightFeet: 5,
        heightInches: 9,
        weightKg: 75.0,
        goal: 'MUSCLE_GAIN',
        healthConditions: const [],
      );

      final lossGoals = DailyIntakeViewModel.computePersonalizedGoals(lossProfile);
      final gainGoals = DailyIntakeViewModel.computePersonalizedGoals(gainProfile);

      expect(gainGoals['calories']!, greaterThan(lossGoals['calories']!));
      expect(gainGoals['protein']!, 120.0); // 75 * 1.6
      expect(lossGoals['protein']!, 105.0); // 75 * 1.4
      expect(lossGoals['waterMl']!, 2750.0); // 75 * 35 = 2625 -> 2750
    });
  });
}
