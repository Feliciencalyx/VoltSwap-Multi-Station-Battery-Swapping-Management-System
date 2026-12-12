/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/packages/00_pkg_voltswap_config.sql
  Description:  Centralized configuration package specification holding tunable
                tariffs, safety thresholds, discount rates, and lifecycle rules
                so zero business magic numbers are hardcoded inside subprograms.
============================================================================
*/

CREATE OR REPLACE PACKAGE pkg_voltswap_config IS

    -- Standard commercial energy rate (RWF per kWh replenished for EV cars)
    c_base_rate_rwf         CONSTANT NUMBER(6,2) := 350.00;

    -- Customer loyalty / fleet tier discount multipliers
    c_priv_car_discount     CONSTANT NUMBER(4,2) := 0.00;
    c_taxi_discount         CONSTANT NUMBER(4,2) := 0.10;
    c_fleet_discount        CONSTANT NUMBER(4,2) := 0.15;

    -- Battery safety and energy billing bounds
    c_min_release_soc_pct   CONSTANT NUMBER(3)   := 90;
    c_max_soc_pct           CONSTANT NUMBER(3)   := 100;
    c_min_energy_kwh        CONSTANT NUMBER(4,2) := 0.50;

    -- Battery cycle-life health grade thresholds (% of rated_cycles)
    c_grade_a_max_pct       CONSTANT NUMBER(5,2) := 40.00;
    c_grade_b_max_pct       CONSTANT NUMBER(5,2) := 75.00;
    c_grade_c_max_pct       CONSTANT NUMBER(5,2) := 95.00;

END pkg_voltswap_config;
/

SHOW ERRORS PACKAGE pkg_voltswap_config;
