/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/procedures/01_prc_register_customer.sql
  Description:  Onboards a new electric car driver / fleet account using IN
                and OUT parameters, validating Rwandan phone numbers and
                handling duplicate registrations cleanly.
============================================================================
*/

CREATE OR REPLACE PROCEDURE prc_register_customer (
    p_name            IN  CUSTOMERS.customer_name%TYPE,
    p_phone           IN  CUSTOMERS.customer_phone%TYPE,
    p_plate           IN  CUSTOMERS.vehicle_plate%TYPE,
    p_out_customer_id OUT CUSTOMERS.customer_id%TYPE
)
IS
    v_clean_phone CUSTOMERS.customer_phone%TYPE;
    v_clean_plate CUSTOMERS.vehicle_plate%TYPE;
    v_next_num    NUMBER;

    e_empty_name    EXCEPTION;
    e_invalid_phone EXCEPTION;
    e_invalid_plate EXCEPTION;
BEGIN
    SAVEPOINT sp_before_register;

    IF p_name IS NULL OR LENGTH(TRIM(p_name)) < 2 THEN
        RAISE e_empty_name;
    END IF;

    v_clean_phone := TRIM(p_phone);
    IF v_clean_phone IS NULL OR NOT (v_clean_phone LIKE '+2507%' OR v_clean_phone LIKE '07%')
       OR LENGTH(v_clean_phone) < 10 THEN
        RAISE e_invalid_phone;
    END IF;

    v_clean_plate := UPPER(TRIM(p_plate));
    IF v_clean_plate IS NULL OR LENGTH(v_clean_plate) < 5 THEN
        RAISE e_invalid_plate;
    END IF;

    SELECT NVL(MAX(TO_NUMBER(REGEXP_SUBSTR(customer_id, '[0-9]+$'))), 1000) + 1
    INTO v_next_num
    FROM CUSTOMERS;

    p_out_customer_id := 'CUST_' || TO_CHAR(v_next_num);

    INSERT INTO CUSTOMERS (
        customer_id, customer_name, customer_phone, vehicle_plate, registration_date, account_status
    ) VALUES (
        p_out_customer_id, TRIM(p_name), v_clean_phone, v_clean_plate, SYSDATE, 'ACTIVE'
    );

EXCEPTION
    WHEN e_empty_name THEN
        ROLLBACK TO sp_before_register;
        RAISE_APPLICATION_ERROR(-20029, 'Customer name must contain at least 2 characters.');
    WHEN e_invalid_phone THEN
        ROLLBACK TO sp_before_register;
        RAISE_APPLICATION_ERROR(-20030, 'Invalid Rwandan phone format "' || p_phone || '". Must begin with +2507 or 07 (10+ chars).');
    WHEN e_invalid_plate THEN
        ROLLBACK TO sp_before_register;
        RAISE_APPLICATION_ERROR(-20032, 'Invalid EV license plate "' || p_plate || '".');
    WHEN DUP_VAL_ON_INDEX THEN
        ROLLBACK TO sp_before_register;
        RAISE_APPLICATION_ERROR(-20031, 'Duplicate driver: Phone (' || v_clean_phone || ') or plate (' || v_clean_plate || ') is already registered.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_before_register;
        RAISE_APPLICATION_ERROR(-20033, 'Failed to register EV customer: ' || SQLERRM);
END prc_register_customer;
/

SHOW ERRORS PROCEDURE prc_register_customer;
