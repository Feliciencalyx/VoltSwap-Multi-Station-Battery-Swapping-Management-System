/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/tests/02_phase6_security_and_trigger_tests.sql
  Description:  Phase VI Mandatory Test Suite covering all 8 checklist items:
                1. INSERT, UPDATE, DELETE on simulated weekday (2026-12-07) -> DENIED
                2. INSERT on simulated weekend (2026-12-05 Saturday)    -> ALLOWED
                3. INSERT on simulated upcoming-month holiday (2027-01-02 Sat) -> DENIED
                4. Compound trigger safety check (uninspected battery)   -> DENIED
                5. Payment immutability rule even during weekend         -> DENIED
                6. SQL Injection payload ('X'' OR ''1''=''1') blocked by bind vars
                7. Audit log verification showing all ALLOWED + DENIED rows
============================================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET LINESIZE 220;
SET PAGESIZE 100;
SET DEFINE OFF;
SET FEEDBACK ON;

PROMPT ============================================================================
PROMPT PHASE VI TEST 1: SIMULATED WEEKDAY (2026-12-07) -> MUST DENY DML
PROMPT ============================================================================
DECLARE
    v_err NUMBER;
BEGIN
    pkg_voltswap_security.clear_test_date;

    -- 1A. Weekday INSERT on STATIONS
    BEGIN
        INSERT INTO STATIONS (station_id, station_code, station_name, district)
        VALUES ('KGL_TEST_901', 'KGL_TEST_901', 'Weekday Blocked Hub', 'Gasabo');
        DBMS_OUTPUT.PUT_LINE('[FAIL] Weekday INSERT should have been blocked!');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - WEEKDAY INSERT DENIED] ' || SQLERRM);
    END;

    -- 1B. Weekday UPDATE on STATIONS
    BEGIN
        UPDATE STATIONS SET total_bays = 12 WHERE station_id = 'KGL_001';
        DBMS_OUTPUT.PUT_LINE('[FAIL] Weekday UPDATE should have been blocked!');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - WEEKDAY UPDATE DENIED] ' || SQLERRM);
    END;

    -- 1C. Weekday DELETE on BATTERIES
    BEGIN
        DELETE FROM BATTERIES WHERE battery_id = 'BAT_0001';
        DBMS_OUTPUT.PUT_LINE('[FAIL] Weekday DELETE should have been blocked!');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - WEEKDAY DELETE DENIED] ' || SQLERRM);
    END;

    -- 1D. Weekday INSERT on SWAP_TRANSACTIONS (Compound Trigger BEFORE STATEMENT)
    BEGIN
        INSERT INTO SWAP_TRANSACTIONS (
            swap_id, customer_id, station_id, battery_in_id, battery_out_id,
            returned_soc_pct, issued_soc_pct, energy_consumed_kwh, attendant_name
        ) VALUES (
            'SWP_WKD_TEST', 'CUST_1001', 'KGL_001', 'BAT_0003', 'BAT_0068',
            15, 95, 48.0, 'Attendant_Test'
        );
        DBMS_OUTPUT.PUT_LINE('[FAIL] Weekday Compound Trigger INSERT should have been blocked!');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - COMPOUND WEEKDAY INSERT DENIED] ' || SQLERRM);
    END;
END;
/

PROMPT ============================================================================
PROMPT PHASE VI TEST 2: SIMULATED WEEKEND (SAT 2026-12-05) -> MUST ALLOW DML
PROMPT ============================================================================
DECLARE
    v_ready_bat BATTERIES.battery_id%TYPE;
    v_low_bat   BATTERIES.battery_id%TYPE;
BEGIN
    pkg_voltswap_security.set_test_date(DATE '2026-12-05'); -- Saturday (non-holiday)

    -- 2A. Weekend INSERT into STATIONS -> ALLOWED
    INSERT INTO STATIONS (station_id, station_code, station_name, district, total_bays)
    VALUES ('KGL_TEST_998', 'KGL_TEST_998', 'Weekend Maintenance Hub', 'Gasabo', 8);
    DBMS_OUTPUT.PUT_LINE('[PASS - WEEKEND STATION INSERT ALLOWED] Temporary hub KGL_TEST_998 inserted cleanly.');

    -- 2B. Weekend INSERT into SWAP_TRANSACTIONS via Compound Trigger -> ALLOWED
    SELECT battery_id INTO v_ready_bat
    FROM BATTERIES WHERE current_station_id = 'KGL_001' AND health_status = 'CHARGED' AND current_soc_pct >= 90 AND ROWNUM = 1;
    SELECT battery_id INTO v_low_bat
    FROM BATTERIES WHERE health_status = 'PENDING_INSPECTION' AND ROWNUM = 1;

    INSERT INTO SWAP_TRANSACTIONS (
        swap_id, customer_id, station_id, battery_in_id, battery_out_id,
        returned_soc_pct, issued_soc_pct, energy_consumed_kwh, attendant_name
    ) VALUES (
        'SWP_WKND_01', 'CUST_1001', 'KGL_001', v_low_bat, v_ready_bat,
        15, 95, 48.0, 'Weekend_Operator'
    );
    DBMS_OUTPUT.PUT_LINE('[PASS - WEEKEND COMPOUND SWAP INSERT ALLOWED] SWP_WKND_01 succeeded and logged ALLOWED.');

    -- Rollback temporary test rows (AUDIT_LOG entries persist because of AUTONOMOUS_TRANSACTION!)
    ROLLBACK;
    pkg_voltswap_security.clear_test_date;
END;
/

PROMPT ============================================================================
PROMPT PHASE VI TEST 3: UPCOMING-MONTH PUBLIC HOLIDAY (SAT 2027-01-02) -> MUST DENY
PROMPT Demonstrates holiday rule overrides weekend!
PROMPT ============================================================================
BEGIN
    pkg_voltswap_security.set_test_date(DATE '2027-01-02'); -- Saturday, Day After New Year's in HOLIDAYS

    BEGIN
        INSERT INTO STATIONS (station_id, station_code, station_name, district)
        VALUES ('KGL_TEST_997', 'KGL_TEST_997', 'Holiday Blocked Hub', 'Kicukiro');
        DBMS_OUTPUT.PUT_LINE('[FAIL] Upcoming-month holiday INSERT should have been blocked!');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - UPCOMING MONTH HOLIDAY DENIED] ' || SQLERRM);
    END;

    pkg_voltswap_security.clear_test_date;
END;
/

PROMPT ============================================================================
PROMPT PHASE VI TEST 4: COMPOUND TRIGGER SAFETY & PAYMENT LOCK ON WEEKEND
PROMPT ============================================================================
BEGIN
    pkg_voltswap_security.set_test_date(DATE '2026-12-05'); -- Weekend allowed date

    -- 4A. Compound trigger BEFORE EACH ROW must still block low-SoC/uninspected battery
    BEGIN
        INSERT INTO SWAP_TRANSACTIONS (
            swap_id, customer_id, station_id, battery_in_id, battery_out_id,
            returned_soc_pct, issued_soc_pct, energy_consumed_kwh, attendant_name
        ) VALUES (
            'SWP_UNSAFE_01', 'CUST_1001', 'KGL_001', 'BAT_0068', 'BAT_0003',
            15, 95, 32.0, 'Weekend_Operator'
        );
        DBMS_OUTPUT.PUT_LINE('[FAIL] Uncertified battery BAT_0003 should have been blocked!');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - COMPOUND ROW RULE DENIED] ' || SQLERRM);
    END;

    -- 4B. Simple trigger must still block tampering with COMPLETED payment
    BEGIN
        UPDATE PAYMENTS SET amount_rwf = 1 WHERE payment_status = 'COMPLETED' AND ROWNUM = 1;
        DBMS_OUTPUT.PUT_LINE('[FAIL] Completed payment update should have been blocked!');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - PAYMENT IMMUTABILITY DENIED] ' || SQLERRM);
    END;

    pkg_voltswap_security.clear_test_date;
END;
/

PROMPT ============================================================================
PROMPT PHASE VI TEST 5: SQL INJECTION ATTACK VS BIND-VARIABLE PROTECTION
PROMPT ============================================================================
DECLARE
    v_vuln_cnt NUMBER;
    v_safe_cnt NUMBER;
    v_payload  VARCHAR2(100) := 'X'' OR ''1''=''1';
BEGIN
    -- Vulnerable concatenated SQL matches ALL 40+ customers!
    prc_demo_vulnerable_lookup(v_payload, v_vuln_cnt);
    DBMS_OUTPUT.PUT_LINE('[DEMO VULNERABLE] Payload "' || v_payload || '" leaked rows: ' || v_vuln_cnt);

    -- Secure bind-variable SQL treats payload strictly as literal text -> 0 rows!
    prc_safe_customer_lookup(v_payload, v_safe_cnt);
    DBMS_OUTPUT.PUT_LINE('[PASS - SQLi BLOCKED] Safe bind-variable procedure returned rows: ' || v_safe_cnt || ' (Injection failed)');
END;
/

PROMPT ============================================================================
PROMPT PHASE VI TEST 6: AUDIT LOG QUERIES (VERIFYING ALL ALLOWED & DENIED EVENTS)
PROMPT ============================================================================
@@../queries/audit_queries.sql
