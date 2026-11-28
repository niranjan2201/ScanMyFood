import 'package:read_the_label/models/quantity.dart';

class ProductAnalysisResponse {
  final ProductInfo product;
  final NutritionAnalysis nutritionAnalysis;

  ProductAnalysisResponse({
    required this.product,
    required this.nutritionAnalysis,
  });

  factory ProductAnalysisResponse.fromJson(Map<String, dynamic> json) {
    return ProductAnalysisResponse(
      product: ProductInfo.fromJson(json['product']),
      nutritionAnalysis: NutritionAnalysis.fromJson(json['nutrition_analysis']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'product': product.toJson(),
      'nutrition_analysis': nutritionAnalysis.toJson(),
    };
  }
}

class ProductInfo {
  final String name;
  final String category;
  final String? brand;
  final String? barcode;

  ProductInfo({
    required this.name,
    required this.category,
    this.brand,
    this.barcode,
  });

  factory ProductInfo.fromJson(Map<String, dynamic> json) {
    return ProductInfo(
      name: json['name'] ?? 'Unknown Product',
      category: json['category'] ?? 'Unknown Category',
      brand: json['brand'],
      barcode: json['barcode'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'category': category,
      if (brand != null) 'brand': brand,
      if (barcode != null) 'barcode': barcode,
    };
  }
}

class NutritionAnalysis {
  final Quantity totalQuantity;
  final Quantity servingSize;
  final double? servingsPerPackage;
  final String? nutritionBasis;
  final String? defaultBasisApplied;
  final bool quantityUncertain;
  final String? uncertaintyReason;
  final List<Nutrient> nutrients;
  final List<PrimaryConcern> primaryConcerns;
  final Map<String, Quantity>? nutrientsMap;

  NutritionAnalysis({
    required this.totalQuantity,
    required this.servingSize,
    this.servingsPerPackage,
    this.nutritionBasis,
    this.defaultBasisApplied,
    this.quantityUncertain = false,
    this.uncertaintyReason,
    required this.nutrients,
    required this.primaryConcerns,
    this.nutrientsMap,
  });

  factory NutritionAnalysis.fromJson(Map<String, dynamic> json) {
    return NutritionAnalysis(
      totalQuantity: json['total_quantity'] != null
          ? Quantity.fromJson(json['total_quantity'])
          : Quantity(value: 0, unit: 'g'),
      servingSize: json['serving_size'] != null
          ? Quantity.fromJson(json['serving_size'])
          : Quantity(value: 0, unit: 'g'),
      servingsPerPackage: (json['servings_per_package'] as num?)?.toDouble(),
      nutritionBasis: json['nutrition_basis'],
      defaultBasisApplied: json['default_basis_applied'],
      quantityUncertain: json['quantity_uncertain'] == true,
      uncertaintyReason: json['uncertainty_reason'],
      nutrients: (json['nutrients'] as List?)
              ?.map((n) => Nutrient.fromJson(n))
              .toList() ??
          [],
      primaryConcerns: (json['primary_concerns'] as List?)
              ?.map((c) => PrimaryConcern.fromJson(c))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_quantity': totalQuantity.toJson(),
      'serving_size': servingSize.toJson(),
      if (servingsPerPackage != null)
        'servings_per_package': servingsPerPackage,
      if (nutritionBasis != null) 'nutrition_basis': nutritionBasis,
      if (defaultBasisApplied != null)
        'default_basis_applied': defaultBasisApplied,
      'quantity_uncertain': quantityUncertain,
      if (uncertaintyReason != null) 'uncertainty_reason': uncertaintyReason,
      'nutrients': nutrients.map((n) => n.toJson()).toList(),
      'primary_concerns': primaryConcerns.map((c) => c.toJson()).toList(),
      if (nutrientsMap != null)
        'nutrients_map':
            nutrientsMap!.map((key, value) => MapEntry(key, value.toJson())),
    };
  }
}

class Nutrient {
  final String name;
  final Quantity quantity;
  final double dailyValue;
  final String dvStatus;
  final String goal;
  final String healthImpact;

  Nutrient({
    required this.name,
    required this.quantity,
    required this.dailyValue,
    required this.dvStatus,
    required this.goal,
    required this.healthImpact,
  });

  factory Nutrient.fromJson(Map<String, dynamic> json) {
    return Nutrient(
      name: json['name'] ?? 'Unknown',
      quantity: json['quantity'] != null
          ? Quantity.fromJson(json['quantity'])
          : Quantity(value: 0, unit: 'g'),
      dailyValue: (json['daily_value'] is num)
          ? (json['daily_value'] as num).toDouble()
          : (double.tryParse(json['daily_value']?.toString() ?? '0') ?? 0.0),
      dvStatus: json['dv_status'] ?? '',
      goal: json['goal'] ?? 'At least',
      healthImpact: json['health_impact'] ?? 'Moderate',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'quantity': quantity.toJson(),
      'daily_value': dailyValue,
      'dv_status': dvStatus,
      'goal': goal,
      'health_impact': healthImpact,
    };
  }
}

class PrimaryConcern {
  final String issue;
  final String explanation;
  final List<Recommendation> recommendations;

  PrimaryConcern({
    required this.issue,
    required this.explanation,
    required this.recommendations,
  });

  factory PrimaryConcern.fromJson(Map<String, dynamic> json) {
    return PrimaryConcern(
      issue: json['issue'] ?? 'Unknown',
      explanation: json['explanation'] ?? '',
      recommendations: (json['recommendations'] as List?)
              ?.map((r) => Recommendation.fromJson(r))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'issue': issue,
      'explanation': explanation,
      'recommendations': recommendations.map((r) => r.toJson()).toList(),
    };
  }
}

class Recommendation {
  final String food;
  final String quantity;
  final String reasoning;

  Recommendation({
    required this.food,
    required this.quantity,
    required this.reasoning,
  });

  factory Recommendation.fromJson(Map<String, dynamic> json) {
    return Recommendation(
      food: json['food'] ?? 'Unknown',
      quantity: json['quantity'] ?? '',
      reasoning: json['reasoning'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'food': food,
      'quantity': quantity,
      'reasoning': reasoning,
    };
  }
}
