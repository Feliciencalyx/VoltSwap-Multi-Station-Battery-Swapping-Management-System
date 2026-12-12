SQL> @tests/01_phase5_plsql_tests.sql
SQL> /*
SQL> ============================================================================
SQL>   Course:	     INSY 8311 – Database Development with PL/SQL
SQL>   Instructor:   Eric Maniraguha
SQL>   Student Name: NSHIMYUMUKIZA Felicien
SQL>   Student ID:   20251SEN197
SQL>   Group:	     Group B
SQL>   Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
SQL>   Script:	     tests/01_phase5_plsql_tests.sql
SQL>   Description:  Phase V Comprehensive PL/SQL Test Suite testing EVERY function,
SQL> 		     procedure, and package subprogram across:
SQL> 		     - Normal inputs (expected PASS)
SQL> 		     - Edge / Boundary inputs (SoC = 90%, min energy 0.50 kWh, safety override)
SQL> 		     - Invalid inputs (unknown IDs, bad phone, invalid SoC, in-use battery)
SQL> 		     - Transaction atomicity and partial-failure SAVEPOINT rollback proof
SQL> 		     - Oracle USER_OBJECTS compilation verification
SQL> ============================================================================
SQL> */
SQL> 
SQL> SET SERVEROUTPUT ON SIZE UNLIMITED;
SQL> SET LINESIZE 200;
SQL> SET PAGESIZE 100;
SQL> SET FEEDBACK ON;
SQL> SET DEFINE OFF;
SQL> 
SQL> -- The live weekday guard is active; use a controlled non-holiday Saturday for mutation tests.
SQL> DECLARE
  2  	 n PLS_INTEGER;
  3  BEGIN
  4  	 SELECT COUNT(*) INTO n FROM all_objects
  5  	 WHERE owner = 'FELICIEN_ADMIN' AND object_name = 'PKG_VOLTSWAP_SECURITY'
  6  	   AND object_type = 'PACKAGE' AND status = 'VALID';
  7  	 IF n > 0 THEN
  8  	     EXECUTE IMMEDIATE 'BEGIN pkg_voltswap_security.set_test_date(DATE ''2026-12-12''); END;';
  9  	 END IF;
 10  END;
 11  /

PL/SQL procedure successfully completed.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT PHASE V VERIFICATION: 1. DATA DICTIONARY COMPILATION CHECK
PHASE V VERIFICATION: 1. DATA DICTIONARY COMPILATION CHECK
SQL> PROMPT ============================================================================
============================================================================
SQL> SELECT object_name, object_type, status
  2  FROM all_objects
  3  WHERE owner = 'FELICIEN_ADMIN' AND object_type IN ('PACKAGE', 'PACKAGE BODY', 'FUNCTION', 'PROCEDURE')
  4  ORDER BY object_type, object_name;

OBJECT_NAME                                                                                                                      OBJECT_TYPE             STATUS                                         
-------------------------------------------------------------------------------------------------------------------------------- ----------------------- -------                                        
CALCULATE_SWAP_FEE                                                                                                               FUNCTION                VALID                                          
CHECK_STATION_AVAILABILITY                                                                                                       FUNCTION                VALID                                          
FN_CALCULATE_SWAP_FEE                                                                                                            FUNCTION                VALID                                          
FN_CHECK_DML_ALLOWED                                                                                                             FUNCTION                VALID                                          
FN_CHECK_STATION_AVAILABILITY                                                                                                    FUNCTION                VALID                                          
FN_GET_BATTERY_HEALTH_GRADE                                                                                                      FUNCTION                VALID                                          
FN_VALIDATE_BATTERY_READY                                                                                                        FUNCTION                VALID                                          
GET_BATTERY_HEALTH_GRADE                                                                                                         FUNCTION                VALID                                          
PKG_VOLTSWAP_CONFIG                                                                                                              PACKAGE                 VALID                                          
PKG_VOLTSWAP_OPS                                                                                                                 PACKAGE                 VALID                                          
PKG_VOLTSWAP_SECURITY                                                                                                            PACKAGE                 VALID                                          
PKG_VOLTSWAP_OPS                                                                                                                 PACKAGE BODY            VALID                                          
PKG_VOLTSWAP_SECURITY                                                                                                            PACKAGE BODY            VALID                                          
LOG_AUDIT_EVENT                                                                                                                  PROCEDURE               VALID                                          
LOG_BATTERY_INSPECTION                                                                                                           PROCEDURE               VALID                                          
PRC_DEMO_VULNERABLE_LOOKUP                                                                                                       PROCEDURE               VALID                                          
PRC_LOG_BATTERY_INSPECTION                                                                                                       PROCEDURE               VALID                                          
PRC_PROCESS_BATTERY_SWAP                                                                                                         PROCEDURE               VALID                                          
PRC_REBALANCE_STATION_STOCK                                                                                                      PROCEDURE               VALID                                          
PRC_REGISTER_CUSTOMER                                                                                                            PROCEDURE               VALID                                          
PRC_SAFE_CUSTOMER_LOOKUP                                                                                                         PROCEDURE               VALID                                          
PROCESS_BATTERY_SWAP                                                                                                             PROCEDURE               VALID                                          
REGISTER_NEW_CUSTOMER                                                                                                            PROCEDURE               VALID                                          

23 rows selected.

SQL> 
SQL> SELECT COUNT(*) AS invalid_object_count
  2  FROM all_objects
  3  WHERE owner = 'FELICIEN_ADMIN' AND status != 'VALID';

INVALID_OBJECT_COUNT                                                                                                                                                                                    
--------------------                                                                                                                                                                                    
                   0                                                                                                                                                                                    

1 row selected.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT PHASE V TESTS: 2. FUNCTIONS (NORMAL, EDGE, INVALID)
PHASE V TESTS: 2. FUNCTIONS (NORMAL, EDGE, INVALID)
SQL> PROMPT ============================================================================
============================================================================
SQL> DECLARE
  2  	 v_fee	     NUMBER;
  3  	 v_val	     VARCHAR2(300);
  4  	 v_cnt	     NUMBER;
  5  	 v_grd	     VARCHAR2(40);
  6  	 v_ready_bat BATTERIES.battery_id%TYPE;
  7  	 v_low_bat   BATTERIES.battery_id%TYPE;
  8  	 v_low_stn   BATTERIES.current_station_id%TYPE;
  9  BEGIN
 10  	 SELECT battery_id INTO v_ready_bat
 11  	 FROM BATTERIES
 12  	 WHERE current_station_id = 'KGL_001' AND health_status = 'CHARGED' AND current_soc_pct >= 90 AND ROWNUM = 1;
 13  
 14  	 SELECT battery_id, current_station_id INTO v_low_bat, v_low_stn
 15  	 FROM BATTERIES low
 16  	 WHERE low.health_status = 'PENDING_INSPECTION'
 17  	   AND low.current_station_id IS NOT NULL
 18  	   AND low.current_soc_pct < 90
 19  	   AND EXISTS (
 20  	       SELECT 1 FROM BATTERIES ready
 21  	       WHERE ready.current_station_id = low.current_station_id
 22  		 AND ready.model_id = low.model_id
 23  		 AND ready.health_status = 'CHARGED'
 24  		 AND ready.current_soc_pct >= 90
 25  	   )
 26  	   AND ROWNUM = 1;
 27  	 SELECT battery_id INTO v_ready_bat
 28  	 FROM BATTERIES
 29  	 WHERE current_station_id = v_low_stn AND model_id = (SELECT model_id FROM BATTERIES WHERE battery_id = v_low_bat)
 30  	   AND health_status = 'CHARGED' AND current_soc_pct >= 90 AND ROWNUM = 1;
 31  
 32  	 DBMS_OUTPUT.PUT_LINE('--- 2A. fn_calculate_swap_fee ---');
 33  	 -- Normal: 40 kWh * (95 - 15)% = 32 kWh * 350 = 11,200 RWF
 34  	 v_fee := fn_calculate_swap_fee(15, 95, 'MOD_01', 'PRIVATE_CAR');
 35  	 DBMS_OUTPUT.PUT_LINE('[NORMAL] Private Car (15%->95%, MOD_01): Expected=11200 | Actual=' || v_fee);
 36  
 37  	 v_fee := fn_calculate_swap_fee(15, 95, 'MOD_01', 'COMMERCIAL_TAXI');
 38  	 DBMS_OUTPUT.PUT_LINE('[NORMAL] Taxi 10% disc (15%->95%, MOD_01): Expected=10080 | Actual=' || v_fee);
 39  
 40  	 -- Edge: tiny SoC diff (94 -> 95 on 40kWh = 0.40 kWh -> clamped to min_energy 0.50 kWh * 350 = 175 RWF)
 41  	 v_fee := fn_calculate_swap_fee(94, 95, 'MOD_01', 'PRIVATE_CAR');
 42  	 DBMS_OUTPUT.PUT_LINE('[EDGE] Tiny diff 94%->95% (min energy 0.5 kWh): Expected=175 | Actual=' || v_fee);
 43  
 44  	 -- Invalid: SoC in >= SoC out
 45  	 BEGIN
 46  	     v_fee := fn_calculate_swap_fee(95, 95, 'MOD_01', 'PRIVATE_CAR');
 47  	     DBMS_OUTPUT.PUT_LINE('[FAIL] Should have rejected 95->95');
 48  	 EXCEPTION
 49  	     WHEN OTHERS THEN
 50  		 DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Rejected 95->95: ' || SQLERRM);
 51  	 END;
 52  
 53  	 -- Invalid: Out-of-bounds SoC (>100)
 54  	 BEGIN
 55  	     v_fee := fn_calculate_swap_fee(10, 110, 'MOD_01', 'PRIVATE_CAR');
 56  	     DBMS_OUTPUT.PUT_LINE('[FAIL] Should have rejected 110%');
 57  	 EXCEPTION
 58  	     WHEN OTHERS THEN
 59  		 DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Rejected 110% SoC: ' || SQLERRM);
 60  	 END;
 61  
 62  	 DBMS_OUTPUT.PUT_LINE('--- 2B. fn_validate_battery_ready ---');
 63  	 v_val := fn_validate_battery_ready(v_ready_bat, v_low_stn);
 64  	 DBMS_OUTPUT.PUT_LINE('[NORMAL] ' || v_ready_bat || ' at ' || v_low_stn || ': Expected=VALID | Actual=' || v_val);
 65  
 66  	 v_val := fn_validate_battery_ready(v_low_bat, v_low_stn);
 67  	 DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Uninspected pack check (' || v_low_bat || '): ' || v_val);
 68  
 69  	 v_val := fn_validate_battery_ready('BAT_9999', 'KGL_001');
 70  	 DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Unknown pack check: ' || v_val);
 71  
 72  	 DBMS_OUTPUT.PUT_LINE('--- 2C. fn_check_station_availability ---');
 73  	 v_cnt := fn_check_station_availability('KGL_002', 'MOD_01');
 74  	 DBMS_OUTPUT.PUT_LINE('[NORMAL] Ready MOD_01 packs at KGL_002: Actual=' || v_cnt);
 75  
 76  	 BEGIN
 77  	     v_cnt := fn_check_station_availability('BS_FAKE', 'MOD_01');
 78  	 EXCEPTION
 79  	     WHEN OTHERS THEN
 80  		 DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Unknown station rejected: ' || SQLERRM);
 81  	 END;
 82  
 83  	 DBMS_OUTPUT.PUT_LINE('--- 2D. fn_get_battery_health_grade ---');
 84  	 v_grd := fn_get_battery_health_grade('BAT_0001');
 85  	 DBMS_OUTPUT.PUT_LINE('[NORMAL] BAT_0001 health grade: Expected=GRADE_A_EXCELLENT | Actual=' || v_grd);
 86  
 87  	 v_grd := fn_get_battery_health_grade('BAT_UNKNOWN');
 88  	 DBMS_OUTPUT.PUT_LINE('[EDGE] Unknown battery grade: Expected=BATTERY_NOT_FOUND | Actual=' || v_grd);
 89  END;
 90  /
--- 2A. fn_calculate_swap_fee ---                                                                                                                                                                       
[NORMAL] Private Car (15%->95%, MOD_01): Expected=11200 | Actual=11200                                                                                                                                  
[NORMAL] Taxi 10% disc (15%->95%, MOD_01): Expected=10080 | Actual=10080                                                                                                                                
[EDGE] Tiny diff 94%->95% (min energy 0.5 kWh): Expected=175 | Actual=175                                                                                                                               
[INVALID PASS] Rejected 95->95: ORA-20010: Invalid SoC: Issued car battery charge (95%) must exceed returned charge (95%).                                                                              
[INVALID PASS] Rejected 110% SoC: ORA-20009: SoC percentage must be between 0 and 100%.                                                                                                                 
--- 2B. fn_validate_battery_ready ---                                                                                                                                                                   
[NORMAL] BAT_0037 at KGL_004: Expected=VALID | Actual=VALID                                                                                                                                             
[INVALID PASS] Uninspected pack check (BAT_0003): INVALID: Battery BAT_0003 status is PENDING_INSPECTION (must be CHARGED).                                                                             
[INVALID PASS] Unknown pack check: INVALID: Battery BAT_9999 does not exist in inventory.                                                                                                               
--- 2C. fn_check_station_availability ---                                                                                                                                                               
[NORMAL] Ready MOD_01 packs at KGL_002: Actual=2                                                                                                                                                        
[INVALID PASS] Unknown station rejected: ORA-20013: Station "BS_FAKE" does not exist in STATIONS.                                                                                                       
--- 2D. fn_get_battery_health_grade ---                                                                                                                                                                 
[NORMAL] BAT_0001 health grade: Expected=GRADE_A_EXCELLENT | Actual=GRADE_A_EXCELLENT                                                                                                                   
[EDGE] Unknown battery grade: Expected=BATTERY_NOT_FOUND | Actual=BATTERY_NOT_FOUND                                                                                                                     

PL/SQL procedure successfully completed.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT PHASE V TESTS: 3. PROCEDURES (IN, OUT, IN OUT + EDGE + INVALID + SAVEPOINT)
PHASE V TESTS: 3. PROCEDURES (IN, OUT, IN OUT + EDGE + INVALID + SAVEPOINT)
SQL> PROMPT ============================================================================
============================================================================
SQL> DECLARE
  2  	 v_cust_id    CUSTOMERS.customer_id%TYPE;
  3  	 v_insp_id    BATTERY_INSPECTIONS.inspection_id%TYPE;
  4  	 v_io_status  BATTERIES.health_status%TYPE;
  5  	 v_swap_id    SWAP_TRANSACTIONS.swap_id%TYPE;
  6  	 v_fee	      PAYMENTS.amount_rwf%TYPE;
  7  	 v_io_tier    VARCHAR2(30);
  8  	 v_io_qty     NUMBER;
  9  	 v_msg	      VARCHAR2(300);
 10  	 v_cnt_before NUMBER;
 11  	 v_cnt_after  NUMBER;
 12  	 v_ready_bat  BATTERIES.battery_id%TYPE;
 13  	 v_low_bat    BATTERIES.battery_id%TYPE;
 14  	 v_low_stn    BATTERIES.current_station_id%TYPE;
 15  	 v_insp_bat   BATTERIES.battery_id%TYPE;
 16  BEGIN
 17  	 SELECT battery_id, current_station_id INTO v_low_bat, v_low_stn
 18  	 FROM BATTERIES low
 19  	 WHERE low.health_status = 'PENDING_INSPECTION'
 20  	   AND low.current_station_id IS NOT NULL AND low.current_soc_pct < 90
 21  	   AND EXISTS (
 22  	       SELECT 1 FROM BATTERIES ready
 23  	       WHERE ready.current_station_id = low.current_station_id
 24  		 AND ready.model_id = low.model_id AND ready.health_status = 'CHARGED'
 25  		 AND ready.current_soc_pct >= 90
 26  	   ) AND ROWNUM = 1;
 27  	 SELECT battery_id INTO v_ready_bat
 28  	 FROM BATTERIES
 29  	 WHERE current_station_id = v_low_stn
 30  	   AND model_id = (SELECT model_id FROM BATTERIES WHERE battery_id = v_low_bat)
 31  	   AND health_status = 'CHARGED' AND current_soc_pct >= 90 AND ROWNUM = 1;
 32  
 33  	 SELECT battery_id INTO v_insp_bat
 34  	 FROM BATTERIES
 35  	 WHERE health_status = 'PENDING_INSPECTION'
 36  	   AND battery_id <> v_low_bat
 37  	   AND current_station_id IS NOT NULL
 38  	   AND ROWNUM = 1;
 39  
 40  	 DBMS_OUTPUT.PUT_LINE('--- 3A. prc_register_customer ---');
 41  	 prc_register_customer('Test EV Fleet Driver', '+250788776655', 'RAG 777Z', v_cust_id);
 42  	 DBMS_OUTPUT.PUT_LINE('[NORMAL] Registered driver: ' || v_cust_id);
 43  
 44  	 -- Invalid phone rejection
 45  	 BEGIN
 46  	     prc_register_customer('Bad Phone', '+12125550101', 'RAG 778Z', v_cust_id);
 47  	 EXCEPTION
 48  	     WHEN OTHERS THEN
 49  		 DBMS_OUTPUT.PUT_LINE('[INVALID PASS] Rejected non-Rwanda phone: ' || SQLERRM);
 50  	 END;
 51  
 52  	 DBMS_OUTPUT.PUT_LINE('--- 3B. prc_log_battery_inspection (IN OUT parameter test) ---');
 53  	 v_io_status := 'CHARGED';
 54  	 prc_log_battery_inspection(v_insp_bat, 'Inspector Ntwari', 'FAILED_DEGRADED', 'Cell voltage imbalance test', v_io_status, v_insp_id);
 55  	 -- Safety rule must override requested CHARGED to MAINTENANCE!
 56  	 DBMS_OUTPUT.PUT_LINE('[EDGE PASS] FAILED_DEGRADED safety override: Requested=CHARGED -> Actual IN OUT=' || v_io_status || ' | ID=' || v_insp_id);
 57  
 58  	 DBMS_OUTPUT.PUT_LINE('--- 3C. prc_process_battery_swap (IN OUT tier + 4-table atomicity) ---');
 59  	 v_io_tier := 'COMMERCIAL_TAXI';
 60  	 prc_process_battery_swap(
 61  	     p_customer_id    => v_cust_id,
 62  	     p_station_id     => v_low_stn,
 63  	     p_battery_in_id  => v_low_bat,
 64  	     p_battery_out_id => v_ready_bat,
 65  	     p_payment_method => 'MTN_MOMO',
 66  	     p_attendant_name => 'Attendant_' || v_low_stn,
 67  	     p_io_cust_tier   => v_io_tier,
 68  	     p_out_swap_id    => v_swap_id,
 69  	     p_out_fee_rwf    => v_fee
 70  	 );
 71  	 DBMS_OUTPUT.PUT_LINE('[NORMAL] Atomic Swap=' || v_swap_id || ' | Applied Tier=' || v_io_tier || ' | Fee=' || v_fee || ' RWF');
 72  
 73  	 DBMS_OUTPUT.PUT_LINE('--- 3D. PARTIAL-FAILURE ROLLBACK PROOF (SAVEPOINT) ---');
 74  	 SELECT COUNT(*) INTO v_cnt_before FROM SWAP_TRANSACTIONS;
 75  	 BEGIN
 76  	     prc_process_battery_swap(
 77  		 p_customer_id	  => v_cust_id,
 78  		 p_station_id	  => v_low_stn,
 79  		 p_battery_in_id  => v_low_bat,
 80  		 p_battery_out_id => v_ready_bat, -- Already IN_USE now, must fail validation!
 81  		 p_payment_method => 'CASH',
 82  		 p_attendant_name => 'Attendant_' || v_low_stn,
 83  		 p_io_cust_tier   => v_io_tier,
 84  		 p_out_swap_id	  => v_swap_id,
 85  		 p_out_fee_rwf	  => v_fee
 86  	     );
 87  	 EXCEPTION
 88  	     WHEN OTHERS THEN
 89  		 DBMS_OUTPUT.PUT_LINE('[ROLLBACK PASS] Second swap on IN_USE pack blocked cleanly: ' || SQLERRM);
 90  	 END;
 91  	 SELECT COUNT(*) INTO v_cnt_after FROM SWAP_TRANSACTIONS;
 92  	 DBMS_OUTPUT.PUT_LINE('[ATOMICITY PROOF] SWAP_TRANSACTIONS row count unchanged after failed call: Before=' || v_cnt_before || ', After=' || v_cnt_after);
 93  
 94  	 DBMS_OUTPUT.PUT_LINE('--- 3E. prc_rebalance_station_stock (IN OUT transfer count) ---');
 95  	 v_io_qty := 2;
 96  	 prc_rebalance_station_stock('KGL_002', 'KGL_001', 'MOD_01', v_io_qty, v_msg);
 97  	 DBMS_OUTPUT.PUT_LINE('[NORMAL] Rebalance outcome: Moved=' || v_io_qty || ' | Msg=' || v_msg);
 98  
 99  	 -- Rollback all test mutations cleanly so generated fixture data stays intact!
100  	 ROLLBACK;
101  	 DBMS_OUTPUT.PUT_LINE('Test transaction rolled back cleanly to preserve fixture counts.');
102  END;
103  /
--- 3A. prc_register_customer ---                                                                                                                                                                       
[NORMAL] Registered driver: CUST_1041                                                                                                                                                                   
[INVALID PASS] Rejected non-Rwanda phone: ORA-20030: Invalid Rwandan phone format "+12125550101". Must begin with +2507 or 07 (10+ chars).                                                              
--- 3B. prc_log_battery_inspection (IN OUT parameter test) ---                                                                                                                                          
[EDGE PASS] FAILED_DEGRADED safety override: Requested=CHARGED -> Actual IN OUT=MAINTENANCE | ID=INSP_2023_00101                                                                                        
--- 3C. prc_process_battery_swap (IN OUT tier + 4-table atomicity) ---                                                                                                                                  
[NORMAL] Atomic Swap=SWP_2023_00151 | Applied Tier=COMMERCIAL_TAXI | Fee=10080 RWF                                                                                                                      
--- 3D. PARTIAL-FAILURE ROLLBACK PROOF (SAVEPOINT) ---                                                                                                                                                  
[ROLLBACK PASS] Second swap on IN_USE pack blocked cleanly: ORA-20021: INVALID: Battery BAT_0037 is not currently docked at station KGL_004.                                                            
[ATOMICITY PROOF] SWAP_TRANSACTIONS row count unchanged after failed call: Before=151, After=151                                                                                                        
--- 3E. prc_rebalance_station_stock (IN OUT transfer count) ---                                                                                                                                         
[NORMAL] Rebalance outcome: Moved=2 | Msg=Successfully transferred 2 pack(s) of MOD_01 from KGL_002 to KGL_001.                                                                                         
Test transaction rolled back cleanly to preserve fixture counts.                                                                                                                                        

PL/SQL procedure successfully completed.

SQL> 
SQL> PROMPT ============================================================================
============================================================================
SQL> PROMPT PHASE V TESTS: 4. PACKAGE pkg_voltswap_ops (CURSOR + BULK + PRIVATE HELPERS)
PHASE V TESTS: 4. PACKAGE pkg_voltswap_ops (CURSOR + BULK + PRIVATE HELPERS)
SQL> PROMPT ============================================================================
============================================================================
SQL> DECLARE
  2  	 v_top pkg_voltswap_ops.t_swap_summary_list;
  3  BEGIN
  4  	 pkg_voltswap_ops.generate_daily_reconciliation('KGL_001', DATE '2023-10-07');
  5  	 pkg_voltswap_ops.batch_update_battery_cycles(1);
  6  	 DBMS_OUTPUT.PUT_LINE('Network Health Index: ' || pkg_voltswap_ops.get_network_health_index() || '%');
  7  	 DBMS_OUTPUT.PUT_LINE('Station JSON (KGL_001): ' || pkg_voltswap_ops.get_station_summary_json('KGL_001'));
  8  
  9  	 v_top := pkg_voltswap_ops.get_top_stations_bulk(3);
 10  	 DBMS_OUTPUT.PUT_LINE('Top 3 Stations via BULK COLLECT:');
 11  	 FOR i IN 1..v_top.COUNT LOOP
 12  	     DBMS_OUTPUT.PUT_LINE('  #' || i || ': ' || v_top(i).station_id || ' (' || v_top(i).district || ') -> ' || v_top(i).total_swaps || ' total swaps');
 13  	 END LOOP;
 14  	 ROLLBACK;
 15  END;
 16  /
================================================================                                                                                                                                        
VOLTSWAP DAILY STATION RECONCILIATION REPORT                                                                                                                                                            
Station: VoltSwap Kigali Demo Hub 01 (KGL_001)                                                                                                                                                          
Date:    2023-10-07                                                                                                                                                                                     
================================================================                                                                                                                                        
Tx 1 | Swap: SWP_2023_00034 | Customer: CUST_1035 | Energy: 30.4 kWh | Billed: 10,640 RWF                                                                                                               
----------------------------------------------------------------                                                                                                                                        
Summary Totals:                                                                                                                                                                                         
Total Swaps Completed:  1                                                                                                                                                                               
Total Energy Dispensed: 30.4 kWh                                                                                                                                                                        
Total Revenue Settled:  10,640 RWF                                                                                                                                                                      
================================================================                                                                                                                                        
BULK COLLECT + FORALL verified cycle synchronization across 100 car battery packs.                                                                                                                      
Network Health Index: 67%                                                                                                                                                                               
Station JSON (KGL_001): {"station_id":"KGL_001","station_name":"VoltSwap Kigali Demo Hub 01","district":"Nyarugenge","total_swaps":4,"energy_kwh":144.4,"revenue_rwf":50540,"charged_ready":2}          
Top 3 Stations via BULK COLLECT:                                                                                                                                                                        
#1: KGL_007 (Nyarugenge) -> 1852 total swaps                                                                                                                                                            
#2: KGL_032 (Gasabo) -> 1852 total swaps                                                                                                                                                                
#3: KGL_003 (Kicukiro) -> 1851 total swaps                                                                                                                                                              

PL/SQL procedure successfully completed.

SQL> 
SQL> DECLARE
  2  	 n PLS_INTEGER;
  3  BEGIN
  4  	 SELECT COUNT(*) INTO n FROM all_objects
  5  	 WHERE owner = 'FELICIEN_ADMIN' AND object_name = 'PKG_VOLTSWAP_SECURITY'
  6  	   AND object_type = 'PACKAGE' AND status = 'VALID';
  7  	 IF n > 0 THEN
  8  	     EXECUTE IMMEDIATE 'BEGIN pkg_voltswap_security.clear_test_date; END;';
  9  	 END IF;
 10  END;
 11  /

PL/SQL procedure successfully completed.

SQL> 
SQL> DECLARE
  2  	 n PLS_INTEGER;
  3  BEGIN
  4  	 SELECT COUNT(*) INTO n FROM all_objects
  5  	 WHERE owner = 'FELICIEN_ADMIN' AND object_name = 'PKG_VOLTSWAP_SECURITY'
  6  	   AND object_type = 'PACKAGE' AND status = 'VALID';
  7  	 IF n > 0 THEN
  8  	     EXECUTE IMMEDIATE 'BEGIN pkg_voltswap_security.clear_test_date; END;';
  9  	 END IF;
 10  END;
 11  /

PL/SQL procedure successfully completed.

SQL> SPOOL OFF
