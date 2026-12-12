-- ============================================================
-- ScanMyFood Database Schema
-- Auto-runs on startup via spring.sql.init.mode=always
-- Uses IF NOT EXISTS so it's safe to re-run
-- ============================================================

-- ----------------------------------------------------------------
-- users
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    user_id                 VARCHAR(255) PRIMARY KEY,
    email                   VARCHAR(255),
    display_name            VARCHAR(255),
    is_onboarding_complete  BOOLEAN NOT NULL DEFAULT FALSE,
    dietary_preference      VARCHAR(50),
    country                 VARCHAR(100),
    height_feet             INTEGER,
    height_inches           INTEGER,
    weight_kg               DOUBLE PRECISION,
    goal                    VARCHAR(50),
    created_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Ensure existing users.country column supports full country names (e.g. "United Kingdom")
ALTER TABLE users ALTER COLUMN country TYPE VARCHAR(100);

-- ----------------------------------------------------------------
-- health_conditions  (reference / seed data table)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS health_conditions (
    name                    VARCHAR(255) PRIMARY KEY,
    description             TEXT,
    nutrients_to_limit      TEXT[],
    nutrients_to_increase   TEXT[],
    ingredients_to_limit    TEXT[],
    dietary_tags_to_limit   TEXT[]
);

INSERT INTO health_conditions (name, description, nutrients_to_limit, nutrients_to_increase, ingredients_to_limit, dietary_tags_to_limit) VALUES
('Diabetes', 'Manage blood glucose and refined sugar spikes', ARRAY['total_sugars', 'total_carbohydrate'], ARRAY['dietary_fiber', 'protein', 'vitamin_d'], ARRAY['added_sugar', 'refined_flour'], ARRAY['high_glycemic']),
('Hypertension', 'Support healthy blood pressure with lower sodium and higher potassium', ARRAY['sodium', 'saturated_fat'], ARRAY['potassium', 'dietary_fiber'], ARRAY['table_salt'], ARRAY['high_sodium']),
('Anemia', 'Boost iron and vitamin C absorption for healthy hemoglobin levels', ARRAY[]::TEXT[], ARRAY['iron', 'vitamin_c'], ARRAY[]::TEXT[], ARRAY[]::TEXT[]),
('PCOS', 'Support insulin sensitivity and hormonal balance', ARRAY['total_sugars', 'saturated_fat'], ARRAY['dietary_fiber', 'protein', 'vitamin_d', 'calcium'], ARRAY['added_sugar'], ARRAY['refined_carbs']),
('High Cholesterol', 'Limit saturated/trans fats and increase soluble fiber', ARRAY['saturated_fat', 'trans_fat', 'cholesterol'], ARRAY['dietary_fiber', 'potassium'], ARRAY['hydrogenated_oil'], ARRAY['fried_foods']),
('Thyroid', 'Support metabolic health with balanced protein and micronutrients', ARRAY['total_sugars'], ARRAY['protein', 'calcium', 'iron', 'vitamin_d'], ARRAY[]::TEXT[], ARRAY[]::TEXT[]),
('Osteoporosis', 'Strengthen bone density with calcium and vitamin D', ARRAY['sodium'], ARRAY['calcium', 'vitamin_d', 'protein'], ARRAY[]::TEXT[], ARRAY[]::TEXT[]),
('Heart Disease', 'Protect cardiovascular health with low sodium and healthy fats', ARRAY['sodium', 'saturated_fat', 'trans_fat'], ARRAY['potassium', 'dietary_fiber'], ARRAY['trans_fat'], ARRAY['processed_meat']),
('Fatty Liver', 'Reduce added sugars and saturated fat while increasing fiber', ARRAY['total_sugars', 'saturated_fat'], ARRAY['dietary_fiber', 'protein'], ARRAY['high_fructose_corn_syrup'], ARRAY['deep_fried']),
('Kidney Health', 'Monitor sodium and protein balance', ARRAY['sodium'], ARRAY['vitamin_c'], ARRAY[]::TEXT[], ARRAY['ultra_processed'])
ON CONFLICT (name) DO NOTHING;

-- ----------------------------------------------------------------
-- user_health_conditions  (join table)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS user_health_conditions (
    id              SERIAL PRIMARY KEY,
    user_id         VARCHAR(255) NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    condition_name  VARCHAR(255) NOT NULL REFERENCES health_conditions(name) ON DELETE CASCADE,
    date_added      TIMESTAMP,
    date_removed    TIMESTAMP,
    status          VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    severity        VARCHAR(20)
);

-- ----------------------------------------------------------------
-- daily_intake  (food scans / meals logged per user per day)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS daily_intake (
    id                  SERIAL PRIMARY KEY,
    user_id             VARCHAR(255) NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    intake_name         VARCHAR(255),
    image_url           TEXT,
    source_of_intake    VARCHAR(100),
    portion             DOUBLE PRECISION DEFAULT 1.0,
    created_by          VARCHAR(255),
    updated_by          VARCHAR(255),
    created_ts          TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_ts          TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ----------------------------------------------------------------
-- food_item  (individual items within a daily_intake row)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS food_item (
    id                  SERIAL PRIMARY KEY,
    daily_intake_id     INTEGER NOT NULL REFERENCES daily_intake(id) ON DELETE CASCADE,
    item_name           VARCHAR(255),
    canonical_name      VARCHAR(255),
    quantity_value      DOUBLE PRECISION,
    quantity_unit       VARCHAR(50),
    portion             DOUBLE PRECISION DEFAULT 1.0,
    created_ts          TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ----------------------------------------------------------------
-- food_item_dictionary  (nutritional lookup by canonical name)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS food_item_dictionary (
    id                              SERIAL PRIMARY KEY,
    canonical_name                  VARCHAR(255) NOT NULL UNIQUE,
    calories_value_per_100g         DOUBLE PRECISION,
    calories_unit                   VARCHAR(20),
    protein_value_per_100g          DOUBLE PRECISION,
    protein_unit                    VARCHAR(20),
    total_carbohydrate_value_per_100g DOUBLE PRECISION,
    total_carbohydrate_unit         VARCHAR(20),
    total_fat_value_per_100g        DOUBLE PRECISION,
    total_fat_unit                  VARCHAR(20),
    dietary_fiber_value_per_100g    DOUBLE PRECISION,
    dietary_fiber_unit              VARCHAR(20),
    total_sugars_value_per_100g     DOUBLE PRECISION,
    total_sugars_unit               VARCHAR(20),
    sodium_value_per_100g           DOUBLE PRECISION,
    sodium_unit                     VARCHAR(20),
    iron_value_per_100g             DOUBLE PRECISION,
    iron_unit                       VARCHAR(20),
    verified_ind                    BOOLEAN DEFAULT FALSE,
    created_at                      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ----------------------------------------------------------------
-- food_item_alias  (locale/country display name → canonical name)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS food_item_alias (
    id              SERIAL PRIMARY KEY,
    canonical_name  VARCHAR(255) NOT NULL REFERENCES food_item_dictionary(canonical_name) ON DELETE CASCADE,
    country_code    VARCHAR(10) NOT NULL,
    display_name    VARCHAR(255) NOT NULL,
    UNIQUE (canonical_name, country_code)
);

-- ----------------------------------------------------------------
-- product_label  (scanned product nutrition label data)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS product_label (
    id                              SERIAL PRIMARY KEY,
    product_name                    VARCHAR(255),
    category                        VARCHAR(100),
    total_quantity_value            DOUBLE PRECISION,
    total_quantity_unit             VARCHAR(20),
    serving_size_value              DOUBLE PRECISION,
    serving_size_unit               VARCHAR(20),
    energy_value_per_100g           DOUBLE PRECISION,
    energy_unit                     VARCHAR(20),
    protein_value_per_100g          DOUBLE PRECISION,
    protein_unit                    VARCHAR(20),
    total_carbohydrate_value_per_100g DOUBLE PRECISION,
    total_carbohydrate_unit         VARCHAR(20),
    total_fat_value_per_100g        DOUBLE PRECISION,
    total_fat_unit                  VARCHAR(20),
    saturated_fat_value_per_100g    DOUBLE PRECISION,
    saturated_fat_unit              VARCHAR(20),
    trans_fat_value_per_100g        DOUBLE PRECISION,
    trans_fat_unit                  VARCHAR(20),
    dietary_fiber_value_per_100g    DOUBLE PRECISION,
    dietary_fiber_unit              VARCHAR(20),
    total_sugars_value_per_100g     DOUBLE PRECISION,
    total_sugars_unit               VARCHAR(20),
    added_sugars_value_per_100g     DOUBLE PRECISION,
    added_sugars_unit               VARCHAR(20),
    sodium_value_per_100g           DOUBLE PRECISION,
    sodium_unit                     VARCHAR(20),
    iron_value_per_100g             DOUBLE PRECISION,
    iron_unit                       VARCHAR(20),
    potassium_value_per_100g        DOUBLE PRECISION,
    potassium_unit                  VARCHAR(20),
    calcium_value_per_100g          DOUBLE PRECISION,
    calcium_unit                    VARCHAR(20),
    added_by                        VARCHAR(255),
    created_at                      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ----------------------------------------------------------------
-- product_primary_concern  (AI-identified concerns for a label)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS product_primary_concern (
    id                  SERIAL PRIMARY KEY,
    product_label_id    INTEGER NOT NULL REFERENCES product_label(id) ON DELETE CASCADE,
    issue               TEXT,
    explanation         TEXT,
    created_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ----------------------------------------------------------------
-- product_concern_recommendation  (recommendations per concern)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS product_concern_recommendation (
    id          SERIAL PRIMARY KEY,
    concern_id  INTEGER NOT NULL REFERENCES product_primary_concern(id) ON DELETE CASCADE,
    food        VARCHAR(255),
    quantity    VARCHAR(100),
    reasoning   TEXT,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ----------------------------------------------------------------
-- meal_dictionary  (AI-generated composite meal definitions)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS meal_dictionary (
    id                          SERIAL PRIMARY KEY,
    canonical_meal_name         VARCHAR(255) NOT NULL UNIQUE,
    display_meal_name           VARCHAR(255),
    recipe_items                JSONB,
    standard_quantity_value     DOUBLE PRECISION,
    standard_quantity_unit      VARCHAR(20),
    calories_value              DOUBLE PRECISION,
    calories_unit               VARCHAR(20),
    protein_value               DOUBLE PRECISION,
    protein_unit                VARCHAR(20),
    total_carbohydrate_value    DOUBLE PRECISION,
    total_carbohydrate_unit     VARCHAR(20),
    total_fat_value             DOUBLE PRECISION,
    total_fat_unit              VARCHAR(20),
    dietary_fiber_value         DOUBLE PRECISION,
    dietary_fiber_unit          VARCHAR(20),
    total_sugars_value          DOUBLE PRECISION,
    total_sugars_unit           VARCHAR(20),
    sodium_value                DOUBLE PRECISION,
    sodium_unit                 VARCHAR(20),
    verified_ind                BOOLEAN DEFAULT FALSE,
    created_by_user_id          VARCHAR(255),
    created_at                  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ================================================================
-- Indexes for common query patterns
-- ================================================================
CREATE INDEX IF NOT EXISTS idx_daily_intake_user_id      ON daily_intake(user_id);
CREATE INDEX IF NOT EXISTS idx_daily_intake_created_ts   ON daily_intake(created_ts);
CREATE INDEX IF NOT EXISTS idx_food_item_daily_intake_id ON food_item(daily_intake_id);
CREATE INDEX IF NOT EXISTS idx_food_item_canonical_name  ON food_item(canonical_name);
CREATE INDEX IF NOT EXISTS idx_food_item_alias_display   ON food_item_alias(display_name, country_code);
CREATE INDEX IF NOT EXISTS idx_user_hc_user_id           ON user_health_conditions(user_id);
CREATE INDEX IF NOT EXISTS idx_product_concern_label_id  ON product_primary_concern(product_label_id);

-- ----------------------------------------------------------------
-- daily_water_intake  (persisted daily hydration in ml, default 750)
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS daily_water_intake (
    id          SERIAL PRIMARY KEY,
    user_id     VARCHAR(255) NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    intake_date DATE NOT NULL,
    water_ml    INTEGER NOT NULL DEFAULT 750,
    updated_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (user_id, intake_date)
);

-- Ensure micronutrient columns exist on food_item_dictionary
ALTER TABLE food_item_dictionary ADD COLUMN IF NOT EXISTS calcium_value_per_100g DOUBLE PRECISION DEFAULT 0;
ALTER TABLE food_item_dictionary ADD COLUMN IF NOT EXISTS calcium_unit VARCHAR(20) DEFAULT 'mg';
ALTER TABLE food_item_dictionary ADD COLUMN IF NOT EXISTS potassium_value_per_100g DOUBLE PRECISION DEFAULT 0;
ALTER TABLE food_item_dictionary ADD COLUMN IF NOT EXISTS potassium_unit VARCHAR(20) DEFAULT 'mg';
ALTER TABLE food_item_dictionary ADD COLUMN IF NOT EXISTS vitamin_c_value_per_100g DOUBLE PRECISION DEFAULT 0;
ALTER TABLE food_item_dictionary ADD COLUMN IF NOT EXISTS vitamin_c_unit VARCHAR(20) DEFAULT 'mg';
ALTER TABLE food_item_dictionary ADD COLUMN IF NOT EXISTS vitamin_d_value_per_100g DOUBLE PRECISION DEFAULT 0;
ALTER TABLE food_item_dictionary ADD COLUMN IF NOT EXISTS vitamin_d_unit VARCHAR(20) DEFAULT 'mcg';

-- Seed micronutrient reference values (Calcium, Potassium, Vitamin C, Vitamin D) per 100g
UPDATE food_item_dictionary SET calcium_value_per_100g = 120.0, potassium_value_per_100g = 150.0, vitamin_c_value_per_100g = 0.0, vitamin_d_value_per_100g = 1.0 WHERE canonical_name = 'cow_milk' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 110.0, potassium_value_per_100g = 140.0, vitamin_c_value_per_100g = 0.5, vitamin_d_value_per_100g = 0.2 WHERE canonical_name = 'curd' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 208.0, potassium_value_per_100g = 100.0, vitamin_c_value_per_100g = 0.0, vitamin_d_value_per_100g = 0.5 WHERE canonical_name = 'paneer_raw' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 130.0, potassium_value_per_100g = 180.0, vitamin_c_value_per_100g = 4.0, vitamin_d_value_per_100g = 0.3 WHERE canonical_name = 'paneer_curry' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 145.0, potassium_value_per_100g = 280.0, vitamin_c_value_per_100g = 15.0, vitamin_d_value_per_100g = 0.2 WHERE canonical_name = 'palak_paneer' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 18.0, potassium_value_per_100g = 240.0, vitamin_c_value_per_100g = 3.5, vitamin_d_value_per_100g = 0.1 WHERE canonical_name = 'chicken_curry' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 15.0, potassium_value_per_100g = 256.0, vitamin_c_value_per_100g = 0.0, vitamin_d_value_per_100g = 0.1 WHERE canonical_name = 'cooked_chicken_breast' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 35.0, potassium_value_per_100g = 280.0, vitamin_c_value_per_100g = 0.0, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'roti' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 12.0, potassium_value_per_100g = 65.0, vitamin_c_value_per_100g = 0.0, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'jeera_rice' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 10.0, potassium_value_per_100g = 35.0, vitamin_c_value_per_100g = 0.0, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'cooked_white_rice' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 50.0, potassium_value_per_100g = 126.0, vitamin_c_value_per_100g = 0.0, vitamin_d_value_per_100g = 2.2 WHERE canonical_name = 'boiled_egg' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 5.0, potassium_value_per_100g = 358.0, vitamin_c_value_per_100g = 8.7, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'banana' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 40.0, potassium_value_per_100g = 181.0, vitamin_c_value_per_100g = 53.2, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'orange' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 18.0, potassium_value_per_100g = 417.0, vitamin_c_value_per_100g = 228.0, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'guava' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 21.0, potassium_value_per_100g = 250.0, vitamin_c_value_per_100g = 69.0, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'ber' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 15.0, potassium_value_per_100g = 384.0, vitamin_c_value_per_100g = 0.0, vitamin_d_value_per_100g = 13.1 WHERE canonical_name = 'salmon_cooked' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 40.0, potassium_value_per_100g = 293.0, vitamin_c_value_per_100g = 64.9, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'broccoli_cooked' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 28.0, potassium_value_per_100g = 210.0, vitamin_c_value_per_100g = 2.0, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'dal_tadka' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 35.0, potassium_value_per_100g = 290.0, vitamin_c_value_per_100g = 3.0, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'rajma_curry' AND COALESCE(calcium_value_per_100g, 0) = 0;
UPDATE food_item_dictionary SET calcium_value_per_100g = 42.0, potassium_value_per_100g = 260.0, vitamin_c_value_per_100g = 4.0, vitamin_d_value_per_100g = 0.0 WHERE canonical_name = 'chana_masala' AND COALESCE(calcium_value_per_100g, 0) = 0;

-- ----------------------------------------------------------------
-- Verified Reference Seed Data (IFCT 2017 & USDA FoodData Central)
-- ----------------------------------------------------------------
INSERT INTO food_item_dictionary (
    canonical_name, calories_value_per_100g, calories_unit,
    protein_value_per_100g, protein_unit,
    total_carbohydrate_value_per_100g, total_carbohydrate_unit,
    total_fat_value_per_100g, total_fat_unit,
    dietary_fiber_value_per_100g, dietary_fiber_unit,
    total_sugars_value_per_100g, total_sugars_unit,
    sodium_value_per_100g, sodium_unit,
    iron_value_per_100g, iron_unit, verified_ind
) VALUES
('cooked_white_rice', 130.0, 'kcal', 2.7, 'g', 28.2, 'g', 0.3, 'g', 0.4, 'g', 0.1, 'g', 1.0, 'mg', 0.2, 'mg', TRUE),
('raw_white_rice', 345.0, 'kcal', 6.8, 'g', 78.2, 'g', 0.5, 'g', 1.3, 'g', 0.2, 'g', 5.0, 'mg', 0.7, 'mg', TRUE),
('cooked_brown_rice', 111.0, 'kcal', 2.6, 'g', 23.0, 'g', 0.9, 'g', 1.8, 'g', 0.4, 'g', 5.0, 'mg', 0.4, 'mg', TRUE),
('roti', 297.0, 'kcal', 9.6, 'g', 55.7, 'g', 3.7, 'g', 9.6, 'g', 1.0, 'g', 180.0, 'mg', 3.5, 'mg', TRUE),
('rajma_curry', 143.0, 'kcal', 5.7, 'g', 17.8, 'g', 4.2, 'g', 4.0, 'g', 1.5, 'g', 320.0, 'mg', 1.8, 'mg', TRUE),
('dal_tadka', 115.0, 'kcal', 6.5, 'g', 14.2, 'g', 3.5, 'g', 3.2, 'g', 0.8, 'g', 280.0, 'mg', 1.6, 'mg', TRUE),
('chana_masala', 166.0, 'kcal', 7.3, 'g', 21.0, 'g', 5.2, 'g', 5.6, 'g', 2.0, 'g', 350.0, 'mg', 2.2, 'mg', TRUE),
('paneer_curry', 195.0, 'kcal', 8.5, 'g', 7.2, 'g', 15.0, 'g', 2.1, 'g', 2.8, 'g', 410.0, 'mg', 1.1, 'mg', TRUE),
('paneer_raw', 265.0, 'kcal', 18.3, 'g', 1.2, 'g', 20.8, 'g', 0.0, 'g', 1.2, 'g', 22.0, 'mg', 0.2, 'mg', TRUE),
('idli', 136.0, 'kcal', 4.6, 'g', 27.5, 'g', 0.4, 'g', 1.4, 'g', 0.5, 'g', 190.0, 'mg', 0.8, 'mg', TRUE),
('plain_dosa', 206.0, 'kcal', 4.0, 'g', 29.0, 'g', 8.0, 'g', 1.8, 'g', 0.6, 'g', 210.0, 'mg', 1.2, 'mg', TRUE),
('sambar', 75.0, 'kcal', 2.8, 'g', 10.5, 'g', 2.2, 'g', 2.5, 'g', 2.0, 'g', 310.0, 'mg', 0.9, 'mg', TRUE),
('curd', 61.0, 'kcal', 3.5, 'g', 4.7, 'g', 3.3, 'g', 0.0, 'g', 4.7, 'g', 46.0, 'mg', 0.1, 'mg', TRUE),
('ghee', 900.0, 'kcal', 0.0, 'g', 0.0, 'g', 100.0, 'g', 0.0, 'g', 0.0, 'g', 0.0, 'mg', 0.0, 'mg', TRUE),
('cooking_oil', 884.0, 'kcal', 0.0, 'g', 0.0, 'g', 100.0, 'g', 0.0, 'g', 0.0, 'g', 0.0, 'mg', 0.0, 'mg', TRUE),
('butter', 717.0, 'kcal', 0.9, 'g', 0.1, 'g', 81.1, 'g', 0.0, 'g', 0.1, 'g', 576.0, 'mg', 0.0, 'mg', TRUE),
('boiled_egg', 155.0, 'kcal', 12.6, 'g', 1.1, 'g', 10.6, 'g', 0.0, 'g', 1.1, 'g', 124.0, 'mg', 1.8, 'mg', TRUE),
('cooked_chicken_breast', 165.0, 'kcal', 31.0, 'g', 0.0, 'g', 3.6, 'g', 0.0, 'g', 0.0, 'g', 74.0, 'mg', 1.0, 'mg', TRUE),
('raw_chicken_breast', 120.0, 'kcal', 22.5, 'g', 0.0, 'g', 2.6, 'g', 0.0, 'g', 0.0, 'g', 65.0, 'mg', 0.7, 'mg', TRUE),
('banana', 89.0, 'kcal', 1.1, 'g', 22.8, 'g', 0.3, 'g', 2.6, 'g', 12.2, 'g', 1.0, 'mg', 0.3, 'mg', TRUE),
('apple', 52.0, 'kcal', 0.3, 'g', 13.8, 'g', 0.2, 'g', 2.4, 'g', 10.4, 'g', 1.0, 'mg', 0.1, 'mg', TRUE),
('cow_milk', 61.0, 'kcal', 3.2, 'g', 4.8, 'g', 3.3, 'g', 0.0, 'g', 5.1, 'g', 43.0, 'mg', 0.0, 'mg', TRUE),
('cooked_oats', 71.0, 'kcal', 2.5, 'g', 12.0, 'g', 1.5, 'g', 1.7, 'g', 0.3, 'g', 49.0, 'mg', 0.9, 'mg', TRUE),
('boiled_potato', 87.0, 'kcal', 1.9, 'g', 20.1, 'g', 0.1, 'g', 1.8, 'g', 0.9, 'g', 4.0, 'mg', 0.3, 'mg', TRUE),
('salad_greens', 20.0, 'kcal', 0.8, 'g', 3.8, 'g', 0.2, 'g', 1.2, 'g', 2.5, 'g', 10.0, 'mg', 0.4, 'mg', TRUE),

-- Indian Meals & Recipes (IFCT 2017 + Standard Indian Recipe Dataset)
('jeera_rice', 168.0, 'kcal', 3.1, 'g', 30.5, 'g', 3.6, 'g', 0.8, 'g', 0.2, 'g', 220.0, 'mg', 0.5, 'mg', TRUE),
('veg_pulao', 156.0, 'kcal', 3.3, 'g', 27.0, 'g', 3.8, 'g', 1.9, 'g', 1.1, 'g', 260.0, 'mg', 0.8, 'mg', TRUE),
('chicken_biryani', 195.0, 'kcal', 11.2, 'g', 22.5, 'g', 6.8, 'g', 1.2, 'g', 1.0, 'g', 390.0, 'mg', 1.2, 'mg', TRUE),
('khichdi', 118.0, 'kcal', 3.8, 'g', 20.2, 'g', 2.4, 'g', 1.6, 'g', 0.5, 'g', 230.0, 'mg', 0.9, 'mg', TRUE),
('poha', 158.0, 'kcal', 3.1, 'g', 28.5, 'g', 3.5, 'g', 1.8, 'g', 1.2, 'g', 270.0, 'mg', 1.9, 'mg', TRUE),
('upma', 142.0, 'kcal', 3.4, 'g', 22.8, 'g', 4.1, 'g', 1.6, 'g', 1.0, 'g', 290.0, 'mg', 0.9, 'mg', TRUE),
('masala_dosa', 215.0, 'kcal', 4.5, 'g', 31.2, 'g', 8.2, 'g', 2.4, 'g', 1.2, 'g', 310.0, 'mg', 1.4, 'mg', TRUE),
('medu_vada', 280.0, 'kcal', 8.2, 'g', 31.0, 'g', 13.5, 'g', 3.8, 'g', 0.8, 'g', 360.0, 'mg', 2.1, 'mg', TRUE),
('paratha', 320.0, 'kcal', 7.8, 'g', 46.5, 'g', 11.4, 'g', 6.2, 'g', 1.2, 'g', 280.0, 'mg', 2.6, 'mg', TRUE),
('aloo_paratha', 260.0, 'kcal', 5.6, 'g', 39.0, 'g', 9.0, 'g', 4.5, 'g', 1.4, 'g', 310.0, 'mg', 1.8, 'mg', TRUE),
('naan', 290.0, 'kcal', 8.7, 'g', 50.5, 'g', 5.6, 'g', 2.2, 'g', 3.2, 'g', 410.0, 'mg', 2.4, 'mg', TRUE),
('puran_poli', 289.0, 'kcal', 6.4, 'g', 52.0, 'g', 6.2, 'g', 3.8, 'g', 22.5, 'g', 95.0, 'mg', 2.1, 'mg', TRUE),
('chicken_curry', 155.0, 'kcal', 14.5, 'g', 4.2, 'g', 8.8, 'g', 1.1, 'g', 1.6, 'g', 380.0, 'mg', 1.2, 'mg', TRUE),
('butter_chicken', 185.0, 'kcal', 13.8, 'g', 6.4, 'g', 11.8, 'g', 1.0, 'g', 3.2, 'g', 420.0, 'mg', 1.1, 'mg', TRUE),
('palak_paneer', 148.0, 'kcal', 7.4, 'g', 5.6, 'g', 10.8, 'g', 2.6, 'g', 1.4, 'g', 340.0, 'mg', 2.5, 'mg', TRUE),
('dal_makhani', 142.0, 'kcal', 6.2, 'g', 15.8, 'g', 6.0, 'g', 4.4, 'g', 1.5, 'g', 360.0, 'mg', 2.0, 'mg', TRUE),
('moong_dal', 105.0, 'kcal', 6.8, 'g', 15.6, 'g', 1.6, 'g', 3.6, 'g', 0.9, 'g', 240.0, 'mg', 1.5, 'mg', TRUE),
('aloo_gobi', 98.0, 'kcal', 2.4, 'g', 12.6, 'g', 4.3, 'g', 2.8, 'g', 2.1, 'g', 290.0, 'mg', 0.8, 'mg', TRUE),
('bhindi_masala', 112.0, 'kcal', 2.6, 'g', 10.2, 'g', 6.8, 'g', 3.9, 'g', 2.4, 'g', 310.0, 'mg', 1.1, 'mg', TRUE),
('pav_bhaji', 162.0, 'kcal', 4.0, 'g', 21.5, 'g', 6.8, 'g', 3.2, 'g', 3.1, 'g', 430.0, 'mg', 1.4, 'mg', TRUE),
('samosa', 262.0, 'kcal', 4.8, 'g', 28.4, 'g', 14.5, 'g', 2.8, 'g', 1.6, 'g', 390.0, 'mg', 1.5, 'mg', TRUE),
('dhokla', 160.0, 'kcal', 5.8, 'g', 25.0, 'g', 4.0, 'g', 2.4, 'g', 4.5, 'g', 350.0, 'mg', 1.6, 'mg', TRUE),
('raita', 58.0, 'kcal', 2.8, 'g', 4.5, 'g', 3.1, 'g', 0.4, 'g', 3.6, 'g', 145.0, 'mg', 0.2, 'mg', TRUE),
('ber', 79.0, 'kcal', 1.2, 'g', 20.2, 'g', 0.2, 'g', 1.5, 'g', 12.0, 'g', 3.0, 'mg', 0.5, 'mg', TRUE),

-- USDA FoodData Central (Foundation Foods: Proteins, Dairy, Grains, Fruits, Vegetables, Nuts)
('grilled_chicken_breast', 165.0, 'kcal', 31.0, 'g', 0.0, 'g', 3.6, 'g', 0.0, 'g', 0.0, 'g', 74.0, 'mg', 1.0, 'mg', TRUE),
('grilled_chicken_with_cheese', 208.0, 'kcal', 26.5, 'g', 1.2, 'g', 10.5, 'g', 0.0, 'g', 0.4, 'g', 340.0, 'mg', 0.9, 'mg', TRUE),
('chicken_thigh_cooked', 209.0, 'kcal', 26.0, 'g', 0.0, 'g', 10.9, 'g', 0.0, 'g', 0.0, 'g', 84.0, 'mg', 1.3, 'mg', TRUE),
('omelette', 154.0, 'kcal', 10.6, 'g', 1.1, 'g', 11.7, 'g', 0.0, 'g', 0.9, 'g', 195.0, 'mg', 1.5, 'mg', TRUE),
('salmon_cooked', 206.0, 'kcal', 22.1, 'g', 0.0, 'g', 12.4, 'g', 0.0, 'g', 0.0, 'g', 61.0, 'mg', 0.3, 'mg', TRUE),
('tofu_firm', 144.0, 'kcal', 17.3, 'g', 2.8, 'g', 8.7, 'g', 2.3, 'g', 0.7, 'g', 14.0, 'mg', 2.7, 'mg', TRUE),
('greek_yogurt', 59.0, 'kcal', 10.2, 'g', 3.6, 'g', 0.4, 'g', 0.0, 'g', 3.2, 'g', 36.0, 'mg', 0.1, 'mg', TRUE),
('cheddar_cheese', 403.0, 'kcal', 24.9, 'g', 1.3, 'g', 33.1, 'g', 0.0, 'g', 0.5, 'g', 621.0, 'mg', 0.7, 'mg', TRUE),
('mozzarella_cheese', 280.0, 'kcal', 27.5, 'g', 3.1, 'g', 17.1, 'g', 0.0, 'g', 1.0, 'g', 486.0, 'mg', 0.4, 'mg', TRUE),
('whey_protein_powder', 395.0, 'kcal', 78.0, 'g', 8.5, 'g', 5.2, 'g', 1.0, 'g', 4.5, 'g', 210.0, 'mg', 1.5, 'mg', TRUE),
('whole_wheat_bread', 247.0, 'kcal', 13.0, 'g', 41.3, 'g', 3.4, 'g', 6.8, 'g', 5.6, 'g', 400.0, 'mg', 2.5, 'mg', TRUE),
('white_bread', 265.0, 'kcal', 9.0, 'g', 49.0, 'g', 3.2, 'g', 2.7, 'g', 5.0, 'g', 490.0, 'mg', 3.6, 'mg', TRUE),
('cooked_quinoa', 120.0, 'kcal', 4.4, 'g', 21.3, 'g', 1.9, 'g', 2.8, 'g', 0.9, 'g', 7.0, 'mg', 1.5, 'mg', TRUE),
('cooked_pasta', 131.0, 'kcal', 5.0, 'g', 25.0, 'g', 1.1, 'g', 1.8, 'g', 0.6, 'g', 6.0, 'mg', 1.3, 'mg', TRUE),
('chickpeas_boiled', 164.0, 'kcal', 8.9, 'g', 27.4, 'g', 2.6, 'g', 7.6, 'g', 4.8, 'g', 7.0, 'mg', 2.9, 'mg', TRUE),
('mango', 60.0, 'kcal', 0.8, 'g', 15.0, 'g', 0.4, 'g', 1.6, 'g', 13.7, 'g', 1.0, 'mg', 0.2, 'mg', TRUE),
('orange', 47.0, 'kcal', 0.9, 'g', 11.8, 'g', 0.1, 'g', 2.4, 'g', 9.4, 'g', 0.0, 'mg', 0.1, 'mg', TRUE),
('guava', 68.0, 'kcal', 2.6, 'g', 14.3, 'g', 1.0, 'g', 5.4, 'g', 8.9, 'g', 2.0, 'mg', 0.3, 'mg', TRUE),
('pomegranate', 83.0, 'kcal', 1.7, 'g', 18.7, 'g', 1.2, 'g', 4.0, 'g', 13.7, 'g', 3.0, 'mg', 0.3, 'mg', TRUE),
('watermelon', 30.0, 'kcal', 0.6, 'g', 7.6, 'g', 0.2, 'g', 0.4, 'g', 6.2, 'g', 1.0, 'mg', 0.2, 'mg', TRUE),
('avocado', 160.0, 'kcal', 2.0, 'g', 8.5, 'g', 14.7, 'g', 6.7, 'g', 0.7, 'g', 7.0, 'mg', 0.6, 'mg', TRUE),
('broccoli_cooked', 35.0, 'kcal', 2.4, 'g', 7.2, 'g', 0.4, 'g', 3.3, 'g', 1.4, 'g', 41.0, 'mg', 0.7, 'mg', TRUE),
('almonds', 579.0, 'kcal', 21.2, 'g', 21.6, 'g', 49.9, 'g', 12.5, 'g', 4.4, 'g', 1.0, 'mg', 3.7, 'mg', TRUE),
('peanuts', 567.0, 'kcal', 25.8, 'g', 16.1, 'g', 49.2, 'g', 8.5, 'g', 4.7, 'g', 18.0, 'mg', 4.6, 'mg', TRUE),
('peanut_butter', 588.0, 'kcal', 25.1, 'g', 20.0, 'g', 50.4, 'g', 6.0, 'g', 9.2, 'g', 429.0, 'mg', 1.9, 'mg', TRUE),
('walnuts', 654.0, 'kcal', 15.2, 'g', 13.7, 'g', 65.2, 'g', 6.7, 'g', 2.6, 'g', 2.0, 'mg', 2.9, 'mg', TRUE)
ON CONFLICT (canonical_name) DO UPDATE SET
    calories_value_per_100g = EXCLUDED.calories_value_per_100g,
    protein_value_per_100g = EXCLUDED.protein_value_per_100g,
    total_carbohydrate_value_per_100g = EXCLUDED.total_carbohydrate_value_per_100g,
    total_fat_value_per_100g = EXCLUDED.total_fat_value_per_100g,
    dietary_fiber_value_per_100g = EXCLUDED.dietary_fiber_value_per_100g,
    total_sugars_value_per_100g = EXCLUDED.total_sugars_value_per_100g,
    sodium_value_per_100g = EXCLUDED.sodium_value_per_100g,
    iron_value_per_100g = EXCLUDED.iron_value_per_100g,
    verified_ind = TRUE;

INSERT INTO food_item_alias (canonical_name, country_code, display_name) VALUES
('cooked_white_rice', 'IN', 'Chawal'),
('cooked_white_rice', 'US', 'White Rice (Cooked)'),
('roti', 'IN', 'Roti / Chapati'),
('rajma_curry', 'IN', 'Rajma'),
('dal_tadka', 'IN', 'Dal Tadka'),
('chana_masala', 'IN', 'Chole'),
('paneer_curry', 'IN', 'Paneer Curry'),
('boiled_egg', 'IN', 'Ubla Anda'),
('boiled_egg', 'US', 'Hard-Boiled Egg'),
('curd', 'IN', 'Dahi'),
('jeera_rice', 'IN', 'Jeera Rice'),
('chicken_curry', 'IN', 'Chicken Curry'),
('butter_chicken', 'IN', 'Butter Chicken'),
('palak_paneer', 'IN', 'Palak Paneer'),
('dal_makhani', 'IN', 'Dal Makhani'),
('chicken_biryani', 'IN', 'Chicken Biryani'),
('poha', 'IN', 'Kanda Poha'),
('upma', 'IN', 'Upma'),
('masala_dosa', 'IN', 'Masala Dosa'),
('paratha', 'IN', 'Paratha'),
('aloo_paratha', 'IN', 'Aloo Paratha'),
('puran_poli', 'IN', 'Puran Poli'),
('ber', 'IN', 'Ber (Indian Jujube)'),
('guava', 'IN', 'Amrood / Guava'),
('grilled_chicken_breast', 'US', 'Grilled Chicken Breast'),
('grilled_chicken_with_cheese', 'US', 'Grilled Chicken with Cheese')
ON CONFLICT (canonical_name, country_code) DO NOTHING;

