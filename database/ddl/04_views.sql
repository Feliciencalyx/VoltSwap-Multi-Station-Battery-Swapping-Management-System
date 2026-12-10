/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/ddl/04_views.sql
  Description:  Creates three mandatory views (Reporting, Summary with GROUP BY,
                and Protected View WITH CHECK OPTION / READ ONLY) with justifications
                and test queries demonstrating output.
============================================================================
*/

SET ECHO ON;
SET FEEDBACK ON;
SET DEFINE OFF;

PROMPT ============================================================================
PROMPT 1. REPORTING VIEW: vw_swap_detailed_report
PROMPT Purpose: Joins 6 tables (Swaps, Customers, Stations, Batteries, Models, Payments)
PROMPT          into a single readable report for station auditors and dispatchers.
PROMPT ============================================================================
CREATE OR REPLACE VIEW vw_swap_detailed_report AS
SELECT 
    sw.swap_id,
    sw.swap_time,
    c.customer_id,
    c.customer_name,
    c.vehicle_plate,
    c.account_status AS customer_status,
    s.station_id,
    s.station_name,
    s.district AS station_district,
    m.model_name AS battery_model,
    m.capacity_kwh,
    sw.battery_in_id,
    sw.returned_soc_pct,
    sw.battery_out_id,
    sw.issued_soc_pct,
    sw.energy_consumed_kwh,
    p.amount_rwf,
    p.payment_method,
    p.payment_status,
    sw.attendant_name AS bay_operator
FROM SWAP_TRANSACTIONS sw
JOIN CUSTOMERS c ON sw.customer_id = c.customer_id
JOIN STATIONS s ON sw.station_id = s.station_id
JOIN BATTERIES bin ON sw.battery_in_id = bin.battery_id
JOIN BATTERIES bout ON sw.battery_out_id = bout.battery_id
JOIN BATTERY_MODELS m ON bout.model_id = m.model_id
LEFT JOIN PAYMENTS p ON sw.swap_id = p.swap_id;

PROMPT ============================================================================
PROMPT 2. SUMMARY VIEW: vw_station_monthly_summary
PROMPT Purpose: Uses GROUP BY to aggregate generated station-day fixture metrics into monthly
PROMPT          station performance summaries (totals, averages, and throughput).
PROMPT ============================================================================
CREATE OR REPLACE VIEW vw_station_monthly_summary AS
SELECT 
    s.station_id,
    s.station_name,
    s.district,
    s.total_bays,
    TO_CHAR(m.operation_date, 'YYYY-MM') AS operational_month,
    COUNT(m.operation_date) AS observation_days,
    SUM(m.swap_throughput) AS total_swaps_completed,
    ROUND(AVG(m.swap_throughput), 1) AS avg_daily_throughput,
    SUM(m.unique_batteries_swapped) AS total_unique_batteries,
    SUM(m.customers_served) AS total_drivers_served,
    ROUND(AVG(m.avg_swap_time_min), 2) AS mean_swap_duration_min,
    ROUND(AVG(m.avg_soc_pct), 1) AS mean_arrival_soc_pct,
    NVL((SELECT SUM(d.outage_count) 
         FROM STATION_DISRUPTIONS d 
         WHERE d.station_id = s.station_id 
           AND d.month_recorded = TO_CHAR(m.operation_date, 'YYYY-MM')), 0) AS total_monthly_disruptions
FROM STATIONS s
JOIN STATION_DAILY_METRICS m ON s.station_id = m.station_id
GROUP BY s.station_id, s.station_name, s.district, s.total_bays, TO_CHAR(m.operation_date, 'YYYY-MM');

PROMPT ============================================================================
PROMPT 3. PROTECTED VIEW: vw_active_ev_cars (WITH CHECK OPTION)
PROMPT Purpose: Secures driver vehicle profiles. The WITH CHECK OPTION prevents
PROMPT          operators from updating or inserting cars with non-ACTIVE status.
PROMPT ============================================================================
CREATE OR REPLACE VIEW vw_active_ev_cars AS
SELECT 
    customer_id,
    customer_name,
    customer_phone,
    vehicle_plate,
    registration_date,
    account_status
FROM CUSTOMERS
WHERE account_status = 'ACTIVE'
WITH CHECK OPTION CONSTRAINT ck_vw_active_ev_cars;

PROMPT ============================================================================
PROMPT 4. BONUS PROTECTED VIEW: vw_public_station_telemetry (WITH READ ONLY)
PROMPT Purpose: Provides read-only station telemetry for consumer mobile apps.
PROMPT          Guarantees that no DML mutations can occur through this view.
PROMPT ============================================================================
CREATE OR REPLACE VIEW vw_public_station_telemetry AS
SELECT 
    station_id,
    station_code,
    station_name,
    district,
    total_bays,
    distance_to_hub_m,
    vulnerability_score,
    station_status
FROM STATIONS
WITH READ ONLY;

PROMPT ============================================================================
PROMPT 5. QUERYING EACH VIEW TO DEMONSTRATE RESULTS (TASK 6 REQUIREMENT)
PROMPT ============================================================================
SET LINESIZE 200;
SET PAGESIZE 50;

PROMPT >>> 5A. Querying Reporting View (vw_swap_detailed_report):
SELECT swap_id, customer_name, vehicle_plate, station_name, battery_model, energy_consumed_kwh, amount_rwf, payment_status
FROM vw_swap_detailed_report
FETCH FIRST 5 ROWS ONLY;

PROMPT >>> 5B. Querying Summary View (vw_station_monthly_summary):
SELECT station_id, station_name, operational_month, total_swaps_completed, avg_daily_throughput, mean_swap_duration_min, total_monthly_disruptions
FROM vw_station_monthly_summary
ORDER BY total_swaps_completed DESC
FETCH FIRST 6 ROWS ONLY;

PROMPT >>> 5C. Querying Protected View (vw_active_ev_cars):
SELECT customer_id, customer_name, vehicle_plate, account_status
FROM vw_active_ev_cars
FETCH FIRST 5 ROWS ONLY;

PROMPT Views compiled and tested successfully.
