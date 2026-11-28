package com.scanmyfood.backend.services.nutrition;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.mock.web.MockMultipartFile;

import com.scanmyfood.backend.mapper.UserIntakeMapper;

import java.io.InputStream;
import java.nio.charset.StandardCharsets;

import static org.assertj.core.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/**
 * Unit tests for {@link CsvImportService}.
 *
 * Tests verify:
 *   E1 – USDA_FDC format is parsed and upserted correctly.
 *   E2 – GENERIC format maps flexible column names.
 *   E3 – Rows with missing food name are skipped (not thrown).
 *   E4 – toCanonical() produces valid lowercase snake_case keys.
 *   E5 – Open Food Facts sodium/iron unit conversion (g → mg * 1000).
 */
class CsvImportServiceTest {

    @Mock
    private UserIntakeMapper userIntakeMapper;

    @InjectMocks
    private CsvImportService service;

    @BeforeEach
    void setUp() {
        MockitoAnnotations.openMocks(this);
    }

    // ── E1: USDA_FDC parsing ──────────────────────────────────────────────

    @Test
    void testUsdaFdcImport_parsesAndUpserts() throws Exception {
        String csv = "food_name,calories_per_100g,protein_per_100g,carbohydrate_per_100g," +
                     "fat_per_100g,fiber_per_100g,sugar_per_100g,sodium_per_100g,iron_per_100g\n" +
                     "Cooked White Rice,130.0,2.7,28.2,0.3,0.4,0.1,1.0,0.2\n" +
                     "Raw Chicken Breast,120.0,22.5,0.0,2.6,0.0,0.0,65.0,0.7\n";

        MockMultipartFile file = multipart("usda.csv", csv);
        CsvImportService.ImportResult result = service.importCsv(file, "USDA_FDC", true);

        assertThat(result.total).isEqualTo(2);
        assertThat(result.imported).isEqualTo(2);
        assertThat(result.skipped).isEqualTo(0);
        assertThat(result.errors).isEmpty();

        // Verify mapper called twice with correct calories
        ArgumentCaptor<String> nameCaptor = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<Double> calCaptor  = ArgumentCaptor.forClass(Double.class);
        verify(userIntakeMapper, times(2)).insertOrUpdateFoodItemDictionary(
                nameCaptor.capture(),
                calCaptor.capture(), any(),
                anyDouble(), any(),
                anyDouble(), any(),
                anyDouble(), any(),
                anyDouble(), any(),
                anyDouble(), any(),
                anyDouble(), any(),
                anyDouble(), any(),
                eq(true)
        );

        assertThat(nameCaptor.getAllValues()).contains("cooked_white_rice", "raw_chicken_breast");
        assertThat(calCaptor.getAllValues()).contains(130.0, 120.0);
    }

    // ── E2: GENERIC format ────────────────────────────────────────────────

    @Test
    void testGenericImport_flexibleColumnNames() throws Exception {
        String csv = "food_name,calories,protein,carbs,fat,fiber,sugar,sodium\n" +
                     "Roti,297.0,9.6,55.7,3.7,9.6,1.0,180.0\n";

        MockMultipartFile file = multipart("generic.csv", csv);
        CsvImportService.ImportResult result = service.importCsv(file, "GENERIC", false);

        assertThat(result.imported).isEqualTo(1);
        assertThat(result.skipped).isEqualTo(0);

        verify(userIntakeMapper).insertOrUpdateFoodItemDictionary(
                eq("roti"),
                eq(297.0), any(),
                eq(9.6), any(),
                eq(55.7), any(),
                eq(3.7), any(),
                eq(9.6), any(),
                eq(1.0), any(),
                eq(180.0), any(),
                anyDouble(), any(),
                eq(false)
        );
    }

    // ── E3: missing food name → skipped ──────────────────────────────────

    @Test
    void testMissingFoodName_rowIsSkipped() throws Exception {
        String csv = "food_name,calories_per_100g,protein_per_100g\n" +
                     "Valid Food,100.0,10.0\n" +
                     ",200.0,20.0\n";  // empty food_name

        MockMultipartFile file = multipart("bad.csv", csv);
        CsvImportService.ImportResult result = service.importCsv(file, "USDA_FDC", false);

        assertThat(result.total).isEqualTo(2);
        assertThat(result.imported).isEqualTo(1);
        assertThat(result.skipped).isEqualTo(1);
        assertThat(result.errors).hasSize(1);
    }

    // ── E4: canonical name normalisation ─────────────────────────────────

    @Test
    void testToCanonical_producesSnakeCase() {
        assertThat(CsvImportService.toCanonical("Chicken Breast (Raw)")).isEqualTo("chicken_breast_raw");
        assertThat(CsvImportService.toCanonical("DAL  TADKA")).isEqualTo("dal_tadka");
        assertThat(CsvImportService.toCanonical("cooked_white_rice")).isEqualTo("cooked_white_rice");
        assertThat(CsvImportService.toCanonical("  Apple  ")).isEqualTo("apple");
        assertThat(CsvImportService.toCanonical("100% Orange Juice")).isEqualTo("100_orange_juice");
    }

    // ── E5: Open Food Facts sodium/iron unit conversion ───────────────────

    @Test
    void testOpenFoodFacts_sodiumIronConversion() throws Exception {
        // OF exports sodium in grams per 100g; we multiply by 1000 to get mg
        String csv = "product_name,energy_100g,proteins_100g,carbohydrates_100g,fat_100g," +
                     "fiber_100g,sugars_100g,sodium_100g,iron_100g\n" +
                     "Test Chips,553.0,6.0,55.0,34.0,2.0,2.0,0.5,0.001\n";

        MockMultipartFile file = multipart("off.csv", csv);
        CsvImportService.ImportResult result = service.importCsv(file, "OPEN_FOOD_FACTS", false);

        assertThat(result.imported).isEqualTo(1);

        ArgumentCaptor<Double> sodiumCaptor = ArgumentCaptor.forClass(Double.class);
        ArgumentCaptor<Double> ironCaptor   = ArgumentCaptor.forClass(Double.class);
        verify(userIntakeMapper).insertOrUpdateFoodItemDictionary(
                any(),
                anyDouble(), any(),
                anyDouble(), any(),
                anyDouble(), any(),
                anyDouble(), any(),
                anyDouble(), any(),
                anyDouble(), any(),
                sodiumCaptor.capture(), any(),
                ironCaptor.capture(), any(),
                anyBoolean()
        );
        // 0.5g × 1000 = 500 mg
        assertThat(sodiumCaptor.getValue()).isEqualTo(500.0);
        // 0.001g × 1000 = 1 mg
        assertThat(ironCaptor.getValue()).isEqualTo(1.0);
    }

    // ── helpers ───────────────────────────────────────────────────────────

    private MockMultipartFile multipart(String filename, String content) {
        byte[] bytes = content.getBytes(StandardCharsets.UTF_8);
        return new MockMultipartFile("file", filename, "text/csv",
                new java.io.ByteArrayInputStream(bytes));
    }
}
