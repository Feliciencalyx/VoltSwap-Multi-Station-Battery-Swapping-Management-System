/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/functions/01_fn_calculate_swap_fee.sql
  Description:  Calculation Function - Computes swap tariff in RWF based on
                net energy replenished (kWh) for EV car packs and customer tier
                discounts pulled dynamically from pkg_voltswap_config.
============================================================================
*/

CREATE OR REPLACE FUNCTION fn_calculate_swap_fee (
    p_returned_soc   IN SWAP_TRANSACTIONS.returned_soc_pct%TYPE,
    p_issued_soc     IN SWAP_TRANSACTIONS.issued_soc_pct%TYPE,
    p_model_id       IN BATTERY_MODELS.model_id%TYPE,
    p_customer_tier  IN VARCHAR2 DEFAULT 'PRIVATE_CAR'
) RETURN PAYMENTS.amount_rwf%TYPE
IS
    v_capacity_kwh   BATTERY_MODELS.capacity_kwh%TYPE;
    v_net_energy_kwh SWAP_TRANSACTIONS.energy_consumed_kwh%TYPE;
    v_discount_pct   NUMBER(4,2) := pkg_voltswap_config.c_priv_car_discount;
    v_total_fee      PAYMENTS.amount_rwf%TYPE;

    e_invalid_soc    EXCEPTION;
    e_soc_out_bounds EXCEPTION;
BEGIN
    -- Validate physical SoC bounds (0..100%)
    IF p_returned_soc < 0 OR p_returned_soc > pkg_voltswap_config.c_max_soc_pct
       OR p_issued_soc < 0 OR p_issued_soc > pkg_voltswap_config.c_max_soc_pct THEN
        RAISE e_soc_out_bounds;
    END IF;

    -- Validate positive net energy transfer
    IF p_returned_soc >= p_issued_soc THEN
        RAISE e_invalid_soc;
    END IF;

    -- Lookup EV car battery model capacity dynamically from table (40, 60, 85 kWh)
    SELECT capacity_kwh
    INTO v_capacity_kwh
    FROM BATTERY_MODELS
    WHERE model_id = UPPER(TRIM(p_model_id));

    -- Compute net kWh replenished: (SoC_out - SoC_in)% * Capacity
    v_net_energy_kwh := ROUND(v_capacity_kwh * ((p_issued_soc - p_returned_soc) / 100.0), 2);
    IF v_net_energy_kwh < pkg_voltswap_config.c_min_energy_kwh THEN
        v_net_energy_kwh := pkg_voltswap_config.c_min_energy_kwh;
    END IF;

    -- Apply discount multiplier from centralized config package
    CASE UPPER(TRIM(NVL(p_customer_tier, 'PRIVATE_CAR')))
        WHEN 'COMMERCIAL_TAXI' THEN v_discount_pct := pkg_voltswap_config.c_taxi_discount;
        WHEN 'CORPORATE_FLEET' THEN v_discount_pct := pkg_voltswap_config.c_fleet_discount;
        ELSE v_discount_pct := pkg_voltswap_config.c_priv_car_discount;
    END CASE;

    v_total_fee := ROUND(
        v_net_energy_kwh * pkg_voltswap_config.c_base_rate_rwf * (1.0 - v_discount_pct),
        0
    );

    RETURN v_total_fee;

EXCEPTION
    WHEN e_soc_out_bounds THEN
        RAISE_APPLICATION_ERROR(-20009, 'SoC percentage must be between 0 and ' || pkg_voltswap_config.c_max_soc_pct || '%.');
    WHEN e_invalid_soc THEN
        RAISE_APPLICATION_ERROR(-20010, 'Invalid SoC: Issued car battery charge (' || p_issued_soc || '%) must exceed returned charge (' || p_returned_soc || '%).');
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20011, 'Specified car battery model "' || p_model_id || '" does not exist in BATTERY_MODELS.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20012, 'Unexpected billing calculation error in fn_calculate_swap_fee: ' || SQLERRM);
END fn_calculate_swap_fee;
/

SHOW ERRORS FUNCTION fn_calculate_swap_fee;
