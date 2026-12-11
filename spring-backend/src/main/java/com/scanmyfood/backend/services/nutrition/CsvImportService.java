package com.scanmyfood.backend.services.nutrition;

import com.scanmyfood.backend.mapper.UserIntakeMapper;
import org.apache.commons.csv.CSVFormat;
import org.apache.commons.csv.CSVParser;
import org.apache.commons.csv.CSVRecord;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

/**
 * Imports nutrition data from CSV files into the food_item_dictionary table.
 *
 * <p>Supported source datasets and their expected column names:</p>
 * <ul>
 *   <li><b>USDA_FDC</b>: food_name, calories_per_100g, protein_per_100g, carbohydrate_per_100g,
 *       fat_per_100g, fiber_per_100g, sugar_per_100g, sodium_per_100g</li>
 *   <li><b>IFCT_2017</b>: food_name, energy_kcal_per_100g, protein_g_per_100g,
 *       carbohydrate_g_per_100g, fat_g_per_100g, fibre_g_per_100g, sugar_g_per_100g, sodium_mg_per_100g</li>
 *   <li><b>OPEN_FOOD_FACTS</b>: product_name, brand, barcode, energy_100g, proteins_100g,
 *       carbohydrates_100g, fat_100g, fiber_100g, sugars_100g, sodium_100g</li>
 *   <li><b>GENERIC</b>: food_name, calories, protein, carbs/carbohydrate, fat, fiber, sugar, sodium</li>
 * </ul>
 *
 * <p>All imports are idempotent: verified records are never downgraded by an unverified import.</p>
 */
@Service
public class CsvImportService {

    private static final Logger log = LoggerFactory.getLogger(CsvImportService.class);

    @Autowired(required = false)
    private UserIntakeMapper userIntakeMapper;

    /**
     * Result summary returned after each import.
     */
    public static class ImportResult {
        public int total;
        public int imported;
        public int skipped;
        public List<String> errors = new ArrayList<>();

        @Override
        public String toString() {
            return "ImportResult{total=" + total + ", imported=" + imported
                    + ", skipped=" + skipped + ", errors=" + errors.size() + "}";
        }
    }

    /**
     * Import a CSV file for the given source dataset.
     *
     * @param file     uploaded multipart file
     * @param sourceId one of USDA_FDC | IFCT_2017 | OPEN_FOOD_FACTS | GENERIC
     * @param verified whether to mark imported rows as verified reference data
     * @return {@link ImportResult} with counts and any per-row error messages
     * @throws IOException if the file cannot be read
     */
    public ImportResult importCsv(MultipartFile file, String sourceId, boolean verified) throws IOException {
        ImportResult result = new ImportResult();

        try (BufferedReader reader = new BufferedReader(
                new InputStreamReader(file.getInputStream(), StandardCharsets.UTF_8));
             CSVParser parser = CSVFormat.DEFAULT.builder()
                     .setHeader()
                     .setSkipHeaderRecord(true)
                     .setIgnoreHeaderCase(true)
                     .setTrim(true)
                     .setIgnoreEmptyLines(true)
                     .build()
                     .parse(reader)) {

            // Stream records in chunks of 500 to support large bulk CSV imports (USDA / IFCT / Open Food Facts)
            final int batchSize = 500;
            List<CsvRow> batch = new ArrayList<>(batchSize);
            for (CSVRecord record : parser) {
                result.total++;
                try {
                    batch.add(parseRecord(record, sourceId));
                } catch (Exception e) {
                    result.skipped++;
                    result.errors.add("Row " + record.getRecordNumber() + ": " + e.getMessage());
                    log.warn("CSV import skip row {}: {}", record.getRecordNumber(), e.getMessage());
                }
                if (batch.size() >= batchSize) {
                    flushBatch(batch, verified, result);
                    batch.clear();
                }
            }
            if (!batch.isEmpty()) {
                flushBatch(batch, verified, result);
            }
        }

        log.info("CSV import [{}] complete: {}", sourceId, result);
        return result;
    }

    private void flushBatch(List<CsvRow> batch, boolean verified, ImportResult result) {
        for (CsvRow row : batch) {
            try {
                upsertRow(row, verified);
                result.imported++;
            } catch (Exception e) {
                result.skipped++;
                result.errors.add("DB upsert failed for '" + row.canonicalName + "': " + e.getMessage());
                log.error("DB upsert failed for {}: {}", row.canonicalName, e.getMessage());
            }
        }
    }

    // ─────────────────────────── parsing ───────────────────────────────────

    private static class CsvRow {
        String canonicalName;
        String displayName;
        String brandName;
        String barcode;
        double calories;
        double protein;
        double carbs;
        double fat;
        double fiber;
        double sugar;
        double sodium;
        double iron;
        double saturatedFat;
    }

    private CsvRow parseRecord(CSVRecord r, String sourceId) {
        CsvRow row = new CsvRow();

        switch (sourceId.toUpperCase()) {
            case "USDA_FDC":
                row.canonicalName = toCanonical(col(r, "food_name", "description", "long_desc"));
                row.displayName   = col(r, "food_name", "description", "long_desc");
                row.calories      = num(r, "calories_per_100g", "energy_kcal", "energy");
                row.protein       = num(r, "protein_per_100g", "protein_g", "protein");
                row.carbs         = num(r, "carbohydrate_per_100g", "carbohydrate_g", "carbohydrate_by_difference");
                row.fat           = num(r, "fat_per_100g", "total_lipid_fe", "total_fat_g");
                row.fiber         = num(r, "fiber_per_100g", "fiber_total_dietary_g", "fiber");
                row.sugar         = num(r, "sugar_per_100g", "sugars_total_g", "sugars");
                row.sodium        = num(r, "sodium_per_100g", "sodium_mg", "sodium");
                row.iron          = num(r, "iron_per_100g", "iron_mg", "iron");
                row.saturatedFat  = num(r, "saturated_fat_per_100g", "fatty_acids_total_saturated_g");
                break;

            case "IFCT_2017":
                row.canonicalName = toCanonical(col(r, "food_name", "food_code"));
                row.displayName   = col(r, "food_name");
                row.calories      = num(r, "energy_kcal_per_100g", "energy_kcal", "energy");
                row.protein       = num(r, "protein_g_per_100g", "protein_g", "protein");
                row.carbs         = num(r, "carbohydrate_g_per_100g", "carbohydrate_g", "carbohydrate");
                row.fat           = num(r, "fat_g_per_100g", "fat_g", "total_fat_g");
                row.fiber         = num(r, "fibre_g_per_100g", "fiber_g", "dietary_fibre_g");
                row.sugar         = num(r, "sugar_g_per_100g", "total_sugars_g", "sugars_g");
                row.sodium        = num(r, "sodium_mg_per_100g", "sodium_mg");
                row.iron          = num(r, "iron_mg_per_100g", "iron_mg");
                row.saturatedFat  = num(r, "saturated_fat_g_per_100g", "saturated_fat_g");
                break;

            case "OPEN_FOOD_FACTS":
                row.canonicalName = toCanonical(col(r, "product_name", "generic_name"));
                row.displayName   = col(r, "product_name", "generic_name");
                row.brandName     = col(r, "brands", "brand");
                row.barcode       = col(r, "code", "barcode");
                row.calories      = num(r, "energy_100g", "energy-kcal_100g");
                row.protein       = num(r, "proteins_100g");
                row.carbs         = num(r, "carbohydrates_100g");
                row.fat           = num(r, "fat_100g");
                row.fiber         = num(r, "fiber_100g");
                row.sugar         = num(r, "sugars_100g");
                row.sodium        = num(r, "sodium_100g") * 1000; // OF: sodium in g → mg
                row.iron          = num(r, "iron_100g") * 1000;   // OF: iron in g → mg
                row.saturatedFat  = num(r, "saturated-fat_100g");
                break;

            default: // GENERIC
                row.canonicalName = toCanonical(col(r, "food_name", "name", "food", "item_name"));
                row.displayName   = col(r, "food_name", "name", "food", "item_name");
                row.brandName     = col(r, "brand_name", "brand");
                row.barcode       = col(r, "barcode", "ean");
                row.calories      = num(r, "calories", "calories_per_100g", "energy", "energy_kcal");
                row.protein       = num(r, "protein", "protein_per_100g", "protein_g");
                row.carbs         = num(r, "carbs", "carbohydrate", "carbohydrate_per_100g", "carbohydrates");
                row.fat           = num(r, "fat", "fat_per_100g", "total_fat");
                row.fiber         = num(r, "fiber", "fiber_per_100g", "dietary_fiber");
                row.sugar         = num(r, "sugar", "sugar_per_100g", "sugars");
                row.sodium        = num(r, "sodium", "sodium_per_100g", "sodium_mg");
                row.iron          = num(r, "iron", "iron_per_100g", "iron_mg");
                row.saturatedFat  = num(r, "saturated_fat", "saturated_fat_per_100g");
                break;
        }

        if (row.canonicalName == null || row.canonicalName.isBlank()) {
            throw new IllegalArgumentException("Missing food name column");
        }
        return row;
    }

    // ─────────────────────────── DB upsert ─────────────────────────────────

    private void upsertRow(CsvRow row, boolean verified) {
        if (userIntakeMapper == null) {
            log.warn("UserIntakeMapper not available – skipping DB upsert for '{}'", row.canonicalName);
            return;
        }
        userIntakeMapper.insertOrUpdateFoodItemDictionary(
                row.canonicalName,
                row.calories,     "kcal",
                row.protein,      "g",
                row.carbs,        "g",
                row.fat,          "g",
                row.fiber,        "g",
                row.sugar,        "g",
                row.sodium,       "mg",
                row.iron,         "mg",
                verified
        );
    }

    // ─────────────────────────── helpers ───────────────────────────────────

    /** Return the first non-blank value among the given column aliases, or null. */
    private static String col(CSVRecord r, String... aliases) {
        for (String alias : aliases) {
            if (r.isMapped(alias)) {
                String v = r.get(alias);
                if (v != null && !v.isBlank()) return v.trim();
            }
        }
        return null;
    }

    /** Return the first parseable numeric value among the given column aliases, or 0.0. */
    private static double num(CSVRecord r, String... aliases) {
        for (String alias : aliases) {
            if (r.isMapped(alias)) {
                String v = r.get(alias);
                if (v != null && !v.isBlank()) {
                    try {
                        return Double.parseDouble(v.trim());
                    } catch (NumberFormatException ignored) {
                    }
                }
            }
        }
        return 0.0;
    }

    /**
     * Convert a display name to a lowercase snake_case canonical key,
     * e.g. "Chicken Breast (Raw)" → "chicken_breast_raw".
     */
    static String toCanonical(String name) {
        if (name == null) return null;
        return name.trim()
                .toLowerCase()
                .replaceAll("[^a-z0-9]+", "_")
                .replaceAll("_+$", "")
                .replaceAll("^_+", "");
    }
}
