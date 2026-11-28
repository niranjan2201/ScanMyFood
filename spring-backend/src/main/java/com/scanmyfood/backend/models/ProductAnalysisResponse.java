package com.scanmyfood.backend.models;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import java.util.List;

import lombok.Data;

@Data
@JsonIgnoreProperties(ignoreUnknown = true)
public class ProductAnalysisResponse {
    private ProductInfo product;
    private NutritionAnalysis nutritionAnalysis;

    @Data
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class ProductInfo {
        private String name;
        private String category;
        private String brand;
        private String barcode;
    }

    @Data
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class NutritionAnalysis {
        private Quantity totalQuantity;
        private Quantity servingSize;
        @JsonProperty("servings_per_package")
        private Double servingsPerPackage;
        @JsonProperty("nutrition_basis")
        private String nutritionBasis; // per_100g, per_100ml, per_serving, per_package
        @JsonProperty("default_basis_applied")
        private String defaultBasisApplied; // full_package
        @JsonProperty("quantity_uncertain")
        private Boolean quantityUncertain;
        @JsonProperty("uncertainty_reason")
        private String uncertaintyReason;
        @JsonProperty("raw_label_nutrients")
        private List<Nutrient> rawLabelNutrients;
        private List<Nutrient> nutrients;
        private List<PrimaryConcern> primaryConcerns;
    }

    @Data
    public static class PrimaryConcern {
        private String issue;
        private String explanation;
        private List<Recommendation> recommendations;
    }

    @Data
    public static class Recommendation {
        private String food;
        private String quantity;
        private String reasoning;
    }
}
