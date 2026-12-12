-- Course: INSY 8311 - Database Development with PL/SQL
-- Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
-- Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 220
SET PAGESIZE 100
ALTER SESSION SET CONTAINER = B_197_FELICIEN_VOLTSWAP_DB;
ALTER SESSION SET CURRENT_SCHEMA = FELICIEN_ADMIN;
SPOOL database/tests/evidence/phase6_test_results.log REPLACE
@@02_phase6_security_and_trigger_tests.sql
SPOOL OFF
EXIT
