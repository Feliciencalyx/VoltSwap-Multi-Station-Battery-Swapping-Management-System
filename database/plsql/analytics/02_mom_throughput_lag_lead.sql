/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/analytics/02_mom_throughput_lag_lead.sql
  Business Q2:  How did each station's monthly EV swap throughput change from
                October -> November -> December 2023 compared with the prior
                month (LAG) and upcoming month (LEAD), and did outage spikes
                cause throughput contractions?
============================================================================
*/

SET LINESIZE 200;
SET PAGESIZE 60;

COLUMN station_id FORMAT A10;
COLUMN district FORMAT A12;
COLUMN op_month FORMAT A8;
COLUMN monthly_swaps FORMAT 999,999;
COLUMN prev_month_swaps FORMAT 999,999;
COLUMN next_month_swaps FORMAT 999,999;
COLUMN mom_delta FORMAT S999,990;

WITH monthly_perf AS (
    SELECT
        s.station_id,
        s.district,
        TO_CHAR(m.operation_date, 'YYYY-MM') AS op_month,
        SUM(m.swap_throughput)               AS monthly_swaps,
        NVL((SELECT SUM(d.outage_count)
             FROM STATION_DISRUPTIONS d
             WHERE d.station_id = s.station_id
               AND d.month_recorded = TO_CHAR(m.operation_date, 'YYYY-MM')), 0) AS monthly_outages
    FROM STATIONS s
    JOIN STATION_DAILY_METRICS m ON s.station_id = m.station_id
    GROUP BY s.station_id, s.district, TO_CHAR(m.operation_date, 'YYYY-MM')
)
SELECT
    station_id,
    district,
    op_month,
    monthly_swaps,
    LAG(monthly_swaps, 1)  OVER (PARTITION BY station_id ORDER BY op_month) AS prev_month_swaps,
    LEAD(monthly_swaps, 1) OVER (PARTITION BY station_id ORDER BY op_month) AS next_month_swaps,
    monthly_swaps - NVL(LAG(monthly_swaps, 1) OVER (PARTITION BY station_id ORDER BY op_month), monthly_swaps) AS mom_delta,
    monthly_outages
FROM monthly_perf
WHERE station_id IN ('KGL_020', 'KGL_024', 'KGL_027', 'KGL_001', 'KGL_002', 'KGL_029')
ORDER BY station_id, op_month;
