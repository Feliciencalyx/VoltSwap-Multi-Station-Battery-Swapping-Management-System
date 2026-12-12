/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/analytics/03_running_total_revenue.sql
  Business Q3:  What is the cumulative (running total) swap volume and 7-day
                rolling moving average across October–December 2023, and how
                does live transactional revenue accumulate by payment date?
============================================================================
*/

SET LINESIZE 200;
SET PAGESIZE 60;

COLUMN op_date FORMAT A12;
COLUMN daily_network_swaps FORMAT 999,999;
COLUMN running_total_swaps FORMAT 999,999,999;
COLUMN moving_avg_7day FORMAT 999,990.9;

WITH daily_network AS (
    SELECT
        operation_date,
        SUM(swap_throughput) AS daily_network_swaps,
        SUM(customers_served) AS daily_drivers
    FROM STATION_DAILY_METRICS
    GROUP BY operation_date
)
SELECT
    TO_CHAR(operation_date, 'YYYY-MM-DD') AS op_date,
    daily_network_swaps,
    daily_drivers,
    SUM(daily_network_swaps) OVER (ORDER BY operation_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total_swaps,
    ROUND(AVG(daily_network_swaps) OVER (ORDER BY operation_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS moving_avg_7day
FROM daily_network
ORDER BY operation_date
FETCH FIRST 20 ROWS ONLY;

PROMPT >>> Cumulative Transactional Revenue Running Total (SWAP_TRANSACTIONS + PAYMENTS):
COLUMN tx_day FORMAT A12;
COLUMN day_swaps FORMAT 999;
COLUMN day_revenue_rwf FORMAT 999,999,999;
COLUMN cumulative_revenue_rwf FORMAT 999,999,999;

WITH daily_rev AS (
    SELECT
        TRUNC(sw.swap_time) AS tx_date,
        COUNT(*) AS day_swaps,
        SUM(p.amount_rwf) AS day_revenue_rwf
    FROM SWAP_TRANSACTIONS sw
    JOIN PAYMENTS p ON sw.swap_id = p.swap_id
    GROUP BY TRUNC(sw.swap_time)
)
SELECT
    TO_CHAR(tx_date, 'YYYY-MM-DD') AS tx_day,
    day_swaps,
    day_revenue_rwf,
    SUM(day_revenue_rwf) OVER (ORDER BY tx_date) AS cumulative_revenue_rwf
FROM daily_rev
ORDER BY tx_date
FETCH FIRST 15 ROWS ONLY;
