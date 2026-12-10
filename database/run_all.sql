/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/run_all.sql
  Description:  Master deployment script running Phases IV, V, and VI in order:
                - Phase IV: DDL Tables, Constraints, Indexes, Views
                - Phase IV: DML Staging, Cleaning, Parent-First 3NF Loading
                - Phase IV: Constraint, Cascade, Validation & Analytical Tests
                - Phase V:  Config, Functions, Procedures, Package, Window Analytics
                - Phase VI: Holidays, Audit Log, Triggers, Security & SQLi Guard
============================================================================
*/

SET ECHO ON;
SET FEEDBACK ON;
SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;
SET LINESIZE 200;
SET PAGESIZE 100;

PROMPT ============================================================================
PROMPT STARTING COMPLETE VOLTSWAP ORACLE CAPSTONE DEPLOYMENT (PHASES IV - VI)
PROMPT Target PDB: b_197_felicien_voltswap_db | Schema: felicien_admin
PROMPT ============================================================================

-- PART A: PHASE IV DDL
@@ddl/01_create_tables.sql
@@ddl/02_constraints.sql
@@ddl/03_indexes.sql
@@ddl/04_views.sql

-- PART B: PHASE IV DML (STAGING, CLEANING, 3NF LOADING)
@@dml/05_staging_load.sql
@@dml/06_clean.sql
@@dml/07_load_tables.sql
@@dml/08_bss_demand_setup.sql
@@dml/09_seed_demo_station_metrics.sql
@@dml/10_rescale_demo_swaps.sql
@@dml/11_rekey_demo_hubs.sql

-- PART C: PHASE IV TESTS & ANALYTICAL QUERIES
@@tests/08_constraint_tests.sql
@@tests/09_cascade_tests.sql
@@tests/10_validation.sql
@@../queries/test_queries.sql

-- PART D: PHASE V PL/SQL BUSINESS LOGIC & ANALYTICS
@@../plsql/packages/00_pkg_voltswap_config.sql
@@../plsql/functions/01_fn_calculate_swap_fee.sql
@@../plsql/functions/02_fn_validate_battery_ready.sql
@@../plsql/functions/03_fn_check_station_availability.sql
@@../plsql/functions/04_fn_get_battery_health_grade.sql
@@../plsql/procedures/01_prc_register_customer.sql
@@../plsql/procedures/02_prc_log_battery_inspection.sql
@@../plsql/procedures/03_prc_process_battery_swap.sql
@@../plsql/procedures/04_prc_rebalance_station_stock.sql
@@../plsql/packages/01_pkg_voltswap_ops_spec.sql
@@../plsql/packages/02_pkg_voltswap_ops_body.sql
@@../tests/01_phase5_plsql_tests.sql
@@../plsql/analytics/01_rank_stations_by_throughput.sql
@@../plsql/analytics/02_mom_throughput_lag_lead.sql
@@../plsql/analytics/03_running_total_revenue.sql
@@../plsql/analytics/04_quartile_vulnerability_ntile.sql

-- PART E: PHASE VI TRIGGERS, HOLIDAY GUARD, AUDITING & SECURITY
@@../plsql/triggers/01_holiday_and_audit_setup.sql
@@../plsql/triggers/02_fn_check_dml_allowed.sql
@@../plsql/triggers/03_simple_and_compound_triggers.sql
@@../plsql/triggers/04_security_roles_and_sqli_guard.sql
@@../tests/02_phase6_security_and_trigger_tests.sql
@@../queries/audit_queries.sql

PROMPT ============================================================================
PROMPT FULL VOLTSWAP DEPLOYMENT COMPLETED SUCCESSFULLY!
PROMPT ============================================================================
