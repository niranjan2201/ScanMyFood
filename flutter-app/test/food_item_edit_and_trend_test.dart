import 'package:flutter_test/flutter_test.dart';
import 'package:read_the_label/core/constants/app_constants.dart';
import 'package:read_the_label/models/food_item.dart';
import 'package:read_the_label/models/food_nutrient.dart';
import 'package:read_the_label/models/quantity.dart';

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
}
