/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/functions/03_fn_check_station_availability.sql
  Description:  Lookup Function - Returns the number of ready CHARGED car packs
                (SoC >= minimum threshold) for a requested station and model.
============================================================================
*/

CREATE OR REPLACE FUNCTION fn_check_station_availability (
    p_station_id IN STATIONS.station_id%TYPE,
    p_model_id   IN BATTERY_MODELS.model_id%TYPE
) RETURN NUMBER
IS
    v_station_cnt     NUMBER := 0;
    v_model_cnt       NUMBER := 0;
    v_available_count NUMBER := 0;

    e_unknown_station EXCEPTION;
    e_unknown_model   EXCEPTION;
BEGIN
    -- Verify station exists
    SELECT COUNT(*) INTO v_station_cnt
    FROM STATIONS
    WHERE station_id = UPPER(TRIM(p_station_id));

    IF v_station_cnt = 0 THEN
        RAISE e_unknown_station;
    END IF;

    -- Verify battery model exists
    SELECT COUNT(*) INTO v_model_cnt
    FROM BATTERY_MODELS
    WHERE model_id = UPPER(TRIM(p_model_id));

    IF v_model_cnt = 0 THEN
        RAISE e_unknown_model;
    END IF;

    -- Count ready charged packs meeting safety release threshold
    SELECT COUNT(*)
    INTO v_available_count
    FROM BATTERIES
    WHERE current_station_id = UPPER(TRIM(p_station_id))
      AND model_id = UPPER(TRIM(p_model_id))
      AND health_status = 'CHARGED'
      AND current_soc_pct >= pkg_voltswap_config.c_min_release_soc_pct;

    RETURN v_available_count;

EXCEPTION
    WHEN e_unknown_station THEN
        RAISE_APPLICATION_ERROR(-20013, 'Station "' || p_station_id || '" does not exist in STATIONS.');
    WHEN e_unknown_model THEN
        RAISE_APPLICATION_ERROR(-20014, 'Battery model "' || p_model_id || '" does not exist in BATTERY_MODELS.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20015, 'Error checking bay availability: ' || SQLERRM);
END fn_check_station_availability;
/

SHOW ERRORS FUNCTION fn_check_station_availability;
