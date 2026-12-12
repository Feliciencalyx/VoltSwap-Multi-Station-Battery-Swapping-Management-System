/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/performance/run_sql_trace.sql
  Description:  Phase VI Task 5 - Executes two distinct traced transactions
                (TX1: Single Swap DML Transaction vs TX2: Bulk Cycle Update +
                3,128-Row Window Function Analytics) with SQL Trace enabled
                (event 10046 level 8) for TKPROF comparison.
============================================================================
*/

-- Transaction 1: Single EV Car Battery Swap Transaction
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'VOLTSWAP_TX1_SINGLE';
ALTER SESSION SET EVENTS '10046 trace name context forever, level 8';
DECLARE
    v_ready_bat BATTERIES.battery_id%TYPE;
    v_low_bat   BATTERIES.battery_id%TYPE;
    v_tier      VARCHAR2(30) := 'COMMERCIAL_TAXI';
    v_swap_id   SWAP_TRANSACTIONS.swap_id%TYPE;
    v_fee       PAYMENTS.amount_rwf%TYPE;
BEGIN
    pkg_voltswap_security.set_test_date(DATE '2026-12-05');
    SELECT battery_id INTO v_ready_bat FROM BATTERIES WHERE current_station_id = 'BS007' AND health_status = 'CHARGED' AND current_soc_pct >= 90 AND ROWNUM = 1;
    SELECT battery_id INTO v_low_bat FROM BATTERIES WHERE health_status = 'PENDING_INSPECTION' AND ROWNUM = 1;
    prc_process_battery_swap('CUST_1001', 'BS007', v_low_bat, v_ready_bat, 'MTN_MOMO', 'Trace_Operator', v_tier, v_swap_id, v_fee);
    ROLLBACK;
    pkg_voltswap_security.clear_test_date;
END;
/
ALTER SESSION SET EVENTS '10046 trace name context off';

-- Transaction 2: Bulk Cycle Sync + 3,128-Row Multi-Station Analytics
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'VOLTSWAP_TX2_BULK';
ALTER SESSION SET EVENTS '10046 trace name context forever, level 8';
DECLARE
    v_cnt NUMBER := 0;
BEGIN
    pkg_voltswap_security.set_test_date(DATE '2026-12-05');
    pkg_voltswap_ops.batch_update_battery_cycles(1);
    FOR rec IN (
        SELECT s.district, s.station_id, SUM(m.swap_throughput) AS total_swaps,
               RANK() OVER (PARTITION BY s.district ORDER BY SUM(m.swap_throughput) DESC) AS dist_rank
        FROM STATIONS s
        JOIN STATION_DAILY_METRICS m ON s.station_id = m.station_id
        GROUP BY s.district, s.station_id
    ) LOOP
        v_cnt := v_cnt + 1;
    END LOOP;
    ROLLBACK;
    pkg_voltswap_security.clear_test_date;
END;
/
ALTER SESSION SET EVENTS '10046 trace name context off';
