package com.scanmyfood.backend.models;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import lombok.Data;
import com.fasterxml.jackson.annotation.JsonProperty;

import java.util.List;

@Data
@JsonIgnoreProperties(ignoreUnknown = true)
public class FoodItem {
    private String name;
    private double portion = 1.0;

    @JsonProperty("canonical_name")
    private String canonicalName;

    @JsonProperty("preparation_state")
    private String preparationState; // RAW, COOKED, BOILED, GRILLED, ROASTED, PREPARED, UNKNOWN

    @JsonProperty("uncertainty_flag")
    private Boolean uncertaintyFlag;

    @JsonProperty("uncertainty_reason")
    private String uncertaintyReason;

    @JsonProperty("data_source")
    private String dataSource;

    @JsonProperty("nutrients_per_100g")
    private List<FoodNutrient> nutrientsPer100g;

    private Quantity quantity;
    private List<FoodNutrient> nutrients;
}
