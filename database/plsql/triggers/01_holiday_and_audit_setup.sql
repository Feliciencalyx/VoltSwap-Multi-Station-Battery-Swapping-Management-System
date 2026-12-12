/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/triggers/01_holiday_and_audit_setup.sql
  Description:  Phase VI Task 1 - Creates the HOLIDAYS table (populated with
                current and upcoming-month Rwandan public holidays) and updates
                AUDIT_LOG + autonomous logger log_audit_event to capture user,
                timestamp, table, operation, and ALLOWED/DENIED outcome.
============================================================================
*/

SET DEFINE OFF;
SET FEEDBACK ON;

WHENEVER SQLERROR CONTINUE;
DROP TABLE HOLIDAYS CASCADE CONSTRAINTS PURGE;
DROP TABLE AUDIT_LOG CASCADE CONSTRAINTS PURGE;
WHENEVER SQLERROR EXIT SQL.SQLCODE;

PROMPT ============================================================================
PROMPT 1. CREATING HOLIDAYS TABLE IN TABLESPACE voltswap_data
PROMPT ============================================================================
CREATE TABLE HOLIDAYS (
    holiday_id    NUMBER GENERATED ALWAYS AS IDENTITY,
    holiday_date  DATE          CONSTRAINT nn_hol_date    NOT NULL,
    holiday_name  VARCHAR2(100) CONSTRAINT nn_hol_name    NOT NULL,
    country_code  VARCHAR2(10)  DEFAULT 'RW' CONSTRAINT nn_hol_country NOT NULL,
    is_active     CHAR(1)       DEFAULT 'Y'  CONSTRAINT nn_hol_active  NOT NULL,
    CONSTRAINT pk_holidays        PRIMARY KEY (holiday_id),
    CONSTRAINT uq_holidays_date   UNIQUE (holiday_date),
    CONSTRAINT ck_holidays_active CHECK (is_active IN ('Y', 'N'))
) TABLESPACE voltswap_data;

-- Populate Rwandan Public Holidays (Current Month Dec 2026 + Upcoming Month Jan 2027 + Feb 2027)
INSERT INTO HOLIDAYS (holiday_date, holiday_name, country_code, is_active)
VALUES (DATE '2026-12-25', 'Christmas Day', 'RW', 'Y');

INSERT INTO HOLIDAYS (holiday_date, holiday_name, country_code, is_active)
VALUES (DATE '2026-12-26', 'Boxing Day', 'RW', 'Y');

INSERT INTO HOLIDAYS (holiday_date, holiday_name, country_code, is_active)
VALUES (DATE '2027-01-01', 'New Years Day', 'RW', 'Y');

INSERT INTO HOLIDAYS (holiday_date, holiday_name, country_code, is_active)
VALUES (DATE '2027-01-02', 'Day After New Years (Upcoming Month Holiday)', 'RW', 'Y');

INSERT INTO HOLIDAYS (holiday_date, holiday_name, country_code, is_active)
VALUES (DATE '2027-02-01', 'National Heroes Day', 'RW', 'Y');

COMMIT;

PROMPT ============================================================================
PROMPT 2. CREATING AUDIT_LOG TABLE AND AUTONOMOUS LOGGER PROCEDURE
PROMPT ============================================================================
CREATE TABLE AUDIT_LOG (
    log_id          NUMBER GENERATED ALWAYS AS IDENTITY,
    log_timestamp   TIMESTAMP     DEFAULT SYSTIMESTAMP CONSTRAINT nn_audit_ts    NOT NULL,
    db_user         VARCHAR2(50)  DEFAULT USER         CONSTRAINT nn_audit_user  NOT NULL,
    os_user         VARCHAR2(50),
    client_terminal VARCHAR2(50),
    target_table    VARCHAR2(50)  CONSTRAINT nn_audit_table  NOT NULL,
    action_type     VARCHAR2(30)  CONSTRAINT nn_audit_op     NOT NULL,
    action_result   VARCHAR2(15)  DEFAULT 'ALLOWED' CONSTRAINT nn_audit_res NOT NULL,
    record_id       VARCHAR2(50),
    details         VARCHAR2(500),
    security_level  VARCHAR2(20)  DEFAULT 'INFO' CONSTRAINT nn_audit_sec NOT NULL,
    CONSTRAINT pk_audit_log     PRIMARY KEY (log_id),
    CONSTRAINT ck_audit_result  CHECK (action_result IN ('ALLOWED', 'DENIED')),
    CONSTRAINT ck_audit_sec     CHECK (security_level IN ('INFO', 'WARNING', 'VIOLATION', 'CRITICAL'))
) TABLESPACE voltswap_data;

CREATE INDEX idx_audit_time   ON AUDIT_LOG(log_timestamp) TABLESPACE voltswap_idx;
CREATE INDEX idx_audit_target ON AUDIT_LOG(target_table)  TABLESPACE voltswap_idx;
CREATE INDEX idx_audit_result ON AUDIT_LOG(action_result) TABLESPACE voltswap_idx;

-- Autonomous Transaction Logger: Saves DENIED & ALLOWED entries even if caller rolls back
CREATE OR REPLACE PROCEDURE log_audit_event (
    p_action_type    IN AUDIT_LOG.action_type%TYPE,
    p_target_table   IN AUDIT_LOG.target_table%TYPE,
    p_record_id      IN AUDIT_LOG.record_id%TYPE,
    p_details        IN AUDIT_LOG.details%TYPE,
    p_security_level IN AUDIT_LOG.security_level%TYPE DEFAULT 'INFO',
    p_action_result  IN AUDIT_LOG.action_result%TYPE  DEFAULT 'ALLOWED'
) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    INSERT INTO AUDIT_LOG (
        log_timestamp, db_user, os_user, client_terminal,
        target_table, action_type, action_result, record_id, details, security_level
    ) VALUES (
        SYSTIMESTAMP,
        USER,
        SYS_CONTEXT('USERENV', 'OS_USER'),
        SYS_CONTEXT('USERENV', 'TERMINAL'),
        UPPER(TRIM(p_target_table)),
        UPPER(TRIM(p_action_type)),
        UPPER(TRIM(NVL(p_action_result, 'ALLOWED'))),
        p_record_id,
        SUBSTR(p_details, 1, 500),
        UPPER(TRIM(NVL(p_security_level, 'INFO')))
    );
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
END log_audit_event;
/

SHOW ERRORS PROCEDURE log_audit_event;
