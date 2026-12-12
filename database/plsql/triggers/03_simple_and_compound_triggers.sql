/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/triggers/03_simple_and_compound_triggers.sql
  Description:  Phase VI Task 3 & 4 - Implements simple row triggers on
                STATIONS, BATTERIES, and PAYMENTS, plus a COMPOUND TRIGGER on
                SWAP_TRANSACTIONS (avoids mutating-table ORA-04091 and performs
                statement-level date checks + bulk audit logging).
                Every ALLOWED and DENIED attempt is logged to AUDIT_LOG.
============================================================================
*/

SET DEFINE OFF;

-- Drop legacy Phase VI draft triggers if present so no duplicates conflict
WHENEVER SQLERROR CONTINUE;
DROP TRIGGER TRG_PREVENT_UNINSPECTED_SWAP;
DROP TRIGGER TRG_RESTRICT_PAYMENT_MUTATION;
DROP TRIGGER TRG_AUDIT_STATION_MUTATION;
WHENEVER SQLERROR EXIT SQL.SQLCODE;

-- --------------------------------------------------------------------------
-- SIMPLE TRIGGER 1: trg_guard_stations_dml (BEFORE INSERT/UPDATE/DELETE ON STATIONS)
-- --------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_guard_stations_dml
BEFORE INSERT OR UPDATE OR DELETE ON STATIONS
FOR EACH ROW
DECLARE
    v_op          VARCHAR2(15);
    v_rec_id      STATIONS.station_id%TYPE;
    v_gate_status VARCHAR2(300);
BEGIN
    v_op     := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_rec_id := NVL(:NEW.station_id, :OLD.station_id);
    v_gate_status := fn_check_dml_allowed();

    IF v_gate_status != 'ALLOWED' THEN
        log_audit_event(
            p_action_type    => v_op,
            p_target_table   => 'STATIONS',
            p_record_id      => v_rec_id,
            p_details        => v_gate_status,
            p_security_level => 'VIOLATION',
            p_action_result  => 'DENIED'
        );
        RAISE_APPLICATION_ERROR(-20101, v_gate_status);
    ELSE
        log_audit_event(
            p_action_type    => v_op,
            p_target_table   => 'STATIONS',
            p_record_id      => v_rec_id,
            p_details        => 'Station ' || v_op || ' permitted during weekend maintenance window.',
            p_security_level => 'INFO',
            p_action_result  => 'ALLOWED'
        );
    END IF;
END;
/

-- --------------------------------------------------------------------------
-- SIMPLE TRIGGER 2: trg_guard_batteries_dml (BEFORE INSERT/UPDATE/DELETE ON BATTERIES)
-- --------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_guard_batteries_dml
BEFORE INSERT OR UPDATE OR DELETE ON BATTERIES
FOR EACH ROW
DECLARE
    v_op          VARCHAR2(15);
    v_rec_id      BATTERIES.battery_id%TYPE;
    v_gate_status VARCHAR2(300);
BEGIN
    v_op     := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_rec_id := NVL(:NEW.battery_id, :OLD.battery_id);
    v_gate_status := fn_check_dml_allowed();

    IF v_gate_status != 'ALLOWED' THEN
        log_audit_event(
            p_action_type    => v_op,
            p_target_table   => 'BATTERIES',
            p_record_id      => v_rec_id,
            p_details        => v_gate_status,
            p_security_level => 'VIOLATION',
            p_action_result  => 'DENIED'
        );
        RAISE_APPLICATION_ERROR(-20102, v_gate_status);
    ELSE
        log_audit_event(
            p_action_type    => v_op,
            p_target_table   => 'BATTERIES',
            p_record_id      => v_rec_id,
            p_details        => 'Battery inventory ' || v_op || ' allowed.',
            p_security_level => 'INFO',
            p_action_result  => 'ALLOWED'
        );
    END IF;
END;
/

-- --------------------------------------------------------------------------
-- SIMPLE TRIGGER 3: trg_guard_payments_dml (BEFORE INSERT/UPDATE/DELETE ON PAYMENTS)
-- Combines weekday/holiday rule + completed payment immutability lock
-- --------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_guard_payments_dml
BEFORE INSERT OR UPDATE OR DELETE ON PAYMENTS
FOR EACH ROW
DECLARE
    v_op          VARCHAR2(15);
    v_rec_id      PAYMENTS.payment_id%TYPE;
    v_gate_status VARCHAR2(300);
BEGIN
    v_op     := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_rec_id := NVL(:NEW.payment_id, :OLD.payment_id);

    -- Financial immutability: COMPLETED payments can NEVER be altered or deleted
    IF (UPDATING OR DELETING) AND :OLD.payment_status = 'COMPLETED' THEN
        log_audit_event(
            p_action_type    => v_op,
            p_target_table   => 'PAYMENTS',
            p_record_id      => :OLD.payment_id,
            p_details        => 'Attempted mutation on settled payment (' || :OLD.amount_rwf || ' RWF).',
            p_security_level => 'CRITICAL',
            p_action_result  => 'DENIED'
        );
        RAISE_APPLICATION_ERROR(-20060, 'FINANCIAL INTEGRITY RULE: Completed payment ' || :OLD.payment_id || ' is locked.');
    END IF;

    -- Weekday / holiday restriction
    v_gate_status := fn_check_dml_allowed();
    IF v_gate_status != 'ALLOWED' THEN
        log_audit_event(
            p_action_type    => v_op,
            p_target_table   => 'PAYMENTS',
            p_record_id      => v_rec_id,
            p_details        => v_gate_status,
            p_security_level => 'VIOLATION',
            p_action_result  => 'DENIED'
        );
        RAISE_APPLICATION_ERROR(-20103, v_gate_status);
    ELSE
        log_audit_event(
            p_action_type    => v_op,
            p_target_table   => 'PAYMENTS',
            p_record_id      => v_rec_id,
            p_details        => 'Payment ' || v_op || ' logged during permitted window.',
            p_security_level => 'INFO',
            p_action_result  => 'ALLOWED'
        );
    END IF;
END;
/

-- --------------------------------------------------------------------------
-- COMPOUND TRIGGER: trg_compound_swaps_audit (ON SWAP_TRANSACTIONS)
-- Evaluates weekday/holiday rule ONCE in BEFORE STATEMENT, validates battery
-- safety in BEFORE EACH ROW, buffers affected swap IDs in AFTER EACH ROW,
-- and logs statement summary safely in AFTER STATEMENT (zero ORA-04091).
-- --------------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_compound_swaps_audit
FOR INSERT OR UPDATE OR DELETE ON SWAP_TRANSACTIONS
COMPOUND TRIGGER

    TYPE t_swap_id_tab IS TABLE OF SWAP_TRANSACTIONS.swap_id%TYPE INDEX BY PLS_INTEGER;
    g_affected_swaps  t_swap_id_tab;
    g_op_type         VARCHAR2(15);
    g_gate_msg        VARCHAR2(300);

    BEFORE STATEMENT IS
    BEGIN
        g_affected_swaps.DELETE;
        g_op_type  := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
        g_gate_msg := fn_check_dml_allowed();

        IF g_gate_msg != 'ALLOWED' THEN
            log_audit_event(
                p_action_type    => g_op_type,
                p_target_table   => 'SWAP_TRANSACTIONS',
                p_record_id      => 'STATEMENT_BLOCKED',
                p_details        => g_gate_msg,
                p_security_level => 'VIOLATION',
                p_action_result  => 'DENIED'
            );
            RAISE_APPLICATION_ERROR(-20100, g_gate_msg);
        END IF;
    END BEFORE STATEMENT;

    BEFORE EACH ROW IS
        v_bat_status BATTERIES.health_status%TYPE;
        v_bat_soc    BATTERIES.current_soc_pct%TYPE;
    BEGIN
        IF INSERTING THEN
            BEGIN
                SELECT health_status, current_soc_pct
                INTO v_bat_status, v_bat_soc
                FROM BATTERIES
                WHERE battery_id = :NEW.battery_out_id;
            EXCEPTION
                WHEN NO_DATA_FOUND THEN
                    log_audit_event(g_op_type, 'SWAP_TRANSACTIONS', :NEW.swap_id,
                                    'Unknown outgoing battery ' || :NEW.battery_out_id, 'VIOLATION', 'DENIED');
                    RAISE_APPLICATION_ERROR(-20052, 'Battery ' || :NEW.battery_out_id || ' not found in inventory.');
            END;

            IF v_bat_status != 'CHARGED' THEN
                log_audit_event(g_op_type, 'SWAP_TRANSACTIONS', :NEW.swap_id,
                                'Blocked uncertified battery ' || :NEW.battery_out_id || ' (status: ' || v_bat_status || ')',
                                'VIOLATION', 'DENIED');
                RAISE_APPLICATION_ERROR(-20050, 'INTEGRITY VIOLATION: Battery ' || :NEW.battery_out_id || ' is not certified CHARGED (Status: ' || v_bat_status || ').');
            END IF;

            IF v_bat_soc < pkg_voltswap_config.c_min_release_soc_pct THEN
                log_audit_event(g_op_type, 'SWAP_TRANSACTIONS', :NEW.swap_id,
                                'Blocked low-charge battery ' || :NEW.battery_out_id || ' (' || v_bat_soc || '%)',
                                'WARNING', 'DENIED');
                RAISE_APPLICATION_ERROR(-20051, 'SAFETY VIOLATION: Battery ' || :NEW.battery_out_id || ' charge (' || v_bat_soc || '%) is below 90%.');
            END IF;
        END IF;
    END BEFORE EACH ROW;

    AFTER EACH ROW IS
    BEGIN
        g_affected_swaps(g_affected_swaps.COUNT + 1) := NVL(:NEW.swap_id, :OLD.swap_id);
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_sample_id VARCHAR2(100);
    BEGIN
        IF g_affected_swaps.COUNT > 0 THEN
            v_sample_id := g_affected_swaps(1);
            log_audit_event(
                p_action_type    => g_op_type,
                p_target_table   => 'SWAP_TRANSACTIONS',
                p_record_id      => v_sample_id,
                p_details        => 'Compound trigger completed ' || g_op_type || ' on ' || g_affected_swaps.COUNT || ' swap row(s).',
                p_security_level => 'INFO',
                p_action_result  => 'ALLOWED'
            );
        END IF;
    END AFTER STATEMENT;

END trg_compound_swaps_audit;
/

SHOW ERRORS TRIGGER trg_guard_stations_dml;
SHOW ERRORS TRIGGER trg_guard_batteries_dml;
SHOW ERRORS TRIGGER trg_guard_payments_dml;
SHOW ERRORS TRIGGER trg_compound_swaps_audit;
