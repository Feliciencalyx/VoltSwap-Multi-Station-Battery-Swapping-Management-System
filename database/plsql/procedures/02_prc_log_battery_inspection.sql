/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/procedures/02_prc_log_battery_inspection.sql
  Description:  Records bench diagnostic inspection for an automotive pack and
                updates battery health status. Uses IN, OUT, and IN OUT
                parameters and protects atomicity with a SAVEPOINT.
============================================================================
*/

CREATE OR REPLACE PROCEDURE prc_log_battery_inspection (
    p_battery_id         IN     BATTERIES.battery_id%TYPE,
    p_inspector_name     IN     BATTERY_INSPECTIONS.inspector_name%TYPE,
    p_physical_result    IN     BATTERY_INSPECTIONS.physical_result%TYPE,
    p_remarks            IN     BATTERY_INSPECTIONS.remarks%TYPE,
    p_io_target_status   IN OUT BATTERIES.health_status%TYPE,
    p_out_inspection_id  OUT    BATTERY_INSPECTIONS.inspection_id%TYPE
)
IS
    v_seq_num      NUMBER;
    v_bat_exists   NUMBER := 0;
    v_clean_res    BATTERY_INSPECTIONS.physical_result%TYPE;

    e_unknown_battery  EXCEPTION;
    e_check_violated   EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_check_violated, -2290);
BEGIN
    SAVEPOINT sp_before_inspection;

    -- Confirm physical battery exists before logging bench diagnostics
    SELECT COUNT(*) INTO v_bat_exists
    FROM BATTERIES
    WHERE battery_id = UPPER(TRIM(p_battery_id));

    IF v_bat_exists = 0 THEN
        RAISE e_unknown_battery;
    END IF;

    v_clean_res := UPPER(TRIM(p_physical_result));

    SELECT NVL(MAX(TO_NUMBER(REGEXP_SUBSTR(inspection_id, '[0-9]+$'))), 10000) + 1
    INTO v_seq_num
    FROM BATTERY_INSPECTIONS;

    p_out_inspection_id := 'INSP_2023_' || LPAD(TO_CHAR(v_seq_num), 5, '0');

    -- Insert diagnostic audit row
    INSERT INTO BATTERY_INSPECTIONS (
        inspection_id, battery_id, inspector_name, inspection_date, physical_result, remarks
    ) VALUES (
        p_out_inspection_id,
        UPPER(TRIM(p_battery_id)),
        TRIM(p_inspector_name),
        SYSTIMESTAMP,
        v_clean_res,
        NVL(TRIM(p_remarks), 'Standard inspection completed')
    );

    -- Determine effective target status (respecting safety rule on FAILED_DEGRADED)
    IF v_clean_res IN ('FAILED_DEGRADED', 'FLAGGED_TEST', 'TERMINAL_WEAR') THEN
        IF UPPER(TRIM(NVL(p_io_target_status, 'MAINTENANCE'))) = 'RETIRED' THEN
            p_io_target_status := 'RETIRED';
        ELSE
            p_io_target_status := 'MAINTENANCE';
        END IF;
    ELSE
        IF UPPER(TRIM(NVL(p_io_target_status, 'CHARGING'))) = 'CHARGED' THEN
            p_io_target_status := 'CHARGED';
        ELSE
            p_io_target_status := 'CHARGING';
        END IF;
    END IF;

    UPDATE BATTERIES
    SET health_status = p_io_target_status
    WHERE battery_id = UPPER(TRIM(p_battery_id));

EXCEPTION
    WHEN e_unknown_battery THEN
        ROLLBACK TO sp_before_inspection;
        RAISE_APPLICATION_ERROR(-20034, 'Cannot log inspection: Battery "' || p_battery_id || '" not found.');
    WHEN e_check_violated THEN
        ROLLBACK TO sp_before_inspection;
        RAISE_APPLICATION_ERROR(-20035, 'Invalid inspection result "' || p_physical_result || '". Allowed: PASSED, VOLTAGE_NORMAL, MINOR_SCRATCH, TERMINAL_WEAR, FLAGGED_TEST, FAILED_DEGRADED.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_before_inspection;
        RAISE_APPLICATION_ERROR(-20036, 'Inspection logging failed and rolled back: ' || SQLERRM);
END prc_log_battery_inspection;
/

SHOW ERRORS PROCEDURE prc_log_battery_inspection;
