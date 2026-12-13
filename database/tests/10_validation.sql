/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/tests/10_validation.sql
  Description:  Task 10 - Comprehensive post-load validation test suite:
                1. Staging vs Target 3NF row count audit with explanations.
                2. Orphan check queries across all foreign keys (verifying 0 orphans).
                3. Constraint validation audit (verifying all constraints ENABLED & VALIDATED).
                4. Production data volume threshold verification.
============================================================================
*/

SET ECHO OFF;
SET FEEDBACK ON;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ============================================================================
PROMPT STARTING TASK 10: DATABASE VALIDATION AND INTEGRITY SUITE
PROMPT ============================================================================

-- -------------------------------------------------------------------------
-- 1. ROW COUNT COMPARISON: STAGING VS PRODUCTION 3NF TABLES
-- -------------------------------------------------------------------------
PROMPT >>> 1. ROW COUNT AUDIT: STAGING VS 3NF PRODUCTION TABLES
PROMPT Explanation: The station network and daily metrics are expanded with generated
PROMPT demo records after staging. Other differences can reflect duplicate cleaning.

COLUMN entity_name FORMAT A25;
COLUMN raw_staging_rows FORMAT 999,999;
COLUMN target_3nf_rows FORMAT 999,999;
COLUMN row_count_change FORMAT 999,999;
COLUMN load_note FORMAT A25;

SELECT 
    'STATIONS' AS entity_name,
    (SELECT COUNT(*) FROM STG_STATIONS_RAW) AS raw_staging_rows,
    (SELECT COUNT(*) FROM STATIONS) AS target_3nf_rows,
    (SELECT COUNT(*) FROM STATIONS) - (SELECT COUNT(*) FROM STG_STATIONS_RAW) AS row_count_change,
    'EXPANDED TO 600' AS load_note
FROM dual
UNION ALL
SELECT 
    'STATION_DAILY_METRICS',
    (SELECT COUNT(*) FROM STG_DAILY_METRICS_RAW),
    (SELECT COUNT(*) FROM STATION_DAILY_METRICS),
    (SELECT COUNT(*) FROM STATION_DAILY_METRICS) - (SELECT COUNT(*) FROM STG_DAILY_METRICS_RAW),
    'SEEDED TO 55,200'
FROM dual
UNION ALL
SELECT 
    'CUSTOMERS',
    (SELECT COUNT(*) FROM STG_CUSTOMERS_RAW),
    (SELECT COUNT(*) FROM CUSTOMERS),
    (SELECT COUNT(*) FROM CUSTOMERS) - (SELECT COUNT(*) FROM STG_CUSTOMERS_RAW),
    'LOADED / CLEANED'
FROM dual
UNION ALL
SELECT 
    'BATTERIES',
    (SELECT COUNT(*) FROM STG_BATTERIES_RAW),
    (SELECT COUNT(*) FROM BATTERIES),
    (SELECT COUNT(*) FROM BATTERIES) - (SELECT COUNT(*) FROM STG_BATTERIES_RAW),
    'LOADED / CLEANED'
FROM dual
UNION ALL
SELECT 
    'SWAP_TRANSACTIONS',
    (SELECT COUNT(*) FROM STG_SWAPS_RAW),
    (SELECT COUNT(*) FROM SWAP_TRANSACTIONS),
    (SELECT COUNT(*) FROM SWAP_TRANSACTIONS) - (SELECT COUNT(*) FROM STG_SWAPS_RAW),
    'LOADED / CLEANED'
FROM dual
UNION ALL
SELECT 
    'PAYMENTS',
    (SELECT COUNT(*) FROM STG_SWAPS_RAW),
    (SELECT COUNT(*) FROM PAYMENTS),
    (SELECT COUNT(*) FROM PAYMENTS) - (SELECT COUNT(*) FROM STG_SWAPS_RAW),
    'LOADED / CLEANED'
FROM dual
UNION ALL
SELECT 
    'BATTERY_INSPECTIONS',
    (SELECT COUNT(*) FROM STG_INSPECTIONS_RAW),
    (SELECT COUNT(*) FROM BATTERY_INSPECTIONS),
    (SELECT COUNT(*) FROM BATTERY_INSPECTIONS) - (SELECT COUNT(*) FROM STG_INSPECTIONS_RAW),
    'LOADED / CLEANED'
FROM dual;

-- -------------------------------------------------------------------------
-- 2. ORPHAN RECORD AUDIT ACROSS ALL FOREIGN KEYS
-- Every query must return ZERO rows to prove 100% referential integrity
-- -------------------------------------------------------------------------
PROMPT >>> 2. ORPHAN RECORD AUDIT (Expecting 0 orphan rows across all relationships)

COLUMN fk_relationship FORMAT A45;
COLUMN orphan_count FORMAT 999,999;
COLUMN integrity_status FORMAT A20;

SELECT 
    'fk_daily_metrics_stations (METRICS -> STATIONS)' AS fk_relationship,
    COUNT(*) AS orphan_count,
    CASE WHEN COUNT(*) = 0 THEN 'NO ORPHANS (PASS)' ELSE 'INTEGRITY BREACH' END AS integrity_status
FROM STATION_DAILY_METRICS m
LEFT JOIN STATIONS s ON m.station_id = s.station_id
WHERE s.station_id IS NULL
UNION ALL
SELECT 
    'fk_disruptions_stations (DISRUPTIONS -> STATIONS)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'NO ORPHANS (PASS)' ELSE 'INTEGRITY BREACH' END
FROM STATION_DISRUPTIONS d
LEFT JOIN STATIONS s ON d.station_id = s.station_id
WHERE s.station_id IS NULL
UNION ALL
SELECT 
    'fk_batteries_models (BATTERIES -> MODELS)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'NO ORPHANS (PASS)' ELSE 'INTEGRITY BREACH' END
FROM BATTERIES b
LEFT JOIN BATTERY_MODELS m ON b.model_id = m.model_id
WHERE m.model_id IS NULL
UNION ALL
SELECT 
    'fk_batteries_stations (BATTERIES -> STATIONS)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'NO ORPHANS (PASS)' ELSE 'INTEGRITY BREACH' END
FROM BATTERIES b
LEFT JOIN STATIONS s ON b.current_station_id = s.station_id
WHERE b.current_station_id IS NOT NULL AND s.station_id IS NULL
UNION ALL
SELECT 
    'fk_swaps_customers (SWAPS -> CUSTOMERS)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'NO ORPHANS (PASS)' ELSE 'INTEGRITY BREACH' END
FROM SWAP_TRANSACTIONS sw
LEFT JOIN CUSTOMERS c ON sw.customer_id = c.customer_id
WHERE c.customer_id IS NULL
UNION ALL
SELECT 
    'fk_swaps_stations (SWAPS -> STATIONS)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'NO ORPHANS (PASS)' ELSE 'INTEGRITY BREACH' END
FROM SWAP_TRANSACTIONS sw
LEFT JOIN STATIONS s ON sw.station_id = s.station_id
WHERE s.station_id IS NULL
UNION ALL
SELECT 
    'fk_swaps_batin (SWAPS -> BATTERIES_IN)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'NO ORPHANS (PASS)' ELSE 'INTEGRITY BREACH' END
FROM SWAP_TRANSACTIONS sw
LEFT JOIN BATTERIES b ON sw.battery_in_id = b.battery_id
WHERE b.battery_id IS NULL
UNION ALL
SELECT 
    'fk_swaps_batout (SWAPS -> BATTERIES_OUT)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'NO ORPHANS (PASS)' ELSE 'INTEGRITY BREACH' END
FROM SWAP_TRANSACTIONS sw
LEFT JOIN BATTERIES b ON sw.battery_out_id = b.battery_id
WHERE b.battery_id IS NULL
UNION ALL
SELECT 
    'fk_payments_swaps (PAYMENTS -> SWAPS)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'NO ORPHANS (PASS)' ELSE 'INTEGRITY BREACH' END
FROM PAYMENTS p
LEFT JOIN SWAP_TRANSACTIONS sw ON p.swap_id = sw.swap_id
WHERE sw.swap_id IS NULL
UNION ALL
SELECT 
    'fk_inspections_batteries (INSPECTIONS -> BATTERIES)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'NO ORPHANS (PASS)' ELSE 'INTEGRITY BREACH' END
FROM BATTERY_INSPECTIONS i
LEFT JOIN BATTERIES b ON i.battery_id = b.battery_id
WHERE b.battery_id IS NULL;

-- -------------------------------------------------------------------------
-- 3. CONSTRAINT STATE & VALIDATION AUDIT
-- Confirming all constraints remain ENABLED and VALIDATED in Oracle dictionary
-- -------------------------------------------------------------------------
PROMPT >>> 3. CONSTRAINT INTEGRITY AUDIT (Checking for any DISABLED or NOVALIDATE constraints)

SELECT 
    status,
    validated,
    COUNT(*) AS total_constraints
FROM all_constraints
WHERE owner = 'FELICIEN_ADMIN' AND table_name IN (
    'STATIONS', 'BATTERY_MODELS', 'CUSTOMERS', 'BATTERIES',
    'STATION_DAILY_METRICS', 'STATION_DISRUPTIONS',
    'SWAP_TRANSACTIONS', 'PAYMENTS', 'BATTERY_INSPECTIONS'
)
GROUP BY status, validated;

-- -------------------------------------------------------------------------
-- 4. GENERATED NETWORK COVERAGE
-- -------------------------------------------------------------------------
PROMPT >>> 4. STATION NETWORK CHECK (Expect 600 stations, 30 districts, min 20 each)

SELECT
    NVL(SUM(station_count), 0) AS total_stations,
    COUNT(*) AS district_count,
    NVL(MIN(station_count), 0) AS fewest_in_any_district,
    CASE
        WHEN NVL(SUM(station_count), 0) = 600
         AND COUNT(*) = 30
         AND NVL(MIN(station_count), 0) >= 20
        THEN 'PASS'
        ELSE 'FAIL'
    END AS network_check
FROM (
    SELECT district, COUNT(*) AS station_count
    FROM STATIONS
    GROUP BY district
);

-- -------------------------------------------------------------------------
-- 5. DATA VOLUME COMPLIANCE AUDIT (TASK 10 REQUIREMENT: 100 - 500+ ROWS)
-- -------------------------------------------------------------------------
PROMPT >>> 5. SYLLABUS VOLUME COMPLIANCE (Checking if tables meet >= 100-500+ rows)

COLUMN table_name FORMAT A25;
COLUMN current_rows FORMAT 999,999;
COLUMN syllabus_threshold FORMAT A25;
COLUMN compliance_result FORMAT A20;

SELECT 
    'STATION_DAILY_METRICS' AS table_name,
    COUNT(*) AS current_rows,
    '500+ rows required' AS syllabus_threshold,
    CASE WHEN COUNT(*) >= 500 THEN 'EXCEEDS 500+' ELSE 'BELOW 500+' END AS compliance_result
FROM STATION_DAILY_METRICS
UNION ALL
SELECT 
    'SWAP_TRANSACTIONS',
    COUNT(*),
    '100-500+ rows required',
    CASE WHEN COUNT(*) >= 100 THEN 'MEETS 100+' ELSE 'BELOW 100+' END
FROM SWAP_TRANSACTIONS
UNION ALL
SELECT 
    'PAYMENTS',
    COUNT(*),
    '100-500+ rows required',
    CASE WHEN COUNT(*) >= 100 THEN 'MEETS 100+' ELSE 'BELOW 100+' END
FROM PAYMENTS
UNION ALL
SELECT 
    'BATTERIES',
    COUNT(*),
    '100-500+ rows required',
    CASE WHEN COUNT(*) >= 100 THEN 'MEETS 100+' ELSE 'BELOW 100+' END
FROM BATTERIES
UNION ALL
SELECT 
    'BATTERY_INSPECTIONS',
    COUNT(*),
    '100-500+ rows required',
    CASE WHEN COUNT(*) >= 100 THEN 'MEETS 100+' ELSE 'BELOW 100+' END
FROM BATTERY_INSPECTIONS
UNION ALL
SELECT 
    'STATIONS',
    COUNT(*),
    'Generated Demo Station Master',
    CASE WHEN COUNT(*) = 600 THEN 'PASS (600 stations)' ELSE 'FAIL (expected 600 stations)' END
FROM STATIONS;

PROMPT ============================================================================
PROMPT Task 10 database validation query completed. Review PASS/FAIL results above.
PROMPT ============================================================================
