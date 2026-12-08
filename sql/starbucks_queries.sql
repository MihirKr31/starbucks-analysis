-- ============================================================
-- PART 1: SETUP — run this first, then run notebook 03 to load the data
-- ============================================================
CREATE DATABASE IF NOT EXISTS starbucks_analysis;
USE starbucks_analysis;

-- Rebuild nutrition from scratch (clears the old, mislabelled data)
DROP TABLE IF EXISTS nutrition;
CREATE TABLE nutrition (
    id INT AUTO_INCREMENT PRIMARY KEY,
    beverage_category VARCHAR(50),
    beverage VARCHAR(100),
    beverage_prep VARCHAR(50),
    calories INT,
    total_fat_g DECIMAL(5,1),
    saturated_fat_g DECIMAL(5,1),
    trans_fat_g DECIMAL(5,1),
    cholesterol_mg INT,
    sodium_mg INT,
    total_carbohydrates_g INT,
    dietary_fibre_g INT,
    sugars_g INT,
    protein_g DECIMAL(5,1),
    vitamin_a_pct_dv INT,
    vitamin_c_pct_dv INT,
    calcium_pct_dv INT,
    iron_pct_dv DECIMAL(5,1),
    caffeine_mg DECIMAL(5,1)
);
DESCRIBE nutrition;

DROP TABLE IF EXISTS stores;
CREATE TABLE stores (
    store_id INT PRIMARY KEY,
    store_name VARCHAR(150),
    ownership_type VARCHAR(50),
    city VARCHAR(100),
    state_region VARCHAR(50),
    country_code VARCHAR(5),
    longitude DECIMAL(9,6),
    latitude DECIMAL(9,6)
);
DESCRIBE stores;


-- ============================================================
-- PART 2: CHECKS — run after notebook 03 has loaded the data
-- ============================================================
SHOW TABLES;

SELECT COUNT(*) FROM nutrition;                              -- expect 242
SELECT COUNT(*) FROM nutrition WHERE caffeine_mg IS NULL;    -- expect 23 ("Varies" + 1 blank)
SELECT * FROM nutrition LIMIT 5;

SELECT COUNT(*) FROM stores;                                 -- expect 25,248 (Starbucks brand only, 1 duplicate removed)
SELECT COUNT(*) FROM stores
WHERE latitude IS NULL OR longitude IS NULL;                 -- expect 0


-- ============================================================
-- PART 3: KPI QUERIES
-- ============================================================

-- KPI cards. Rows are drink x size x milk variants, so count distinct drinks separately.
-- Category is included because two different drinks are both named "Coffee".
SELECT
    COUNT(*)                                    AS total_variants,   -- 242
    COUNT(DISTINCT beverage_category, beverage) AS total_drinks,     -- 34
    ROUND(AVG(calories), 2)                     AS avg_calories,
    ROUND(AVG(sugars_g), 2)                     AS avg_sugar,
    ROUND(AVG(caffeine_mg), 2)                  AS avg_caffeine      -- AVG skips the 23 NULLs
FROM nutrition;

-- Average calories by category
SELECT beverage_category, ROUND(AVG(calories), 2) AS avg_calories
FROM nutrition
GROUP BY beverage_category
ORDER BY avg_calories DESC;

-- Top 5 highest caffeine drinks (one row = one specific size/prep, not a total)
SELECT beverage, beverage_prep, caffeine_mg
FROM nutrition
ORDER BY caffeine_mg DESC
LIMIT 5;

-- Variants per category (pie chart)
SELECT beverage_category, COUNT(*) AS variant_count
FROM nutrition
GROUP BY beverage_category
ORDER BY variant_count DESC;

-- Average caffeine by category
SELECT beverage_category, ROUND(AVG(caffeine_mg), 2) AS avg_caffeine
FROM nutrition
GROUP BY beverage_category
ORDER BY avg_caffeine DESC;

-- Stores per country
SELECT country_code, COUNT(store_id) AS store_count
FROM stores
GROUP BY country_code
ORDER BY store_count DESC;

-- Number of countries
SELECT COUNT(DISTINCT country_code) AS total_countries FROM stores;

-- Total stores
SELECT COUNT(DISTINCT store_id) AS total_stores FROM stores;

-- Top 10 regions. Region codes repeat across countries ("11" exists in 8),
-- so group by country AND region.
SELECT country_code, state_region, COUNT(store_id) AS store_count
FROM stores
GROUP BY country_code, state_region
ORDER BY store_count DESC
LIMIT 10;

-- Top 10 cities (city names also repeat across countries, so group with country)
SELECT country_code, city, COUNT(store_id) AS store_count
FROM stores
WHERE city IS NOT NULL
GROUP BY country_code, city
ORDER BY store_count DESC
LIMIT 10;
