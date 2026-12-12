/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/packages/01_pkg_voltswap_ops_spec.sql
  Description:  Package specification for pkg_voltswap_ops grouping related
                operational reporting, bulk cycle maintenance, telemetry JSON,
                and explicit parameterized swap cursor. Private helpers stay
                hidden inside the package body.
============================================================================
*/

CREATE OR REPLACE PACKAGE pkg_voltswap_ops IS

    -- 1. Anchored User-Defined Record Type
    TYPE t_station_summary_rec IS RECORD (
        station_id        STATIONS.station_id%TYPE,
        station_name      STATIONS.station_name%TYPE,
        district          STATIONS.district%TYPE,
        total_swaps       NUMBER,
        total_energy_kwh  NUMBER(10,2),
        total_revenue_rwf NUMBER(14,2),
        active_batteries  NUMBER
    );

    -- 2. Associative Array Collection Type
    TYPE t_swap_summary_list IS TABLE OF t_station_summary_rec INDEX BY PLS_INTEGER;

    -- 3. Explicit Parameterized Cursor
    CURSOR cur_station_swaps (
        p_station_id  STATIONS.station_id%TYPE,
        p_target_date DATE
    ) RETURN SWAP_TRANSACTIONS%ROWTYPE;

    -- 4. Public Subprograms
    PROCEDURE generate_daily_reconciliation (
        p_station_id  IN STATIONS.station_id%TYPE,
        p_target_date IN DATE DEFAULT TRUNC(SYSDATE)
    );

    PROCEDURE batch_update_battery_cycles (
        p_min_swaps IN BATTERIES.total_swaps%TYPE DEFAULT 1
    );

    FUNCTION get_network_health_index
        RETURN NUMBER;

    FUNCTION get_station_summary_json (
        p_station_id IN STATIONS.station_id%TYPE
    ) RETURN VARCHAR2;

    FUNCTION get_top_stations_bulk (
        p_limit IN PLS_INTEGER DEFAULT 5
    ) RETURN t_swap_summary_list;

END pkg_voltswap_ops;
/

SHOW ERRORS PACKAGE pkg_voltswap_ops;
