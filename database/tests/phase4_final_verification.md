> **Historical evidence:** This saved output is from the earlier 34-station demo. The current deployment creates 600 generated stations; run `database/tests/10_validation.sql` to verify the current count.


Session altered.


Session altered.


PL/SQL procedure successfully completed.

============================================================================
STARTING TASK 3: CONSTRAINT VIOLATION TEST SUITE
============================================================================
>>> TEST 1: PRIMARY KEY VIOLATION (Inserting duplicate PK 'KGL_001' into STATIONS)
[TEST PASSED] ORA-00001 caught successfully.
-> Constraint Name: PK_STATIONS
-> Oracle Error Message: ORA-00001: unique constraint (FELICIEN_ADMIN.PK_STATIONS) violated on table FELICIEN_ADMIN.STATIONS columns (STATION_ID)
ORA-03301: (ORA-00001 details) row with column values
(STATION_ID:'KGL_001') already exists
>>> TEST 2: FOREIGN KEY VIOLATION (Inserting swap with non-existent customer)
[TEST PASSED] ORA-02291 caught successfully.
-> Constraint Name: FK_SWAPS_CUSTOMERS
-> Oracle Error Message: ORA-02291: integrity constraint (FELICIEN_ADMIN.FK_SWAPS_CUSTOMERS) violated - parent key not found
>>> TEST 3: NOT NULL VIOLATION (Inserting NULL vehicle_plate into CUSTOMERS)
[TEST PASSED] ORA-01400 caught successfully.
-> Column Name: VEHICLE_PLATE
-> Oracle Error Message: ORA-01400: cannot insert NULL into ("FELICIEN_ADMIN"."CUSTOMERS"."VEHICLE_PLATE")
>>> TEST 4: UNIQUE VIOLATION (Inserting duplicate phone into CUSTOMERS)
[TEST PASSED] ORA-00001 caught successfully.
-> Constraint Name: UQ_CUSTOMERS_PHONE
-> Oracle Error Message: ORA-00001: unique constraint (FELICIEN_ADMIN.UQ_CUSTOMERS_PHONE) violated on table FELICIEN_ADMIN.CUSTOMERS columns (CUSTOMER_PHONE)
ORA-03301: (ORA-00001 details) row with
column values (CUSTOMER_PHONE:'+250788000001') already exists
>>> TEST 5: CHECK CONSTRAINT VIOLATION (Inserting invalid district into STATIONS)
[TEST PASSED] ORA-02290 caught successfully.
-> Constraint Name: CK_STATIONS_DISTRICT
-> Oracle Error Message: ORA-02290: check constraint (FELICIEN_ADMIN.CK_STATIONS_DISTRICT) violated
>>> TEST 6: CHECK CONSTRAINT VIOLATION (Inserting battery with SoC 125% > 100%)
[TEST PASSED] ORA-02290 caught successfully.
-> Constraint Name: CK_BATTERIES_SOC
-> Oracle Error Message: ORA-02290: check constraint (FELICIEN_ADMIN.CK_BATTERIES_SOC) violated
============================================================================
VERIFYING ALL CONSTRAINTS ARE ENABLED AND VALIDATED IN ORACLE DATA DICTIONARY
============================================================================

no rows selected

Task 3 constraint testing completed successfully.
============================================================================
STARTING TASK 4: REFERENTIAL INTEGRITY AND CASCADE TEST SUITE
============================================================================
>>> DEMONSTRATION 1: ON DELETE CASCADE (fk_daily_metrics_stations)
-> Step 1: Created parent station STN_CAS_01 and child metric row.
-> Child count before parent deletion: 1
-> Step 2: Executed: DELETE FROM STATIONS WHERE station_id = 'STN_CAS_01';
-> Child count after parent deletion:  0
[TEST PASSED] ON DELETE CASCADE successfully propagated to child rows.
>>> DEMONSTRATION 2: ON DELETE SET NULL (fk_batteries_stations)
-> Step 1: Created parent station STN_SETNULL_01 and assigned battery BAT_TEST_NULL.
-> Battery assigned station before deletion: STN_SETNULL_01
-> Step 2: Executed: DELETE FROM STATIONS WHERE station_id = 'STN_SETNULL_01';
-> Battery assigned station after deletion:  NULL (Pack retained in transit/inventory)
[TEST PASSED] ON DELETE SET NULL successfully set child FK to NULL.
>>> DEMONSTRATION 3: NO ACTION / RESTRICT (fk_swaps_customers)
-> Attempting: DELETE FROM CUSTOMERS WHERE customer_id = 'CUST_1001';
[TEST PASSED] ORA-02292 raised successfully (Delete blocked by NO ACTION).
-> Child transaction history protected from accidental purge.
-> Oracle Error Message: ORA-02292: integrity constraint (FELICIEN_ADMIN.FK_SWAPS_CUSTOMERS) violated - child record found
============================================================================
Task 4 referential action demonstration completed successfully.
============================================================================
============================================================================
STARTING TASK 10: DATABASE VALIDATION AND INTEGRITY SUITE
============================================================================
>>> 1. ROW COUNT AUDIT: STAGING VS 3NF PRODUCTION TABLES
Explanation: Differences between Raw Staging and 3NF reflect the 14 duplicate
records intentionally loaded in Task 7 and eliminated during Task 8 cleaning.

ENTITY_NAME		  RAW_STAGING_ROWS TARGET_3NF_ROWS VARIANCE_DUPLICATES STATUS
------------------------- ---------------- --------------- ------------------- ---------------
STATIONS				34		34		     0 VALIDATED (OK)
STATION_DAILY_METRICS		     3,128	     3,128		     0 VALIDATED (OK)
CUSTOMERS				40		40		     0 VALIDATED (OK)
BATTERIES			       100	       100		     0 VALIDATED (OK)
SWAP_TRANSACTIONS		       150	       150		     0 VALIDATED (OK)
PAYMENTS			       150	       150		     0 VALIDATED (OK)
BATTERY_INSPECTIONS		       100	       100		     0 VALIDATED (OK)

7 rows selected.

>>> 2. ORPHAN RECORD AUDIT (Expecting 0 orphan rows across all relationships)

FK_RELATIONSHIP 			      ORPHAN_COUNT INTEGRITY_STATUS
--------------------------------------------- ------------ --------------------
fk_daily_metrics_stations (METRICS -> STATION		 0 NO ORPHANS (PASS)
S)

fk_disruptions_stations (DISRUPTIONS -> STATI		 0 NO ORPHANS (PASS)
ONS)

fk_batteries_models (BATTERIES -> MODELS)		 0 NO ORPHANS (PASS)
fk_batteries_stations (BATTERIES -> STATIONS)		 0 NO ORPHANS (PASS)
fk_swaps_customers (SWAPS -> CUSTOMERS) 		 0 NO ORPHANS (PASS)
fk_swaps_stations (SWAPS -> STATIONS)			 0 NO ORPHANS (PASS)
fk_swaps_batin (SWAPS -> BATTERIES_IN)			 0 NO ORPHANS (PASS)
fk_swaps_batout (SWAPS -> BATTERIES_OUT)		 0 NO ORPHANS (PASS)
fk_payments_swaps (PAYMENTS -> SWAPS)			 0 NO ORPHANS (PASS)
fk_inspections_batteries (INSPECTIONS -> BATT		 0 NO ORPHANS (PASS)
ERIES)


10 rows selected.

>>> 3. CONSTRAINT INTEGRITY AUDIT (Checking for any DISABLED or NOVALIDATE constraints)

STATUS		VALIDATED    TOTAL_CONSTRAINTS
--------------- ------------ -----------------
ENABLED 	VALIDATED		   109

1 row selected.

>>> 4. SYLLABUS VOLUME COMPLIANCE (Checking if tables meet >= 100-500+ rows)

TABLE_NAME		  CURRENT_ROWS SYLLABUS_THRESHOLD	 COMPLIANCE_RESULT
------------------------- ------------ ------------------------- --------------------
STATION_DAILY_METRICS		 3,128 500+ rows required	 EXCEEDS (3,128 rows)
SWAP_TRANSACTIONS		   150 100-500+ rows required	 MEETS (150 rows)
PAYMENTS			   150 100-500+ rows required	 MEETS (150 rows)
BATTERIES			   100 100-500+ rows required	 MEETS (100 rows)
BATTERY_INSPECTIONS		   100 100-500+ rows required	 MEETS (100 rows)
STATIONS			    34 Generated Demo Station Ma EXACT DEMONSTRATION
				       ster			 HUB COUNT (34)


6 rows selected.

============================================================================
Task 10 database validation completed successfully. All audits PASSED.
============================================================================

PL/SQL procedure successfully completed.


