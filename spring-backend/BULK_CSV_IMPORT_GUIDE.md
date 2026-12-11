# Bulk Nutrition Dataset Import Guide (`POST /api/admin/csv-import`)

ScanMyFood includes a streaming batch CSV importer (`CsvImportService` / `CsvImportController`) that populates `food_item_dictionary` in PostgreSQL idempotently in chunks of 500 rows (`max-file-size=50MB`, `max-request-size=100MB`).

## Supported `sourceId` Formats

| `sourceId` | Dataset | Expected Columns |
|---|---|---|
| `IFCT_2017` | Indian Food Composition Tables 2017 | `food_name`, `energy_kcal_per_100g`, `protein_g_per_100g`, `carbohydrate_g_per_100g`, `fat_g_per_100g`, `fibre_g_per_100g`, `sugar_g_per_100g`, `sodium_mg_per_100g`, `iron_mg_per_100g` |
| `USDA_FDC` | USDA FoodData Central (Foundation / Branded) | `food_name`, `calories_per_100g`, `protein_per_100g`, `carbohydrate_per_100g`, `fat_per_100g`, `fiber_per_100g`, `sugar_per_100g`, `sodium_per_100g`, `iron_per_100g` |
| `OPEN_FOOD_FACTS` | Open Food Facts CSV Export | `product_name`, `brands`, `code`/`barcode`, `energy_100g`, `proteins_100g`, `carbohydrates_100g`, `fat_100g`, `fiber_100g`, `sugars_100g`, `sodium_100g` *(auto-converted g → mg)* |
| `GENERIC` | Any custom CSV | `food_name`/`name`, `calories`, `protein`, `carbs`, `fat`, `fiber`, `sugar`, `sodium`, `iron` |

## Example Import Commands

### 1. IFCT 2017 Indian Foods
```bash
curl -X POST https://<your-backend-url>/api/admin/csv-import \
  -H "Authorization: Bearer <FIREBASE_ID_TOKEN>" \
  -F "file=@ifct_2017.csv" \
  -F "sourceId=IFCT_2017" \
  -F "verified=true"
```

### 2. USDA FoodData Central (Foundation + Branded)
```bash
curl -X POST https://<your-backend-url>/api/admin/csv-import \
  -H "Authorization: Bearer <FIREBASE_ID_TOKEN>" \
  -F "file=@usda_foundation_foods.csv" \
  -F "sourceId=USDA_FDC" \
  -F "verified=true"
```

### 3. Open Food Facts (Packaged Products)
```bash
curl -X POST https://<your-backend-url>/api/admin/csv-import \
  -H "Authorization: Bearer <FIREBASE_ID_TOKEN>" \
  -F "file=@open_food_facts_india.csv" \
  -F "sourceId=OPEN_FOOD_FACTS" \
  -F "verified=true"
```

## Notes
- Re-running an import is **idempotent** (`ON CONFLICT (canonical_name) DO UPDATE`).
- Unverified imports (`verified=false`) never overwrite existing `verified_ind = TRUE` rows.
- For files larger than 50 MB, split the CSV into chunks (`split -l 50000 -d export.csv part_`) and upload each part sequentially.
