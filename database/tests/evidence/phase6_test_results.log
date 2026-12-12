SQL> @tests/02_phase6_security_and_trigger_tests.sql
SQL> /*
SQL> ============================================================================
SQL>   Course:	     INSY 8311 – Database Development with PL/SQL
SQL>   Instructor:   Eric Maniraguha
SQL>   Student Name: NSHIMYUMUKIZA Felicien
SQL>   Student ID:   20251SEN197
SQL>   Group:	     Group B
SQL>   Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
SQL>   Script:	     tests/02_phase6_security_and_trigger_tests.sql
SQL>   Description:  Phase VI Mandatory Test Suite covering all 8 checklist items:
SQL> 		     1. INSERT, UPDATE, DELETE on simulated weekday (2026-12-07) -> DENIED
SQL> 		     2. INSERT on simulated weekend (2026-12-05 Saturday)    -> ALLOWED
SQL> 		     3. INSERT on simulated upcoming-month holiday (2027-01-02 Sat) -> DENIED
SQL> 		     4. Compound trigger safety check (uninspected battery)   -> DENIED
SQL> 		     5. Payment immutability rule even during weekend	      -> DENIED
SQL> 		     6. SQL Injection payload ('X'' OR ''1''=''1') blocked by bind vars
SQL> 		     7. Audit log verification showing all ALLOWED + DENIED rows
SQL> ============================================================================
SQL> */
SQL> 
SQL> SET SERVEROUTPUT ON SIZE UNLIMITED;
SQL> SET LINESIZE 220;
SQL> SET PAGESIZE 100;
SQL> SET DEFINE OFF;
SQL> SET FEEDBACK ON;
SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT PHASE VI TEST 1: SIMULATED WEEKDAY (2026-12-07) -> MUST DENY DML
PHASE VI TEST 1: SIMULATED WEEKDAY (2026-12-07) -> MUST DENY DML
SQL> PROMPT ============================================================================
============================================================================
SQL> DECLARE
  2  	 v_err NUMBER;
  3  BEGIN
  4  	 pkg_voltswap_security.clear_test_date;
  5  
  6  	 -- 1A. Weekday INSERT on STATIONS
  7  	 BEGIN
  8  	     INSERT INTO STATIONS (station_id, station_code, station_name, district)
  9  	     VALUES ('KGL_TEST_901', 'KGL_TEST_901', 'Weekday Blocked Hub', 'Gasabo');
 10  	     DBMS_OUTPUT.PUT_LINE('[FAIL] Weekday INSERT should have been blocked!');
 11  	 EXCEPTION
 12  	     WHEN OTHERS THEN
 13  		 DBMS_OUTPUT.PUT_LINE('[PASS - WEEKDAY INSERT DENIED] ' || SQLERRM);
 14  	 END;
 15  
 16  	 -- 1B. Weekday UPDATE on STATIONS
 17  	 BEGIN
 18  	     UPDATE STATIONS SET total_bays = 12 WHERE station_id = 'KGL_001';
 19  	     DBMS_OUTPUT.PUT_LINE('[FAIL] Weekday UPDATE should have been blocked!');
 20  	 EXCEPTION
 21  	     WHEN OTHERS THEN
 22  		 DBMS_OUTPUT.PUT_LINE('[PASS - WEEKDAY UPDATE DENIED] ' || SQLERRM);
 23  	 END;
 24  
 25  	 -- 1C. Weekday DELETE on BATTERIES
 26  	 BEGIN
 27  	     DELETE FROM BATTERIES WHERE battery_id = 'BAT_0001';
 28  	     DBMS_OUTPUT.PUT_LINE('[FAIL] Weekday DELETE should have been blocked!');
 29  	 EXCEPTION
 30  	     WHEN OTHERS THEN
 31  		 DBMS_OUTPUT.PUT_LINE('[PASS - WEEKDAY DELETE DENIED] ' || SQLERRM);
 32  	 END;
 33  
 34  	 -- 1D. Weekday INSERT on SWAP_TRANSACTIONS (Compound Trigger BEFORE STATEMENT)
 35  	 BEGIN
 36  	     INSERT INTO SWAP_TRANSACTIONS (
 37  		 swap_id, customer_id, station_id, battery_in_id, battery_out_id,
 38  		 returned_soc_pct, issued_soc_pct, energy_consumed_kwh, attendant_name
 39  	     ) VALUES (
 40  		 'SWP_WKD_TEST', 'CUST_1001', 'KGL_001', 'BAT_0003', 'BAT_0068',
 41  		 15, 95, 48.0, 'Attendant_Test'
 42  	     );
 43  	     DBMS_OUTPUT.PUT_LINE('[FAIL] Weekday Compound Trigger INSERT should have been blocked!');
 44  	 EXCEPTION
 45  	     WHEN OTHERS THEN
 46  		 DBMS_OUTPUT.PUT_LINE('[PASS - COMPOUND WEEKDAY INSERT DENIED] ' || SQLERRM);
 47  	 END;
 48  END;
 49  /
[PASS - WEEKDAY INSERT DENIED] ORA-20101: DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MON 2026-12-07).
ORA-06512: at "FELICIEN_ADMIN.TRG_GUARD_STATIONS_DML", line 19
ORA-04088: error during execution  
of trigger 'FELICIEN_ADMIN.TRG_GUARD_STATIONS_DML'                                                                                                                                                                          
[PASS - WEEKDAY UPDATE DENIED] ORA-20101: DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MON 2026-12-07).
ORA-06512: at "FELICIEN_ADMIN.TRG_GUARD_STATIONS_DML", line 19
ORA-04088: error during execution  
of trigger 'FELICIEN_ADMIN.TRG_GUARD_STATIONS_DML'                                                                                                                                                                          
[PASS - WEEKDAY DELETE DENIED] ORA-20102: DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MON 2026-12-07).
ORA-06512: at "FELICIEN_ADMIN.TRG_GUARD_BATTERIES_DML", line 19
ORA-04088: error during execution 
of trigger 'FELICIEN_ADMIN.TRG_GUARD_BATTERIES_DML'                                                                                                                                                                         
[PASS - COMPOUND WEEKDAY INSERT DENIED] ORA-20100: DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MON 2026-12-07).
ORA-06512: at "FELICIEN_ADMIN.TRG_COMPOUND_SWAPS_AUDIT", line 23
ORA-04088: error during 
execution of trigger 'FELICIEN_ADMIN.TRG_COMPOUND_SWAPS_AUDIT'                                                                                                                                                              

PL/SQL procedure successfully completed.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT PHASE VI TEST 2: SIMULATED WEEKEND (SAT 2026-12-05) -> MUST ALLOW DML
PHASE VI TEST 2: SIMULATED WEEKEND (SAT 2026-12-05) -> MUST ALLOW DML
SQL> PROMPT ============================================================================
============================================================================
SQL> DECLARE
  2  	 v_ready_bat BATTERIES.battery_id%TYPE;
  3  	 v_low_bat   BATTERIES.battery_id%TYPE;
  4  BEGIN
  5  	 pkg_voltswap_security.set_test_date(DATE '2026-12-05'); -- Saturday (non-holiday)
  6  
  7  	 -- 2A. Weekend INSERT into STATIONS -> ALLOWED
  8  	 INSERT INTO STATIONS (station_id, station_code, station_name, district, total_bays)
  9  	 VALUES ('KGL_TEST_998', 'KGL_TEST_998', 'Weekend Maintenance Hub', 'Gasabo', 8);
 10  	 DBMS_OUTPUT.PUT_LINE('[PASS - WEEKEND STATION INSERT ALLOWED] Temporary hub KGL_TEST_998 inserted cleanly.');
 11  
 12  	 -- 2B. Weekend INSERT into SWAP_TRANSACTIONS via Compound Trigger -> ALLOWED
 13  	 SELECT battery_id INTO v_ready_bat
 14  	 FROM BATTERIES WHERE current_station_id = 'KGL_001' AND health_status = 'CHARGED' AND current_soc_pct >= 90 AND ROWNUM = 1;
 15  	 SELECT battery_id INTO v_low_bat
 16  	 FROM BATTERIES WHERE health_status = 'PENDING_INSPECTION' AND ROWNUM = 1;
 17  
 18  	 INSERT INTO SWAP_TRANSACTIONS (
 19  	     swap_id, customer_id, station_id, battery_in_id, battery_out_id,
 20  	     returned_soc_pct, issued_soc_pct, energy_consumed_kwh, attendant_name
 21  	 ) VALUES (
 22  	     'SWP_WKND_01', 'CUST_1001', 'KGL_001', v_low_bat, v_ready_bat,
 23  	     15, 95, 48.0, 'Weekend_Operator'
 24  	 );
 25  	 DBMS_OUTPUT.PUT_LINE('[PASS - WEEKEND COMPOUND SWAP INSERT ALLOWED] SWP_WKND_01 succeeded and logged ALLOWED.');
 26  
 27  	 -- Rollback temporary test rows (AUDIT_LOG entries persist because of AUTONOMOUS_TRANSACTION!)
 28  	 ROLLBACK;
 29  	 pkg_voltswap_security.clear_test_date;
 30  END;
 31  /
[PASS - WEEKEND STATION INSERT ALLOWED] Temporary hub KGL_TEST_998 inserted cleanly.                                                                                                                                        
[PASS - WEEKEND COMPOUND SWAP INSERT ALLOWED] SWP_WKND_01 succeeded and logged ALLOWED.                                                                                                                                     

PL/SQL procedure successfully completed.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT PHASE VI TEST 3: UPCOMING-MONTH PUBLIC HOLIDAY (SAT 2027-01-02) -> MUST DENY
PHASE VI TEST 3: UPCOMING-MONTH PUBLIC HOLIDAY (SAT 2027-01-02) -> MUST DENY
SQL> PROMPT Demonstrates holiday rule overrides weekend!
Demonstrates holiday rule overrides weekend!
SQL> PROMPT ============================================================================
============================================================================
SQL> BEGIN
  2  	 pkg_voltswap_security.set_test_date(DATE '2027-01-02'); -- Saturday, Day After New Year's in HOLIDAYS
  3  
  4  	 BEGIN
  5  	     INSERT INTO STATIONS (station_id, station_code, station_name, district)
  6  	     VALUES ('KGL_TEST_997', 'KGL_TEST_997', 'Holiday Blocked Hub', 'Kicukiro');
  7  	     DBMS_OUTPUT.PUT_LINE('[FAIL] Upcoming-month holiday INSERT should have been blocked!');
  8  	 EXCEPTION
  9  	     WHEN OTHERS THEN
 10  		 DBMS_OUTPUT.PUT_LINE('[PASS - UPCOMING MONTH HOLIDAY DENIED] ' || SQLERRM);
 11  	 END;
 12  
 13  	 pkg_voltswap_security.clear_test_date;
 14  END;
 15  /
[PASS - UPCOMING MONTH HOLIDAY DENIED] ORA-20101: DENIED: DML blocked on public holiday (Day After New Years (Upcoming Month Holiday) on 2027-01-02).
ORA-06512: at "FELICIEN_ADMIN.TRG_GUARD_STATIONS_DML", line           
19
ORA-04088: error during execution of trigger 'FELICIEN_ADMIN.TRG_GUARD_STATIONS_DML'                                                                                                                                     

PL/SQL procedure successfully completed.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT PHASE VI TEST 4: COMPOUND TRIGGER SAFETY & PAYMENT LOCK ON WEEKEND
PHASE VI TEST 4: COMPOUND TRIGGER SAFETY & PAYMENT LOCK ON WEEKEND
SQL> PROMPT ============================================================================
============================================================================
SQL> BEGIN
  2  	 pkg_voltswap_security.set_test_date(DATE '2026-12-05'); -- Weekend allowed date
  3  
  4  	 -- 4A. Compound trigger BEFORE EACH ROW must still block low-SoC/uninspected battery
  5  	 BEGIN
  6  	     INSERT INTO SWAP_TRANSACTIONS (
  7  		 swap_id, customer_id, station_id, battery_in_id, battery_out_id,
  8  		 returned_soc_pct, issued_soc_pct, energy_consumed_kwh, attendant_name
  9  	     ) VALUES (
 10  		 'SWP_UNSAFE_01', 'CUST_1001', 'KGL_001', 'BAT_0068', 'BAT_0003',
 11  		 15, 95, 32.0, 'Weekend_Operator'
 12  	     );
 13  	     DBMS_OUTPUT.PUT_LINE('[FAIL] Uncertified battery BAT_0003 should have been blocked!');
 14  	 EXCEPTION
 15  	     WHEN OTHERS THEN
 16  		 DBMS_OUTPUT.PUT_LINE('[PASS - COMPOUND ROW RULE DENIED] ' || SQLERRM);
 17  	 END;
 18  
 19  	 -- 4B. Simple trigger must still block tampering with COMPLETED payment
 20  	 BEGIN
 21  	     UPDATE PAYMENTS SET amount_rwf = 1 WHERE payment_status = 'COMPLETED' AND ROWNUM = 1;
 22  	     DBMS_OUTPUT.PUT_LINE('[FAIL] Completed payment update should have been blocked!');
 23  	 EXCEPTION
 24  	     WHEN OTHERS THEN
 25  		 DBMS_OUTPUT.PUT_LINE('[PASS - PAYMENT IMMUTABILITY DENIED] ' || SQLERRM);
 26  	 END;
 27  
 28  	 pkg_voltswap_security.clear_test_date;
 29  END;
 30  /
[PASS - COMPOUND ROW RULE DENIED] ORA-20050: INTEGRITY VIOLATION: Battery BAT_0003 is not certified CHARGED (Status: PENDING_INSPECTION).
ORA-06512: at "FELICIEN_ADMIN.TRG_COMPOUND_SWAPS_AUDIT", line 48
ORA-04088: error 
during execution of trigger 'FELICIEN_ADMIN.TRG_COMPOUND_SWAPS_AUDIT'                                                                                                                                                       
[PASS - PAYMENT IMMUTABILITY DENIED] ORA-20060: FINANCIAL INTEGRITY RULE: Completed payment PAY_2023_00001 is locked.
ORA-06512: at "FELICIEN_ADMIN.TRG_GUARD_PAYMENTS_DML", line 19
ORA-04088: error during execution of   
trigger 'FELICIEN_ADMIN.TRG_GUARD_PAYMENTS_DML'                                                                                                                                                                             

PL/SQL procedure successfully completed.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT PHASE VI TEST 5: SQL INJECTION ATTACK VS BIND-VARIABLE PROTECTION
PHASE VI TEST 5: SQL INJECTION ATTACK VS BIND-VARIABLE PROTECTION
SQL> PROMPT ============================================================================
============================================================================
SQL> DECLARE
  2  	 v_vuln_cnt NUMBER;
  3  	 v_safe_cnt NUMBER;
  4  	 v_payload  VARCHAR2(100) := 'X'' OR ''1''=''1';
  5  BEGIN
  6  	 -- Vulnerable concatenated SQL matches ALL 40+ customers!
  7  	 prc_demo_vulnerable_lookup(v_payload, v_vuln_cnt);
  8  	 DBMS_OUTPUT.PUT_LINE('[DEMO VULNERABLE] Payload "' || v_payload || '" leaked rows: ' || v_vuln_cnt);
  9  
 10  	 -- Secure bind-variable SQL treats payload strictly as literal text -> 0 rows!
 11  	 prc_safe_customer_lookup(v_payload, v_safe_cnt);
 12  	 DBMS_OUTPUT.PUT_LINE('[PASS - SQLi BLOCKED] Safe bind-variable procedure returned rows: ' || v_safe_cnt || ' (Injection failed)');
 13  END;
 14  /
[DEMO VULNERABLE] Payload "X' OR '1'='1" leaked rows: 40                                                                                                                                                                    
[PASS - SQLi BLOCKED] Safe bind-variable procedure returned rows: 0 (Injection failed)                                                                                                                                      

PL/SQL procedure successfully completed.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT PHASE VI TEST 6: AUDIT LOG QUERIES (VERIFYING ALL ALLOWED & DENIED EVENTS)
PHASE VI TEST 6: AUDIT LOG QUERIES (VERIFYING ALL ALLOWED & DENIED EVENTS)
SQL> PROMPT ============================================================================
============================================================================
SQL> @queries/audit_queries.sql;
SQL> /*
SQL> ============================================================================
SQL>   Course:	     INSY 8311 – Database Development with PL/SQL
SQL>   Instructor:   Eric Maniraguha
SQL>   Student Name: NSHIMYUMUKIZA Felicien
SQL>   Student ID:   20251SEN197
SQL>   Group:	     Group B
SQL>   Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
SQL>   Script:	     queries/audit_queries.sql
SQL>   Description:  Phase VI Audit Log Queries demonstrating complete visibility
SQL> 		     into ALLOWED vs DENIED operations by user, table, and timestamp.
SQL> ============================================================================
SQL> */
SQL> 
SQL> SET LINESIZE 220;
SQL> SET PAGESIZE 80;
SQL> SET DEFINE OFF;
SQL> 
SQL> COLUMN log_id FORMAT 9999;
SQL> COLUMN log_time FORMAT A20;
SQL> COLUMN db_user FORMAT A16;
SQL> COLUMN target_table FORMAT A20;
SQL> COLUMN action_type FORMAT A10;
SQL> COLUMN action_result FORMAT A10;
SQL> COLUMN security_level FORMAT A10;
SQL> COLUMN record_id FORMAT A20;
SQL> COLUMN details FORMAT A65;
SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT 1. FULL SECURITY & DML AUDIT LOG (RECENT 30 EVENTS)
1. FULL SECURITY & DML AUDIT LOG (RECENT 30 EVENTS)
SQL> PROMPT ============================================================================
============================================================================
SQL> SELECT
  2  	 log_id,
  3  	 TO_CHAR(log_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS log_time,
  4  	 db_user,
  5  	 target_table,
  6  	 action_type,
  7  	 action_result,
  8  	 security_level,
  9  	 record_id,
 10  	 details
 11  FROM AUDIT_LOG
 12  ORDER BY log_id DESC
 13  FETCH FIRST 30 ROWS ONLY;

LOG_ID LOG_TIME             DB_USER          TARGET_TABLE         ACTION_TYP ACTION_RES SECURITY_L RECORD_ID            DETAILS                                                                                             
------ -------------------- ---------------- -------------------- ---------- ---------- ---------- -------------------- -----------------------------------------------------------------                                   
   483 2026-12-07 18:01:25  SYS              PAYMENTS             UPDATE     DENIED     CRITICAL   PAY_2023_00001       Attempted mutation on settled payment (12460 RWF).                                                  
   482 2026-12-07 18:01:25  SYS              SWAP_TRANSACTIONS    INSERT     DENIED     VIOLATION  SWP_UNSAFE_01        Blocked uncertified battery BAT_0003 (status: PENDING_INSPECTION)                                   
   481 2026-12-07 18:01:25  SYS              STATIONS             INSERT     DENIED     VIOLATION  KGL_TEST_997         DENIED: DML blocked on public holiday (Day After New Years (Upcom                                   
                                                                                                                        ing Month Holiday) on 2027-01-02).                                                                  
                                                                                                                                                                                                                            
   480 2026-12-07 18:01:25  SYS              SWAP_TRANSACTIONS    INSERT     ALLOWED    INFO       SWP_WKND_01          Compound trigger completed INSERT on 1 swap row(s).                                                 
   479 2026-12-07 18:01:25  SYS              STATIONS             INSERT     ALLOWED    INFO       KGL_TEST_998         Station INSERT permitted during weekend maintenance window.                                         
   478 2026-12-07 18:01:25  SYS              SWAP_TRANSACTIONS    INSERT     DENIED     VIOLATION  STATEMENT_BLOCKED    DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                   
                                                                                                                        N 2026-12-07).                                                                                      
                                                                                                                                                                                                                            
   477 2026-12-07 18:01:25  SYS              BATTERIES            DELETE     DENIED     VIOLATION  BAT_0001             DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                   
                                                                                                                        N 2026-12-07).                                                                                      
                                                                                                                                                                                                                            
   476 2026-12-07 18:01:25  SYS              STATIONS             UPDATE     DENIED     VIOLATION  KGL_001              DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                   
                                                                                                                        N 2026-12-07).                                                                                      
                                                                                                                                                                                                                            
   475 2026-12-07 18:01:25  SYS              STATIONS             INSERT     DENIED     VIOLATION  KGL_TEST_901         DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                   
                                                                                                                        N 2026-12-07).                                                                                      
                                                                                                                                                                                                                            
   474 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0100             Battery inventory UPDATE allowed.                                                                   
   473 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0099             Battery inventory UPDATE allowed.                                                                   
   472 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0098             Battery inventory UPDATE allowed.                                                                   
   471 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0097             Battery inventory UPDATE allowed.                                                                   
   470 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0096             Battery inventory UPDATE allowed.                                                                   
   469 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0095             Battery inventory UPDATE allowed.                                                                   
   468 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0094             Battery inventory UPDATE allowed.                                                                   
   467 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0093             Battery inventory UPDATE allowed.                                                                   
   466 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0092             Battery inventory UPDATE allowed.                                                                   
   465 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0091             Battery inventory UPDATE allowed.                                                                   
   464 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0090             Battery inventory UPDATE allowed.                                                                   
   463 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0089             Battery inventory UPDATE allowed.                                                                   
   462 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0088             Battery inventory UPDATE allowed.                                                                   
   461 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0087             Battery inventory UPDATE allowed.                                                                   
   460 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0086             Battery inventory UPDATE allowed.                                                                   
   459 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0085             Battery inventory UPDATE allowed.                                                                   
   458 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0084             Battery inventory UPDATE allowed.                                                                   
   457 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0083             Battery inventory UPDATE allowed.                                                                   
   456 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0082             Battery inventory UPDATE allowed.                                                                   
   455 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0081             Battery inventory UPDATE allowed.                                                                   
   454 2026-12-07 18:01:18  SYS              BATTERIES            UPDATE     ALLOWED    INFO       BAT_0080             Battery inventory UPDATE allowed.                                                                   

30 rows selected.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT 2. SUMMARY OF ALLOWED VS DENIED ATTEMPTS BY TABLE AND OPERATION
2. SUMMARY OF ALLOWED VS DENIED ATTEMPTS BY TABLE AND OPERATION
SQL> PROMPT ============================================================================
============================================================================
SQL> SELECT
  2  	 target_table,
  3  	 action_type,
  4  	 action_result,
  5  	 COUNT(*) AS event_count
  6  FROM AUDIT_LOG
  7  GROUP BY target_table, action_type, action_result
  8  ORDER BY target_table, action_result DESC, action_type;

TARGET_TABLE         ACTION_TYP ACTION_RES EVENT_COUNT                                                                                                                                                                      
-------------------- ---------- ---------- -----------                                                                                                                                                                      
BATTERIES            DELETE     DENIED               3                                                                                                                                                                      
BATTERIES            DELETE     ALLOWED              1                                                                                                                                                                      
BATTERIES            INSERT     ALLOWED              2                                                                                                                                                                      
BATTERIES            UPDATE     ALLOWED            412                                                                                                                                                                      
PAYMENTS             UPDATE     DENIED               3                                                                                                                                                                      
PAYMENTS             INSERT     ALLOWED              2                                                                                                                                                                      
STATIONS             INSERT     DENIED               6                                                                                                                                                                      
STATIONS             UPDATE     DENIED               3                                                                                                                                                                      
STATIONS             DELETE     ALLOWED              2                                                                                                                                                                      
STATIONS             INSERT     ALLOWED              7                                                                                                                                                                      
SWAP_TRANSACTIONS    INSERT     DENIED               7                                                                                                                                                                      
SWAP_TRANSACTIONS    INSERT     ALLOWED              5                                                                                                                                                                      

12 rows selected.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT 3. DENIED SECURITY VIOLATIONS ONLY
3. DENIED SECURITY VIOLATIONS ONLY
SQL> PROMPT ============================================================================
============================================================================
SQL> SELECT
  2  	 log_id,
  3  	 TO_CHAR(log_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS log_time,
  4  	 db_user,
  5  	 target_table,
  6  	 action_type,
  7  	 details
  8  FROM AUDIT_LOG
  9  WHERE action_result = 'DENIED'
 10  ORDER BY log_id DESC;

LOG_ID LOG_TIME             DB_USER          TARGET_TABLE         ACTION_TYP DETAILS                                                                                                                                        
------ -------------------- ---------------- -------------------- ---------- -----------------------------------------------------------------                                                                              
   483 2026-12-07 18:01:25  SYS              PAYMENTS             UPDATE     Attempted mutation on settled payment (12460 RWF).                                                                                             
   482 2026-12-07 18:01:25  SYS              SWAP_TRANSACTIONS    INSERT     Blocked uncertified battery BAT_0003 (status: PENDING_INSPECTION)                                                                              
   481 2026-12-07 18:01:25  SYS              STATIONS             INSERT     DENIED: DML blocked on public holiday (Day After New Years (Upcom                                                                              
                                                                             ing Month Holiday) on 2027-01-02).                                                                                                             
                                                                                                                                                                                                                            
   478 2026-12-07 18:01:25  SYS              SWAP_TRANSACTIONS    INSERT     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                                                              
                                                                             N 2026-12-07).                                                                                                                                 
                                                                                                                                                                                                                            
   477 2026-12-07 18:01:25  SYS              BATTERIES            DELETE     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                                                              
                                                                             N 2026-12-07).                                                                                                                                 
                                                                                                                                                                                                                            
   476 2026-12-07 18:01:25  SYS              STATIONS             UPDATE     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                                                              
                                                                             N 2026-12-07).                                                                                                                                 
                                                                                                                                                                                                                            
   475 2026-12-07 18:01:25  SYS              STATIONS             INSERT     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                                                              
                                                                             N 2026-12-07).                                                                                                                                 
                                                                                                                                                                                                                            
   149 2026-12-07 17:37:12  SYS              PAYMENTS             UPDATE     Attempted mutation on settled payment (32040 RWF).                                                                                             
   148 2026-12-07 17:37:12  SYS              SWAP_TRANSACTIONS    INSERT     Blocked uncertified battery BAT_0003 (status: PENDING_INSPECTION)                                                                              
   147 2026-12-07 17:37:12  SYS              STATIONS             INSERT     DENIED: DML blocked on public holiday (Day After New Years (Upcom                                                                              
                                                                             ing Month Holiday) on 2027-01-02).                                                                                                             
                                                                                                                                                                                                                            
   144 2026-12-07 17:37:12  SYS              SWAP_TRANSACTIONS    INSERT     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                                                              
                                                                             N 2026-12-07).                                                                                                                                 
                                                                                                                                                                                                                            
   143 2026-12-07 17:37:12  SYS              BATTERIES            DELETE     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                                                              
                                                                             N 2026-12-07).                                                                                                                                 
                                                                                                                                                                                                                            
   142 2026-12-07 17:37:12  SYS              STATIONS             UPDATE     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                                                              
                                                                             N 2026-12-07).                                                                                                                                 
                                                                                                                                                                                                                            
   141 2026-12-07 17:37:12  SYS              STATIONS             INSERT     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                                                              
                                                                             N 2026-12-07).                                                                                                                                 
                                                                                                                                                                                                                            
    21 2026-12-07 15:28:00  FELICIEN_ADMIN   SWAP_TRANSACTIONS    INSERT     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (MO                                                                              
                                                                             N 2026-12-07).                                                                                                                                 
                                                                                                                                                                                                                            
     9 2026-12-02 11:07:46  FELICIEN_ADMIN   PAYMENTS             UPDATE     Attempted mutation on settled payment (7140 RWF).                                                                                              
     8 2026-12-02 11:07:46  FELICIEN_ADMIN   SWAP_TRANSACTIONS    INSERT     Blocked uncertified battery BAT_0003 (status: PENDING_INSPECTION)                                                                              
     7 2026-12-02 11:07:46  FELICIEN_ADMIN   STATIONS             INSERT     DENIED: DML blocked on public holiday (Day After New Years (Upcom                                                                              
                                                                             ing Month Holiday) on 2027-01-02).                                                                                                             
                                                                                                                                                                                                                            
     4 2026-12-02 11:07:46  FELICIEN_ADMIN   SWAP_TRANSACTIONS    INSERT     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (WE                                                                              
                                                                             D 2026-12-02).                                                                                                                                 
                                                                                                                                                                                                                            
     3 2026-12-02 11:07:46  FELICIEN_ADMIN   BATTERIES            DELETE     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (WE                                                                              
                                                                             D 2026-12-02).                                                                                                                                 
                                                                                                                                                                                                                            
     2 2026-12-02 11:07:46  FELICIEN_ADMIN   STATIONS             UPDATE     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (WE                                                                              
                                                                             D 2026-12-02).                                                                                                                                 
                                                                                                                                                                                                                            
     1 2026-12-02 11:07:46  FELICIEN_ADMIN   STATIONS             INSERT     DENIED: Employees cannot INSERT, UPDATE or DELETE on weekdays (WE                                                                              
                                                                             D 2026-12-02).                                                                                                                                 
                                                                                                                                                                                                                            

22 rows selected.

SQL> SPOOL OFF
