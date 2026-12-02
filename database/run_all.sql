/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/run_all.sql
  Description:  Master deployment and verification script running all deliverables
                in strict architectural order:
                - Phase IV: DDL Tables, Constraints, Indexes, Views
                - Phase IV: DML Staging, Cleaning Pipeline, 3NF Table Loading
                - Phase IV: Constraint Tests, Cascade Tests, Validation Audits
                - Queries: Multi-Table Joins, Rollup Aggregations, Subqueries, Views
                - Phase V:  PL/SQL Functions, Procedures, Packages
                - Phase VI: Auditing Tables, Autonomous Logs, Triggers
============================================================================
*/

SET ECHO ON;
SET FEEDBACK ON;
SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;
SET LINESIZE 200;
SET PAGESIZE 100;

PROMPT ============================================================================
PROMPT STARTING COMPLETE VOLTSWAP ORACLE CAPSTONE DEPLOYMENT
PROMPT Target PDB: b_197_felicien_voltswap_db | Schema: felicien_admin
PROMPT ============================================================================

-- -------------------------------------------------------------------------
-- PART A: PHASE IV DDL (TABLES, CONSTRAINTS, INDEXES, VIEWS)
-- -------------------------------------------------------------------------
PROMPT
PROMPT >>> STEP 1: Creating 9 Production 3NF Tables in voltswap_data (Task 1 & 2)...
@database/ddl/01_create_tables.sql;

PROMPT
PROMPT >>> STEP 2: Adding and Validating All Constraints (pk_, fk_, uq_, ck_) (Task 2)...
@database/ddl/02_constraints.sql;

PROMPT
PROMPT >>> STEP 3: Creating Indexes in voltswap_idx and Execution Plan Audits (Task 5)...
@database/ddl/03_indexes.sql;

PROMPT
PROMPT >>> STEP 4: Creating Mandatory Views (Reporting, Summary, Check Option) (Task 6)...
@database/ddl/04_views.sql;

-- -------------------------------------------------------------------------
-- PART B: PHASE IV DML (STAGING, CLEANING, 3NF LOADING)
-- -------------------------------------------------------------------------
PROMPT
PROMPT >>> STEP 5: Loading Raw Empirical Dataset into Staging Tables (Task 7)...
@database/dml/05_staging_load.sql;

PROMPT
PROMPT >>> STEP 6: Executing Data Cleaning, Trimming, and Deduplication Pipeline (Task 8)...
@database/dml/06_clean.sql;

PROMPT
PROMPT >>> STEP 7: Loading Clean Staging Data into Production 3NF Tables (Task 9)...
@database/dml/07_load_tables.sql;

-- -------------------------------------------------------------------------
-- PART C: PHASE IV TEST SUITES & VALIDATION AUDITS
-- -------------------------------------------------------------------------
PROMPT
PROMPT >>> STEP 8: Running Constraint Violation Test Suite (Task 3)...
@database/tests/08_constraint_tests.sql;

PROMPT
PROMPT >>> STEP 9: Running Referential Integrity Cascade Test Suite (Task 4)...
@database/tests/09_cascade_tests.sql;

PROMPT
PROMPT >>> STEP 10: Running Comprehensive Data Validation Audit (Task 10)...
@database/tests/10_validation.sql;

PROMPT
PROMPT >>> STEP 11: Running Advanced Analytical Business Queries...
@queries/test_queries.sql;

-- -------------------------------------------------------------------------
-- PART D: PHASE V & VI PL/SQL BUSINESS LOGIC & AUDITING
-- -------------------------------------------------------------------------
PROMPT
PROMPT >>> STEP 12: Compiling Stored Functions (Phase V)...
@database/plsql/01_functions.sql;

PROMPT
PROMPT >>> STEP 13: Compiling Stored Procedures (Phase V)...
@database/plsql/02_procedures.sql;

PROMPT
PROMPT >>> STEP 14: Compiling Package Specification (Phase V)...
@database/plsql/03_package_spec.sql;

PROMPT
PROMPT >>> STEP 15: Compiling Package Body (Phase V)...
@database/plsql/04_package_body.sql;

PROMPT
PROMPT >>> STEP 16: Creating Audit Tables and Autonomous Logging (Phase VI)...
@database/audit/01_audit_tables.sql;

PROMPT
PROMPT >>> STEP 17: Creating Business Enforcement & Security Triggers (Phase VI)...
@database/audit/02_triggers.sql;

PROMPT
PROMPT >>> STEP 18: Running End-to-End Test Success Cases...
@database/tests/test_success_cases.sql;

PROMPT
PROMPT >>> STEP 19: Running Security and Exception Error Cases...
@database/tests/test_error_cases.sql;

PROMPT
PROMPT ============================================================================
PROMPT ALL 19 STEPS COMPLETED SUCCESSFULLY! VOLTSWAP DATABASE IS 100% OPERATIONAL.
PROMPT ============================================================================
