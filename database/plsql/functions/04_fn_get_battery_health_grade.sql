/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/functions/04_fn_get_battery_health_grade.sql
  Description:  Lookup and Grading Function - Evaluates automotive battery pack
                degradation based on lifetime cycles vs rated_cycles and
                inspection history (FAILED_DEGRADED checks).
============================================================================
*/

CREATE OR REPLACE FUNCTION fn_get_battery_health_grade (
    p_battery_id IN BATTERIES.battery_id%TYPE
) RETURN VARCHAR2
IS
    v_total_swaps  BATTERIES.total_swaps%TYPE;
    v_rated_cycles BATTERY_MODELS.rated_cycles%TYPE;
    v_degraded_cnt NUMBER := 0;
    v_cycle_ratio  NUMBER(6,2);
BEGIN
    SELECT b.total_swaps, m.rated_cycles
    INTO v_total_swaps, v_rated_cycles
    FROM BATTERIES b
    JOIN BATTERY_MODELS m ON b.model_id = m.model_id
    WHERE b.battery_id = UPPER(TRIM(p_battery_id));

    -- Check for any FAILED_DEGRADED safety bench inspection
    SELECT COUNT(*)
    INTO v_degraded_cnt
    FROM BATTERY_INSPECTIONS
    WHERE battery_id = UPPER(TRIM(p_battery_id))
      AND physical_result = 'FAILED_DEGRADED';

    IF v_degraded_cnt > 0 THEN
        RETURN 'RETIRE_IMMEDIATE';
    END IF;

    v_cycle_ratio := (v_total_swaps / NULLIF(v_rated_cycles, 0)) * 100;

    IF v_cycle_ratio < pkg_voltswap_config.c_grade_a_max_pct THEN
        RETURN 'GRADE_A_EXCELLENT';
    ELSIF v_cycle_ratio < pkg_voltswap_config.c_grade_b_max_pct THEN
        RETURN 'GRADE_B_GOOD';
    ELSIF v_cycle_ratio < pkg_voltswap_config.c_grade_c_max_pct THEN
        RETURN 'GRADE_C_MONITOR';
    ELSE
        RETURN 'GRADE_D_RETIRE_CANDIDATE';
    END IF;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 'BATTERY_NOT_FOUND';
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20016, 'Error grading battery health: ' || SQLERRM);
END fn_get_battery_health_grade;
/

SHOW ERRORS FUNCTION fn_get_battery_health_grade;
