/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/triggers/04_security_roles_and_sqli_guard.sql
  Description:  Phase VI Task 6 - Security architecture:
                1. Least-Privilege Clerk User (voltswap_clerk) granted SELECT
                   only on public read-only view vw_public_station_telemetry.
                2. Secure bind-variable lookup procedure (prc_safe_customer_lookup)
                   vs intentionally vulnerable dynamic SQL demo for SQLi proof.
============================================================================
*/

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET ECHO OFF;
SET VERIFY OFF;

-- The clerk password is supplied at deployment time and hidden from the
-- terminal. It is never stored in this script or the repository.
SET DEFINE ON;
ACCEPT voltswap_clerk_password CHAR PROMPT 'Enter password for voltswap_clerk: ' HIDE

-- 1. Least-Privilege Read-Only Clerk Account inside PDB b_197_felicien_voltswap_db
WHENEVER SQLERROR CONTINUE;
DROP USER voltswap_clerk CASCADE;
WHENEVER SQLERROR EXIT SQL.SQLCODE;

CREATE USER voltswap_clerk IDENTIFIED BY "&voltswap_clerk_password";
UNDEFINE voltswap_clerk_password;
SET DEFINE OFF;
GRANT CREATE SESSION TO voltswap_clerk;
GRANT SELECT ON felicien_admin.vw_public_station_telemetry TO voltswap_clerk;

-- 2. Vulnerable Dynamic SQL Demonstration (For Side-by-Side SQL Injection Testing)
CREATE OR REPLACE PROCEDURE prc_demo_vulnerable_lookup (
    p_plate_input IN  VARCHAR2,
    p_out_matches OUT NUMBER
) IS
    v_sql VARCHAR2(1000);
BEGIN
    -- ANTI-PATTERN (Demonstrates vulnerability if input is concatenated directly)
    v_sql := 'SELECT COUNT(*) FROM CUSTOMERS WHERE vehicle_plate = ''' || p_plate_input || '''';
    EXECUTE IMMEDIATE v_sql INTO p_out_matches;
END prc_demo_vulnerable_lookup;
/

-- 3. Secure Parameterized Bind-Variable Procedure (SQL Injection Proof)
CREATE OR REPLACE PROCEDURE prc_safe_customer_lookup (
    p_plate_input IN  CUSTOMERS.vehicle_plate%TYPE,
    p_out_matches OUT NUMBER
) IS
    v_sql VARCHAR2(1000);
BEGIN
    -- SECURE PATTERN: Uses :b_plate bind variable + input sanitization
    v_sql := 'SELECT COUNT(*) FROM CUSTOMERS WHERE UPPER(TRIM(vehicle_plate)) = :b_plate';
    EXECUTE IMMEDIATE v_sql INTO p_out_matches USING UPPER(TRIM(p_plate_input));
END prc_safe_customer_lookup;
/

SHOW ERRORS PROCEDURE prc_demo_vulnerable_lookup;
SHOW ERRORS PROCEDURE prc_safe_customer_lookup;
