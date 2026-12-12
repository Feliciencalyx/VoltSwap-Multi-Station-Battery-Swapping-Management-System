-- Course: INSY 8311 - Database Development with PL/SQL
-- Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
-- Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

/*
  Finish the Phase VI lookup procedures from a connected VS Code SQL worksheet.
  This file intentionally does not drop or create database users.
*/

SET DEFINE OFF;
SET ECHO ON;

CREATE OR REPLACE PROCEDURE prc_demo_vulnerable_lookup (
    p_plate_input IN  VARCHAR2,
    p_out_matches OUT NUMBER
) IS
    v_sql VARCHAR2(1000);
BEGIN
    v_sql := 'SELECT COUNT(*) FROM CUSTOMERS WHERE vehicle_plate = ''' || p_plate_input || '''';
    EXECUTE IMMEDIATE v_sql INTO p_out_matches;
END prc_demo_vulnerable_lookup;
/

CREATE OR REPLACE PROCEDURE prc_safe_customer_lookup (
    p_plate_input IN  CUSTOMERS.vehicle_plate%TYPE,
    p_out_matches OUT NUMBER
) IS
    v_sql VARCHAR2(1000);
BEGIN
    v_sql := 'SELECT COUNT(*) FROM CUSTOMERS WHERE UPPER(TRIM(vehicle_plate)) = :b_plate';
    EXECUTE IMMEDIATE v_sql INTO p_out_matches USING UPPER(TRIM(p_plate_input));
END prc_safe_customer_lookup;
/

SHOW ERRORS PROCEDURE prc_demo_vulnerable_lookup;
SHOW ERRORS PROCEDURE prc_safe_customer_lookup;
