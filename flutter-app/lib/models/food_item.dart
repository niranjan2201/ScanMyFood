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
    final safeQty = newQuantityValue > 0 ? newQuantityValue : 0.0;
    final factor = safeQty / 100.0;
    final scaledNutrients = nutrientsPer100g
        .map((n) => FoodNutrient(
              name: n.name,
              quantity: Quantity(
                value: double.parse((n.quantity.value * factor).toStringAsFixed(2)),
                unit: n.quantity.unit,
              ),
            ))
        .toList();

    return FoodItem(
      name: name,
      portion: portion,
      canonicalName: canonicalName,
      preparationState: preparationState,
      uncertaintyFlag: uncertaintyFlag,
      uncertaintyReason: uncertaintyReason,
      dataSource: dataSource,
      quantity: Quantity(
        value: double.parse(safeQty.toStringAsFixed(2)),
        unit: unit ?? quantity.unit,
      ),
      nutrientsPer100g: nutrientsPer100g,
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
