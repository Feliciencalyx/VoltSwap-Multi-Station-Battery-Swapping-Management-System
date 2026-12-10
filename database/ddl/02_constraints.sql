/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/ddl/02_constraints.sql
  Description:  Adds and enables all PRIMARY KEY, FOREIGN KEY, UNIQUE, and
                CHECK constraints using the strict naming conventions.
============================================================================
*/

SET ECHO ON;
SET FEEDBACK ON;

PROMPT ============================================================================
PROMPT 1. PRIMARY KEY CONSTRAINTS (pk_<table>)
PROMPT ============================================================================
ALTER TABLE STATIONS 
    ADD CONSTRAINT pk_stations PRIMARY KEY (station_id);

ALTER TABLE COUNTRIES ADD CONSTRAINT pk_countries PRIMARY KEY (country_code);
ALTER TABLE STATIONS ADD CONSTRAINT fk_stations_countries FOREIGN KEY (country_code) REFERENCES COUNTRIES(country_code);

ALTER TABLE BATTERY_MODELS 
    ADD CONSTRAINT pk_battery_models PRIMARY KEY (model_id);

ALTER TABLE CUSTOMERS 
    ADD CONSTRAINT pk_customers PRIMARY KEY (customer_id);

ALTER TABLE STATION_DISRUPTIONS 
    ADD CONSTRAINT pk_disruptions PRIMARY KEY (disruption_id);

ALTER TABLE STATION_DAILY_METRICS 
    ADD CONSTRAINT pk_daily_metrics PRIMARY KEY (metric_id);

ALTER TABLE BATTERIES 
    ADD CONSTRAINT pk_batteries PRIMARY KEY (battery_id);

ALTER TABLE SWAP_TRANSACTIONS 
    ADD CONSTRAINT pk_swap_transactions PRIMARY KEY (swap_id);

ALTER TABLE PAYMENTS 
    ADD CONSTRAINT pk_payments PRIMARY KEY (payment_id);

ALTER TABLE BATTERY_INSPECTIONS 
    ADD CONSTRAINT pk_battery_inspections PRIMARY KEY (inspection_id);

PROMPT ============================================================================
PROMPT 2. UNIQUE CONSTRAINTS (uq_<table>_<column>)
PROMPT ============================================================================
ALTER TABLE STATIONS 
    ADD CONSTRAINT uq_stations_code UNIQUE (station_code);

ALTER TABLE BATTERY_MODELS 
    ADD CONSTRAINT uq_battery_models_name UNIQUE (model_name);

ALTER TABLE CUSTOMERS 
    ADD CONSTRAINT uq_customers_phone UNIQUE (customer_phone);

ALTER TABLE CUSTOMERS 
    ADD CONSTRAINT uq_customers_plate UNIQUE (vehicle_plate);

ALTER TABLE BATTERIES 
    ADD CONSTRAINT uq_batteries_serial UNIQUE (serial_number);

ALTER TABLE STATION_DAILY_METRICS 
    ADD CONSTRAINT uq_daily_metrics_stn_date UNIQUE (station_id, operation_date);

ALTER TABLE PAYMENTS 
    ADD CONSTRAINT uq_payments_swap_id UNIQUE (swap_id)
    USING INDEX (CREATE UNIQUE INDEX idx_payments_swap_id ON PAYMENTS(swap_id) TABLESPACE voltswap_idx);

PROMPT ============================================================================
PROMPT 3. FOREIGN KEY CONSTRAINTS (fk_<child>_<parent>) WITH REFERENTIAL ACTIONS
PROMPT ============================================================================
-- ON DELETE CASCADE Relationships:
ALTER TABLE STATION_DAILY_METRICS 
    ADD CONSTRAINT fk_daily_metrics_stations 
    FOREIGN KEY (station_id) REFERENCES STATIONS(station_id) 
    ON DELETE CASCADE;

ALTER TABLE STATION_DISRUPTIONS 
    ADD CONSTRAINT fk_disruptions_stations 
    FOREIGN KEY (station_id) REFERENCES STATIONS(station_id) 
    ON DELETE CASCADE;

ALTER TABLE PAYMENTS 
    ADD CONSTRAINT fk_payments_swaps 
    FOREIGN KEY (swap_id) REFERENCES SWAP_TRANSACTIONS(swap_id) 
    ON DELETE CASCADE;

ALTER TABLE BATTERY_INSPECTIONS 
    ADD CONSTRAINT fk_inspections_batteries 
    FOREIGN KEY (battery_id) REFERENCES BATTERIES(battery_id) 
    ON DELETE CASCADE;

-- ON DELETE SET NULL Relationship:
ALTER TABLE BATTERIES 
    ADD CONSTRAINT fk_batteries_stations 
    FOREIGN KEY (current_station_id) REFERENCES STATIONS(station_id) 
    ON DELETE SET NULL;

-- NO ACTION Relationships (Default):
ALTER TABLE BATTERIES 
    ADD CONSTRAINT fk_batteries_models 
    FOREIGN KEY (model_id) REFERENCES BATTERY_MODELS(model_id);

ALTER TABLE SWAP_TRANSACTIONS 
    ADD CONSTRAINT fk_swaps_customers 
    FOREIGN KEY (customer_id) REFERENCES CUSTOMERS(customer_id);

ALTER TABLE SWAP_TRANSACTIONS 
    ADD CONSTRAINT fk_swaps_stations 
    FOREIGN KEY (station_id) REFERENCES STATIONS(station_id);

ALTER TABLE SWAP_TRANSACTIONS 
    ADD CONSTRAINT fk_swaps_batin 
    FOREIGN KEY (battery_in_id) REFERENCES BATTERIES(battery_id);

ALTER TABLE SWAP_TRANSACTIONS 
    ADD CONSTRAINT fk_swaps_batout 
    FOREIGN KEY (battery_out_id) REFERENCES BATTERIES(battery_id);

PROMPT ============================================================================
PROMPT 4. CHECK CONSTRAINTS (ck_<table>_<column>)
PROMPT ============================================================================
-- STATIONS
ALTER TABLE COUNTRIES ADD CONSTRAINT ck_countries_code CHECK (country_code = UPPER(country_code));

ALTER TABLE STATIONS 
    ADD CONSTRAINT ck_stations_total_bays CHECK (total_bays > 0);

ALTER TABLE STATIONS 
    ADD CONSTRAINT ck_stations_distance CHECK (distance_to_hub_m >= 0);

ALTER TABLE STATIONS 
    ADD CONSTRAINT ck_stations_vuln CHECK (vulnerability_score BETWEEN 0.000 AND 5.000);

ALTER TABLE STATIONS 
    ADD CONSTRAINT ck_stations_status CHECK (station_status IN ('ACTIVE', 'DISRUPTED', 'MAINTENANCE', 'OFFLINE'));

-- BATTERY_MODELS
ALTER TABLE BATTERY_MODELS 
    ADD CONSTRAINT ck_battery_models_capacity CHECK (capacity_kwh > 0);

ALTER TABLE BATTERY_MODELS 
    ADD CONSTRAINT ck_battery_models_cycles CHECK (rated_cycles > 0);

-- CUSTOMERS
ALTER TABLE CUSTOMERS 
    ADD CONSTRAINT ck_customers_status CHECK (account_status IN ('ACTIVE', 'SUSPENDED', 'FLAGGED'));

-- BATTERIES
ALTER TABLE BATTERIES 
    ADD CONSTRAINT ck_batteries_soc CHECK (current_soc_pct BETWEEN 0 AND 100);

ALTER TABLE BATTERIES 
    ADD CONSTRAINT ck_batteries_status CHECK (health_status IN (
        'CHARGED', 'CHARGING', 'IN_USE', 'PENDING_INSPECTION', 'MAINTENANCE', 'RETIRED'
    ));

ALTER TABLE BATTERIES 
    ADD CONSTRAINT ck_batteries_swaps CHECK (total_swaps >= 0);

-- STATION_DAILY_METRICS
ALTER TABLE STATION_DAILY_METRICS 
    ADD CONSTRAINT ck_daily_metrics_throughput CHECK (swap_throughput >= 0);

ALTER TABLE STATION_DAILY_METRICS 
    ADD CONSTRAINT ck_daily_metrics_batteries CHECK (unique_batteries_swapped >= 0);

ALTER TABLE STATION_DAILY_METRICS 
    ADD CONSTRAINT ck_daily_metrics_customers CHECK (customers_served >= 0);

ALTER TABLE STATION_DAILY_METRICS 
    ADD CONSTRAINT ck_daily_metrics_time CHECK (avg_swap_time_min > 0);

ALTER TABLE STATION_DAILY_METRICS 
    ADD CONSTRAINT ck_daily_metrics_soc CHECK (avg_soc_pct BETWEEN 0.0 AND 100.0);

-- STATION_DISRUPTIONS
ALTER TABLE STATION_DISRUPTIONS 
    ADD CONSTRAINT ck_disruptions_count CHECK (outage_count >= 0);

-- SWAP_TRANSACTIONS
ALTER TABLE SWAP_TRANSACTIONS 
    ADD CONSTRAINT ck_swaps_soc_in CHECK (returned_soc_pct BETWEEN 0 AND 100);

ALTER TABLE SWAP_TRANSACTIONS 
    ADD CONSTRAINT ck_swaps_soc_out CHECK (issued_soc_pct BETWEEN 0 AND 100);

ALTER TABLE SWAP_TRANSACTIONS 
    ADD CONSTRAINT ck_swaps_energy CHECK (energy_consumed_kwh >= 0);

-- PAYMENTS
ALTER TABLE PAYMENTS 
    ADD CONSTRAINT ck_payments_amount CHECK (amount_rwf >= 0);

ALTER TABLE PAYMENTS 
    ADD CONSTRAINT ck_payments_method CHECK (payment_method IN ('MTN_MOMO', 'AIRTEL_MONEY', 'CARD', 'CASH'));

ALTER TABLE PAYMENTS 
    ADD CONSTRAINT ck_payments_status CHECK (payment_status IN ('COMPLETED', 'PENDING', 'FAILED', 'REFUNDED'));

-- BATTERY_INSPECTIONS
ALTER TABLE BATTERY_INSPECTIONS 
    ADD CONSTRAINT ck_inspections_result CHECK (physical_result IN (
        'PASSED', 'MINOR_SCRATCH', 'VOLTAGE_NORMAL', 'TERMINAL_WEAR', 'FLAGGED_TEST', 'FAILED_DEGRADED'
    ));

PROMPT ============================================================================
PROMPT 5. VERIFYING CONSTRAINT STATUS AND VALIDATION IN ORACLE DATA DICTIONARY
PROMPT ============================================================================
SET LINESIZE 200;
SET PAGESIZE 100;
COLUMN constraint_name FORMAT A32;
COLUMN constraint_type FORMAT A4;
COLUMN table_name FORMAT A24;
COLUMN status FORMAT A10;
COLUMN validated FORMAT A12;

SELECT 
    constraint_name,
    constraint_type,
    table_name,
    status,
    validated
FROM user_constraints
WHERE table_name IN (
    'STATIONS', 'BATTERY_MODELS', 'CUSTOMERS', 'BATTERIES',
    'STATION_DAILY_METRICS', 'STATION_DISRUPTIONS',
    'SWAP_TRANSACTIONS', 'PAYMENTS', 'BATTERY_INSPECTIONS'
)
ORDER BY table_name, constraint_type, constraint_name;
