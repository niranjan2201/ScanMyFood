import 'package:read_the_label/models/food_nutrient.dart';
import 'package:read_the_label/models/quantity.dart';

class FoodItem {
  final String name;
  double portion;
  final String? canonicalName;
  final String? preparationState;
  final bool uncertaintyFlag;
  final String? uncertaintyReason;
  final String? dataSource;
  final Quantity quantity;
  final List<FoodNutrient> nutrientsPer100g;
  final List<FoodNutrient> nutrients;

  FoodItem({
    required this.name,
    this.portion = 1.0,
    this.canonicalName,
    this.preparationState,
    this.uncertaintyFlag = false,
    this.uncertaintyReason,
    this.dataSource,
    required this.quantity,
    List<FoodNutrient>? nutrientsPer100g,
    required this.nutrients,
  }) : nutrientsPer100g = nutrientsPer100g ??
            _derivePer100g(nutrients, quantity.value);

  static List<FoodNutrient> _derivePer100g(
      List<FoodNutrient> nutrients, double qtyValue) {
    if (qtyValue <= 0) return nutrients;
    final factor = 100.0 / qtyValue;
    return nutrients
        .map((n) => FoodNutrient(
              name: n.name,
              quantity: Quantity(
                value: n.quantity.value * factor,
                unit: n.quantity.unit,
              ),
            ))
        .toList();
  }

  /// Recalculates all nutrients deterministically from the normalized per-100g reference.
  /// Never scales from previously scaled values to avoid cumulative errors.
  FoodItem copyWithQuantity(double newQuantityValue, {String? unit}) {
    return copyWithQuantityAndState(newQuantityValue, unit: unit);
  }

  /// Recalculates nutrients for a new quantity and optionally switches preparation state (RAW <-> COOKED).
  FoodItem copyWithQuantityAndState(
    double newQuantityValue, {
    String? unit,
    String? newPreparationState,
  }) {
    final safeQty = newQuantityValue > 0 ? newQuantityValue : 0.0;
    final factor = safeQty / 100.0;

    final oldState = (preparationState ?? 'COOKED').toUpperCase();
    final targetState =
        (newPreparationState ?? oldState).toUpperCase();

    List<FoodNutrient> effectivePer100g = nutrientsPer100g;
    String? updatedCanonical = canonicalName;

    if (newPreparationState != null && targetState != oldState) {
      final isRawTarget = targetState == 'RAW';
      final isRawOld = oldState == 'RAW';
      if (isRawTarget != isRawOld) {
        final lowerName = '${canonicalName ?? ''} $name'.toLowerCase();
        final isWaterAbsorbing = lowerName.contains('rice') ||
            lowerName.contains('oats') ||
            lowerName.contains('quinoa') ||
            lowerName.contains('pasta') ||
            lowerName.contains('dal') ||
            lowerName.contains('lentil') ||
            lowerName.contains('chickpea') ||
            lowerName.contains('bean');
        // Grains/legumes absorb water (~2.5x) when cooked; meats/veg lose moisture (~1.35x concentration).
        final double stateRatio = isWaterAbsorbing
            ? (isRawTarget ? 2.5 : (1.0 / 2.5))
            : (isRawTarget ? (1.0 / 1.35) : 1.35);

        effectivePer100g = nutrientsPer100g
            .map((n) => FoodNutrient(
                  name: n.name,
                  quantity: Quantity(
                    value: double.parse(
                        (n.quantity.value * stateRatio).toStringAsFixed(2)),
                    unit: n.quantity.unit,
                  ),
                ))
            .toList();
      }

      if (updatedCanonical != null && updatedCanonical.isNotEmpty) {
        final stripped = updatedCanonical
            .replaceFirst(RegExp(r'^(raw|cooked|boiled|grilled|roasted)_'), '');
        updatedCanonical =
            '${targetState == 'RAW' ? 'raw' : 'cooked'}_$stripped';
      }
    }

    final scaledNutrients = effectivePer100g
        .map((n) => FoodNutrient(
              name: n.name,
              quantity: Quantity(
                value:
                    double.parse((n.quantity.value * factor).toStringAsFixed(2)),
                unit: n.quantity.unit,
              ),
            ))
        .toList();

    return FoodItem(
      name: name,
      portion: portion,
      canonicalName: updatedCanonical,
      preparationState: targetState,
      uncertaintyFlag: uncertaintyFlag,
      uncertaintyReason: uncertaintyReason,
      dataSource: dataSource,
      quantity: Quantity(
        value: double.parse(safeQty.toStringAsFixed(2)),
        unit: unit ?? quantity.unit,
      ),
      nutrientsPer100g: effectivePer100g,
      nutrients: scaledNutrients,
    );
  }

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    double portion = (json['portion'] as num?)?.toDouble() ?? 1.0;
    Quantity quantity =
        Quantity.fromJson(json['quantity'] ?? {'value': 0.0, 'unit': 'g'});

    List<FoodNutrient> nutrients = [];
    final nutrientItems = json['nutrients'] ?? [];
    if (nutrientItems is List) {
      nutrients =
          nutrientItems.map((item) => FoodNutrient.fromJson(item)).toList();
    }

    List<FoodNutrient>? per100g;
    final per100Items = json['nutrients_per_100g'];
    if (per100Items is List && per100Items.isNotEmpty) {
      per100g = per100Items.map((item) => FoodNutrient.fromJson(item)).toList();
    }

    return FoodItem(
      name: json['name'] ?? 'Unknown',
      portion: portion,
      canonicalName: json['canonical_name'],
      preparationState: json['preparation_state'],
      uncertaintyFlag: json['uncertainty_flag'] == true,
      uncertaintyReason: json['uncertainty_reason'],
      dataSource: json['data_source'],
      quantity: quantity,
      nutrientsPer100g: per100g,
      nutrients: nutrients,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'portion': portion,
      'canonical_name': canonicalName,
      if (preparationState != null) 'preparation_state': preparationState,
      'uncertainty_flag': uncertaintyFlag,
      if (uncertaintyReason != null) 'uncertainty_reason': uncertaintyReason,
      if (dataSource != null) 'data_source': dataSource,
      'quantity': quantity.toJson(),
      'nutrients': nutrients.map((nutrient) => nutrient.toJson()).toList(),
    };
  }
}
