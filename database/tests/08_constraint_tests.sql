/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/tests/08_constraint_tests.sql
  Description:  Task 3 - Proves that all constraint types correctly reject invalid
                DML operations with expected Oracle error messages:
                1. PRIMARY KEY Violation (ORA-00001)
                2. FOREIGN KEY Violation (ORA-02291)
                3. NOT NULL Violation    (ORA-01400)
                4. UNIQUE Violation      (ORA-00001)
                5. CHECK Violation       (ORA-02290)
                Followed by Oracle Data Dictionary status and validation verification.
============================================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;
SET FEEDBACK OFF;
SET LINESIZE 200;
SET PAGESIZE 100;

PROMPT ============================================================================
PROMPT STARTING TASK 3: CONSTRAINT VIOLATION TEST SUITE
PROMPT ============================================================================

-- -------------------------------------------------------------------------
-- TEST 1: PRIMARY KEY CONSTRAINT VIOLATION (pk_stations)
-- Expecting: ORA-00001 (Duplicate station_id 'BS007')
-- -------------------------------------------------------------------------
PROMPT >>> TEST 1: PRIMARY KEY VIOLATION (Inserting duplicate PK 'BS007' into STATIONS)
DECLARE
    v_err NUMBER;
    v_msg VARCHAR2(500);
BEGIN
    INSERT INTO STATIONS (
        station_id, station_code, station_name, district, 
        total_bays, distance_to_hub_m, vulnerability_score, station_status
    ) VALUES (
        'BS007', 'BS007_DUP', 'Duplicate Test Station', 'Gasabo', 
        8, 2000, 0.450, 'ACTIVE'
    );
    DBMS_OUTPUT.PUT_LINE('[TEST FAILED] Duplicate primary key was unexpectedly accepted!');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_err := SQLCODE;
        v_msg := SQLERRM;
        IF v_err = -1 THEN
            DBMS_OUTPUT.PUT_LINE('[TEST PASSED] ORA-00001 caught successfully.');
            DBMS_OUTPUT.PUT_LINE('  -> Constraint Name: PK_STATIONS');
            DBMS_OUTPUT.PUT_LINE('  -> Oracle Error Message: ' || v_msg);
        ELSE
            DBMS_OUTPUT.PUT_LINE('[UNEXPECTED ERROR] ' || v_msg);
        END IF;
        ROLLBACK;
END;
/

-- -------------------------------------------------------------------------
-- TEST 2: FOREIGN KEY CONSTRAINT VIOLATION (fk_swaps_customers)
-- Expecting: ORA-02291 (Parent customer_id 'CUST_NON_EXISTENT' not found)
-- -------------------------------------------------------------------------
PROMPT >>> TEST 2: FOREIGN KEY VIOLATION (Inserting swap with non-existent customer)
DECLARE
    v_err NUMBER;
    v_msg VARCHAR2(500);
BEGIN
    INSERT INTO SWAP_TRANSACTIONS (
        swap_id, customer_id, station_id, battery_in_id, battery_out_id,
        returned_soc_pct, issued_soc_pct, energy_consumed_kwh, swap_time, attendant_name
    ) VALUES (
        'SWP_TEST_FK_FAIL', 'CUST_NON_EXISTENT', 'BS007', 'BAT_0001', 'BAT_0002',
        15, 95, 32.0, SYSTIMESTAMP, 'Test Operator'
    );
    DBMS_OUTPUT.PUT_LINE('[TEST FAILED] Orphan foreign key was unexpectedly accepted!');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_err := SQLCODE;
        v_msg := SQLERRM;
        IF v_err = -2291 THEN
            DBMS_OUTPUT.PUT_LINE('[TEST PASSED] ORA-02291 caught successfully.');
            DBMS_OUTPUT.PUT_LINE('  -> Constraint Name: FK_SWAPS_CUSTOMERS');
            DBMS_OUTPUT.PUT_LINE('  -> Oracle Error Message: ' || v_msg);
        ELSE
            DBMS_OUTPUT.PUT_LINE('[UNEXPECTED ERROR] ' || v_msg);
        END IF;
        ROLLBACK;
END;
/

-- -------------------------------------------------------------------------
-- TEST 3: NOT NULL CONSTRAINT VIOLATION
-- Expecting: ORA-01400 (Cannot insert NULL into vehicle_plate)
-- -------------------------------------------------------------------------
PROMPT >>> TEST 3: NOT NULL VIOLATION (Inserting NULL vehicle_plate into CUSTOMERS)
DECLARE
    v_err NUMBER;
    v_msg VARCHAR2(500);
BEGIN
    INSERT INTO CUSTOMERS (
        customer_id, customer_name, customer_phone, vehicle_plate, registration_date, account_status
    ) VALUES (
        'CUST_NULL_TEST', 'Null Plate Driver', '+250788999888', NULL, SYSDATE, 'ACTIVE'
    );
    DBMS_OUTPUT.PUT_LINE('[TEST FAILED] NULL column was unexpectedly accepted!');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_err := SQLCODE;
        v_msg := SQLERRM;
        IF v_err = -1400 THEN
            DBMS_OUTPUT.PUT_LINE('[TEST PASSED] ORA-01400 caught successfully.');
            DBMS_OUTPUT.PUT_LINE('  -> Column Name: VEHICLE_PLATE');
            DBMS_OUTPUT.PUT_LINE('  -> Oracle Error Message: ' || v_msg);
        ELSE
            DBMS_OUTPUT.PUT_LINE('[UNEXPECTED ERROR] ' || v_msg);
        END IF;
        ROLLBACK;
END;
/

-- -------------------------------------------------------------------------
-- TEST 4: UNIQUE CONSTRAINT VIOLATION (uq_customers_phone)
-- Expecting: ORA-00001 (Duplicate phone '+250788000001')
-- -------------------------------------------------------------------------
PROMPT >>> TEST 4: UNIQUE VIOLATION (Inserting duplicate phone into CUSTOMERS)
DECLARE
    v_err NUMBER;
    v_msg VARCHAR2(500);
BEGIN
    INSERT INTO CUSTOMERS (
        customer_id, customer_name, customer_phone, vehicle_plate, registration_date, account_status
    ) VALUES (
        'CUST_UQ_TEST', 'Unique Test Driver', '+250788000001', 'RAZ 999Z', SYSDATE, 'ACTIVE'
    );
    DBMS_OUTPUT.PUT_LINE('[TEST FAILED] Duplicate unique value was unexpectedly accepted!');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_err := SQLCODE;
        v_msg := SQLERRM;
        IF v_err = -1 THEN
            DBMS_OUTPUT.PUT_LINE('[TEST PASSED] ORA-00001 caught successfully.');
            DBMS_OUTPUT.PUT_LINE('  -> Constraint Name: UQ_CUSTOMERS_PHONE');
            DBMS_OUTPUT.PUT_LINE('  -> Oracle Error Message: ' || v_msg);
        ELSE
            DBMS_OUTPUT.PUT_LINE('[UNEXPECTED ERROR] ' || v_msg);
        END IF;
        ROLLBACK;
END;
/

-- -------------------------------------------------------------------------
-- TEST 5: CHECK CONSTRAINT VIOLATION (ck_stations_district)
-- Expecting: ORA-02290 (Invalid district 'Rubavu' not in allowed list)
-- -------------------------------------------------------------------------
PROMPT >>> TEST 5: CHECK CONSTRAINT VIOLATION (Inserting invalid district into STATIONS)
DECLARE
    v_err NUMBER;
    v_msg VARCHAR2(500);
BEGIN
    INSERT INTO STATIONS (
        station_id, station_code, station_name, district, 
        total_bays, distance_to_hub_m, vulnerability_score, station_status
    ) VALUES (
        'BS999', 'BS999', 'VoltSwap Lake Kivu Hub', 'Rubavu', 
        8, 150000, 0.400, 'ACTIVE'
    );
    DBMS_OUTPUT.PUT_LINE('[TEST FAILED] Invalid CHECK constraint value was unexpectedly accepted!');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_err := SQLCODE;
        v_msg := SQLERRM;
        IF v_err = -2290 THEN
            DBMS_OUTPUT.PUT_LINE('[TEST PASSED] ORA-02290 caught successfully.');
            DBMS_OUTPUT.PUT_LINE('  -> Constraint Name: CK_STATIONS_DISTRICT');
            DBMS_OUTPUT.PUT_LINE('  -> Oracle Error Message: ' || v_msg);
        ELSE
            DBMS_OUTPUT.PUT_LINE('[UNEXPECTED ERROR] ' || v_msg);
        END IF;
        ROLLBACK;
END;
/

-- -------------------------------------------------------------------------
-- TEST 6: CHECK CONSTRAINT VIOLATION (ck_batteries_soc)
-- Expecting: ORA-02290 (Invalid current_soc_pct = 125 > 100)
-- -------------------------------------------------------------------------
PROMPT >>> TEST 6: CHECK CONSTRAINT VIOLATION (Inserting battery with SoC 125% > 100%)
DECLARE
    v_err NUMBER;
    v_msg VARCHAR2(500);
BEGIN
    INSERT INTO BATTERIES (
        battery_id, serial_number, model_id, current_station_id,
        current_soc_pct, health_status, total_swaps
    ) VALUES (
        'BAT_9999', 'BAT-CAR-9999', 'MOD_01', 'BS007',
        125, 'CHARGED', 0
    );
    DBMS_OUTPUT.PUT_LINE('[TEST FAILED] Invalid SoC CHECK value was unexpectedly accepted!');
    ROLLBACK;
EXCEPTION
    WHEN OTHERS THEN
        v_err := SQLCODE;
        v_msg := SQLERRM;
        IF v_err = -2290 THEN
            DBMS_OUTPUT.PUT_LINE('[TEST PASSED] ORA-02290 caught successfully.');
            DBMS_OUTPUT.PUT_LINE('  -> Constraint Name: CK_BATTERIES_SOC');
            DBMS_OUTPUT.PUT_LINE('  -> Oracle Error Message: ' || v_msg);
        ELSE
            DBMS_OUTPUT.PUT_LINE('[UNEXPECTED ERROR] ' || v_msg);
        END IF;
        ROLLBACK;
END;
/

PROMPT ============================================================================
PROMPT VERIFYING ALL CONSTRAINTS ARE ENABLED AND VALIDATED IN ORACLE DATA DICTIONARY
PROMPT ============================================================================
SET FEEDBACK ON;

COLUMN table_name FORMAT A24;
COLUMN constraint_name FORMAT A32;
COLUMN constraint_type FORMAT A4;
COLUMN status FORMAT A10;
COLUMN validated FORMAT A12;

SELECT 
    table_name,
    constraint_name,
    constraint_type,
    status,
    validated
FROM user_constraints
WHERE table_name IN (
    'STATIONS', 'BATTERY_MODELS', 'CUSTOMERS', 'BATTERIES',
    'STATION_DAILY_METRICS', 'STATION_DISRUPTIONS',
    'SWAP_TRANSACTIONS', 'PAYMENTS', 'BATTERY_INSPECTIONS'
)
ORDER BY table_name, constraint_type, constraint_name;

PROMPT Task 3 constraint testing completed successfully.
