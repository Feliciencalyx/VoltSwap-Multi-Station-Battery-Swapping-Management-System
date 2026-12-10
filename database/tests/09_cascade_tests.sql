/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/tests/09_cascade_tests.sql
  Description:  Task 4 - Demonstrates referential integrity actions:
                1. ON DELETE CASCADE  (fk_daily_metrics_stations)
                2. ON DELETE SET NULL (fk_batteries_stations)
                3. NO ACTION/RESTRICT (fk_swaps_customers / fk_swaps_stations)
============================================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;
SET FEEDBACK OFF;
SET LINESIZE 160;
SET PAGESIZE 50;

PROMPT ============================================================================
PROMPT STARTING TASK 4: REFERENTIAL INTEGRITY AND CASCADE TEST SUITE
PROMPT ============================================================================

-- -------------------------------------------------------------------------
-- DEMONSTRATION 1: ON DELETE CASCADE
-- Constraint: fk_daily_metrics_stations
-- Behavior: Deleting parent STATIONS row automatically purges child telemetry
-- -------------------------------------------------------------------------
PROMPT >>> DEMONSTRATION 1: ON DELETE CASCADE (fk_daily_metrics_stations)
DECLARE
    v_child_count_before NUMBER;
    v_child_count_after  NUMBER;
BEGIN
    -- 1. Insert temporary parent station
    INSERT INTO STATIONS (
        station_id, station_code, station_name, district, 
        total_bays, distance_to_hub_m, vulnerability_score, station_status
    ) VALUES (
        'STN_CAS_01', 'STN_CAS_01', 'Temporary Cascade Test Station', 'Gasabo',
        8, 1200, 0.350, 'ACTIVE'
    );

    -- 2. Insert temporary child daily metrics row
    INSERT INTO STATION_DAILY_METRICS (
        metric_id, station_id, operation_date, swap_throughput, 
        unique_batteries_swapped, customers_served, avg_swap_time_min, avg_soc_pct
    ) VALUES (
        999901, 'STN_CAS_01', DATE '2023-10-15', 25, 22, 20, 1.40, 15.0
    );

    SELECT COUNT(*) INTO v_child_count_before 
    FROM STATION_DAILY_METRICS 
    WHERE station_id = 'STN_CAS_01';
    
    DBMS_OUTPUT.PUT_LINE('  -> Step 1: Created parent station STN_CAS_01 and child metric row.');
    DBMS_OUTPUT.PUT_LINE('  -> Child count before parent deletion: ' || v_child_count_before);

    -- 3. Delete parent station
    DELETE FROM STATIONS WHERE station_id = 'STN_CAS_01';
    
    SELECT COUNT(*) INTO v_child_count_after 
    FROM STATION_DAILY_METRICS 
    WHERE station_id = 'STN_CAS_01';

    DBMS_OUTPUT.PUT_LINE('  -> Step 2: Executed: DELETE FROM STATIONS WHERE station_id = ''STN_CAS_01'';');
    DBMS_OUTPUT.PUT_LINE('  -> Child count after parent deletion:  ' || v_child_count_after);

    IF v_child_count_before = 1 AND v_child_count_after = 0 THEN
        DBMS_OUTPUT.PUT_LINE('[TEST PASSED] ON DELETE CASCADE successfully propagated to child rows.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('[TEST FAILED] Child row was not cascaded properly.');
    END IF;

    ROLLBACK;
END;
/

-- -------------------------------------------------------------------------
-- DEMONSTRATION 2: ON DELETE SET NULL
-- Constraint: fk_batteries_stations
-- Behavior: Deleting parent STATIONS row sets BATTERIES.current_station_id to NULL
-- -------------------------------------------------------------------------
PROMPT >>> DEMONSTRATION 2: ON DELETE SET NULL (fk_batteries_stations)
DECLARE
    v_stn_before VARCHAR2(20);
    v_stn_after  VARCHAR2(20);
BEGIN
    -- 1. Insert temporary parent station
    INSERT INTO STATIONS (
        station_id, station_code, station_name, district, 
        total_bays, distance_to_hub_m, vulnerability_score, station_status
    ) VALUES (
        'STN_SETNULL_01', 'STN_SETNULL_01', 'Decommission Test Hub', 'Kicukiro',
        6, 4500, 0.420, 'ACTIVE'
    );

    -- 2. Insert temporary battery assigned to this station
    INSERT INTO BATTERIES (
        battery_id, serial_number, model_id, current_station_id,
        current_soc_pct, health_status, total_swaps
    ) VALUES (
        'BAT_TEST_NULL', 'BAT-CAR-TEST-NULL', 'MOD_01', 'STN_SETNULL_01',
        98, 'CHARGED', 5
    );

    SELECT current_station_id INTO v_stn_before 
    FROM BATTERIES 
    WHERE battery_id = 'BAT_TEST_NULL';
    
    DBMS_OUTPUT.PUT_LINE('  -> Step 1: Created parent station STN_SETNULL_01 and assigned battery BAT_TEST_NULL.');
    DBMS_OUTPUT.PUT_LINE('  -> Battery assigned station before deletion: ' || v_stn_before);

    -- 3. Delete parent station
    DELETE FROM STATIONS WHERE station_id = 'STN_SETNULL_01';

    SELECT current_station_id INTO v_stn_after 
    FROM BATTERIES 
    WHERE battery_id = 'BAT_TEST_NULL';

    DBMS_OUTPUT.PUT_LINE('  -> Step 2: Executed: DELETE FROM STATIONS WHERE station_id = ''STN_SETNULL_01'';');
    DBMS_OUTPUT.PUT_LINE('  -> Battery assigned station after deletion:  ' || NVL(v_stn_after, 'NULL (Pack retained in transit/inventory)'));

    IF v_stn_before = 'STN_SETNULL_01' AND v_stn_after IS NULL THEN
        DBMS_OUTPUT.PUT_LINE('[TEST PASSED] ON DELETE SET NULL successfully set child FK to NULL.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('[TEST FAILED] FK was not set to NULL.');
    END IF;

    -- Cleanup test battery
    DELETE FROM BATTERIES WHERE battery_id = 'BAT_TEST_NULL';
    ROLLBACK;
END;
/

-- -------------------------------------------------------------------------
-- DEMONSTRATION 3: NO ACTION / RESTRICT (DEFAULT RULE)
-- Constraint: fk_swaps_customers / fk_swaps_stations
-- Behavior: Deleting parent row with existing child transactions raises ORA-02292
-- -------------------------------------------------------------------------
PROMPT >>> DEMONSTRATION 3: NO ACTION / RESTRICT (fk_swaps_customers)
DECLARE
    v_err NUMBER;
    v_msg VARCHAR2(500);
BEGIN
    DBMS_OUTPUT.PUT_LINE('  -> Attempting: DELETE FROM CUSTOMERS WHERE customer_id = ''CUST_1001'';');
    DELETE FROM CUSTOMERS WHERE customer_id = 'CUST_1001';
    DBMS_OUTPUT.PUT_LINE('[TEST FAILED] Customer with financial transaction history was deleted unexpectedly!');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_err := SQLCODE;
        v_msg := SQLERRM;
        IF v_err = -2292 THEN
            DBMS_OUTPUT.PUT_LINE('[TEST PASSED] ORA-02292 raised successfully (Delete blocked by NO ACTION).');
            DBMS_OUTPUT.PUT_LINE('  -> Child transaction history protected from accidental purge.');
            DBMS_OUTPUT.PUT_LINE('  -> Oracle Error Message: ' || v_msg);
        ELSE
            DBMS_OUTPUT.PUT_LINE('[UNEXPECTED ERROR] ' || v_msg);
        END IF;
        ROLLBACK;
END;
/

PROMPT ============================================================================
PROMPT Task 4 referential action demonstration completed successfully.
PROMPT ============================================================================
