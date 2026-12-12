/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/functions/02_fn_validate_battery_ready.sql
  Description:  Validation Function - Verifies whether an automotive battery
                pack exists, sits at the specified station, holds CHARGED status,
                and satisfies the minimum release SoC (>= 90%).
============================================================================
*/

CREATE OR REPLACE FUNCTION fn_validate_battery_ready (
    p_battery_id IN BATTERIES.battery_id%TYPE,
    p_station_id IN STATIONS.station_id%TYPE
) RETURN VARCHAR2
IS
    v_station_id    BATTERIES.current_station_id%TYPE;
    v_soc_pct       BATTERIES.current_soc_pct%TYPE;
    v_health_status BATTERIES.health_status%TYPE;
BEGIN
    SELECT current_station_id, current_soc_pct, health_status
    INTO v_station_id, v_soc_pct, v_health_status
    FROM BATTERIES
    WHERE battery_id = UPPER(TRIM(p_battery_id));

    IF v_station_id IS NULL OR v_station_id != UPPER(TRIM(p_station_id)) THEN
        RETURN 'INVALID: Battery ' || p_battery_id || ' is not currently docked at station ' || p_station_id || '.';
    END IF;

    IF v_health_status != 'CHARGED' THEN
        RETURN 'INVALID: Battery ' || p_battery_id || ' status is ' || v_health_status || ' (must be CHARGED).';
    END IF;

    IF v_soc_pct < pkg_voltswap_config.c_min_release_soc_pct THEN
        RETURN 'INVALID: Battery ' || p_battery_id || ' SoC is ' || v_soc_pct || '% (minimum required: '
               || pkg_voltswap_config.c_min_release_soc_pct || '%).';
    END IF;

    RETURN 'VALID';

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 'INVALID: Battery ' || p_battery_id || ' does not exist in inventory.';
    WHEN OTHERS THEN
        RETURN 'INVALID: Validation error for ' || p_battery_id || ' -> ' || SQLERRM;
END fn_validate_battery_ready;
/

SHOW ERRORS FUNCTION fn_validate_battery_ready;
