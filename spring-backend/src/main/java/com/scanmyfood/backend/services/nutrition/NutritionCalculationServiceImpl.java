package com.scanmyfood.backend.services.nutrition;

import com.scanmyfood.backend.constants.NutrientConstants;
import com.scanmyfood.backend.models.FoodAnalysisResponse;
import com.scanmyfood.backend.models.FoodItem;
import com.scanmyfood.backend.models.FoodNutrient;
import com.scanmyfood.backend.models.Nutrient;
import com.scanmyfood.backend.models.PlateNutrients;
import com.scanmyfood.backend.models.ProductAnalysisResponse;
import com.scanmyfood.backend.models.Quantity;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.stream.Collectors;

@Service
public class NutritionCalculationServiceImpl implements NutritionCalculationService {

    private static final Logger logger = LoggerFactory.getLogger(NutritionCalculationServiceImpl.class);

    private final NutritionDataProvider nutritionDataProvider;

    @Autowired
    public NutritionCalculationServiceImpl(NutritionDataProvider nutritionDataProvider) {
        this.nutritionDataProvider = nutritionDataProvider;
    }

    @Override
    public double convertToGrams(String canonicalName, double quantityValue, String unit) {
        if (quantityValue <= 0) {
            quantityValue = 1.0;
        }
        if (unit == null || unit.trim().isEmpty()) {
            return quantityValue;
        }

        String u = unit.trim().toLowerCase();
        String cName = canonicalName != null ? canonicalName.trim().toLowerCase() : "";

        switch (u) {
            case "g":
            case "gram":
            case "grams":
                return quantityValue;
            case "kg":
            case "kilogram":
            case "kilograms":
                return quantityValue * 1000.0;
            case "mg":
            case "milligram":
            case "milligrams":
                return quantityValue * 0.001;
            case "ml":
            case "milliliter":
            case "milliliters":
                return quantityValue * 1.0; // standard water density ~1g/ml
            case "l":
            case "liter":
            case "liters":
            case "litre":
            case "litres":
                return quantityValue * 1000.0;
            case "tbsp":
            case "tablespoon":
            case "tablespoons":
                return quantityValue * 15.0;
            case "tsp":
            case "teaspoon":
            case "teaspoons":
                return quantityValue * 5.0;
            case "piece":
            case "pieces":
            case "pcs":
            case "pc":
            case "slice":
            case "item":
                return quantityValue * getPieceWeightInGrams(cName);
            case "cup":
            case "cups":
            case "katori":
            case "bowl":
            case "bowls":
                return quantityValue * getCupWeightInGrams(cName);
            case "serving":
            case "servings":
            case "portion":
            case "portions":
                return quantityValue * getServingWeightInGrams(cName);
            case "plate":
            case "plates":
                return quantityValue * 250.0;
            default:
                logger.debug("Unrecognized unit '{}' for {}, assuming direct grams", unit, canonicalName);
                return quantityValue;
        }
    }

    private double getPieceWeightInGrams(String canonicalName) {
        if (canonicalName.contains("roti") || canonicalName.contains("chapati") || canonicalName.contains("phulka")) {
            return 35.0;
        } else if (canonicalName.contains("egg")) {
            return 50.0;
        } else if (canonicalName.contains("idli")) {
            return 40.0;
        } else if (canonicalName.contains("dosa")) {
            return 80.0;
        } else if (canonicalName.contains("banana")) {
            return 120.0;
        } else if (canonicalName.contains("apple")) {
            return 180.0;
        } else if (canonicalName.contains("bread") || canonicalName.contains("toast")) {
            return 30.0;
        } else if (canonicalName.contains("samosa")) {
            return 80.0;
        }
        return 50.0; // default piece weight
    }

    private double getCupWeightInGrams(String canonicalName) {
        if (canonicalName.contains("rice") || canonicalName.contains("grain") || canonicalName.contains("biryani")) {
            return 150.0; // 1 cup cooked rice ~150g
        } else if (canonicalName.contains("curry") || canonicalName.contains("dal") || canonicalName.contains("sambar")
                || canonicalName.contains("soup") || canonicalName.contains("rajma") || canonicalName.contains("chole")) {
            return 240.0; // 1 cup liquid / curry / dal ~240g
        } else if (canonicalName.contains("curd") || canonicalName.contains("yogurt") || canonicalName.contains("dahi")) {
            return 200.0;
        } else if (canonicalName.contains("salad") || canonicalName.contains("greens")) {
            return 75.0;
        } else if (canonicalName.contains("oats") || canonicalName.contains("oatmeal")) {
            return 234.0;
        }
        return 200.0; // standard default cup weight
    }

    private double getServingWeightInGrams(String canonicalName) {
        if (canonicalName.contains("curry") || canonicalName.contains("dal") || canonicalName.contains("rajma")) {
            return 150.0;
        } else if (canonicalName.contains("rice")) {
            return 150.0;
        }
        return 100.0;
    }

    @Override
    public FoodItem calculateFoodItemNutrients(String name, String canonicalName, double quantityValue, String unit,
                                               String preparationState, Double userProvidedPortion) {
        return calculateFoodItemNutrientsInternal(name, canonicalName, quantityValue, unit,
                preparationState, userProvidedPortion, null);
    }

    private FoodItem calculateFoodItemNutrientsInternal(String name, String canonicalName, double quantityValue, String unit,
                                                        String preparationState, Double userProvidedPortion,
                                                        FoodNutrientProfile aiFallbackProfile) {
        String safeName = (name != null && !name.trim().isEmpty()) ? name : "Food item";
        String safeCanonical = (canonicalName != null && !canonicalName.trim().isEmpty())
                ? canonicalName.trim().toLowerCase().replaceAll("[\\s-]+", "_")
                : safeName.trim().toLowerCase().replaceAll("[^a-z0-9]+", "_");

        double weightInGrams = convertToGrams(safeCanonical, quantityValue, unit);
        double portionMultiplier = (userProvidedPortion != null && userProvidedPortion > 0) ? userProvidedPortion : 1.0;
        double effectiveWeightInGrams = weightInGrams * portionMultiplier;

        Optional<FoodNutrientProfile> profileOpt = nutritionDataProvider.getNutrientProfile(safeCanonical, preparationState);

        FoodNutrientProfile usedProfile;
        boolean uncertain = false;
        String uncertaintyReason = null;

        if (profileOpt.isPresent()) {
            usedProfile = profileOpt.get();
            if (usedProfile.isEstimated()) {
                uncertain = true;
                uncertaintyReason = "Estimated nutrition profile used.";
            } else if ((preparationState == null || preparationState.trim().isEmpty()
                    || "UNKNOWN".equalsIgnoreCase(preparationState))
                    && !safeCanonical.startsWith("raw_") && !safeCanonical.startsWith("cooked_")) {
                boolean hasRaw = nutritionDataProvider.hasProfile("raw_" + safeCanonical);
                boolean hasCooked = nutritionDataProvider.hasProfile("cooked_" + safeCanonical);
                if (hasRaw && hasCooked) {
                    uncertain = true;
                    uncertaintyReason = "Preparation state (raw vs cooked) not specified; defaulted to "
                            + (usedProfile.getPreparationState() != null ? usedProfile.getPreparationState().toLowerCase() : "cooked")
                            + " reference.";
                }
            }
        } else if (aiFallbackProfile != null) {
            logger.info("No verified DB profile for '{}'; using AI-estimated per-100g nutrition", safeCanonical);
            usedProfile = aiFallbackProfile;
            uncertain = true;
            uncertaintyReason = "AI-estimated nutrition per 100g used; no verified database record found.";
        } else {
            // Default baseline profile only if neither verified DB nor AI estimate is available
            logger.warn("No nutrient profile found for canonical '{}', using safe estimation", safeCanonical);
            usedProfile = FoodNutrientProfile.builder()
                    .canonicalName(safeCanonical)
                    .displayName(safeName)
                    .preparationState(preparationState != null ? preparationState : "UNKNOWN")
                    .caloriesPer100g(100.0)
                    .proteinPer100g(3.0)
                    .carbohydratePer100g(15.0)
                    .fatPer100g(3.0)
                    .fiberPer100g(1.5)
                    .sugarPer100g(1.0)
                    .sodiumPer100g(100.0)
                    .dataSource("ESTIMATED_BASELINE")
                    .verified(false)
                    .estimated(true)
                    .build();
            uncertain = true;
            uncertaintyReason = "No verified nutrition record found; using baseline estimate.";
        }

        List<FoodNutrient> nutrients = calculateFromProfile(usedProfile, effectiveWeightInGrams);
        List<FoodNutrient> nutrientsPer100g = calculateFromProfile(usedProfile, 100.0);

        FoodItem item = new FoodItem();
        item.setName(safeName);
        item.setCanonicalName(usedProfile.getCanonicalName() != null ? usedProfile.getCanonicalName() : safeCanonical);
        item.setPreparationState(usedProfile.getPreparationState() != null ? usedProfile.getPreparationState() : preparationState);
        item.setDataSource(usedProfile.getDataSource());
        item.setUncertaintyFlag(uncertain);
        item.setUncertaintyReason(uncertaintyReason);
        item.setPortion(portionMultiplier);
        item.setQuantity(new Quantity(round(effectiveWeightInGrams), "g"));
        item.setNutrientsPer100g(nutrientsPer100g);
        item.setNutrients(nutrients);
        return item;
    }

    @Override
    public List<FoodNutrient> calculateFromProfile(FoodNutrientProfile profile, double weightInGrams) {
        double factor = weightInGrams / 100.0;

        double calories = round(profile.getCaloriesPer100g() * factor);
        double protein = round(profile.getProteinPer100g() * factor);
        double carbs = round(profile.getCarbohydratePer100g() * factor);
        double fat = round(profile.getFatPer100g() * factor);
        double fiber = round(profile.getFiberPer100g() * factor);
        double sugar = round(profile.getSugarPer100g() * factor);
        double sodium = round(profile.getSodiumPer100g() * factor);
        double iron = round(profile.getIronPer100g() * factor);
        double calcium = round(profile.getCalciumPer100g() * factor);
        double potassium = round(profile.getPotassiumPer100g() * factor);
        double vitaminC = round(profile.getVitaminCPer100g() * factor);
        double vitaminD = round(profile.getVitaminDPer100g() * factor);

        validateAtwaterEnergyConsistency(calories, protein, carbs, fat, fiber);

        List<FoodNutrient> list = new ArrayList<>();
        list.add(new FoodNutrient(NutrientConstants.CALORIES, new Quantity(calories, "kcal")));
        list.add(new FoodNutrient(NutrientConstants.PROTEIN, new Quantity(protein, "g")));
        list.add(new FoodNutrient(NutrientConstants.TOTAL_CARBOHYDRATE, new Quantity(carbs, "g")));
        list.add(new FoodNutrient(NutrientConstants.TOTAL_FAT, new Quantity(fat, "g")));
        list.add(new FoodNutrient(NutrientConstants.DIETARY_FIBER, new Quantity(fiber, "g")));
        list.add(new FoodNutrient(NutrientConstants.TOTAL_SUGARS, new Quantity(sugar, "g")));
        list.add(new FoodNutrient(NutrientConstants.SODIUM, new Quantity(sodium, "mg")));
        list.add(new FoodNutrient(NutrientConstants.IRON, new Quantity(iron, "mg")));
        if (calcium > 0) {
            list.add(new FoodNutrient(NutrientConstants.CALCIUM, new Quantity(calcium, "mg")));
        }
        if (potassium > 0) {
            list.add(new FoodNutrient(NutrientConstants.POTASSIUM, new Quantity(potassium, "mg")));
        }
        if (vitaminC > 0) {
            list.add(new FoodNutrient(NutrientConstants.VITAMIN_C, new Quantity(vitaminC, "mg")));
        }
        if (vitaminD > 0) {
            list.add(new FoodNutrient(NutrientConstants.VITAMIN_D, new Quantity(vitaminD, "mcg")));
        }
        return list;
    }

    @Override
    public FoodAnalysisResponse calculatePlateNutrients(FoodAnalysisResponse response) {
        if (response == null || response.getAnalyzedFoodItems() == null) {
            return response;
        }

        // 1. Merge duplicate ingredients
        mergeDuplicateFoodItems(response);

        // 2. Deterministically recalculate each item from verified data
        List<FoodItem> updatedItems = new ArrayList<>();
        for (FoodItem item : response.getAnalyzedFoodItems()) {
            double qty = (item.getQuantity() != null && item.getQuantity().getValue() != null)
                    ? item.getQuantity().getValue() : 100.0;
            String unit = (item.getQuantity() != null && item.getQuantity().getUnit() != null)
                    ? item.getQuantity().getUnit() : "g";
            double portion = item.getPortion() > 0 ? item.getPortion() : 1.0;

            String prepState = item.getPreparationState();
            if ((prepState == null || prepState.trim().isEmpty()) && item.getCanonicalName() != null) {
                String c = item.getCanonicalName().trim().toLowerCase();
                if (c.startsWith("raw_")) prepState = "RAW";
                else if (c.startsWith("cooked_") || c.startsWith("boiled_") || c.startsWith("grilled_") || c.startsWith("roasted_")) prepState = "COOKED";
            }

            FoodNutrientProfile aiProfile = extractProfileFromFoodItem(item, qty, unit, prepState);
            FoodItem calculated = calculateFoodItemNutrientsInternal(
                    item.getName(),
                    item.getCanonicalName(),
                    qty,
                    unit,
                    prepState,
                    portion,
                    aiProfile
            );
            updatedItems.add(calculated);
        }
        response.setAnalyzedFoodItems(updatedItems);

        // 3. Sum up plate totals deterministically
        PlateNutrients plateNutrients = new PlateNutrients();
        for (FoodItem item : updatedItems) {
            plateNutrients.addFoodItem(item);
        }
        response.setTotalPlateNutrients(plateNutrients.toFoodNutrientList());

        return response;
    }

    @Override
    public boolean validateAtwaterEnergyConsistency(double calories, double protein, double carbs, double fat, double fiber) {
        // Standard Atwater general factor system:
        // 4 kcal/g protein, 4 kcal/g available carb, 9 kcal/g fat, 2 kcal/g fiber
        double expectedKcal = (protein * 4.0) + (carbs * 4.0) + (fat * 9.0);
        double diff = Math.abs(calories - expectedKcal);

        // If difference is greater than 25% and more than 40 kcal, flag inconsistency
        if (expectedKcal > 20.0 && diff > (expectedKcal * 0.25) && diff > 40.0) {
            logger.debug("Atwater consistency alert: reported {} kcal vs expected {} kcal (P={}, C={}, F={}, Fiber={})",
                    calories, expectedKcal, protein, carbs, fat, fiber);
            return false;
        }
        return true;
    }

    @Override
    public void mergeDuplicateFoodItems(FoodAnalysisResponse response) {
        if (response == null || response.getAnalyzedFoodItems() == null || response.getAnalyzedFoodItems().size() <= 1) {
            return;
        }

        Map<String, FoodItem> mergedMap = new LinkedHashMap<>();
        for (FoodItem item : response.getAnalyzedFoodItems()) {
            String key = item.getCanonicalName();
            if (key == null || key.trim().isEmpty()) {
                key = item.getName() != null ? item.getName().toLowerCase().trim() : "unknown";
            }
            key = key.trim().toLowerCase().replaceAll("[\\s-]+", "_");

            if (!mergedMap.containsKey(key)) {
                mergedMap.put(key, item);
            } else {
                // Merge into existing item
                FoodItem existing = mergedMap.get(key);
                double existingGrams = convertToGrams(key,
                        existing.getQuantity() != null ? existing.getQuantity().getValue() : 100.0,
                        existing.getQuantity() != null ? existing.getQuantity().getUnit() : "g");
                double additionalGrams = convertToGrams(key,
                        item.getQuantity() != null ? item.getQuantity().getValue() : 100.0,
                        item.getQuantity() != null ? item.getQuantity().getUnit() : "g");

                double totalGrams = existingGrams + additionalGrams;
                existing.setQuantity(new Quantity(round(totalGrams), "g"));
                logger.info("Merged duplicate food item '{}': {}g + {}g = {}g", key, existingGrams, additionalGrams, totalGrams);
            }
        }
        response.setAnalyzedFoodItems(new ArrayList<>(mergedMap.values()));
    }

    @Override
    public ProductAnalysisResponse normalizeAndCalculateFullPackage(ProductAnalysisResponse response) {
        if (response == null || response.getNutritionAnalysis() == null) {
            return response;
        }
        ProductAnalysisResponse.NutritionAnalysis na = response.getNutritionAnalysis();
        List<Nutrient> inputNutrients = na.getNutrients();
        if (inputNutrients == null || inputNutrients.isEmpty()) {
            return response;
        }

        // Preserve original label values for debugging and verification
        if (na.getRawLabelNutrients() == null || na.getRawLabelNutrients().isEmpty()) {
            List<Nutrient> rawCopy = new ArrayList<>();
            for (Nutrient n : inputNutrients) {
                Nutrient copy = new Nutrient();
                copy.setName(n.getName());
                if (n.getQuantity() != null) {
                    copy.setQuantity(new Quantity(n.getQuantity().getValue(), n.getQuantity().getUnit()));
                }
                copy.setDailyValue(n.getDailyValue());
                copy.setDvStatus(n.getDvStatus());
                copy.setGoal(n.getGoal());
                copy.setHealthImpact(n.getHealthImpact());
                rawCopy.add(copy);
            }
            na.setRawLabelNutrients(rawCopy);
        }

        Quantity totalQty = na.getTotalQuantity();
        Quantity servingSize = na.getServingSize();
        Double servingsPerPackage = na.getServingsPerPackage();

        double netWeightVal = (totalQty != null && totalQty.getValue() != null && totalQty.getValue() > 0)
                ? totalQty.getValue() : 0.0;
        String netUnit = (totalQty != null && totalQty.getUnit() != null && !totalQty.getUnit().isBlank())
                ? totalQty.getUnit().trim().toLowerCase() : null;

        double servingVal = (servingSize != null && servingSize.getValue() != null && servingSize.getValue() > 0)
                ? servingSize.getValue() : 0.0;
        String servingUnit = (servingSize != null && servingSize.getUnit() != null && !servingSize.getUnit().isBlank())
                ? servingSize.getUnit().trim().toLowerCase() : null;

        boolean uncertain = false;
        String uncertaintyReason = null;

        // Derive net weight from servingSize * servingsPerPackage if totalQuantity was missing
        if (netWeightVal <= 0 && servingVal > 0 && servingsPerPackage != null && servingsPerPackage > 0) {
            netWeightVal = round(servingVal * servingsPerPackage);
            netUnit = servingUnit != null ? servingUnit : "g";
            na.setTotalQuantity(new Quantity(netWeightVal, netUnit));
        }

        if (netWeightVal <= 0) {
            uncertain = true;
            uncertaintyReason = "Package net weight could not be read reliably from the label. Please confirm net weight.";
        }

        String basis = na.getNutritionBasis() != null ? na.getNutritionBasis().trim().toLowerCase() : "";
        if (basis.isEmpty()) {
            if ("ml".equals(netUnit) || "l".equals(netUnit)) {
                basis = "per_100ml";
            } else {
                basis = "per_100g";
            }
            na.setNutritionBasis(basis);
        }

        // Convert net weight / serving weight to compatible base units (never assume 1 ml == 1 g)
        double netInBase = normalizePackageUnit(netWeightVal, netUnit);
        double servingInBase = normalizePackageUnit(servingVal, servingUnit != null ? servingUnit : netUnit);

        boolean netIsVolume = isVolumeUnit(netUnit);
        boolean servingIsVolume = isVolumeUnit(servingUnit);
        if ((basis.equals("per_100ml") && netUnit != null && !netIsVolume)
                || (basis.equals("per_100g") && netIsVolume)) {
            uncertain = true;
            uncertaintyReason = "Label basis (" + basis + ") and package unit (" + netUnit
                    + ") differ between mass and volume without density data.";
        }
        if (basis.equals("per_serving") && netUnit != null && servingUnit != null && (netIsVolume != servingIsVolume)) {
            uncertain = true;
            uncertaintyReason = "Serving unit (" + servingUnit + ") and package unit (" + netUnit
                    + ") differ between mass and volume without density data.";
        }

        double scaleFactor = 1.0;
        if (!uncertain || netInBase > 0) {
            switch (basis) {
                case "per_100g":
                case "per_100ml":
                    if (netInBase > 0) {
                        scaleFactor = netInBase / 100.0;
                    } else {
                        uncertain = true;
                        uncertaintyReason = "Package net weight is missing; displaying per-100 reference values.";
                    }
                    break;
                case "per_serving":
                    if (netInBase > 0 && servingInBase > 0) {
                        // Scale directly from serving to full package (never multiply twice)
                        scaleFactor = netInBase / servingInBase;
                    } else if (servingsPerPackage != null && servingsPerPackage > 0) {
                        scaleFactor = servingsPerPackage;
                    } else {
                        uncertain = true;
                        uncertaintyReason = "Serving size or net weight missing for per-serving label; cannot scale to full package reliably.";
                    }
                    break;
                case "per_package":
                    scaleFactor = 1.0;
                    break;
                default:
                    if (netInBase > 0) {
                        scaleFactor = netInBase / 100.0;
                    }
                    break;
            }
        }

        List<Nutrient> scaledNutrients = new ArrayList<>();
        for (Nutrient n : inputNutrients) {
            Nutrient scaled = new Nutrient();
            scaled.setName(n.getName());
            double rawVal = (n.getQuantity() != null && n.getQuantity().getValue() != null)
                    ? n.getQuantity().getValue() : 0.0;
            String unit = (n.getQuantity() != null && n.getQuantity().getUnit() != null)
                    ? n.getQuantity().getUnit() : defaultUnitForNutrient(n.getName());

            double fullPkgVal = round(rawVal * scaleFactor);
            scaled.setQuantity(new Quantity(fullPkgVal, unit));

            double refDv = getReferenceDailyValue(n.getName());
            String goal = getGoalForNutrient(n.getName());
            scaled.setGoal(goal);

            if (refDv > 0) {
                double dvPercent = round((fullPkgVal / refDv) * 100.0);
                scaled.setDailyValue(dvPercent);
                String dvStatus = dvPercent <= 5.0 ? "Low" : (dvPercent >= 20.0 ? "High" : "Moderate");
                scaled.setDvStatus(dvStatus);
                scaled.setHealthImpact(computeHealthImpact(dvStatus, goal));
            } else {
                scaled.setDailyValue(n.getDailyValue());
                scaled.setDvStatus(n.getDvStatus() != null ? n.getDvStatus() : "Moderate");
                scaled.setHealthImpact(n.getHealthImpact() != null ? n.getHealthImpact() : "Moderate");
            }
            scaledNutrients.add(scaled);
        }

        na.setNutrients(scaledNutrients);
        na.setDefaultBasisApplied("full_package");
        na.setQuantityUncertain(uncertain);
        na.setUncertaintyReason(uncertaintyReason);
        return response;
    }

    private double normalizePackageUnit(double value, String unit) {
        if (value <= 0) return 0.0;
        if (unit == null) return value;
        switch (unit.trim().toLowerCase()) {
            case "kg":
            case "l":
            case "liter":
            case "liters":
            case "litre":
            case "litres":
                return value * 1000.0;
            case "mg":
                return value * 0.001;
            default:
                return value; // g or ml
        }
    }

    private boolean isVolumeUnit(String unit) {
        if (unit == null) return false;
        String u = unit.trim().toLowerCase();
        return u.equals("ml") || u.equals("l") || u.equals("liter") || u.equals("liters") || u.equals("litre") || u.equals("litres");
    }

    private String defaultUnitForNutrient(String name) {
        if (name == null) return "g";
        switch (name.toLowerCase()) {
            case "energy":
            case "calories":
                return "kcal";
            case "sodium":
            case "cholesterol":
            case "calcium":
            case "iron":
            case "potassium":
            case "magnesium":
            case "phosphorus":
            case "zinc":
            case "vitamin_c":
            case "vitamin_b6":
            case "vitamin_e":
                return "mg";
            case "vitamin_a":
            case "vitamin_d":
            case "vitamin_k":
            case "vitamin_b12":
            case "folate":
                return "mcg";
            default:
                return "g";
        }
    }

    private double getReferenceDailyValue(String name) {
        if (name == null) return 0.0;
        switch (name.toLowerCase()) {
            case "energy":
            case "calories": return 2000.0;
            case "protein": return 50.0;
            case "total_carbohydrate": return 275.0;
            case "dietary_fiber": return 28.0;
            case "total_sugars":
            case "added_sugars": return 50.0;
            case "total_fat": return 78.0;
            case "saturated_fat": return 20.0;
            case "cholesterol": return 300.0;
            case "sodium": return 2300.0;
            case "calcium": return 1300.0;
            case "iron": return 18.0;
            case "potassium": return 4700.0;
            case "magnesium": return 420.0;
            case "phosphorus": return 1250.0;
            case "zinc": return 11.0;
            case "folate": return 400.0;
            case "vitamin_a": return 900.0;
            case "vitamin_c": return 90.0;
            case "vitamin_d": return 20.0;
            case "vitamin_e": return 15.0;
            case "vitamin_k": return 120.0;
            case "vitamin_b6": return 1.7;
            case "vitamin_b12": return 2.4;
            default: return 0.0;
        }
    }

    private String getGoalForNutrient(String name) {
        if (name == null) return "Less than";
        switch (name.toLowerCase()) {
            case "protein":
            case "dietary_fiber":
            case "calcium":
            case "iron":
            case "potassium":
            case "magnesium":
            case "phosphorus":
            case "zinc":
            case "folate":
            case "vitamin_a":
            case "vitamin_c":
            case "vitamin_d":
            case "vitamin_e":
            case "vitamin_k":
            case "vitamin_b6":
            case "vitamin_b12":
                return "At least";
            default:
                return "Less than";
        }
    }

    private String computeHealthImpact(String dvStatus, String goal) {
        if ("At least".equals(goal)) {
            if ("High".equals(dvStatus)) return "Good";
            if ("Moderate".equals(dvStatus)) return "Moderate";
            return "Bad";
        } else {
            if ("Low".equals(dvStatus)) return "Good";
            if ("Moderate".equals(dvStatus)) return "Moderate";
            return "Bad";
        }
    }

    private FoodNutrientProfile extractProfileFromFoodItem(FoodItem item, double qty, String unit, String prepState) {
        if (item == null) {
            return null;
        }
        List<FoodNutrient> sourceList = item.getNutrientsPer100g();
        double scaleTo100g = 1.0;
        if (sourceList == null || sourceList.isEmpty()) {
            sourceList = item.getNutrients();
            if (sourceList == null || sourceList.isEmpty()) {
                return null;
            }
            double grams = convertToGrams(
                    item.getCanonicalName() != null ? item.getCanonicalName() : "",
                    qty, unit);
            if (grams <= 0) {
                return null;
            }
            scaleTo100g = 100.0 / grams;
        }

        double calories = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0, fiber = 0.0, sugar = 0.0, sodium = 0.0;
        double iron = 0.0, calcium = 0.0, potassium = 0.0, vitaminC = 0.0, vitaminD = 0.0;
        for (FoodNutrient fn : sourceList) {
            if (fn == null || fn.getName() == null || fn.getQuantity() == null || fn.getQuantity().getValue() == null) {
                continue;
            }
            double val = fn.getQuantity().getValue() * scaleTo100g;
            String key = fn.getName().trim().toLowerCase().replaceAll("[\\s-]+", "_");
            switch (key) {
                case "calories":
                case "energy":
                    calories = val;
                    break;
                case "protein":
                    protein = val;
                    break;
                case "total_carbohydrate":
                case "carbohydrates":
                case "carbohydrate":
                case "carbs":
                    carbs = val;
                    break;
                case "total_fat":
                case "fat":
                    fat = val;
                    break;
                case "dietary_fiber":
                case "fiber":
                case "fibre":
                    fiber = val;
                    break;
                case "total_sugars":
                case "sugars":
                case "sugar":
                    sugar = val;
                    break;
                case "sodium":
                    sodium = val;
                    break;
                case "iron":
                    iron = val;
                    break;
                case "calcium":
                    calcium = val;
                    break;
                case "potassium":
                    potassium = val;
                    break;
                case "vitamin_c":
                    vitaminC = val;
                    break;
                case "vitamin_d":
                    vitaminD = val;
                    break;
                default:
                    break;
            }
        }

        if (calories <= 0.0 && protein <= 0.0 && carbs <= 0.0 && fat <= 0.0) {
            return null;
        }

        String safeCanonical = (item.getCanonicalName() != null && !item.getCanonicalName().trim().isEmpty())
                ? item.getCanonicalName().trim().toLowerCase().replaceAll("[\\s-]+", "_")
                : (item.getName() != null ? item.getName().trim().toLowerCase().replaceAll("[^a-z0-9]+", "_") : "food_item");

        return FoodNutrientProfile.builder()
                .canonicalName(safeCanonical)
                .displayName(item.getName() != null ? item.getName() : safeCanonical)
                .preparationState(prepState != null ? prepState : "UNKNOWN")
                .caloriesPer100g(round(calories))
                .proteinPer100g(round(protein))
                .carbohydratePer100g(round(carbs))
                .fatPer100g(round(fat))
                .fiberPer100g(round(fiber))
                .sugarPer100g(round(sugar))
                .sodiumPer100g(round(sodium))
                .ironPer100g(round(iron))
                .calciumPer100g(round(calcium))
                .potassiumPer100g(round(potassium))
                .vitaminCPer100g(round(vitaminC))
                .vitaminDPer100g(round(vitaminD))
                .dataSource("AI_ESTIMATE")
                .verified(false)
                .estimated(true)
                .build();
    }

    private double round(double val) {
        return Math.round(val * 100.0) / 100.0;
    }
}
