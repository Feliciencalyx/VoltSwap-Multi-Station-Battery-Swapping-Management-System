-- Course: INSY 8311 - Database Development with PL/SQL
-- Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
-- Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

SET PAGESIZE 100
SET LINESIZE 220
ALTER SESSION SET CONTAINER = B_197_FELICIEN_VOLTSWAP_DB;
SPOOL screenshots/final_local_oracle_verification.log REPLACE
PROMPT PDB AND ARCHIVE MODE
SELECT name, open_mode, log_mode FROM v$database;
SELECT name, open_mode FROM v$pdbs WHERE name='B_197_FELICIEN_VOLTSWAP_DB';
PROMPT PROJECT DATA COUNTS
SELECT 'STATIONS' entity, COUNT(*) row_count FROM felicien_admin.stations UNION ALL
SELECT 'STATION_DAILY_METRICS', COUNT(*) FROM felicien_admin.station_daily_metrics UNION ALL
SELECT 'STATION_DISRUPTIONS', COUNT(*) FROM felicien_admin.station_disruptions UNION ALL
SELECT 'SWAP_TRANSACTIONS', COUNT(*) FROM felicien_admin.swap_transactions UNION ALL
SELECT 'PAYMENTS', COUNT(*) FROM felicien_admin.payments UNION ALL
SELECT 'BATTERIES', COUNT(*) FROM felicien_admin.batteries UNION ALL
SELECT 'BSS_HOURLY_DEMAND', COUNT(*) FROM felicien_admin.bss_hourly_demand;
PROMPT TARIFF RATIO SUMMARY
SELECT COUNT(*) payment_rows, MIN(ROUND(p.amount_rwf / s.energy_consumed_kwh, 2)) min_rate,
       MAX(ROUND(p.amount_rwf / s.energy_consumed_kwh, 2)) max_rate
FROM felicien_admin.payments p JOIN felicien_admin.swap_transactions s ON s.swap_id=p.swap_id
WHERE s.energy_consumed_kwh > 0;
PROMPT ENABLED PROJECT TRIGGERS
SELECT trigger_name, status FROM dba_triggers
WHERE owner='FELICIEN_ADMIN' AND trigger_name IN (
 'TRG_GUARD_STATIONS_DML','TRG_GUARD_BATTERIES_DML','TRG_GUARD_PAYMENTS_DML','TRG_COMPOUND_SWAPS_AUDIT')
ORDER BY trigger_name;
PROMPT INVALID PROJECT OBJECTS
SELECT COUNT(*) invalid_objects FROM dba_objects
WHERE owner='FELICIEN_ADMIN' AND status='INVALID';
PROMPT ARCHIVE DESTINATION
SELECT dest_id, status, destination FROM v$archive_dest WHERE dest_id=1;
SPOOL OFF
EXIT
