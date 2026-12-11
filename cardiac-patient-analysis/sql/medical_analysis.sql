-- ============================================================
-- Cardiac Patient Dataset Analysis (SQL)
-- Author: Bella Glory Ugochukwu
-- Dialect: SQLite (MySQL/PostgreSQL compatible with minor changes)
-- Data: data/medical_dataset_clean.csv (1,319 patient records, 9 variables)
-- Note: descriptive analysis only. This is not a diagnostic or clinical tool.
--
-- How to run (SQLite):
--   sqlite3 medical.db
--   .mode csv
--   .import --skip 1 data/medical_dataset_clean.csv medical_raw
--   .read sql/medical_analysis.sql
-- (or run:  python run_sql.py  to load the CSVs and execute everything)
-- ============================================================

-- ------------------------------------------------------------
-- 0. SETUP: typed table
-- ------------------------------------------------------------
DROP TABLE IF EXISTS patients;
CREATE TABLE patients AS
SELECT
    CAST(Age AS INTEGER)                          AS age,
    LOWER(Gender)                                 AS gender,
    CAST("Heart rate" AS INTEGER)                 AS heart_rate,
    CAST("Systolic blood pressure" AS INTEGER)    AS systolic_bp,
    CAST("Diastolic blood pressure" AS INTEGER)   AS diastolic_bp,
    CAST("Blood sugar" AS REAL)                   AS blood_sugar,
    CAST("CK-MB" AS REAL)                         AS ck_mb,
    CAST(Troponin AS REAL)                        AS troponin,
    LOWER(Result)                                 AS result
FROM medical_raw;

-- ------------------------------------------------------------
-- 1. DATA QUALITY CHECKS
-- ------------------------------------------------------------
SELECT 'row_count' AS check_name, COUNT(*) AS value FROM patients;

SELECT 'missing_values' AS check_name, COUNT(*) AS value
FROM patients
WHERE age IS NULL OR gender IS NULL OR heart_rate IS NULL OR systolic_bp IS NULL
   OR diastolic_bp IS NULL OR blood_sugar IS NULL OR ck_mb IS NULL
   OR troponin IS NULL OR result IS NULL;

SELECT 'invalid_result_labels' AS check_name, COUNT(*) AS value
FROM patients
WHERE result NOT IN ('positive', 'negative');

SELECT 'implausible_vitals' AS check_name, COUNT(*) AS value
FROM patients
WHERE heart_rate NOT BETWEEN 20 AND 250
   OR systolic_bp NOT BETWEEN 50 AND 300
   OR diastolic_bp NOT BETWEEN 20 AND 200;

-- ------------------------------------------------------------
-- 2. OVERVIEW: outcome split
-- ------------------------------------------------------------
SELECT result,
       COUNT(*)                                              AS patients,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM patients), 1) AS pct
FROM patients
GROUP BY result;

-- ------------------------------------------------------------
-- 3. POSITIVE RATE BY GENDER
-- ------------------------------------------------------------
SELECT gender,
       COUNT(*)                                                           AS patients,
       SUM(CASE WHEN result = 'positive' THEN 1 ELSE 0 END)               AS positives,
       ROUND(100.0 * SUM(CASE WHEN result = 'positive' THEN 1 ELSE 0 END) / COUNT(*), 1) AS positive_rate_pct
FROM patients
GROUP BY gender;

-- ------------------------------------------------------------
-- 4. POSITIVE RATE BY AGE BAND
-- ------------------------------------------------------------
SELECT
    CASE WHEN age < 40 THEN '1) under 40'
         WHEN age < 50 THEN '2) 40-49'
         WHEN age < 60 THEN '3) 50-59'
         WHEN age < 70 THEN '4) 60-69'
         ELSE '5) 70 and over' END                                      AS age_band,
    COUNT(*)                                                            AS patients,
    ROUND(100.0 * SUM(CASE WHEN result = 'positive' THEN 1 ELSE 0 END) / COUNT(*), 1) AS positive_rate_pct
FROM patients
GROUP BY age_band
ORDER BY age_band;

-- ------------------------------------------------------------
-- 5. AVERAGE MEASUREMENTS: positive vs negative
-- ------------------------------------------------------------
SELECT result,
       ROUND(AVG(age), 1)           AS avg_age,
       ROUND(AVG(heart_rate), 1)    AS avg_heart_rate,
       ROUND(AVG(systolic_bp), 1)   AS avg_systolic,
       ROUND(AVG(diastolic_bp), 1)  AS avg_diastolic,
       ROUND(AVG(blood_sugar), 1)   AS avg_blood_sugar,
       ROUND(AVG(ck_mb), 2)         AS avg_ck_mb,
       ROUND(AVG(troponin), 3)      AS avg_troponin
FROM patients
GROUP BY result;

-- ------------------------------------------------------------
-- 6. HOW WELL DO THE CARDIAC MARKERS SEPARATE THE TWO GROUPS?
--    Simple rule: flag a patient when troponin > 0.014 (a common upper reference
--    limit for troponin) OR CK-MB > 5. Reports how often the flag matches the result.
-- ------------------------------------------------------------
WITH flagged AS (
    SELECT result,
           CASE WHEN troponin > 0.014 OR ck_mb > 5 THEN 'flagged' ELSE 'not flagged' END AS marker_flag
    FROM patients
)
SELECT result, marker_flag, COUNT(*) AS patients
FROM flagged
GROUP BY result, marker_flag
ORDER BY result, marker_flag;

-- ------------------------------------------------------------
-- 7. HIGH-RISK PROFILE: older, high blood pressure and high blood sugar
-- ------------------------------------------------------------
SELECT
    CASE WHEN age >= 60 AND systolic_bp >= 140 AND blood_sugar >= 126
         THEN 'age 60+, SBP 140+, sugar 126+' ELSE 'all others' END AS profile,
    COUNT(*)                                                         AS patients,
    ROUND(100.0 * SUM(CASE WHEN result = 'positive' THEN 1 ELSE 0 END) / COUNT(*), 1) AS positive_rate_pct
FROM patients
GROUP BY profile;

-- ------------------------------------------------------------
-- 8. MEDIAN-STYLE VIEW: troponin distribution by result (quartile cut-offs via window function)
-- ------------------------------------------------------------
WITH ranked AS (
    SELECT result, troponin,
           NTILE(4) OVER (PARTITION BY result ORDER BY troponin) AS quartile
    FROM patients
)
SELECT result, quartile,
       ROUND(MIN(troponin), 4) AS min_troponin,
       ROUND(MAX(troponin), 4) AS max_troponin,
       COUNT(*)                AS patients
FROM ranked
GROUP BY result, quartile
ORDER BY result, quartile;
