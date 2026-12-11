package com.scanmyfood.backend.services.nutrition;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class FoodNutrientProfile {
    private String canonicalName;
    private String displayName;
    private String preparationState; // COOKED, RAW, PREPARED, etc.
    
    // Per 100g nutrient values
    private double caloriesPer100g;
    private double proteinPer100g;
    private double carbohydratePer100g;
    private double fatPer100g;
    private double saturatedFatPer100g;
    private double fiberPer100g;
    private double sugarPer100g;
    private double sodiumPer100g;
    private double ironPer100g;
    private double calciumPer100g;
    private double potassiumPer100g;
    private double vitaminCPer100g;
    private double vitaminDPer100g;
    
    private String dataSource; // "IFCT_2017", "USDA_FDC", "OPEN_FOOD_FACTS", "KATORI", "PACKAGED_LABEL", "ESTIMATED_BASELINE"
    private String sourceRecordId;
    private String brandName;
    private String barcode;
    private String nutritionBasis; // "per_100g", "per_100ml", "per_serving", "per_package"
    private boolean verified;
    private boolean estimated;

    // Tracks nutrients that were missing/unavailable in the source dataset (vs genuine 0.0)
    private java.util.Set<String> unavailableNutrients;
}
