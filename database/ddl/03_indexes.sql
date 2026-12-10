/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/ddl/03_indexes.sql
  Description:  Creates B-tree, composite, and function-based indexes on all
                foreign keys and search columns in tablespace voltswap_idx.
                Includes 1-line justifications and execution plan demonstration.
============================================================================
*/

SET ECHO ON;
SET FEEDBACK ON;
SET DEFINE OFF;

WHENEVER SQLERROR CONTINUE;
DROP INDEX idx_daily_metrics_station_id;
DROP INDEX idx_disruptions_station_id;
DROP INDEX idx_batteries_model_id;
DROP INDEX idx_batteries_station_id;
DROP INDEX idx_swaps_customer_id;
DROP INDEX idx_swaps_station_id;
DROP INDEX idx_swaps_battery_in_id;
DROP INDEX idx_swaps_battery_out_id;
DROP INDEX idx_payments_time;
DROP INDEX idx_inspections_battery_id;
DROP INDEX idx_daily_metrics_date;
DROP INDEX idx_swaps_swap_time;
DROP INDEX idx_swaps_stn_time;
DROP INDEX idx_cust_upper_plate;
WHENEVER SQLERROR EXIT SQL.SQLCODE;

PROMPT ============================================================================
PROMPT 1. INDEXING ALL FOREIGN KEYS (Stored in TABLESPACE voltswap_idx)
PROMPT ============================================================================

-- Justification: Indexes FK to prevent full-table locks during station cascades and accelerates per-station telemetry joins.
CREATE INDEX idx_daily_metrics_station_id 
    ON STATION_DAILY_METRICS(station_id) 
    TABLESPACE voltswap_idx;

-- Justification: Indexes FK to optimize join performance between station outage logs and master hub profiles.
CREATE INDEX idx_disruptions_station_id 
    ON STATION_DISRUPTIONS(station_id) 
    TABLESPACE voltswap_idx;

-- Justification: Indexes FK for instant lookup of car packs matching a vehicle's battery specification.
CREATE INDEX idx_batteries_model_id 
    ON BATTERIES(model_id) 
    TABLESPACE voltswap_idx;

-- Justification: Indexes FK to rapidly retrieve available ready stock at a specific drive-in station.
CREATE INDEX idx_batteries_station_id 
    ON BATTERIES(current_station_id) 
    TABLESPACE voltswap_idx;

-- Justification: Indexes FK to accelerate driver swap history lookups and prevent table lockouts.
CREATE INDEX idx_swaps_customer_id 
    ON SWAP_TRANSACTIONS(customer_id) 
    TABLESPACE voltswap_idx;

-- Justification: Indexes FK to optimize station daily reconciliation and throughput aggregations.
CREATE INDEX idx_swaps_station_id 
    ON SWAP_TRANSACTIONS(station_id) 
    TABLESPACE voltswap_idx;

-- Justification: Indexes FK to quickly trace returned battery swap records.
CREATE INDEX idx_swaps_battery_in_id 
    ON SWAP_TRANSACTIONS(battery_in_id) 
    TABLESPACE voltswap_idx;

-- Justification: Indexes FK to quickly trace issued battery swap records.
CREATE INDEX idx_swaps_battery_out_id 
    ON SWAP_TRANSACTIONS(battery_out_id) 
    TABLESPACE voltswap_idx;

-- Justification: Indexes FK and unique key to optimize 1:1 join between swaps and payment receipts.
-- Stored in voltswap_idx (enforced via unique index idx_payments_swap_id created in 02_constraints.sql).
-- Additionally, index payment_time for financial period auditing:
CREATE INDEX idx_payments_time 
    ON PAYMENTS(payment_time) 
    TABLESPACE voltswap_idx;

-- Justification: Indexes FK to rapidly pull multi-test safety history for a specific automotive pack.
CREATE INDEX idx_inspections_battery_id 
    ON BATTERY_INSPECTIONS(battery_id) 
    TABLESPACE voltswap_idx;

PROMPT ============================================================================
PROMPT 2. INDEXING FREQUENTLY SEARCHED / FILTERED COLUMNS (WHERE & ORDER BY)
PROMPT ============================================================================

-- Justification: Optimizes date range filters and chronological sorting across 3,128 daily observation records.
CREATE INDEX idx_daily_metrics_date 
    ON STATION_DAILY_METRICS(operation_date) 
    TABLESPACE voltswap_idx;

-- Justification: Speeds up timestamp sorting and period revenue summaries for swap transactions.
CREATE INDEX idx_swaps_swap_time 
    ON SWAP_TRANSACTIONS(swap_time) 
    TABLESPACE voltswap_idx;

PROMPT ============================================================================
PROMPT 3. EXECUTION PLAN BEFORE VS AFTER ADDING INDEXES (TASK 5 REQUIREMENT)
PROMPT ============================================================================
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT >>> 3A. BEFORE COMPOSITE INDEX (Full Table Scan on SWAP_TRANSACTIONS):
EXPLAIN PLAN FOR
SELECT swap_id, customer_id, energy_consumed_kwh, swap_time
FROM SWAP_TRANSACTIONS
WHERE station_id = 'KGL_001'
  AND swap_time >= TIMESTAMP '2023-10-01 00:00:00';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT >>> 3B. BEFORE FUNCTION-BASED INDEX (Full Table Scan on CUSTOMERS):
EXPLAIN PLAN FOR
SELECT customer_id, customer_name, customer_phone, vehicle_plate
FROM CUSTOMERS
WHERE UPPER(TRIM(vehicle_plate)) = 'RAA 101C';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT ============================================================================
PROMPT 4. COMPOSITE INDEX (Mandatory Task 5 Requirement)
PROMPT ============================================================================

-- Justification: Optimizes simultaneous filtering by station location and chronological sorting for daily bay reports.
CREATE INDEX idx_swaps_stn_time 
    ON SWAP_TRANSACTIONS(station_id, swap_time) 
    TABLESPACE voltswap_idx;

PROMPT ============================================================================
PROMPT 5. FUNCTION-BASED INDEX (Mandatory Task 5 Requirement)
PROMPT ============================================================================

-- Justification: Guarantees high-speed case-insensitive plate searches during drive-in bay check-in.
CREATE INDEX idx_cust_upper_plate 
    ON CUSTOMERS(UPPER(TRIM(vehicle_plate))) 
    TABLESPACE voltswap_idx;

PROMPT ============================================================================
PROMPT 6. EXECUTION PLAN AFTER ADDING INDEXES (TASK 5 COMPARISON)
PROMPT ============================================================================

PROMPT >>> 6A. AFTER COMPOSITE INDEX (Index Range Scan via idx_swaps_stn_time):
EXPLAIN PLAN FOR
SELECT swap_id, customer_id, energy_consumed_kwh, swap_time
FROM SWAP_TRANSACTIONS
WHERE station_id = 'KGL_001'
  AND swap_time >= TIMESTAMP '2023-10-01 00:00:00';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT >>> 6B. AFTER FUNCTION-BASED INDEX (Index Range Scan via idx_cust_upper_plate):
EXPLAIN PLAN FOR
SELECT customer_id, customer_name, customer_phone, vehicle_plate
FROM CUSTOMERS
WHERE UPPER(TRIM(vehicle_plate)) = 'RAA 101C';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

PROMPT Index creation and execution plan comparisons completed.
