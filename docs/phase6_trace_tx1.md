# Phase VI TKPROF Output: Single Swap

```text

TKPROF: Release 23.0.0.0.0 - Development on Wed Dec 2 11:02:53 2026

Copyright (c) 1982, 2026, Oracle and/or its affiliates.  All rights reserved.

Trace file: database/tests/tx1_single_swap.trc
Trace file version:
   Version 23.26.3.0.0
   Build label:	RDBMS_23.26.3.0.0DBRU_WINDOWS.X64_260704
Sort options: prsela  exeela  fchela  
********************************************************************************
count    = number of times OCI procedure was executed
cpu      = cpu time in seconds executing 
elapsed  = elapsed time in seconds executing
disk     = number of physical reads of buffers from disk
query    = number of buffers gotten for consistent read
current  = number of buffers gotten in current mode (usually for update)
rows     = number of rows processed by the fetch or execute call
********************************************************************************

SQL ID: 6tq2v9kv47k9w Plan Hash: 0

DECLARE
    v_ready_bat BATTERIES.battery_id%TYPE;
    v_low_bat	BATTERIES.battery_id%TYPE;
    v_tier	VARCHAR2(30) := 'COMMERCIAL_TAXI';
    v_swap_id	SWAP_TRANSACTIONS.swap_id%TYPE;
    v_fee	PAYMENTS.amount_rwf%TYPE;
BEGIN
    pkg_voltswap_security.set_test_date(DATE '2026-12-05');
    SELECT battery_id INTO v_ready_bat FROM BATTERIES WHERE current_station_id = 'BS007' AND health_status = 'CHARGED' AND current_soc_pct >= 90 AND ROWNUM = 1;
    SELECT battery_id INTO v_low_bat FROM BATTERIES WHERE health_status = 'PENDING_INSPECTION' AND ROWNUM = 1;
    prc_process_battery_swap('CUST_1001', 'BS007', v_low_bat, v_ready_bat, 'MTN_MOMO', 'Trace_Operator', v_tier, v_swap_id, v_fee);
    ROLLBACK;
    pkg_voltswap_security.clear_test_date;
END;

call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          0          0           1
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.01       0.01          0          0          0           1

Misses in library cache during parse: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136  

Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate CGA memory from OS                     3        0.00          0.00
  Allocate UGA memory from OS                     2        0.00          0.00
  log file sync                                   1        0.00          0.00
  Free private memory to OS                       1        0.00          0.00
  SQL*Net message to client                       1        0.00          0.00
  SQL*Net message from client                     1        0.00          0.00
********************************************************************************

SQL ID: f2u8w4h4hmvvs Plan Hash: 4133687714

SELECT BATTERY_ID 
FROM
 BATTERIES WHERE CURRENT_STATION_ID = 'BS007' AND HEALTH_STATUS = 'CHARGED' 
  AND CURRENT_SOC_PCT >= 90 AND ROWNUM = 1


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          5          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        1      0.00       0.00          0          2          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0          7          0           1

Misses in library cache during parse: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  COUNT STOPKEY (cr=2 pr=0 pw=0 time=22 us starts=1 direct read=0 direct write=0)
         1          1          1   TABLE ACCESS BY INDEX ROWID BATCHED BATTERIES (cr=2 pr=0 pw=0 time=17 us starts=1 direct read=0 direct write=0 cost=2 size=102 card=2)
         2          2          2    INDEX RANGE SCAN IDX_BATTERIES_STATION_ID (cr=1 pr=0 pw=0 time=8 us starts=1 direct read=0 direct write=0 cost=1 size=0 card=2)(object id 74508)

********************************************************************************

SQL ID: av5222u9k7xmv Plan Hash: 0

INSERT INTO SWAP_TRANSACTIONS ( SWAP_ID, CUSTOMER_ID, STATION_ID, 
  BATTERY_IN_ID, BATTERY_OUT_ID, RETURNED_SOC_PCT, ISSUED_SOC_PCT, 
  ENERGY_CONSUMED_KWH, SWAP_TIME, ATTENDANT_NAME ) 
VALUES
 ( :B9 , UPPER(TRIM(:B8 )), UPPER(TRIM(:B7 )), UPPER(TRIM(:B6 )), 
  UPPER(TRIM(:B5 )), :B4 , :B3 , :B2 , SYSTIMESTAMP, TRIM(:B1 ) )


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          1         22           1
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.00       0.00          0          1         22           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         0          0          0  LOAD TABLE CONVENTIONAL  SWAP_TRANSACTIONS (cr=19 pr=0 pw=0 time=9761 us starts=1 direct read=0 direct write=0)

********************************************************************************

SQL ID: 7pvsq4jbngdgu Plan Hash: 1969825124

SELECT NVL(MAX(TO_NUMBER(REGEXP_SUBSTR(SWAP_ID, '[0-9]+$'))), 10000) + 1 
FROM
 SWAP_TRANSACTIONS


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          8          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        1      0.00       0.00          0          4          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0         12          0           1

Misses in library cache during parse: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  SORT AGGREGATE (cr=4 pr=0 pw=0 time=1618 us starts=1 direct read=0 direct write=0)
       151        151        151   INDEX FAST FULL SCAN PK_SWAP_TRANSACTIONS (cr=4 pr=0 pw=0 time=199 us starts=1 direct read=0 direct write=0 cost=2 size=14 card=1)(object id 74495)

********************************************************************************

SQL ID: gtv8z9trh9dup Plan Hash: 0

INSERT INTO PAYMENTS ( PAYMENT_ID, SWAP_ID, AMOUNT_RWF, PAYMENT_METHOD, 
  PAYMENT_STATUS, PAYMENT_TIME ) 
VALUES
 ( :B4 , :B3 , :B2 , UPPER(TRIM(:B1 )), 'COMPLETED', SYSTIMESTAMP )


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          1         11           1
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.00       0.00          0          1         11           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         0          0          0  LOAD TABLE CONVENTIONAL  PAYMENTS (cr=2 pr=0 pw=0 time=1043 us starts=1 direct read=0 direct write=0)

********************************************************************************

SQL ID: f7tmyjrm823mx Plan Hash: 2404164412

SELECT /* OPT_DYN_SAMP */ /*+ ALL_ROWS IGNORE_WHERE_CLAUSE 
  RESULT_CACHE(SNAPSHOT=3600) opt_param('parallel_execution_enabled', 'false')
   NO_PARALLEL(SAMPLESUB) NO_PARALLEL_INDEX(SAMPLESUB) NO_SQL_TUNE */ 
  NVL(SUM(C1),:"SYS_B_00"), NVL(SUM(C2),:"SYS_B_01"), NVL(SUM(C3),:"SYS_B_02")
   
FROM
 (SELECT /*+ IGNORE_WHERE_CLAUSE NO_PARALLEL("BATTERIES") FULL("BATTERIES") 
  NO_PARALLEL_INDEX("BATTERIES") */ :"SYS_B_03" AS C1, CASE WHEN 
  "BATTERIES"."CURRENT_STATION_ID"=:"SYS_B_04" AND 
  "BATTERIES"."HEALTH_STATUS"=:"SYS_B_05" AND "BATTERIES"."CURRENT_SOC_PCT">=
  :"SYS_B_06" THEN :"SYS_B_07" ELSE :"SYS_B_08" END AS C2, CASE WHEN 
  "BATTERIES"."CURRENT_STATION_ID"=:"SYS_B_09" THEN :"SYS_B_10" ELSE 
  :"SYS_B_11" END AS C3 FROM "FELICIEN_ADMIN"."BATTERIES" "BATTERIES") 
  SAMPLESUB


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        2      0.00       0.00          0          0          0           0
Execute      2      0.00       0.00          0          0          0           0
Fetch        2      0.00       0.00          0          0          0           2
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        6      0.00       0.00          0          0          0           2

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 2)
Number of plan statistics captured: 2

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  RESULT CACHE  08smqdjfmcv670kd17rn4zy0rn (cr=0 pr=0 pw=0 time=19 us starts=1 direct read=0 direct write=0)
         0          0          0   SORT AGGREGATE (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0)
         0          0          0    TABLE ACCESS FULL BATTERIES (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=2 size=3198 card=82)

********************************************************************************

SQL ID: 1tffh6zttyt65 Plan Hash: 1092347538

UPDATE BATTERIES SET CURRENT_STATION_ID = UPPER(TRIM(:B2 )), HEALTH_STATUS = 
  'PENDING_INSPECTION', TOTAL_SWAPS = TOTAL_SWAPS + 1 
WHERE
 BATTERY_ID = UPPER(TRIM(:B1 ))


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          1          3           1
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.00       0.00          0          1          3           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         0          0          0  UPDATE  BATTERIES (cr=2 pr=0 pw=0 time=568 us starts=1 direct read=0 direct write=0)
         1          1          1   INDEX UNIQUE SCAN PK_BATTERIES (cr=1 pr=0 pw=0 time=8 us starts=1 direct read=0 direct write=0 cost=1 size=51 card=1)(object id 74494)

********************************************************************************

SQL ID: 9gsndgcztw21t Plan Hash: 96364151

SELECT BATTERY_ID 
FROM
 BATTERIES WHERE HEALTH_STATUS = 'PENDING_INSPECTION' AND ROWNUM = 1


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          5          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        1      0.00       0.00          0          6          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0         11          0           1

Misses in library cache during parse: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  COUNT STOPKEY (cr=6 pr=0 pw=0 time=38 us starts=1 direct read=0 direct write=0)
         1          1          1   TABLE ACCESS FULL BATTERIES (cr=6 pr=0 pw=0 time=33 us starts=1 direct read=0 direct write=0 cost=2 size=858 card=33)

********************************************************************************

SQL ID: 28cc9x72h4pgc Plan Hash: 3118326850

INSERT INTO AUDIT_LOG ( LOG_TIMESTAMP, DB_USER, OS_USER, CLIENT_TERMINAL, 
  TARGET_TABLE, ACTION_TYPE, ACTION_RESULT, RECORD_ID, DETAILS, 
  SECURITY_LEVEL ) 
VALUES
 ( SYSTIMESTAMP, USER, SYS_CONTEXT('USERENV', 'OS_USER'), 
  SYS_CONTEXT('USERENV', 'TERMINAL'), UPPER(TRIM(:B6 )), UPPER(TRIM(:B5 )), 
  UPPER(TRIM(NVL(:B4 , 'ALLOWED'))), :B3 , SUBSTR(:B2 , 1, 500), 
  UPPER(TRIM(NVL(:B1 , 'INFO'))) )


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      4      0.00       0.00          0          1         47           4
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        5      0.00       0.00          0          1         47           4

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 2)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         0          0          0  LOAD TABLE CONVENTIONAL  AUDIT_LOG (cr=1 pr=0 pw=0 time=157 us starts=1 direct read=0 direct write=0)
         1          1          1   SEQUENCE  ISEQ$$_74543 (cr=0 pr=0 pw=0 time=15 us starts=1 direct read=0 direct write=0)


Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate PGA memory from OS                     1        0.00          0.00
********************************************************************************

SQL ID: dvg3qv6fx1uy3 Plan Hash: 1092347538

UPDATE BATTERIES SET CURRENT_STATION_ID = NULL, HEALTH_STATUS = 'IN_USE', 
  TOTAL_SWAPS = TOTAL_SWAPS + 1 
WHERE
 BATTERY_ID = UPPER(TRIM(:B1 ))


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          1          4           1
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.00       0.00          0          1          4           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         0          0          0  UPDATE  BATTERIES (cr=2 pr=0 pw=0 time=730 us starts=1 direct read=0 direct write=0)
         1          1          1   INDEX UNIQUE SCAN PK_BATTERIES (cr=1 pr=0 pw=0 time=7 us starts=1 direct read=0 direct write=0 cost=1 size=51 card=1)(object id 74494)

********************************************************************************

SQL ID: a11vmvrxujhzd Plan Hash: 2065709407

SELECT CURRENT_SOC_PCT, MODEL_ID 
FROM
 BATTERIES WHERE BATTERY_ID = UPPER(TRIM(:B1 )) FOR UPDATE


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          2          3           0
Fetch        1      0.00       0.00          0          0          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0          2          3           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  FOR UPDATE  (cr=2 pr=0 pw=0 time=70 us starts=1 direct read=0 direct write=0)
         1          1          1   TABLE ACCESS BY INDEX ROWID BATTERIES (cr=2 pr=0 pw=0 time=17 us starts=1 direct read=0 direct write=0 cost=1 size=37 card=1)
         1          1          1    INDEX UNIQUE SCAN PK_BATTERIES (cr=1 pr=0 pw=0 time=10 us starts=1 direct read=0 direct write=0 cost=1 size=0 card=1)(object id 74494)

********************************************************************************

SQL ID: ahcqbmzd8n5pj Plan Hash: 3763173848

SELECT COUNT(*), MAX(HOLIDAY_NAME) 
FROM
 HOLIDAYS WHERE HOLIDAY_DATE = :B3 AND IS_ACTIVE = 'Y' AND ( (HOLIDAY_DATE 
  BETWEEN :B2 AND :B1 ) OR (TRUNC(HOLIDAY_DATE, 'MM') = TRUNC(SYSDATE, 'MM')) 
  )


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      4      0.00       0.00          0          0          0           0
Fetch        4      0.00       0.00          0          4          0           4
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        9      0.00       0.00          0          4          0           4

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 2)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  SORT AGGREGATE (cr=1 pr=0 pw=0 time=38 us starts=1 direct read=0 direct write=0)
         0          0          0   TABLE ACCESS BY INDEX ROWID HOLIDAYS (cr=1 pr=0 pw=0 time=29 us starts=1 direct read=0 direct write=0 cost=1 size=64 card=1)
         0          0          0    INDEX UNIQUE SCAN UQ_HOLIDAYS_DATE (cr=1 pr=0 pw=0 time=25 us starts=1 direct read=0 direct write=0 cost=1 size=0 card=1)(object id 74542)

********************************************************************************

SQL ID: gb47bry0bjht8 Plan Hash: 2098520921

SELECT HEALTH_STATUS, CURRENT_SOC_PCT 
FROM
 BATTERIES WHERE BATTERY_ID = :B1


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        1      0.00       0.00          0          2          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0          2          0           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 2)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  TABLE ACCESS BY INDEX ROWID BATTERIES (cr=2 pr=0 pw=0 time=17 us starts=1 direct read=0 direct write=0 cost=1 size=39 card=1)
         1          1          1   INDEX UNIQUE SCAN PK_BATTERIES (cr=1 pr=0 pw=0 time=8 us starts=1 direct read=0 direct write=0 cost=1 size=0 card=1)(object id 74494)

********************************************************************************

SQL ID: 4y02p09jscdck Plan Hash: 2098520921

SELECT CURRENT_STATION_ID, CURRENT_SOC_PCT, HEALTH_STATUS 
FROM
 BATTERIES WHERE BATTERY_ID = UPPER(TRIM(:B1 ))


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        1      0.00       0.00          0          2          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0          2          0           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  TABLE ACCESS BY INDEX ROWID BATTERIES (cr=2 pr=0 pw=0 time=21 us starts=1 direct read=0 direct write=0 cost=1 size=51 card=1)
         1          1          1   INDEX UNIQUE SCAN PK_BATTERIES (cr=1 pr=0 pw=0 time=12 us starts=1 direct read=0 direct write=0 cost=1 size=0 card=1)(object id 74494)

********************************************************************************

SQL ID: frzy8qh07d9xa Plan Hash: 2404164412

SELECT /* OPT_DYN_SAMP */ /*+ ALL_ROWS IGNORE_WHERE_CLAUSE 
  RESULT_CACHE(SNAPSHOT=3600) opt_param('parallel_execution_enabled', 'false')
   NO_PARALLEL(SAMPLESUB) NO_PARALLEL_INDEX(SAMPLESUB) NO_SQL_TUNE */ 
  NVL(SUM(C1),:"SYS_B_0"), NVL(SUM(C2),:"SYS_B_1") 
FROM
 (SELECT /*+ IGNORE_WHERE_CLAUSE NO_PARALLEL("BATTERIES") FULL("BATTERIES") 
  NO_PARALLEL_INDEX("BATTERIES") */ :"SYS_B_2" AS C1, CASE WHEN 
  "BATTERIES"."HEALTH_STATUS"=:"SYS_B_3" THEN :"SYS_B_4" ELSE :"SYS_B_5" END 
  AS C2 FROM "FELICIEN_ADMIN"."BATTERIES" "BATTERIES") SAMPLESUB


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        2      0.00       0.00          0          0          0           0
Execute      2      0.00       0.00          0          0          0           0
Fetch        2      0.00       0.00          0          0          0           2
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        6      0.00       0.00          0          0          0           2

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 2)
Number of plan statistics captured: 2

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  RESULT CACHE  asmjct3kuh1hyc7nnnx94df28r (cr=0 pr=0 pw=0 time=10 us starts=1 direct read=0 direct write=0)
         0          0          0   SORT AGGREGATE (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0)
         0          0          0    TABLE ACCESS FULL BATTERIES (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=2 size=1148 card=82)

********************************************************************************

SQL ID: gtwwjhpwyhs9z Plan Hash: 1771371671

SELECT ACCOUNT_STATUS 
FROM
 CUSTOMERS WHERE CUSTOMER_ID = UPPER(TRIM(:B1 ))


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        1      0.00       0.00          0          2          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0          2          0           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  TABLE ACCESS BY INDEX ROWID CUSTOMERS (cr=2 pr=0 pw=0 time=15 us starts=1 direct read=0 direct write=0 cost=1 size=24 card=1)
         1          1          1   INDEX UNIQUE SCAN PK_CUSTOMERS (cr=1 pr=0 pw=0 time=9 us starts=1 direct read=0 direct write=0 cost=1 size=0 card=1)(object id 74491)

********************************************************************************

SQL ID: 78ggq21zgj4ds Plan Hash: 2065709407

SELECT CURRENT_SOC_PCT 
FROM
 BATTERIES WHERE BATTERY_ID = UPPER(TRIM(:B1 )) FOR UPDATE


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          2          1           0
Fetch        1      0.00       0.00          0          0          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0          2          1           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  FOR UPDATE  (cr=2 pr=0 pw=0 time=20 us starts=1 direct read=0 direct write=0)
         1          1          1   TABLE ACCESS BY INDEX ROWID BATTERIES (cr=2 pr=0 pw=0 time=11 us starts=1 direct read=0 direct write=0 cost=1 size=25 card=1)
         1          1          1    INDEX UNIQUE SCAN PK_BATTERIES (cr=1 pr=0 pw=0 time=7 us starts=1 direct read=0 direct write=0 cost=1 size=0 card=1)(object id 74494)

********************************************************************************

SQL ID: 7kqwwfu75c8ub Plan Hash: 1683414587

SELECT /* OPT_DYN_SAMP */ /*+ ALL_ROWS IGNORE_WHERE_CLAUSE 
  RESULT_CACHE(SNAPSHOT=3600) opt_param('parallel_execution_enabled', 'false')
   NO_PARALLEL(SAMPLESUB) NO_PARALLEL_INDEX(SAMPLESUB) NO_SQL_TUNE */ 
  NVL(SUM(C1),:"SYS_B_0"), NVL(SUM(C2),:"SYS_B_1") 
FROM
 (SELECT /*+ NO_PARALLEL("SWAP_TRANSACTIONS") FULL("SWAP_TRANSACTIONS") 
  NO_PARALLEL_INDEX("SWAP_TRANSACTIONS") */ :"SYS_B_2" AS C1, :"SYS_B_3" AS 
  C2 FROM "FELICIEN_ADMIN"."SWAP_TRANSACTIONS" "SWAP_TRANSACTIONS") SAMPLESUB


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        1      0.00       0.00          0          0          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0          0          0           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 2)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  RESULT CACHE  02nq7q9antahg2uk5t7swxcdt3 (cr=0 pr=0 pw=0 time=12 us starts=1 direct read=0 direct write=0)
         0          0          0   SORT AGGREGATE (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0)
         0          0          0    TABLE ACCESS FULL SWAP_TRANSACTIONS (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=3 size=0 card=409)

********************************************************************************

SQL ID: 8ggw94h7mvxd7 Plan Hash: 0

COMMIT


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      4      0.00       0.00          0          0          4           0
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        5      0.00       0.00          0          0          4           0

Misses in library cache during parse: 0
Parsing user id: 136     (recursive depth: 2)
********************************************************************************

SQL ID: 5081q1sk6d2yh Plan Hash: 3831126439

SELECT CAPACITY_KWH 
FROM
 BATTERY_MODELS WHERE MODEL_ID = :B1


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        1      0.00       0.00          0          2          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0          2          0           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  TABLE ACCESS BY INDEX ROWID BATTERY_MODELS (cr=2 pr=0 pw=0 time=15 us starts=1 direct read=0 direct write=0 cost=1 size=25 card=1)
         1          1          1   INDEX UNIQUE SCAN PK_BATTERY_MODELS (cr=1 pr=0 pw=0 time=6 us starts=1 direct read=0 direct write=0 cost=1 size=0 card=1)(object id 74490)

********************************************************************************

SQL ID: 9pt1zr48d0r1s Plan Hash: 3831126439

SELECT CAPACITY_KWH 
FROM
 BATTERY_MODELS WHERE MODEL_ID = UPPER(TRIM(:B1 ))


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        1      0.00       0.00          0          2          0           1
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0          2          0           1

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  TABLE ACCESS BY INDEX ROWID BATTERY_MODELS (cr=2 pr=0 pw=0 time=9 us starts=1 direct read=0 direct write=0 cost=1 size=25 card=1)
         1          1          1   INDEX UNIQUE SCAN PK_BATTERY_MODELS (cr=1 pr=0 pw=0 time=5 us starts=1 direct read=0 direct write=0 cost=1 size=0 card=1)(object id 74490)

********************************************************************************

SQL ID: 0kjg1c2g4gdcr Plan Hash: 0

ALTER SESSION SET EVENTS '10046 trace name context off'


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.00       0.00          0          0          0           0

Misses in library cache during parse: 0
Parsing user id: 136  

Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate PGA memory from OS                     1        0.00          0.00
********************************************************************************

SQL ID: 8sst43uk9rk8q Plan Hash: 0

ROLLBACK


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          1         37           0
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.00       0.00          0          1         37           0

Misses in library cache during parse: 0
Parsing user id: 136     (recursive depth: 1)
********************************************************************************

SQL ID: 8t6q00nwhhymz Plan Hash: 0

SAVEPOINT SP_BEFORE_SWAP


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.00       0.00          0          0          0           0

Misses in library cache during parse: 0
Parsing user id: 136     (recursive depth: 1)



********************************************************************************

OVERALL TOTALS FOR ALL NON-RECURSIVE STATEMENTS

call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        2      0.00       0.00          0          0          0           0
Execute      2      0.01       0.00          0          0          0           1
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        4      0.01       0.01          0          0          0           1

Misses in library cache during parse: 1

Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  SQL*Net message to client                       2        0.00          0.00
  SQL*Net message from client                     2        0.00          0.00
  Allocate CGA memory from OS                    13        0.00          0.00
  Allocate UGA memory from OS                     2        0.00          0.00
  Allocate PGA memory from OS                     2        0.00          0.00
  log file sync                                   1        0.00          0.00
  Free private memory to OS                       1        0.00          0.00


OVERALL TOTALS FOR ALL RECURSIVE STATEMENTS

call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse       67      0.02       0.02          0         93          0           0
Execute    158      0.06       0.06          0         10        132           8
Fetch      209      0.00       0.00          0        506          0         399
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total      434      0.09       0.09          0        609        132         407

Misses in library cache during parse: 34
Misses in library cache during execute: 33

Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate CGA memory from OS                     8        0.00          0.00
  Allocate UGA memory from OS                     9        0.00          0.00
  Allocate PGA memory from OS                     1        0.00          0.00

   26  user  SQL statements in session.
   19  internal SQL statements in session.
   45  SQL statements in session.
********************************************************************************
Trace file: database/tests/tx1_single_swap.trc
Trace file compatibility: 12.2.0.0
Sort options: prsela  exeela  fchela  
       1  session in tracefile.
      26  user  SQL statements in trace file.
      19  internal SQL statements in trace file.
      45  SQL statements in trace file.
      41  unique SQL statements in trace file.
     966  lines in trace file.
       0  elapsed seconds in trace file.
```
