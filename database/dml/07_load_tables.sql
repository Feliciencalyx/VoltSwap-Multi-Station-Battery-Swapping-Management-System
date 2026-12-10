/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/dml/07_load_tables.sql
  Description:  Task 9 - Populates all 9 production 3NF tables from the cleaned
                staging data, strictly enforcing parent-first, child-after
                referential order so every foreign key resolves without error:
                1. STATIONS (Parent)
                2. BATTERY_MODELS (Parent Reference)
                3. CUSTOMERS (Parent)
                4. STATION_DISRUPTIONS (Child of STATIONS)
                5. STATION_DAILY_METRICS (Child of STATIONS)
                6. BATTERIES (Child of BATTERY_MODELS and STATIONS)
                7. SWAP_TRANSACTIONS (Child of CUSTOMERS, STATIONS, BATTERIES)
                8. PAYMENTS (Child of SWAP_TRANSACTIONS)
                9. BATTERY_INSPECTIONS (Child of BATTERIES)
============================================================================
*/

SET ECHO ON;
SET DEFINE OFF;
SET FEEDBACK ON;

PROMPT ============================================================================
PROMPT TASK 9: LOADING CLEAN DATA FROM STAGING INTO PRODUCTION 3NF TABLES
PROMPT ============================================================================

-- Clean existing data in child-then-parent sequence for idempotent re-execution
DELETE FROM BATTERY_INSPECTIONS;
DELETE FROM PAYMENTS;
DELETE FROM SWAP_TRANSACTIONS;
DELETE FROM BATTERIES;
DELETE FROM STATION_DAILY_METRICS;
DELETE FROM STATION_DISRUPTIONS;
DELETE FROM CUSTOMERS;
DELETE FROM BATTERY_MODELS;
DELETE FROM STATIONS;
COMMIT;

-- Country reference data: Rwanda seed plus neighboring markets for international expansion.
INSERT INTO COUNTRIES VALUES ('RW', 'Rwanda', 'RWF', '+250');
INSERT INTO COUNTRIES VALUES ('BI', 'Burundi', 'BIF', '+257');
INSERT INTO COUNTRIES VALUES ('CD', 'Democratic Republic of the Congo', 'CDF', '+243');
INSERT INTO COUNTRIES VALUES ('KE', 'Kenya', 'KES', '+254');
INSERT INTO COUNTRIES VALUES ('TZ', 'Tanzania', 'TZS', '+255');
INSERT INTO COUNTRIES VALUES ('UG', 'Uganda', 'UGX', '+256');
COMMIT;

-- Step 9.1: Load Parent Table: STATIONS (from STG_STATIONS_RAW)
PROMPT 1. Loading STATIONS (Parent)...
INSERT INTO STATIONS (
    station_id,
    station_code,
    station_name,
    country_code,
    admin_region,
    district,
    total_bays,
    distance_to_hub_m,
    vulnerability_score,
    station_status
)
SELECT 
    raw_station_id,
    raw_station_code,
    raw_station_name,
    'RW',
    'Kigali City',
    raw_district,
    ROUND(TO_NUMBER(raw_total_bays)),
    ROUND(TO_NUMBER(raw_distance_to_hub_m)),
    ROUND(TO_NUMBER(raw_vulnerability_score), 3),
    raw_station_status
FROM STG_STATIONS_RAW;

-- Step 9.2: Load Parent Reference Table: BATTERY_MODELS (Automotive EV Packs)
PROMPT 2. Loading BATTERY_MODELS (Parent Reference)...
INSERT INTO BATTERY_MODELS (model_id, model_name, capacity_kwh, nominal_voltage, rated_cycles)
VALUES ('MOD_01', 'VoltCar-40kWh', 40.00, '400V', 1500);

INSERT INTO BATTERY_MODELS (model_id, model_name, capacity_kwh, nominal_voltage, rated_cycles)
VALUES ('MOD_02', 'VoltCar-60kWh', 60.00, '400V', 2000);

INSERT INTO BATTERY_MODELS (model_id, model_name, capacity_kwh, nominal_voltage, rated_cycles)
VALUES ('MOD_03', 'VoltCar-85kWh', 85.00, '800V', 2200);

-- Step 9.3: Load Parent Table: CUSTOMERS (from STG_CUSTOMERS_RAW)
PROMPT 3. Loading CUSTOMERS (Parent)...
INSERT INTO CUSTOMERS (
    customer_id,
    customer_name,
    customer_phone,
    vehicle_plate,
    registration_date,
    account_status
)
SELECT 
    raw_customer_id,
    raw_customer_name,
    raw_customer_phone,
    raw_vehicle_plate,
    TO_DATE(raw_registration_date, 'YYYY-MM-DD'),
    raw_account_status
FROM STG_CUSTOMERS_RAW;

-- Step 9.4: Load Child Table: STATION_DISRUPTIONS (Parent: STATIONS)
PROMPT 4. Loading STATION_DISRUPTIONS (Child of STATIONS)...
INSERT INTO STATION_DISRUPTIONS VALUES (4, 'KGL_004', '2026-09', 2, 'Generated VoltSwap demonstration outage record');
INSERT INTO STATION_DISRUPTIONS VALUES (8, 'KGL_008', '2026-09', 3, 'Generated VoltSwap demonstration outage record');
INSERT INTO STATION_DISRUPTIONS VALUES (12, 'KGL_012', '2026-09', 1, 'Generated VoltSwap demonstration outage record');
INSERT INTO STATION_DISRUPTIONS VALUES (16, 'KGL_016', '2026-09', 2, 'Generated VoltSwap demonstration outage record');
INSERT INTO STATION_DISRUPTIONS VALUES (20, 'KGL_020', '2026-09', 3, 'Generated VoltSwap demonstration outage record');
INSERT INTO STATION_DISRUPTIONS VALUES (24, 'KGL_024', '2026-09', 1, 'Generated VoltSwap demonstration outage record');
INSERT INTO STATION_DISRUPTIONS VALUES (28, 'KGL_028', '2026-09', 2, 'Generated VoltSwap demonstration outage record');
INSERT INTO STATION_DISRUPTIONS VALUES (32, 'KGL_032', '2026-09', 3, 'Generated VoltSwap demonstration outage record');

-- Step 9.5: Load Child Table: STATION_DAILY_METRICS (Parent: STATIONS, from STG_DAILY_METRICS_RAW)
PROMPT 5. Loading STATION_DAILY_METRICS (Child of STATIONS)...
INSERT INTO STATION_DAILY_METRICS (
    metric_id,
    station_id,
    operation_date,
    swap_throughput,
    unique_batteries_swapped,
    customers_served,
    avg_swap_time_min,
    avg_soc_pct
)
SELECT 
    TO_NUMBER(raw_metric_id),
    raw_station_id,
    TO_DATE(raw_operation_date, 'YYYY-MM-DD'),
    ROUND(TO_NUMBER(raw_swap_throughput)),
    ROUND(TO_NUMBER(raw_unique_batteries)),
    ROUND(TO_NUMBER(raw_customers_served)),
    ROUND(TO_NUMBER(raw_avg_swap_time_min), 2),
    ROUND(TO_NUMBER(raw_avg_soc_pct), 1)
FROM STG_DAILY_METRICS_RAW;

-- Step 9.6: Load Child Table: BATTERIES (Parents: BATTERY_MODELS, STATIONS)
PROMPT 6. Loading BATTERIES (Child of BATTERY_MODELS & STATIONS)...
INSERT INTO BATTERIES (
    battery_id,
    serial_number,
    model_id,
    current_station_id,
    current_soc_pct,
    health_status,
    total_swaps
)
SELECT 
    raw_battery_id,
    raw_serial_number,
    raw_model_id,
    raw_current_station_id,
    TO_NUMBER(raw_current_soc_pct),
    raw_health_status,
    TO_NUMBER(raw_total_swaps)
FROM STG_BATTERIES_RAW;

-- Step 9.7: Load Child Table: SWAP_TRANSACTIONS (Parents: CUSTOMERS, STATIONS, BATTERIES)
PROMPT 7. Loading SWAP_TRANSACTIONS (Child of CUSTOMERS, STATIONS, BATTERIES)...
INSERT INTO SWAP_TRANSACTIONS (
    swap_id,
    customer_id,
    station_id,
    battery_in_id,
    battery_out_id,
    returned_soc_pct,
    issued_soc_pct,
    energy_consumed_kwh,
    swap_time,
    attendant_name
)
SELECT 
    raw_swap_id,
    raw_customer_id,
    raw_station_id,
    raw_battery_in_id,
    raw_battery_out_id,
    TO_NUMBER(raw_returned_soc_pct),
    TO_NUMBER(raw_issued_soc_pct),
    TO_NUMBER(raw_energy_consumed_kwh),
    TO_TIMESTAMP(raw_swap_time, 'YYYY-MM-DD HH24:MI:SS'),
    raw_attendant_name
FROM STG_SWAPS_RAW;

-- Step 9.8: Load Child Table: PAYMENTS (Parent: SWAP_TRANSACTIONS)
PROMPT 8. Loading PAYMENTS (Child of SWAP_TRANSACTIONS)...
INSERT INTO PAYMENTS (
    payment_id,
    swap_id,
    amount_rwf,
    payment_method,
    payment_status,
    payment_time
)
SELECT 
    'PAY_' || SUBSTR(raw_swap_id, 5),
    raw_swap_id,
    TO_NUMBER(raw_amount_rwf),
    raw_payment_method,
    raw_payment_status,
    TO_TIMESTAMP(raw_swap_time, 'YYYY-MM-DD HH24:MI:SS')
FROM STG_SWAPS_RAW;

-- Step 9.9: Load Child Table: BATTERY_INSPECTIONS (Parent: BATTERIES)
PROMPT 9. Loading BATTERY_INSPECTIONS (Child of BATTERIES)...
INSERT INTO BATTERY_INSPECTIONS (
    inspection_id,
    battery_id,
    inspector_name,
    inspection_date,
    physical_result,
    remarks
)
SELECT 
    raw_inspection_id,
    raw_battery_id,
    raw_inspector_name,
    TO_TIMESTAMP(raw_inspection_date, 'YYYY-MM-DD HH24:MI:SS'),
    raw_physical_result,
    raw_remarks
FROM STG_INSPECTIONS_RAW;

COMMIT;

PROMPT ============================================================================
PROMPT VERIFYING ROW COUNTS ACROSS ALL 9 3NF TABLES (TASK 9 COMPLETE)
PROMPT ============================================================================
SET LINESIZE 120;
SET PAGESIZE 50;
COLUMN table_name FORMAT A25;
COLUMN row_count FORMAT 999,999;

SELECT 'STATIONS' AS table_name, COUNT(*) AS row_count FROM STATIONS
UNION ALL
SELECT 'BATTERY_MODELS', COUNT(*) FROM BATTERY_MODELS
UNION ALL
SELECT 'CUSTOMERS', COUNT(*) FROM CUSTOMERS
UNION ALL
SELECT 'STATION_DISRUPTIONS', COUNT(*) FROM STATION_DISRUPTIONS
UNION ALL
SELECT 'STATION_DAILY_METRICS', COUNT(*) FROM STATION_DAILY_METRICS
UNION ALL
SELECT 'BATTERIES', COUNT(*) FROM BATTERIES
UNION ALL
SELECT 'SWAP_TRANSACTIONS', COUNT(*) FROM SWAP_TRANSACTIONS
UNION ALL
SELECT 'PAYMENTS', COUNT(*) FROM PAYMENTS
UNION ALL
SELECT 'BATTERY_INSPECTIONS', COUNT(*) FROM BATTERY_INSPECTIONS;

PROMPT Task 9 data migration to 3NF production tables completed successfully.
