/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/plsql/analytics/01_rank_stations_by_throughput.sql
  Business Q1:  Which electric car swapping stations rank highest and lowest
                within each district (Nyarugenge, Gasabo, Kicukiro) across the
                92-day generated demonstration window, and how should spare battery inventory
                be rebalanced across them?
============================================================================
*/

SET LINESIZE 200;
SET PAGESIZE 60;

COLUMN district FORMAT A12;
COLUMN station_id FORMAT A10;
COLUMN station_name FORMAT A26;
COLUMN total_92d_swaps FORMAT 999,999;
COLUMN district_rank FORMAT 99;
COLUMN network_dense_rank FORMAT 99;
COLUMN row_num FORMAT 99;

WITH station_totals AS (
    SELECT
        s.district,
        s.station_id,
        s.station_name,
        s.total_bays,
        SUM(m.swap_throughput) AS total_92d_swaps,
        ROUND(AVG(m.swap_throughput), 1) AS avg_daily_swaps
    FROM STATIONS s
    JOIN STATION_DAILY_METRICS m ON s.station_id = m.station_id
    GROUP BY s.district, s.station_id, s.station_name, s.total_bays
)
SELECT
    district,
    station_id,
    station_name,
    total_bays,
    total_92d_swaps,
    avg_daily_swaps,
    RANK()       OVER (PARTITION BY district ORDER BY total_92d_swaps DESC) AS district_rank,
    DENSE_RANK() OVER (ORDER BY total_92d_swaps DESC)                      AS network_dense_rank,
    ROW_NUMBER() OVER (PARTITION BY district ORDER BY total_92d_swaps DESC) AS row_num
FROM station_totals
ORDER BY district, district_rank;
