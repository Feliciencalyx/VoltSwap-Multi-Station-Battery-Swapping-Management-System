/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/procedures/04_prc_rebalance_station_stock.sql
  Description:  Logistics Rebalancing Procedure - Moves ready CHARGED car packs
                from a surplus station to a high-demand station using an
                explicit cursor, IN/OUT/IN OUT parameters, and SAVEPOINT.
============================================================================
*/

CREATE OR REPLACE PROCEDURE prc_rebalance_station_stock (
    p_from_station_id IN     STATIONS.station_id%TYPE,
    p_to_station_id   IN     STATIONS.station_id%TYPE,
    p_model_id        IN     BATTERY_MODELS.model_id%TYPE,
    p_io_pack_count   IN OUT NUMBER,
    p_out_status_msg  OUT    VARCHAR2
)
IS
    CURSOR cur_surplus_packs (
        cp_station_id STATIONS.station_id%TYPE,
        cp_model_id   BATTERY_MODELS.model_id%TYPE
    ) IS
        SELECT battery_id
        FROM BATTERIES
        WHERE current_station_id = cp_station_id
          AND model_id           = cp_model_id
          AND health_status      = 'CHARGED'
          AND current_soc_pct   >= pkg_voltswap_config.c_min_release_soc_pct
        ORDER BY current_soc_pct DESC
        FOR UPDATE;

    v_moved_count  NUMBER := 0;
    v_target_qty   NUMBER;
    v_to_exists    NUMBER := 0;
    v_from_exists  NUMBER := 0;

    e_same_station EXCEPTION;
    e_invalid_qty  EXCEPTION;
    e_no_station   EXCEPTION;
BEGIN
    SAVEPOINT sp_before_rebalance;

    IF UPPER(TRIM(p_from_station_id)) = UPPER(TRIM(p_to_station_id)) THEN
        RAISE e_same_station;
    END IF;

    IF p_io_pack_count IS NULL OR p_io_pack_count <= 0 THEN
        RAISE e_invalid_qty;
    END IF;

    SELECT COUNT(*) INTO v_from_exists FROM STATIONS WHERE station_id = UPPER(TRIM(p_from_station_id));
    SELECT COUNT(*) INTO v_to_exists   FROM STATIONS WHERE station_id = UPPER(TRIM(p_to_station_id));
    IF v_from_exists = 0 OR v_to_exists = 0 THEN
        RAISE e_no_station;
    END IF;

    v_target_qty := p_io_pack_count;

    FOR rec IN cur_surplus_packs(UPPER(TRIM(p_from_station_id)), UPPER(TRIM(p_model_id))) LOOP
        EXIT WHEN v_moved_count >= v_target_qty;

        UPDATE BATTERIES
        SET current_station_id = UPPER(TRIM(p_to_station_id))
        WHERE CURRENT OF cur_surplus_packs;

        v_moved_count := v_moved_count + 1;
    END LOOP;

    -- Return actual packs moved via IN OUT parameter
    p_io_pack_count := v_moved_count;

    IF v_moved_count = 0 THEN
        p_out_status_msg := 'No ready CHARGED ' || p_model_id || ' packs available at ' || p_from_station_id || ' to transfer.';
    ELSE
        p_out_status_msg := 'Successfully transferred ' || v_moved_count || ' pack(s) of ' || p_model_id ||
                            ' from ' || p_from_station_id || ' to ' || p_to_station_id || '.';
    END IF;

EXCEPTION
    WHEN e_same_station THEN
        ROLLBACK TO sp_before_rebalance;
        RAISE_APPLICATION_ERROR(-20037, 'Source and destination stations cannot be the same (' || p_from_station_id || ').');
    WHEN e_invalid_qty THEN
        ROLLBACK TO sp_before_rebalance;
        RAISE_APPLICATION_ERROR(-20038, 'Requested rebalance pack count must be greater than zero.');
    WHEN e_no_station THEN
        ROLLBACK TO sp_before_rebalance;
        RAISE_APPLICATION_ERROR(-20039, 'Source or destination station ID does not exist.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_before_rebalance;
        RAISE_APPLICATION_ERROR(-20042, 'Rebalance failed and rolled back cleanly: ' || SQLERRM);
END prc_rebalance_station_stock;
/

SHOW ERRORS PROCEDURE prc_rebalance_station_stock;
