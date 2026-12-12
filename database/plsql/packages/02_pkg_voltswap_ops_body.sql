/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/packages/02_pkg_voltswap_ops_body.sql
  Description:  Package body for pkg_voltswap_ops implementing private helpers
                (hidden from external callers), explicit cursor FETCH loop,
                BULK COLLECT + FORALL cycle recalculation, and exception safety.
============================================================================
*/

CREATE OR REPLACE PACKAGE BODY pkg_voltswap_ops IS

    -- ----------------------------------------------------------------------
    -- Public Cursor Implementation
    -- ----------------------------------------------------------------------
    CURSOR cur_station_swaps (
        p_station_id  STATIONS.station_id%TYPE,
        p_target_date DATE
    ) RETURN SWAP_TRANSACTIONS%ROWTYPE IS
        SELECT *
        FROM SWAP_TRANSACTIONS
        WHERE station_id = UPPER(TRIM(p_station_id))
          AND TRUNC(swap_time) = TRUNC(p_target_date)
        ORDER BY swap_time ASC;

    -- ----------------------------------------------------------------------
    -- PRIVATE HELPER 1 (Hidden from outside users): priv_assert_station_exists
    -- Validates station existence and returns descriptive hub name
    -- ----------------------------------------------------------------------
    FUNCTION priv_assert_station_exists (
        p_station_id IN STATIONS.station_id%TYPE
    ) RETURN STATIONS.station_name%TYPE IS
        v_station_name STATIONS.station_name%TYPE;
    BEGIN
        SELECT station_name
        INTO v_station_name
        FROM STATIONS
        WHERE station_id = UPPER(TRIM(p_station_id));

        RETURN v_station_name;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20045, 'Station "' || p_station_id || '" does not exist.');
    END priv_assert_station_exists;

    -- ----------------------------------------------------------------------
    -- PRIVATE HELPER 2 (Hidden from outside users): priv_format_rwf
    -- Uniform RWF currency formatting helper used across reports
    -- ----------------------------------------------------------------------
    FUNCTION priv_format_rwf (
        p_amount IN NUMBER
    ) RETURN VARCHAR2 IS
    BEGIN
        RETURN TRIM(TO_CHAR(NVL(p_amount, 0), '999,999,990')) || ' RWF';
    END priv_format_rwf;

    -- ----------------------------------------------------------------------
    -- Procedure: generate_daily_reconciliation
    -- Uses explicit cursor OPEN / FETCH / CLOSE with %ROWTYPE and private helpers
    -- ----------------------------------------------------------------------
    PROCEDURE generate_daily_reconciliation (
        p_station_id  IN STATIONS.station_id%TYPE,
        p_target_date IN DATE DEFAULT TRUNC(SYSDATE)
    ) IS
        v_swap_row       cur_station_swaps%ROWTYPE;
        v_station_name   STATIONS.station_name%TYPE;
        v_count          NUMBER := 0;
        v_total_energy   NUMBER(10,2) := 0;
        v_total_revenue  NUMBER(14,2) := 0;
        v_payment_amount PAYMENTS.amount_rwf%TYPE;
    BEGIN
        v_station_name := priv_assert_station_exists(p_station_id);

        DBMS_OUTPUT.PUT_LINE('================================================================');
        DBMS_OUTPUT.PUT_LINE('VOLTSWAP DAILY STATION RECONCILIATION REPORT');
        DBMS_OUTPUT.PUT_LINE('Station: ' || v_station_name || ' (' || UPPER(TRIM(p_station_id)) || ')');
        DBMS_OUTPUT.PUT_LINE('Date:    ' || TO_CHAR(p_target_date, 'YYYY-MM-DD'));
        DBMS_OUTPUT.PUT_LINE('================================================================');

        OPEN cur_station_swaps(p_station_id, p_target_date);
        LOOP
            FETCH cur_station_swaps INTO v_swap_row;
            EXIT WHEN cur_station_swaps%NOTFOUND;

            v_count := v_count + 1;
            v_total_energy := v_total_energy + v_swap_row.energy_consumed_kwh;

            BEGIN
                SELECT amount_rwf
                INTO v_payment_amount
                FROM PAYMENTS
                WHERE swap_id = v_swap_row.swap_id;
                v_total_revenue := v_total_revenue + v_payment_amount;
            EXCEPTION
                WHEN NO_DATA_FOUND THEN
                    v_payment_amount := 0;
            END;

            DBMS_OUTPUT.PUT_LINE('Tx ' || v_count || ' | Swap: ' || v_swap_row.swap_id ||
                                 ' | Customer: ' || v_swap_row.customer_id ||
                                 ' | Energy: ' || v_swap_row.energy_consumed_kwh || ' kWh' ||
                                 ' | Billed: ' || priv_format_rwf(v_payment_amount));
        END LOOP;
        CLOSE cur_station_swaps;

        DBMS_OUTPUT.PUT_LINE('----------------------------------------------------------------');
        DBMS_OUTPUT.PUT_LINE('Summary Totals:');
        DBMS_OUTPUT.PUT_LINE('  Total Swaps Completed:  ' || v_count);
        DBMS_OUTPUT.PUT_LINE('  Total Energy Dispensed: ' || v_total_energy || ' kWh');
        DBMS_OUTPUT.PUT_LINE('  Total Revenue Settled:  ' || priv_format_rwf(v_total_revenue));
        DBMS_OUTPUT.PUT_LINE('================================================================');

    EXCEPTION
        WHEN OTHERS THEN
            IF cur_station_swaps%ISOPEN THEN
                CLOSE cur_station_swaps;
            END IF;
            RAISE_APPLICATION_ERROR(-20040, 'Error in generate_daily_reconciliation: ' || SQLERRM);
    END generate_daily_reconciliation;

    -- ----------------------------------------------------------------------
    -- Procedure: batch_update_battery_cycles
    -- Demonstrates BULK COLLECT and FORALL with SAVEPOINT safety
    -- ----------------------------------------------------------------------
    PROCEDURE batch_update_battery_cycles (
        p_min_swaps IN BATTERIES.total_swaps%TYPE DEFAULT 1
    ) IS
        TYPE t_bat_id_list IS TABLE OF BATTERIES.battery_id%TYPE;
        v_bat_ids t_bat_id_list;
    BEGIN
        SAVEPOINT sp_before_batch_cycles;

        SELECT battery_id
        BULK COLLECT INTO v_bat_ids
        FROM BATTERIES
        WHERE total_swaps >= NVL(p_min_swaps, 0);

        IF v_bat_ids.COUNT > 0 THEN
            FORALL i IN 1..v_bat_ids.COUNT
                UPDATE BATTERIES b
                SET b.total_swaps = 18 + (
                    SELECT COUNT(*)
                    FROM SWAP_TRANSACTIONS s
                    WHERE s.battery_in_id = b.battery_id OR s.battery_out_id = b.battery_id
                )
                WHERE b.battery_id = v_bat_ids(i);

            DBMS_OUTPUT.PUT_LINE('BULK COLLECT + FORALL verified cycle synchronization across ' || v_bat_ids.COUNT || ' car battery packs.');
        ELSE
            DBMS_OUTPUT.PUT_LINE('No batteries matched cycle threshold >= ' || p_min_swaps || '.');
        END IF;

    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO sp_before_batch_cycles;
            RAISE_APPLICATION_ERROR(-20041, 'Error in batch_update_battery_cycles: ' || SQLERRM);
    END batch_update_battery_cycles;

    -- ----------------------------------------------------------------------
    -- Function: get_network_health_index
    -- ----------------------------------------------------------------------
    FUNCTION get_network_health_index RETURN NUMBER IS
        v_total_batteries NUMBER := 0;
        v_healthy_count   NUMBER := 0;
        v_health_index    NUMBER(5,2) := 0;
    BEGIN
        SELECT COUNT(*),
               COUNT(CASE WHEN health_status IN ('CHARGED', 'IN_USE', 'CHARGING') THEN 1 END)
        INTO v_total_batteries, v_healthy_count
        FROM BATTERIES;

        IF v_total_batteries > 0 THEN
            v_health_index := ROUND((v_healthy_count / v_total_batteries) * 100, 2);
        END IF;

        RETURN v_health_index;
    END get_network_health_index;

    -- ----------------------------------------------------------------------
    -- Function: get_station_summary_json
    -- ----------------------------------------------------------------------
    FUNCTION get_station_summary_json (
        p_station_id IN STATIONS.station_id%TYPE
    ) RETURN VARCHAR2 IS
        v_rec  t_station_summary_rec;
        v_json VARCHAR2(1000);
    BEGIN
        SELECT s.station_id, s.station_name, s.district,
               COUNT(sw.swap_id),
               NVL(SUM(sw.energy_consumed_kwh), 0),
               NVL(SUM(p.amount_rwf), 0),
               (SELECT COUNT(*) FROM BATTERIES b
                WHERE b.current_station_id = s.station_id
                  AND b.health_status = 'CHARGED')
        INTO v_rec.station_id, v_rec.station_name, v_rec.district,
             v_rec.total_swaps, v_rec.total_energy_kwh, v_rec.total_revenue_rwf, v_rec.active_batteries
        FROM STATIONS s
        LEFT JOIN SWAP_TRANSACTIONS sw ON s.station_id = sw.station_id
        LEFT JOIN PAYMENTS p ON sw.swap_id = p.swap_id
        WHERE s.station_id = UPPER(TRIM(p_station_id))
        GROUP BY s.station_id, s.station_name, s.district;

        v_json := '{"station_id":"' || v_rec.station_id || '",' ||
                  '"station_name":"' || v_rec.station_name || '",' ||
                  '"district":"' || v_rec.district || '",' ||
                  '"total_swaps":' || v_rec.total_swaps || ',' ||
                  '"energy_kwh":' || v_rec.total_energy_kwh || ',' ||
                  '"revenue_rwf":' || v_rec.total_revenue_rwf || ',' ||
                  '"charged_ready":' || v_rec.active_batteries || '}';

        RETURN v_json;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RETURN '{"error":"Station ' || p_station_id || ' not found"}';
    END get_station_summary_json;

    -- ----------------------------------------------------------------------
    -- Function: get_top_stations_bulk
    -- Demonstrates BULK COLLECT into a user-defined PL/SQL record collection
    -- ----------------------------------------------------------------------
    FUNCTION get_top_stations_bulk (
        p_limit IN PLS_INTEGER DEFAULT 5
    ) RETURN t_swap_summary_list IS
        v_list t_swap_summary_list;
    BEGIN
        SELECT s.station_id,
               s.station_name,
               s.district,
               NVL(SUM(m.swap_throughput), 0),
               NVL((SELECT SUM(sw.energy_consumed_kwh) FROM SWAP_TRANSACTIONS sw WHERE sw.station_id = s.station_id), 0),
               NVL((SELECT SUM(p.amount_rwf) FROM SWAP_TRANSACTIONS sw JOIN PAYMENTS p ON sw.swap_id = p.swap_id WHERE sw.station_id = s.station_id), 0),
               (SELECT COUNT(*) FROM BATTERIES b WHERE b.current_station_id = s.station_id AND b.health_status = 'CHARGED')
        BULK COLLECT INTO v_list
        FROM STATIONS s
        LEFT JOIN STATION_DAILY_METRICS m ON s.station_id = m.station_id
        GROUP BY s.station_id, s.station_name, s.district
        ORDER BY NVL(SUM(m.swap_throughput), 0) DESC
        FETCH FIRST NVL(p_limit, 5) ROWS ONLY;

        RETURN v_list;
    END get_top_stations_bulk;

END pkg_voltswap_ops;
/

SHOW ERRORS PACKAGE BODY pkg_voltswap_ops;
