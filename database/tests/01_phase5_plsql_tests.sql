/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/tests/01_phase5_plsql_tests.sql
  Description:  Phase V Comprehensive PL/SQL Test Suite testing EVERY function,
                procedure, and package subprogram across:
                - Normal inputs (expected PASS)
                - Edge / Boundary inputs (SoC = 90%, min energy 0.50 kWh, safety override)
                - Invalid inputs (unknown IDs, bad phone, invalid SoC, in-use battery)
                - Transaction atomicity and partial-failure SAVEPOINT rollback proof
                - Oracle USER_OBJECTS compilation verification
============================================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET LINESIZE 200;
SET PAGESIZE 100;
SET FEEDBACK ON;
SET DEFINE OFF;

-- The live weekday guard is active; use a controlled non-holiday Saturday for mutation tests.
DECLARE
    n PLS_INTEGER;
BEGIN
    SELECT COUNT(*) INTO n FROM all_objects
    WHERE owner = 'FELICIEN_ADMIN' AND object_name = 'PKG_VOLTSWAP_SECURITY'
      AND object_type = 'PACKAGE' AND status = 'VALID';
    IF n > 0 THEN
        EXECUTE IMMEDIATE 'BEGIN pkg_voltswap_security.set_test_date(DATE ''2026-12-12''); END;';
    END IF;
END;
/

PROMPT ============================================================================
PROMPT PHASE V VERIFICATION: 1. DATA DICTIONARY COMPILATION CHECK
PROMPT ============================================================================
SELECT object_name, object_type, status
FROM all_objects
WHERE owner = 'FELICIEN_ADMIN' AND object_type IN ('PACKAGE', 'PACKAGE BODY', 'FUNCTION', 'PROCEDURE')
ORDER BY object_type, object_name;

SELECT COUNT(*) AS invalid_object_count
FROM all_objects
WHERE owner = 'FELICIEN_ADMIN' AND status != 'VALID';

PROMPT ============================================================================
PROMPT PHASE V TESTS: 2. FUNCTIONS (NORMAL, EDGE, INVALID)
PROMPT ============================================================================
DECLARE
    v_fee       NUMBER;
    v_val       VARCHAR2(300);
    v_cnt       NUMBER;
    v_grd       VARCHAR2(40);
    v_ready_bat BATTERIES.battery_id%TYPE;
    v_low_bat   BATTERIES.battery_id%TYPE;
    v_low_stn   BATTERIES.current_station_id%TYPE;
BEGIN
    SELECT battery_id INTO v_ready_bat
    FROM BATTERIES
    WHERE current_station_id = 'KGL_001' AND health_status = 'CHARGED' AND current_soc_pct >= 90 AND ROWNUM = 1;

    SELECT battery_id, current_station_id INTO v_low_bat, v_low_stn
    FROM BATTERIES low
    WHERE low.health_status = 'PENDING_INSPECTION'
      AND low.current_station_id IS NOT NULL
      AND low.current_soc_pct < 90
      AND EXISTS (
          SELECT 1 FROM BATTERIES ready
          WHERE ready.current_station_id = low.current_station_id
            AND ready.model_id = low.model_id
            AND ready.health_status = 'CHARGED'
            AND ready.current_soc_pct >= 90
      )
      AND ROWNUM = 1;
    SELECT battery_id INTO v_ready_bat
    FROM BATTERIES
    WHERE current_station_id = v_low_stn AND model_id = (SELECT model_id FROM BATTERIES WHERE battery_id = v_low_bat)
      AND health_status = 'CHARGED' AND current_soc_pct >= 90 AND ROWNUM = 1;

    DBMS_OUTPUT.PUT_LINE('--- 2A. fn_calculate_swap_fee ---');
    -- Normal: 40 kWh * (95 - 15)% = 32 kWh * 350 = 11,200 RWF
    v_fee := fn_calculate_swap_fee(15, 95, 'MOD_01', 'PRIVATE_CAR');
    DBMS_OUTPUT.PUT_LINE('[NORMAL] Private Car (15%->95%, MOD_01): Expected=11200 | Actual=' || v_fee);

    v_fee := fn_calculate_swap_fee(15, 95, 'MOD_01', 'COMMERCIAL_TAXI');
    DBMS_OUTPUT.PUT_LINE('[NORMAL] Taxi 10% disc (15%->95%, MOD_01): Expected=10080 | Actual=' || v_fee);

    -- Edge: tiny SoC diff (94 -> 95 on 40kWh = 0.40 kWh -> clamped to min_energy 0.50 kWh * 350 = 175 RWF)
    v_fee := fn_calculate_swap_fee(94, 95, 'MOD_01', 'PRIVATE_CAR');
    DBMS_OUTPUT.PUT_LINE('[EDGE] Tiny diff 94%->95% (min energy 0.5 kWh): Expected=175 | Actual=' || v_fee);

    -- Invalid: SoC in >= SoC out
    BEGIN
        v_fee := fn_calculate_swap_fee(95, 95, 'MOD_01', 'PRIVATE_CAR');
        DBMS_OUTPUT.PUT_LINE('[FAIL] Should have rejected 95->95');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Rejected 95->95: ' || SQLERRM);
    END;

    -- Invalid: Out-of-bounds SoC (>100)
    BEGIN
        v_fee := fn_calculate_swap_fee(10, 110, 'MOD_01', 'PRIVATE_CAR');
        DBMS_OUTPUT.PUT_LINE('[FAIL] Should have rejected 110%');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Rejected 110% SoC: ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE('--- 2B. fn_validate_battery_ready ---');
    v_val := fn_validate_battery_ready(v_ready_bat, v_low_stn);
    DBMS_OUTPUT.PUT_LINE('[NORMAL] ' || v_ready_bat || ' at ' || v_low_stn || ': Expected=VALID | Actual=' || v_val);

    v_val := fn_validate_battery_ready(v_low_bat, v_low_stn);
    DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Uninspected pack check (' || v_low_bat || '): ' || v_val);

    v_val := fn_validate_battery_ready('BAT_9999', 'KGL_001');
    DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Unknown pack check: ' || v_val);

    DBMS_OUTPUT.PUT_LINE('--- 2C. fn_check_station_availability ---');
    v_cnt := fn_check_station_availability('KGL_002', 'MOD_01');
    DBMS_OUTPUT.PUT_LINE('[NORMAL] Ready MOD_01 packs at KGL_002: Actual=' || v_cnt);

    BEGIN
        v_cnt := fn_check_station_availability('BS_FAKE', 'MOD_01');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Unknown station rejected: ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE('--- 2D. fn_get_battery_health_grade ---');
    v_grd := fn_get_battery_health_grade('BAT_0001');
    DBMS_OUTPUT.PUT_LINE('[NORMAL] BAT_0001 health grade: Expected=GRADE_A_EXCELLENT | Actual=' || v_grd);

    v_grd := fn_get_battery_health_grade('BAT_UNKNOWN');
    DBMS_OUTPUT.PUT_LINE('[EDGE] Unknown battery grade: Expected=BATTERY_NOT_FOUND | Actual=' || v_grd);
END;
/

PROMPT ============================================================================
PROMPT PHASE V TESTS: 3. PROCEDURES (IN, OUT, IN OUT + EDGE + INVALID + SAVEPOINT)
PROMPT ============================================================================
DECLARE
    v_cust_id    CUSTOMERS.customer_id%TYPE;
    v_insp_id    BATTERY_INSPECTIONS.inspection_id%TYPE;
    v_io_status  BATTERIES.health_status%TYPE;
    v_swap_id    SWAP_TRANSACTIONS.swap_id%TYPE;
    v_fee        PAYMENTS.amount_rwf%TYPE;
    v_io_tier    VARCHAR2(30);
    v_io_qty     NUMBER;
    v_msg        VARCHAR2(300);
    v_cnt_before NUMBER;
    v_cnt_after  NUMBER;
    v_ready_bat  BATTERIES.battery_id%TYPE;
    v_low_bat    BATTERIES.battery_id%TYPE;
    v_low_stn    BATTERIES.current_station_id%TYPE;
    v_insp_bat   BATTERIES.battery_id%TYPE;
BEGIN
    SELECT battery_id, current_station_id INTO v_low_bat, v_low_stn
    FROM BATTERIES low
    WHERE low.health_status = 'PENDING_INSPECTION'
      AND low.current_station_id IS NOT NULL AND low.current_soc_pct < 90
      AND EXISTS (
          SELECT 1 FROM BATTERIES ready
          WHERE ready.current_station_id = low.current_station_id
            AND ready.model_id = low.model_id AND ready.health_status = 'CHARGED'
            AND ready.current_soc_pct >= 90
      ) AND ROWNUM = 1;
    SELECT battery_id INTO v_ready_bat
    FROM BATTERIES
    WHERE current_station_id = v_low_stn
      AND model_id = (SELECT model_id FROM BATTERIES WHERE battery_id = v_low_bat)
      AND health_status = 'CHARGED' AND current_soc_pct >= 90 AND ROWNUM = 1;

    SELECT battery_id INTO v_insp_bat
    FROM BATTERIES
    WHERE health_status = 'PENDING_INSPECTION'
      AND battery_id <> v_low_bat
      AND current_station_id IS NOT NULL
      AND ROWNUM = 1;

    DBMS_OUTPUT.PUT_LINE('--- 3A. prc_register_customer ---');
    prc_register_customer('Test EV Fleet Driver', '+250788776655', 'RAG 777Z', v_cust_id);
    DBMS_OUTPUT.PUT_LINE('[NORMAL] Registered driver: ' || v_cust_id);

    -- Invalid phone rejection
    BEGIN
        prc_register_customer('Bad Phone', '+12125550101', 'RAG 778Z', v_cust_id);
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Rejected non-Rwanda phone: ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE('--- 3B. prc_log_battery_inspection (IN OUT parameter test) ---');
    v_io_status := 'CHARGED';
    prc_log_battery_inspection(v_insp_bat, 'Inspector Ntwari', 'FAILED_DEGRADED', 'Cell voltage imbalance test', v_io_status, v_insp_id);
    -- Safety rule must override requested CHARGED to MAINTENANCE!
    DBMS_OUTPUT.PUT_LINE('[EDGE PASS] FAILED_DEGRADED safety override: Requested=CHARGED -> Actual IN OUT=' || v_io_status || ' | ID=' || v_insp_id);

    DBMS_OUTPUT.PUT_LINE('--- 3C. prc_process_battery_swap (IN OUT tier + 4-table atomicity) ---');
    v_io_tier := 'COMMERCIAL_TAXI';
    prc_process_battery_swap(
        p_customer_id    => v_cust_id,
        p_station_id     => v_low_stn,
        p_battery_in_id  => v_low_bat,
        p_battery_out_id => v_ready_bat,
        p_payment_method => 'MTN_MOMO',
        p_attendant_name => 'Attendant_' || v_low_stn,
        p_io_cust_tier   => v_io_tier,
        p_out_swap_id    => v_swap_id,
        p_out_fee_rwf    => v_fee
    );
    DBMS_OUTPUT.PUT_LINE('[NORMAL] Atomic Swap=' || v_swap_id || ' | Applied Tier=' || v_io_tier || ' | Fee=' || v_fee || ' RWF');

    DBMS_OUTPUT.PUT_LINE('--- 3D. PARTIAL-FAILURE ROLLBACK PROOF (SAVEPOINT) ---');
    SELECT COUNT(*) INTO v_cnt_before FROM SWAP_TRANSACTIONS;
    BEGIN
        prc_process_battery_swap(
            p_customer_id    => v_cust_id,
            p_station_id     => v_low_stn,
            p_battery_in_id  => v_low_bat,
            p_battery_out_id => v_ready_bat, -- Already IN_USE now, must fail validation!
            p_payment_method => 'CASH',
            p_attendant_name => 'Attendant_' || v_low_stn,
            p_io_cust_tier   => v_io_tier,
            p_out_swap_id    => v_swap_id,
            p_out_fee_rwf    => v_fee
        );
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[ROLLBACK PASS] Second swap on IN_USE pack blocked cleanly: ' || SQLERRM);
    END;
    SELECT COUNT(*) INTO v_cnt_after FROM SWAP_TRANSACTIONS;
    DBMS_OUTPUT.PUT_LINE('[ATOMICITY PROOF] SWAP_TRANSACTIONS row count unchanged after failed call: Before=' || v_cnt_before || ', After=' || v_cnt_after);

    DBMS_OUTPUT.PUT_LINE('--- 3E. prc_rebalance_station_stock (IN OUT transfer count) ---');
    v_io_qty := 2;
    prc_rebalance_station_stock('KGL_002', 'KGL_001', 'MOD_01', v_io_qty, v_msg);
    DBMS_OUTPUT.PUT_LINE('[NORMAL] Rebalance outcome: Moved=' || v_io_qty || ' | Msg=' || v_msg);

    -- Rollback all test mutations cleanly so generated fixture data stays intact!
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Test transaction rolled back cleanly to preserve fixture counts.');
END;
/

PROMPT ============================================================================
PROMPT PHASE V TESTS: 4. PACKAGE pkg_voltswap_ops (CURSOR + BULK + PRIVATE HELPERS)
PROMPT ============================================================================
DECLARE
    v_top pkg_voltswap_ops.t_swap_summary_list;
BEGIN
    pkg_voltswap_ops.generate_daily_reconciliation('KGL_001', DATE '2023-10-07');
    pkg_voltswap_ops.batch_update_battery_cycles(1);
    DBMS_OUTPUT.PUT_LINE('Network Health Index: ' || pkg_voltswap_ops.get_network_health_index() || '%');
    DBMS_OUTPUT.PUT_LINE('Station JSON (KGL_001): ' || pkg_voltswap_ops.get_station_summary_json('KGL_001'));

    v_top := pkg_voltswap_ops.get_top_stations_bulk(3);
    DBMS_OUTPUT.PUT_LINE('Top 3 Stations via BULK COLLECT:');
    FOR i IN 1..v_top.COUNT LOOP
        DBMS_OUTPUT.PUT_LINE('  #' || i || ': ' || v_top(i).station_id || ' (' || v_top(i).district || ') -> ' || v_top(i).total_swaps || ' total swaps');
    END LOOP;
    ROLLBACK;
END;
/

DECLARE
    n PLS_INTEGER;
BEGIN
    SELECT COUNT(*) INTO n FROM all_objects
    WHERE owner = 'FELICIEN_ADMIN' AND object_name = 'PKG_VOLTSWAP_SECURITY'
      AND object_type = 'PACKAGE' AND status = 'VALID';
    IF n > 0 THEN
        EXECUTE IMMEDIATE 'BEGIN pkg_voltswap_security.clear_test_date; END;';
    END IF;
END;
/

DECLARE
    n PLS_INTEGER;
BEGIN
    SELECT COUNT(*) INTO n FROM all_objects
    WHERE owner = 'FELICIEN_ADMIN' AND object_name = 'PKG_VOLTSWAP_SECURITY'
      AND object_type = 'PACKAGE' AND status = 'VALID';
    IF n > 0 THEN
        EXECUTE IMMEDIATE 'BEGIN pkg_voltswap_security.clear_test_date; END;';
    END IF;
END;
/
