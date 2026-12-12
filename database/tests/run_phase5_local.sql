-- Course: INSY 8311 - Database Development with PL/SQL
-- Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
-- Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SET PAGESIZE 100
ALTER SESSION SET CONTAINER = B_197_FELICIEN_VOLTSWAP_DB;
ALTER SESSION SET CURRENT_SCHEMA = FELICIEN_ADMIN;
SPOOL database/tests/evidence/phase5_test_results.log REPLACE
@@01_phase5_plsql_tests.sql
SPOOL OFF
EXIT
