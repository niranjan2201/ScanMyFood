package com.scanmyfood.backend.controllers;

import com.scanmyfood.backend.services.nutrition.CsvImportService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.util.Map;

/**
 * REST endpoint for importing nutrition datasets from CSV files.
 *
 * <p>Example curl command:</p>
 * <pre>
 * curl -X POST http://localhost:8080/api/admin/csv-import \
 *      -H "Authorization: Bearer &lt;FIREBASE_ID_TOKEN&gt;" \
 *      -F "file=@usda_foods.csv" \
 *      -F "sourceId=USDA_FDC" \
 *      -F "verified=true"
 * </pre>
 *
 * <p>Supported sourceId values: USDA_FDC | IFCT_2017 | OPEN_FOOD_FACTS | GENERIC</p>
 */
@RestController
@RequestMapping("/api/admin")
public class CsvImportController {

    private static final Logger log = LoggerFactory.getLogger(CsvImportController.class);

    @Autowired
    private CsvImportService csvImportService;

    @Value("${ADMIN_API_KEY:}")
    private String adminApiKey;

    /**
     * Upload and import a nutrition CSV file.
     *
     * @param file        the CSV file (multipart)
     * @param sourceId    identifier of the source dataset
     * @param verified    whether to mark imported records as verified reference data (default false)
     * @param providedKey optional X-Admin-Key header required when ADMIN_API_KEY env var is configured
     * @return JSON summary with total, imported, skipped counts and any error messages
     */
    @PostMapping("/csv-import")
    public ResponseEntity<Map<String, Object>> importCsv(
            @RequestParam("file") MultipartFile file,
            @RequestParam(value = "sourceId", defaultValue = "GENERIC") String sourceId,
            @RequestParam(value = "verified", defaultValue = "false") boolean verified,
            @RequestHeader(value = "X-Admin-Key", required = false) String providedKey) {

        if (adminApiKey != null && !adminApiKey.isBlank() && !adminApiKey.equals(providedKey)) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN)
                    .body(Map.of("error", "Forbidden: invalid or missing X-Admin-Key"));
        }

        if (file == null || file.isEmpty()) {
            return ResponseEntity.badRequest()
                    .body(Map.of("error", "No file uploaded or file is empty"));
        }

        String originalFilename = file.getOriginalFilename();
        log.info("CSV import request: file={}, sourceId={}, verified={}", originalFilename, sourceId, verified);

        try {
            CsvImportService.ImportResult result = csvImportService.importCsv(file, sourceId, verified);
            return ResponseEntity.ok(Map.of(
                    "status", "success",
                    "file", originalFilename != null ? originalFilename : "unknown",
                    "sourceId", sourceId,
                    "verified", verified,
                    "total", result.total,
                    "imported", result.imported,
                    "skipped", result.skipped,
                    "errors", result.errors
            ));
        } catch (IOException e) {
            log.error("CSV import failed for file {}: {}", originalFilename, e.getMessage());
            return ResponseEntity.internalServerError()
                    .body(Map.of("error", "Failed to read CSV: " + e.getMessage()));
        }
    }
}
