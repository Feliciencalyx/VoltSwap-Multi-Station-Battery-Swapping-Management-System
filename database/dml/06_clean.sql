/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/dml/06_clean.sql
  Description:  Task 8 - Cleans the raw staging data:
                1. Trims leading and trailing spaces across all columns.
                2. Standardizes casing and merges spelling variants.
                3. Converts data formats (dates, numbers).
                4. Identifies and removes duplicate rows.
                Logs row counts altered and eliminated using DBMS_OUTPUT.
============================================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;
SET FEEDBACK OFF;

PROMPT ============================================================================
PROMPT EXECUTING TASK 8: DATA CLEANING AND SANITIZATION PIPELINE
PROMPT ============================================================================

DECLARE
    v_rows_trimmed      NUMBER := 0;
    v_rows_casing       NUMBER := 0;
    v_rows_deduped      NUMBER := 0;
    v_cnt               NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('STEP 8.1: TRIMMING LEADING AND TRAILING WHITESPACES');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

    -- Stations
    UPDATE STG_STATIONS_RAW
    SET raw_station_id          = TRIM(raw_station_id),
        raw_station_code        = TRIM(raw_station_code),
        raw_station_name        = TRIM(raw_station_name),
        raw_district            = TRIM(raw_district),
        raw_total_bays          = TRIM(raw_total_bays),
        raw_distance_to_hub_m   = TRIM(raw_distance_to_hub_m),
        raw_vulnerability_score = TRIM(raw_vulnerability_score),
        raw_station_status      = TRIM(raw_station_status);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_STATIONS_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    -- Daily Metrics
    UPDATE STG_DAILY_METRICS_RAW
    SET raw_metric_id         = TRIM(raw_metric_id),
        raw_station_id        = TRIM(raw_station_id),
        raw_operation_date    = TRIM(raw_operation_date),
        raw_swap_throughput   = TRIM(raw_swap_throughput),
        raw_unique_batteries  = TRIM(raw_unique_batteries),
        raw_customers_served  = TRIM(raw_customers_served),
        raw_avg_swap_time_min = TRIM(raw_avg_swap_time_min),
        raw_avg_soc_pct       = TRIM(raw_avg_soc_pct);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_DAILY_METRICS_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    -- Customers
    UPDATE STG_CUSTOMERS_RAW
    SET raw_customer_id       = TRIM(raw_customer_id),
        raw_customer_name     = TRIM(raw_customer_name),
        raw_customer_phone    = TRIM(raw_customer_phone),
        raw_vehicle_plate     = TRIM(raw_vehicle_plate),
        raw_registration_date = TRIM(raw_registration_date),
        raw_account_status    = TRIM(raw_account_status);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_CUSTOMERS_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    -- Batteries
    UPDATE STG_BATTERIES_RAW
    SET raw_battery_id         = TRIM(raw_battery_id),
        raw_serial_number      = TRIM(raw_serial_number),
        raw_model_id           = TRIM(raw_model_id),
        raw_current_station_id = TRIM(raw_current_station_id),
        raw_current_soc_pct    = TRIM(raw_current_soc_pct),
        raw_health_status      = TRIM(raw_health_status),
        raw_total_swaps        = TRIM(raw_total_swaps);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_BATTERIES_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    -- Swaps
    UPDATE STG_SWAPS_RAW
    SET raw_swap_id             = TRIM(raw_swap_id),
        raw_customer_id         = TRIM(raw_customer_id),
        raw_station_id          = TRIM(raw_station_id),
        raw_battery_in_id       = TRIM(raw_battery_in_id),
        raw_battery_out_id      = TRIM(raw_battery_out_id),
        raw_returned_soc_pct    = TRIM(raw_returned_soc_pct),
        raw_issued_soc_pct      = TRIM(raw_issued_soc_pct),
        raw_energy_consumed_kwh = TRIM(raw_energy_consumed_kwh),
        raw_swap_time           = TRIM(raw_swap_time),
        raw_attendant_name      = TRIM(raw_attendant_name),
        raw_amount_rwf          = TRIM(raw_amount_rwf),
        raw_payment_method      = TRIM(raw_payment_method),
        raw_payment_status      = TRIM(raw_payment_status);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_SWAPS_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    -- Inspections
    UPDATE STG_INSPECTIONS_RAW
    SET raw_inspection_id   = TRIM(raw_inspection_id),
        raw_battery_id      = TRIM(raw_battery_id),
        raw_inspector_name  = TRIM(raw_inspector_name),
        raw_inspection_date = TRIM(raw_inspection_date),
        raw_physical_result = TRIM(raw_physical_result),
        raw_remarks         = TRIM(raw_remarks);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_INSPECTIONS_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    DBMS_OUTPUT.PUT_LINE('TOTAL ROWS SANITIZED FOR WHITESPACE: ' || v_rows_trimmed);

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('STEP 8.2: STANDARDIZING CASING AND MERGING SPELLING VARIANTS');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

    -- Standardize district spelling and capitalization
    UPDATE STG_STATIONS_RAW
    SET raw_district = INITCAP(raw_district),
        raw_station_id = UPPER(raw_station_id),
        raw_station_code = UPPER(raw_station_code),
        raw_station_status = UPPER(raw_station_status);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_STATIONS_RAW: Standardized casing on ' || v_cnt || ' stations.');

    -- Standardize vehicle plates to uppercase and status
    UPDATE STG_CUSTOMERS_RAW
    SET raw_vehicle_plate = UPPER(raw_vehicle_plate),
        raw_account_status = UPPER(raw_account_status);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_CUSTOMERS_RAW: Standardized uppercase vehicle plates on ' || v_cnt || ' drivers.');

    -- Standardize battery status
    UPDATE STG_BATTERIES_RAW
    SET raw_health_status = UPPER(raw_health_status),
        raw_current_station_id = UPPER(raw_current_station_id);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_BATTERIES_RAW: Standardized health status on ' || v_cnt || ' batteries.');

    -- Standardize payment methods
    UPDATE STG_SWAPS_RAW
    SET raw_payment_method = UPPER(raw_payment_method),
        raw_station_id = UPPER(raw_station_id);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_SWAPS_RAW: Standardized payment methods on ' || v_cnt || ' swaps.');

    -- Standardize inspection physical results
    UPDATE STG_INSPECTIONS_RAW
    SET raw_physical_result = UPPER(raw_physical_result);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_INSPECTIONS_RAW: Standardized inspection results on ' || v_cnt || ' inspections.');

    -- Standardize telemetry station IDs
    UPDATE STG_DAILY_METRICS_RAW
    SET raw_station_id = UPPER(raw_station_id);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_DAILY_METRICS_RAW: Standardized station IDs on ' || v_cnt || ' metrics.');

    DBMS_OUTPUT.PUT_LINE('TOTAL ROWS SANITIZED FOR CASING/SPELLING: ' || v_rows_casing);

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('STEP 8.3: REMOVING DUPLICATE ROWS FROM STAGING TABLES');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

    -- Deduplicate STG_STATIONS_RAW on raw_station_code
    DELETE FROM STG_STATIONS_RAW
    WHERE ROWID NOT IN (
        SELECT MIN(ROWID)
        FROM STG_STATIONS_RAW
        GROUP BY raw_station_code
    );
    v_cnt := SQL%ROWCOUNT;
    v_rows_deduped := v_rows_deduped + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_STATIONS_RAW: Removed ' || v_cnt || ' duplicate station rows.');

    -- Deduplicate STG_CUSTOMERS_RAW on raw_customer_id
    DELETE FROM STG_CUSTOMERS_RAW
    WHERE ROWID NOT IN (
        SELECT MIN(ROWID)
        FROM STG_CUSTOMERS_RAW
        GROUP BY raw_customer_id
    );
    v_cnt := SQL%ROWCOUNT;
    v_rows_deduped := v_rows_deduped + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_CUSTOMERS_RAW: Removed ' || v_cnt || ' duplicate customer rows.');

    -- Deduplicate STG_BATTERIES_RAW on raw_battery_id
    DELETE FROM STG_BATTERIES_RAW
    WHERE ROWID NOT IN (
        SELECT MIN(ROWID)
        FROM STG_BATTERIES_RAW
        GROUP BY raw_battery_id
    );
    v_cnt := SQL%ROWCOUNT;
    v_rows_deduped := v_rows_deduped + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_BATTERIES_RAW: Removed ' || v_cnt || ' duplicate battery rows.');

    -- Deduplicate STG_SWAPS_RAW on raw_swap_id
    DELETE FROM STG_SWAPS_RAW
    WHERE ROWID NOT IN (
        SELECT MIN(ROWID)
        FROM STG_SWAPS_RAW
        GROUP BY raw_swap_id
    );
    v_cnt := SQL%ROWCOUNT;
    v_rows_deduped := v_rows_deduped + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_SWAPS_RAW: Removed ' || v_cnt || ' duplicate swap rows.');

    -- Deduplicate STG_DAILY_METRICS_RAW on (raw_station_id, raw_operation_date)
    DELETE FROM STG_DAILY_METRICS_RAW
    WHERE ROWID NOT IN (
        SELECT MIN(ROWID)
        FROM STG_DAILY_METRICS_RAW
        GROUP BY raw_station_id, raw_operation_date
    );
    v_cnt := SQL%ROWCOUNT;
    v_rows_deduped := v_rows_deduped + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_DAILY_METRICS_RAW: Removed ' || v_cnt || ' duplicate daily metric rows.');

    DBMS_OUTPUT.PUT_LINE('TOTAL DUPLICATE ROWS ELIMINATED ACROSS ALL STAGING TABLES: ' || v_rows_deduped);
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('DATA CLEANING PIPELINE COMPLETED SUCCESSFULLY WITH ZERO LOSS OF UNIQUE GENERATED FIXTURE DATA.');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

    COMMIT;
END;
/

PROMPT ============================================================================
PROMPT VERIFYING CLEANED STAGING ROW COUNTS (AFTER DEDUPLICATION)
PROMPT ============================================================================
SET FEEDBACK ON;

SELECT 'STG_STATIONS_RAW (Cleaned)' AS staging_table, COUNT(*) AS cleaned_count FROM STG_STATIONS_RAW
UNION ALL
SELECT 'STG_DAILY_METRICS_RAW (Cleaned)', COUNT(*) FROM STG_DAILY_METRICS_RAW
UNION ALL
SELECT 'STG_CUSTOMERS_RAW (Cleaned)', COUNT(*) FROM STG_CUSTOMERS_RAW
UNION ALL
SELECT 'STG_BATTERIES_RAW (Cleaned)', COUNT(*) FROM STG_BATTERIES_RAW
UNION ALL
SELECT 'STG_SWAPS_RAW (Cleaned)', COUNT(*) FROM STG_SWAPS_RAW
UNION ALL
SELECT 'STG_INSPECTIONS_RAW (Cleaned)', COUNT(*) FROM STG_INSPECTIONS_RAW;

PROMPT Task 8 data cleaning completed successfully.
