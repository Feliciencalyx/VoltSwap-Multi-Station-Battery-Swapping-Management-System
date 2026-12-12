/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/procedures/03_prc_process_battery_swap.sql
  Description:  Core Atomic Swap Transaction Procedure using IN, OUT, and IN OUT
                parameters plus SAVEPOINT protection. Updates 4 tables in one
                unit of work: SWAP_TRANSACTIONS, PAYMENTS, and BATTERIES (in/out).
============================================================================
*/

CREATE OR REPLACE PROCEDURE prc_process_battery_swap (
    p_customer_id     IN     CUSTOMERS.customer_id%TYPE,
    p_station_id      IN     STATIONS.station_id%TYPE,
    p_battery_in_id   IN     BATTERIES.battery_id%TYPE,
    p_battery_out_id  IN     BATTERIES.battery_id%TYPE,
    p_payment_method  IN     PAYMENTS.payment_method%TYPE,
    p_attendant_name  IN     SWAP_TRANSACTIONS.attendant_name%TYPE,
    p_io_cust_tier    IN OUT VARCHAR2,
    p_out_swap_id     OUT    SWAP_TRANSACTIONS.swap_id%TYPE,
    p_out_fee_rwf     OUT    PAYMENTS.amount_rwf%TYPE
)
IS
    v_cust_status     CUSTOMERS.account_status%TYPE;
    v_bat_out_model   BATTERIES.model_id%TYPE;
    v_bat_out_soc     BATTERIES.current_soc_pct%TYPE;
    v_bat_in_soc      BATTERIES.current_soc_pct%TYPE;
    v_bat_in_model    BATTERIES.model_id%TYPE;
    v_bat_in_status   BATTERIES.health_status%TYPE;
    v_bat_in_station  BATTERIES.current_station_id%TYPE;
    v_capacity_kwh    BATTERY_MODELS.capacity_kwh%TYPE;
    v_net_energy_kwh  SWAP_TRANSACTIONS.energy_consumed_kwh%TYPE;
    v_val_result      VARCHAR2(300);
    v_seq_num         NUMBER;
    v_new_pay_id      PAYMENTS.payment_id%TYPE;

    e_inactive_cust   EXCEPTION;
    e_same_battery    EXCEPTION;
    e_battery_not_rdy EXCEPTION;
    e_battery_in_invalid EXCEPTION;
    e_battery_model_mismatch EXCEPTION;
BEGIN
    SAVEPOINT sp_before_swap;

    IF UPPER(TRIM(p_battery_in_id)) = UPPER(TRIM(p_battery_out_id)) THEN
        RAISE e_same_battery;
    END IF;

    -- 1. Validate Customer Account Standing
    SELECT account_status
    INTO v_cust_status
    FROM CUSTOMERS
    WHERE customer_id = UPPER(TRIM(p_customer_id));

    IF v_cust_status != 'ACTIVE' THEN
        RAISE e_inactive_cust;
    END IF;

    -- 2. Normalize IN OUT customer tier parameter
    IF UPPER(TRIM(NVL(p_io_cust_tier, 'PRIVATE_CAR'))) IN ('COMMERCIAL_TAXI', 'CORPORATE_FLEET', 'PRIVATE_CAR') THEN
        p_io_cust_tier := UPPER(TRIM(p_io_cust_tier));
    ELSE
        p_io_cust_tier := 'PRIVATE_CAR';
    END IF;

    -- 3. Pre-screen outgoing battery pack via validation function
    v_val_result := fn_validate_battery_ready(p_battery_out_id, p_station_id);
    IF v_val_result != 'VALID' THEN
        RAISE e_battery_not_rdy;
    END IF;

    -- 4. Lock outgoing and incoming battery rows for atomic state swap
    SELECT current_soc_pct, model_id
    INTO v_bat_out_soc, v_bat_out_model
    FROM BATTERIES
    WHERE battery_id = UPPER(TRIM(p_battery_out_id))
    FOR UPDATE;

    SELECT current_soc_pct, model_id, health_status, current_station_id
    INTO v_bat_in_soc, v_bat_in_model, v_bat_in_status, v_bat_in_station
    FROM BATTERIES
    WHERE battery_id = UPPER(TRIM(p_battery_in_id))
    FOR UPDATE;

    IF v_bat_in_status != 'PENDING_INSPECTION'
       OR v_bat_in_soc >= pkg_voltswap_config.c_min_release_soc_pct
       OR v_bat_in_station != UPPER(TRIM(p_station_id)) THEN
        RAISE e_battery_in_invalid;
    END IF;
    IF v_bat_in_model != v_bat_out_model THEN
        RAISE e_battery_model_mismatch;
    END IF;

    -- 5. Compute net kWh replenished and billing fee via centralized calculation function
    SELECT capacity_kwh
    INTO v_capacity_kwh
    FROM BATTERY_MODELS
    WHERE model_id = v_bat_out_model;

    v_net_energy_kwh := ROUND(v_capacity_kwh * ((v_bat_out_soc - v_bat_in_soc) / 100.0), 2);
    IF v_net_energy_kwh < pkg_voltswap_config.c_min_energy_kwh THEN
        v_net_energy_kwh := pkg_voltswap_config.c_min_energy_kwh;
    END IF;

    p_out_fee_rwf := fn_calculate_swap_fee(v_bat_in_soc, v_bat_out_soc, v_bat_out_model, p_io_cust_tier);

    -- 6. Generate sequential transaction identifiers
    SELECT NVL(MAX(TO_NUMBER(REGEXP_SUBSTR(swap_id, '[0-9]+$'))), 10000) + 1
    INTO v_seq_num
    FROM SWAP_TRANSACTIONS;

    p_out_swap_id := 'SWP_2023_' || LPAD(TO_CHAR(v_seq_num), 5, '0');
    v_new_pay_id  := 'PAY_2023_' || LPAD(TO_CHAR(v_seq_num), 5, '0');

    -- 7. Insert SWAP_TRANSACTIONS ledger row
    INSERT INTO SWAP_TRANSACTIONS (
        swap_id, customer_id, station_id, battery_in_id, battery_out_id,
        returned_soc_pct, issued_soc_pct, energy_consumed_kwh, swap_time, attendant_name
    ) VALUES (
        p_out_swap_id, UPPER(TRIM(p_customer_id)), UPPER(TRIM(p_station_id)),
        UPPER(TRIM(p_battery_in_id)), UPPER(TRIM(p_battery_out_id)),
        v_bat_in_soc, v_bat_out_soc, v_net_energy_kwh, SYSTIMESTAMP, TRIM(p_attendant_name)
    );

    -- 8. Insert PAYMENTS settlement row
    INSERT INTO PAYMENTS (
        payment_id, swap_id, amount_rwf, payment_method, payment_status, payment_time
    ) VALUES (
        v_new_pay_id, p_out_swap_id, p_out_fee_rwf, UPPER(TRIM(p_payment_method)), 'COMPLETED', SYSTIMESTAMP
    );

    -- 9. Transition incoming returned battery to PENDING_INSPECTION at hub
    UPDATE BATTERIES
    SET current_station_id = UPPER(TRIM(p_station_id)),
        health_status      = 'PENDING_INSPECTION',
        total_swaps        = total_swaps + 1
    WHERE battery_id = UPPER(TRIM(p_battery_in_id));

    -- 10. Transition outgoing issued battery to IN_USE on road
    UPDATE BATTERIES
    SET current_station_id = NULL,
        health_status      = 'IN_USE',
        total_swaps        = total_swaps + 1
    WHERE battery_id = UPPER(TRIM(p_battery_out_id));

EXCEPTION
    WHEN e_same_battery THEN
        ROLLBACK TO sp_before_swap;
        RAISE_APPLICATION_ERROR(-20019, 'Incoming and outgoing battery IDs cannot be identical.');
    WHEN e_inactive_cust THEN
        ROLLBACK TO sp_before_swap;
        RAISE_APPLICATION_ERROR(-20020, 'Customer ' || p_customer_id || ' status is ' || v_cust_status || '. Swap denied.');
    WHEN e_battery_not_rdy THEN
        ROLLBACK TO sp_before_swap;
        RAISE_APPLICATION_ERROR(-20021, v_val_result);
    WHEN e_battery_in_invalid THEN
        ROLLBACK TO sp_before_swap;
        RAISE_APPLICATION_ERROR(-20026, 'Returned pack must be below release SoC, pending inspection, and located at the selected station.');
    WHEN e_battery_model_mismatch THEN
        ROLLBACK TO sp_before_swap;
        RAISE_APPLICATION_ERROR(-20027, 'Returned and issued battery packs must use the same car model.');
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO sp_before_swap;
        RAISE_APPLICATION_ERROR(-20024, 'Customer, station, or battery identifier was not found.');
    WHEN OTHERS THEN
        ROLLBACK TO sp_before_swap;
        RAISE_APPLICATION_ERROR(-20025, 'Swap transaction aborted and rolled back cleanly: ' || SQLERRM);
END prc_process_battery_swap;
/

SHOW ERRORS PROCEDURE prc_process_battery_swap;

