/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/ddl/01_create_tables.sql
  Description:  Physical DDL script creating all 9 tables in the voltswap_data
                tablespace, ordered parent tables before child tables, with
                explicitly named NOT NULL constraints (zero SYS_C... names).
============================================================================
*/

WHENEVER SQLERROR CONTINUE;

-- Drop existing child tables then parent tables
DROP TABLE BATTERY_INSPECTIONS CASCADE CONSTRAINTS PURGE;
DROP TABLE PAYMENTS CASCADE CONSTRAINTS PURGE;
DROP TABLE SWAP_TRANSACTIONS CASCADE CONSTRAINTS PURGE;
DROP TABLE BATTERIES CASCADE CONSTRAINTS PURGE;
DROP TABLE STATION_DAILY_METRICS CASCADE CONSTRAINTS PURGE;
DROP TABLE BSS_HOURLY_DEMAND CASCADE CONSTRAINTS PURGE;
DROP TABLE STATION_DISRUPTIONS CASCADE CONSTRAINTS PURGE;
DROP TABLE CUSTOMERS CASCADE CONSTRAINTS PURGE;
DROP TABLE BATTERY_MODELS CASCADE CONSTRAINTS PURGE;
DROP TABLE STATIONS CASCADE CONSTRAINTS PURGE;
DROP TABLE COUNTRIES CASCADE CONSTRAINTS PURGE;

WHENEVER SQLERROR EXIT SQL.SQLCODE;

PROMPT ============================================================================
PROMPT 1. CREATING PARENT TABLE: STATIONS
PROMPT ============================================================================
CREATE TABLE COUNTRIES (
    country_code        CHAR(2)         CONSTRAINT nn_countries_code NOT NULL,
    country_name        VARCHAR2(80)    CONSTRAINT nn_countries_name NOT NULL,
    currency_code       CHAR(3)         CONSTRAINT nn_countries_currency NOT NULL,
    dialing_code        VARCHAR2(8)     CONSTRAINT nn_countries_dial NOT NULL
) TABLESPACE voltswap_data;

CREATE TABLE STATIONS (
    station_id          VARCHAR2(20)    CONSTRAINT nn_stations_id       NOT NULL,
    station_code        VARCHAR2(20)    CONSTRAINT nn_stations_code     NOT NULL,
    station_name        VARCHAR2(100)   CONSTRAINT nn_stations_name     NOT NULL,
    country_code        CHAR(2)         DEFAULT 'RW' CONSTRAINT nn_stations_country NOT NULL,
    admin_region        VARCHAR2(80)    DEFAULT 'Kigali City' CONSTRAINT nn_stations_region NOT NULL,
    district            VARCHAR2(50)    CONSTRAINT nn_stations_district NOT NULL,
    total_bays          NUMBER(3)       DEFAULT 8     CONSTRAINT nn_stations_bays     NOT NULL,
    distance_to_hub_m   NUMBER(8)       DEFAULT 0     CONSTRAINT nn_stations_dist     NOT NULL,
    vulnerability_score NUMBER(5,3)     DEFAULT 0.500 CONSTRAINT nn_stations_vuln     NOT NULL,
    station_status      VARCHAR2(20)    DEFAULT 'ACTIVE' CONSTRAINT nn_stations_status NOT NULL
) TABLESPACE voltswap_data;

PROMPT ============================================================================
PROMPT 2. CREATING PARENT TABLE: BATTERY_MODELS
PROMPT ============================================================================
CREATE TABLE BATTERY_MODELS (
    model_id            VARCHAR2(20)    CONSTRAINT nn_models_id       NOT NULL,
    model_name          VARCHAR2(50)    CONSTRAINT nn_models_name     NOT NULL,
    capacity_kwh        NUMBER(4,2)     CONSTRAINT nn_models_cap      NOT NULL,
    nominal_voltage     VARCHAR2(10)    CONSTRAINT nn_models_volt     NOT NULL,
    rated_cycles        NUMBER(5)       DEFAULT 1500 CONSTRAINT nn_models_cycles NOT NULL
) TABLESPACE voltswap_data;

PROMPT ============================================================================
PROMPT 3. CREATING PARENT TABLE: CUSTOMERS
PROMPT ============================================================================
CREATE TABLE CUSTOMERS (
    customer_id         VARCHAR2(20)    CONSTRAINT nn_cust_id         NOT NULL,
    customer_name       VARCHAR2(100)   CONSTRAINT nn_cust_name       NOT NULL,
    customer_phone      VARCHAR2(25)    CONSTRAINT nn_cust_phone      NOT NULL,
    vehicle_plate       VARCHAR2(20)    CONSTRAINT nn_cust_plate      NOT NULL,
    registration_date   DATE            DEFAULT SYSDATE  CONSTRAINT nn_cust_regdate NOT NULL,
    account_status      VARCHAR2(20)    DEFAULT 'ACTIVE' CONSTRAINT nn_cust_status  NOT NULL
) TABLESPACE voltswap_data;

PROMPT ============================================================================
PROMPT 4. CREATING CHILD TABLE: STATION_DISRUPTIONS (Parent: STATIONS)
PROMPT ============================================================================
CREATE TABLE STATION_DISRUPTIONS (
    disruption_id       NUMBER          CONSTRAINT nn_disr_id         NOT NULL,
    station_id          VARCHAR2(20)    CONSTRAINT nn_disr_station    NOT NULL,
    month_recorded      VARCHAR2(10)    CONSTRAINT nn_disr_month      NOT NULL,
    outage_count        NUMBER(4)       DEFAULT 0 CONSTRAINT nn_disr_count NOT NULL,
    remarks             VARCHAR2(255)
) TABLESPACE voltswap_data;

PROMPT ============================================================================
PROMPT 5. CREATING CHILD TABLE: STATION_DAILY_METRICS (Parent: STATIONS)
PROMPT ============================================================================
CREATE TABLE STATION_DAILY_METRICS (
    metric_id               NUMBER          CONSTRAINT nn_metrics_id      NOT NULL,
    station_id              VARCHAR2(20)    CONSTRAINT nn_metrics_stn     NOT NULL,
    operation_date          DATE            CONSTRAINT nn_metrics_date    NOT NULL,
    swap_throughput         NUMBER(5)       DEFAULT 0    CONSTRAINT nn_metrics_tp   NOT NULL,
    unique_batteries_swapped NUMBER(5)      DEFAULT 0    CONSTRAINT nn_metrics_ub   NOT NULL,
    customers_served        NUMBER(5)       DEFAULT 0    CONSTRAINT nn_metrics_cust NOT NULL,
    avg_swap_time_min       NUMBER(4,2)     DEFAULT 1.35 CONSTRAINT nn_metrics_time NOT NULL,
    avg_soc_pct             NUMBER(4,1)     DEFAULT 14.5 CONSTRAINT nn_metrics_soc  NOT NULL
) TABLESPACE voltswap_data;

PROMPT ============================================================================
PROMPT 6. CREATING CHILD TABLE: BATTERIES (Parents: BATTERY_MODELS, STATIONS)
PROMPT ============================================================================
CREATE TABLE BATTERIES (
    battery_id          VARCHAR2(20)    CONSTRAINT nn_bat_id          NOT NULL,
    serial_number       VARCHAR2(30)    CONSTRAINT nn_bat_serial      NOT NULL,
    model_id            VARCHAR2(20)    CONSTRAINT nn_bat_model       NOT NULL,
    current_station_id  VARCHAR2(20),   -- Nullable: ON DELETE SET NULL
    current_soc_pct     NUMBER(3)       DEFAULT 100       CONSTRAINT nn_bat_soc    NOT NULL,
    health_status       VARCHAR2(25)    DEFAULT 'CHARGED' CONSTRAINT nn_bat_status NOT NULL,
    total_swaps         NUMBER(6)       DEFAULT 0         CONSTRAINT nn_bat_swaps  NOT NULL
) TABLESPACE voltswap_data;

PROMPT Creating source table: BSS_HOURLY_DEMAND (aggregate modeled EV swap demand)...
CREATE TABLE BSS_HOURLY_DEMAND (
    demand_timestamp TIMESTAMP CONSTRAINT nn_bss_demand_ts NOT NULL,
    demand_value     NUMBER(8,3) CONSTRAINT nn_bss_demand_value NOT NULL,
    source_name      VARCHAR2(30) DEFAULT 'GA-EVLRU-ACN' CONSTRAINT nn_bss_source NOT NULL,
    CONSTRAINT pk_bss_hourly_demand PRIMARY KEY (demand_timestamp),
    CONSTRAINT chk_bss_demand_nonnegative CHECK (demand_value >= 0)
) TABLESPACE voltswap_data;

PROMPT ============================================================================
PROMPT 7. CREATING CHILD TABLE: SWAP_TRANSACTIONS (Parents: CUSTOMERS, STATIONS, BATTERIES)
PROMPT ============================================================================
CREATE TABLE SWAP_TRANSACTIONS (
    swap_id             VARCHAR2(25)    CONSTRAINT nn_swaps_id        NOT NULL,
    customer_id         VARCHAR2(20)    CONSTRAINT nn_swaps_cust      NOT NULL,
    station_id          VARCHAR2(20)    CONSTRAINT nn_swaps_stn       NOT NULL,
    battery_in_id       VARCHAR2(20)    CONSTRAINT nn_swaps_batin     NOT NULL,
    battery_out_id      VARCHAR2(20)    CONSTRAINT nn_swaps_batout    NOT NULL,
    returned_soc_pct    NUMBER(3)       CONSTRAINT nn_swaps_socin     NOT NULL,
    issued_soc_pct      NUMBER(3)       CONSTRAINT nn_swaps_socout    NOT NULL,
    energy_consumed_kwh NUMBER(6,2)     CONSTRAINT nn_swaps_energy    NOT NULL,
    swap_time           TIMESTAMP       DEFAULT SYSTIMESTAMP CONSTRAINT nn_swaps_time NOT NULL,
    attendant_name      VARCHAR2(100)   CONSTRAINT nn_swaps_attendant NOT NULL
) TABLESPACE voltswap_data;

PROMPT ============================================================================
PROMPT 8. CREATING CHILD TABLE: PAYMENTS (Parent: SWAP_TRANSACTIONS)
PROMPT ============================================================================
CREATE TABLE PAYMENTS (
    payment_id          VARCHAR2(25)    CONSTRAINT nn_pay_id          NOT NULL,
    swap_id             VARCHAR2(25)    CONSTRAINT nn_pay_swap        NOT NULL,
    amount_rwf          NUMBER(10,2)    CONSTRAINT nn_pay_amt         NOT NULL,
    payment_method      VARCHAR2(20)    CONSTRAINT nn_pay_method      NOT NULL,
    payment_status      VARCHAR2(20)    DEFAULT 'COMPLETED'  CONSTRAINT nn_pay_status NOT NULL,
    payment_time        TIMESTAMP       DEFAULT SYSTIMESTAMP CONSTRAINT nn_pay_time   NOT NULL
) TABLESPACE voltswap_data;

PROMPT ============================================================================
PROMPT 9. CREATING CHILD TABLE: BATTERY_INSPECTIONS (Parent: BATTERIES)
PROMPT ============================================================================
CREATE TABLE BATTERY_INSPECTIONS (
    inspection_id       VARCHAR2(25)    CONSTRAINT nn_insp_id         NOT NULL,
    battery_id          VARCHAR2(20)    CONSTRAINT nn_insp_bat        NOT NULL,
    inspector_name      VARCHAR2(100)   CONSTRAINT nn_insp_inspector  NOT NULL,
    inspection_date     TIMESTAMP       DEFAULT SYSTIMESTAMP CONSTRAINT nn_insp_date   NOT NULL,
    physical_result     VARCHAR2(30)    CONSTRAINT nn_insp_result     NOT NULL,
    remarks             VARCHAR2(255)   DEFAULT 'Standard inspection passed - no remarks recorded' CONSTRAINT nn_insp_remarks NOT NULL
) TABLESPACE voltswap_data;

PROMPT All 9 tables created successfully in tablespace voltswap_data.
