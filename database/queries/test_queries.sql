/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/queries/test_queries.sql
  Description:  Comprehensive analytical test queries demonstrating:
                1. Complex multi-table inner and outer joins.
                2. Summary aggregations with GROUP BY, HAVING, and ROLLUP.
                3. Subqueries (scalar, correlated, and IN/EXISTS filters).
                4. View queries demonstrating output for all created views.
============================================================================
*/

SET ECHO ON;
SET FEEDBACK ON;
SET DEFINE OFF;
SET LINESIZE 200;
SET PAGESIZE 60;

PROMPT ============================================================================
PROMPT 1. COMPLEX MULTI-TABLE JOINS (6 TABLES)
PROMPT Audit Trail: Linking Swaps, Drivers, Stations, Battery Packs, Models & Payments
PROMPT ============================================================================
COLUMN swap_id FORMAT A18;
COLUMN customer_name FORMAT A20;
COLUMN vehicle_plate FORMAT A12;
COLUMN station_name FORMAT A25;
COLUMN battery_model FORMAT A15;
COLUMN energy_consumed_kwh FORMAT 990.99;
COLUMN amount_rwf FORMAT 999,999;
COLUMN payment_method FORMAT A14;

SELECT 
    sw.swap_id,
    c.customer_name,
    c.vehicle_plate,
    s.station_name,
    m.model_name AS battery_model,
    sw.energy_consumed_kwh,
    p.amount_rwf,
    p.payment_method
FROM SWAP_TRANSACTIONS sw
JOIN CUSTOMERS c ON sw.customer_id = c.customer_id
JOIN STATIONS s ON sw.station_id = s.station_id
JOIN BATTERIES b ON sw.battery_out_id = b.battery_id
JOIN BATTERY_MODELS m ON b.model_id = m.model_id
JOIN PAYMENTS p ON sw.swap_id = p.swap_id
WHERE s.district = 'Gasabo'
ORDER BY sw.swap_time DESC
FETCH FIRST 10 ROWS ONLY;

PROMPT ============================================================================
PROMPT 2. SUMMARY AGGREGATIONS WITH GROUP BY AND ROLLUP
PROMPT Financial and Telemetry Aggregation by District and Station Code
PROMPT ============================================================================
COLUMN district FORMAT A15;
COLUMN station_code FORMAT A12;
COLUMN total_completed_swaps FORMAT 999,999;
COLUMN total_revenue_rwf FORMAT 999,999,999;
COLUMN avg_energy_per_swap FORMAT 990.9;

SELECT 
    NVL(s.district, 'ALL DISTRICTS') AS district,
    NVL(s.station_code, 'ALL STATIONS') AS station_code,
    COUNT(sw.swap_id) AS total_completed_swaps,
    SUM(p.amount_rwf) AS total_revenue_rwf,
    ROUND(AVG(sw.energy_consumed_kwh), 1) AS avg_energy_per_swap
FROM STATIONS s
LEFT JOIN SWAP_TRANSACTIONS sw ON s.station_id = sw.station_id
LEFT JOIN PAYMENTS p ON sw.swap_id = p.swap_id
GROUP BY ROLLUP(s.district, s.station_code)
HAVING COUNT(sw.swap_id) > 0 OR s.district IS NULL
ORDER BY s.district, s.station_code;

PROMPT ============================================================================
PROMPT 3. ADVANCED ANALYTICAL SUBQUERIES
PROMPT 3A. Stations whose average daily throughput exceeds the citywide average
PROMPT ============================================================================
COLUMN station_id FORMAT A12;
COLUMN station_name FORMAT A28;
COLUMN station_avg_throughput FORMAT 990.9;
COLUMN citywide_avg_throughput FORMAT 990.9;

SELECT 
    s.station_id,
    s.station_name,
    ROUND(AVG(m.swap_throughput), 1) AS station_avg_throughput,
    (SELECT ROUND(AVG(swap_throughput), 1) FROM STATION_DAILY_METRICS) AS citywide_avg_throughput
FROM STATIONS s
JOIN STATION_DAILY_METRICS m ON s.station_id = m.station_id
GROUP BY s.station_id, s.station_name
HAVING AVG(m.swap_throughput) > (SELECT AVG(swap_throughput) FROM STATION_DAILY_METRICS)
ORDER BY station_avg_throughput DESC
FETCH FIRST 8 ROWS ONLY;

PROMPT ============================================================================
PROMPT 3B. Correlated Subquery: High-volume stations with logged outage disruptions
PROMPT ============================================================================
COLUMN outage_events FORMAT 999;

SELECT 
    s.station_id,
    s.station_name,
    s.district,
    s.vulnerability_score,
    (SELECT NVL(SUM(d.outage_count), 0) 
     FROM STATION_DISRUPTIONS d 
     WHERE d.station_id = s.station_id) AS total_outages
FROM STATIONS s
WHERE EXISTS (
    SELECT 1 
    FROM STATION_DISRUPTIONS d 
    WHERE d.station_id = s.station_id AND d.outage_count > 5
)
ORDER BY total_outages DESC;

PROMPT ============================================================================
PROMPT 4. VIEW VERIFICATION QUERIES (TASK 6 DELIVERABLE)
PROMPT 4A. Querying Reporting View: vw_swap_detailed_report
PROMPT ============================================================================
SELECT 
    swap_id, customer_name, vehicle_plate, station_name, battery_model, 
    energy_consumed_kwh, amount_rwf, payment_method, payment_status
FROM vw_swap_detailed_report
FETCH FIRST 6 ROWS ONLY;

PROMPT ============================================================================
PROMPT 4B. Querying Summary View: vw_station_monthly_summary
PROMPT ============================================================================
SELECT 
    station_id, station_name, operational_month, total_swaps_completed, 
    avg_daily_throughput, mean_swap_duration_min, total_monthly_disruptions
FROM vw_station_monthly_summary
ORDER BY total_swaps_completed DESC
FETCH FIRST 8 ROWS ONLY;

PROMPT ============================================================================
PROMPT 4C. Querying Protected View: vw_active_ev_cars (WITH CHECK OPTION)
PROMPT ============================================================================
SELECT customer_id, customer_name, customer_phone, vehicle_plate, account_status
FROM vw_active_ev_cars
FETCH FIRST 6 ROWS ONLY;

PROMPT ============================================================================
PROMPT 4D. Querying Bonus Read-Only View: vw_public_station_telemetry
PROMPT ============================================================================
SELECT station_code, station_name, district, total_bays, vulnerability_score, station_status
FROM vw_public_station_telemetry
FETCH FIRST 6 ROWS ONLY;

PROMPT Analytical query executions completed successfully.
