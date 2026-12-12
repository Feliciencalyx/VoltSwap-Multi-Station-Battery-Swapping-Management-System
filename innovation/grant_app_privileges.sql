-- Course: INSY 8311 - Database Development with PL/SQL
-- Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
-- Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

SET ECHO OFF
SET VERIFY OFF
SET DEFINE OFF
SET SERVEROUTPUT ON

PROMPT Granting least-privilege operational SELECT and EXECUTE permissions to voltswap_app...

-- Recompile any invalidated procedures after table rebuilds
ALTER PROCEDURE felicien_admin.prc_safe_customer_lookup COMPILE;

-- Core operational tables & independent source series (Read-only SELECT; writes go through PL/SQL)
GRANT SELECT ON felicien_admin.stations TO voltswap_app;
GRANT SELECT ON felicien_admin.countries TO voltswap_app;
GRANT SELECT ON felicien_admin.station_daily_metrics TO voltswap_app;
GRANT SELECT ON felicien_admin.station_disruptions TO voltswap_app;
GRANT SELECT ON felicien_admin.battery_models TO voltswap_app;
GRANT SELECT ON felicien_admin.batteries TO voltswap_app;
GRANT SELECT ON felicien_admin.customers TO voltswap_app;
GRANT SELECT ON felicien_admin.swap_transactions TO voltswap_app;
GRANT SELECT ON felicien_admin.payments TO voltswap_app;
GRANT SELECT ON felicien_admin.battery_inspections TO voltswap_app;
GRANT SELECT ON felicien_admin.bss_hourly_demand TO voltswap_app;
GRANT SELECT ON felicien_admin.holidays TO voltswap_app;
GRANT SELECT ON felicien_admin.audit_log TO voltswap_app;

-- Reporting and protected views
GRANT SELECT ON felicien_admin.vw_station_monthly_summary TO voltswap_app;
GRANT SELECT ON felicien_admin.vw_swap_detailed_report TO voltswap_app;
GRANT SELECT ON felicien_admin.vw_active_ev_cars TO voltswap_app;
GRANT SELECT ON felicien_admin.vw_public_station_telemetry TO voltswap_app;

-- PL/SQL functions, procedures, and packages
GRANT EXECUTE ON felicien_admin.fn_calculate_swap_fee TO voltswap_app;
GRANT EXECUTE ON felicien_admin.fn_validate_battery_ready TO voltswap_app;
GRANT EXECUTE ON felicien_admin.fn_check_station_availability TO voltswap_app;
GRANT EXECUTE ON felicien_admin.fn_get_battery_health_grade TO voltswap_app;
GRANT EXECUTE ON felicien_admin.fn_check_dml_allowed TO voltswap_app;
GRANT EXECUTE ON felicien_admin.prc_register_customer TO voltswap_app;
GRANT EXECUTE ON felicien_admin.prc_log_battery_inspection TO voltswap_app;
GRANT EXECUTE ON felicien_admin.prc_process_battery_swap TO voltswap_app;
GRANT EXECUTE ON felicien_admin.prc_rebalance_station_stock TO voltswap_app;
GRANT EXECUTE ON felicien_admin.prc_safe_customer_lookup TO voltswap_app;
GRANT EXECUTE ON felicien_admin.pkg_voltswap_config TO voltswap_app;
GRANT EXECUTE ON felicien_admin.pkg_voltswap_ops TO voltswap_app;

PROMPT Grants applied cleanly to voltswap_app.
