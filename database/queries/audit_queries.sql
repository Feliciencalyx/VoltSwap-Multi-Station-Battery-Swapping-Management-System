/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/queries/audit_queries.sql
  Description:  Phase VI Audit Log Queries demonstrating complete visibility
                into ALLOWED vs DENIED operations by user, table, and timestamp.
============================================================================
*/

SET LINESIZE 220;
SET PAGESIZE 80;
SET DEFINE OFF;

COLUMN log_id FORMAT 9999;
COLUMN log_time FORMAT A20;
COLUMN db_user FORMAT A16;
COLUMN target_table FORMAT A20;
COLUMN action_type FORMAT A10;
COLUMN action_result FORMAT A10;
COLUMN security_level FORMAT A10;
COLUMN record_id FORMAT A20;
COLUMN details FORMAT A65;

PROMPT ============================================================================
PROMPT 1. FULL SECURITY & DML AUDIT LOG (RECENT 30 EVENTS)
PROMPT ============================================================================
SELECT
    log_id,
    TO_CHAR(log_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS log_time,
    db_user,
    target_table,
    action_type,
    action_result,
    security_level,
    record_id,
    details
FROM AUDIT_LOG
ORDER BY log_id DESC
FETCH FIRST 30 ROWS ONLY;

PROMPT ============================================================================
PROMPT 2. SUMMARY OF ALLOWED VS DENIED ATTEMPTS BY TABLE AND OPERATION
PROMPT ============================================================================
SELECT
    target_table,
    action_type,
    action_result,
    COUNT(*) AS event_count
FROM AUDIT_LOG
GROUP BY target_table, action_type, action_result
ORDER BY target_table, action_result DESC, action_type;

PROMPT ============================================================================
PROMPT 3. DENIED SECURITY VIOLATIONS ONLY
PROMPT ============================================================================
SELECT
    log_id,
    TO_CHAR(log_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS log_time,
    db_user,
    target_table,
    action_type,
    details
FROM AUDIT_LOG
WHERE action_result = 'DENIED'
ORDER BY log_id DESC;
