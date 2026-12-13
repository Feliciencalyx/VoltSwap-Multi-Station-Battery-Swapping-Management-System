# Phase VI TKPROF Output: Bulk Analytics

```text

TKPROF: Release 23.0.0.0.0 - Development on Wed Dec 2 11:02:53 2026

Copyright (c) 1982, 2026, Oracle and/or its affiliates.  All rights reserved.

Trace file: database/tests/tx2_bulk_analytics.trc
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

SQL ID: d2gtmkts2haf0 Plan Hash: 991855334

UPDATE BATTERIES B SET B.TOTAL_SWAPS = 18 + ( SELECT COUNT(*) FROM 
  SWAP_TRANSACTIONS S 
WHERE
 S.BATTERY_IN_ID = B.BATTERY_ID OR S.BATTERY_OUT_ID = B.BATTERY_ID ) WHERE 
  B.BATTERY_ID = :B1


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.02       0.03          0        455        206         100
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.02       0.03          0        455        206         100

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         0          0          0  UPDATE  BATTERIES (cr=550 pr=0 pw=0 time=55277 us starts=100 direct read=0 direct write=0)
       100        100        100   INDEX UNIQUE SCAN PK_BATTERIES (cr=100 pr=0 pw=0 time=465 us starts=100 direct read=0 direct write=0 cost=1 size=25 card=1)(object id 74494)
       100        100        100   SORT AGGREGATE (cr=347 pr=0 pw=0 time=2093 us starts=100 direct read=0 direct write=0)
       302        302        302    TABLE ACCESS BY INDEX ROWID BATCHED SWAP_TRANSACTIONS (cr=347 pr=0 pw=0 time=1827 us starts=100 direct read=0 direct write=0 cost=2 size=72 card=3)
       302        302        302     BITMAP CONVERSION TO ROWIDS (cr=200 pr=0 pw=0 time=1412 us starts=100 direct read=0 direct write=0)
       100        100        100      BITMAP OR  (cr=200 pr=0 pw=0 time=1257 us starts=100 direct read=0 direct write=0)
       100        100        100       BITMAP CONVERSION FROM ROWIDS (cr=100 pr=0 pw=0 time=649 us starts=100 direct read=0 direct write=0)
       151        151        151        INDEX RANGE SCAN IDX_SWAPS_BATTERY_IN_ID (cr=100 pr=0 pw=0 time=374 us starts=100 direct read=0 direct write=0 cost=1 size=0 card=0)(object id 74511)
       100        100        100       BITMAP CONVERSION FROM ROWIDS (cr=100 pr=0 pw=0 time=320 us starts=100 direct read=0 direct write=0)
       151        151        151        INDEX RANGE SCAN IDX_SWAPS_BATTERY_OUT_ID (cr=100 pr=0 pw=0 time=209 us starts=100 direct read=0 direct write=0 cost=1 size=0 card=0)(object id 74512)


Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  asynch descriptor resize                        1        0.00          0.00
  Disk file operations I/O                        1        0.00          0.00
********************************************************************************

SQL ID: bpmns967yuz0y Plan Hash: 0

DECLARE
    v_cnt NUMBER := 0;
BEGIN
    pkg_voltswap_security.set_test_date(DATE '2026-12-05');
    pkg_voltswap_ops.batch_update_battery_cycles(1);
    FOR rec IN (
	SELECT s.district, s.station_id, SUM(m.swap_throughput) AS total_swaps,
	       RANK() OVER (PARTITION BY s.district ORDER BY SUM(m.swap_throughput) DESC) AS dist_rank
	FROM STATIONS s
	JOIN STATION_DAILY_METRICS m ON s.station_id = m.station_id
	GROUP BY s.district, s.station_id
    ) LOOP
	v_cnt := v_cnt + 1;
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Ranked stations processed: ' || v_cnt);
    ROLLBACK;
    pkg_voltswap_security.clear_test_date;
END;

call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0         25          0           0
Execute      1      0.00       0.00          0        643          0           1
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.01       0.01          0        668          0           1

Misses in library cache during parse: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136  

Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate CGA memory from OS                     9        0.00          0.00
  Allocate UGA memory from OS                     2        0.00          0.00
  log file sync                                   1        0.05          0.05
  Free private memory to OS                       1        0.00          0.00
  SQL*Net message to client                       1        0.00          0.00
  SQL*Net message from client                     1        0.00          0.00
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
Execute    100      0.01       0.01          0          1       1117         100
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total      101      0.01       0.01          0          1       1117         100

Misses in library cache during parse: 0
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 2)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         0          0          0  LOAD TABLE CONVENTIONAL  AUDIT_LOG (cr=1 pr=0 pw=0 time=194 us starts=1 direct read=0 direct write=0)
         1          1          1   SEQUENCE  ISEQ$$_74543 (cr=0 pr=0 pw=0 time=19 us starts=1 direct read=0 direct write=0)


Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate UGA memory from OS                     1        0.00          0.00
  sequence cache replenishment                    2        0.00          0.00
********************************************************************************

SQL ID: a50n547s0fq5n Plan Hash: 271339269

SELECT S.DISTRICT, S.STATION_ID, SUM(M.SWAP_THROUGHPUT) AS TOTAL_SWAPS, RANK()
   OVER (PARTITION BY S.DISTRICT ORDER BY SUM(M.SWAP_THROUGHPUT) DESC) AS 
  DIST_RANK 
FROM
 STATIONS S JOIN STATION_DAILY_METRICS M ON S.STATION_ID = M.STATION_ID GROUP 
  BY S.DISTRICT, S.STATION_ID


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          8          0           0
Execute      1      0.00       0.00          0          0          0           0
Fetch        1      0.00       0.00          0         30          0          34
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0         38          0          34

Misses in library cache during parse: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
        34         34         34  WINDOW SORT (cr=30 pr=0 pw=0 time=3188 us starts=1 direct read=0 direct write=0 cost=10 size=64 card=1)
        34         34         34   HASH GROUP BY (cr=30 pr=0 pw=0 time=3132 us starts=1 direct read=0 direct write=0 cost=10 size=64 card=1)
      3128       3128       3128    HASH JOIN  (cr=30 pr=0 pw=0 time=2442 us starts=1 direct read=0 direct write=0 cost=8 size=64 card=1)
      3128       3128       3128     NESTED LOOPS  (cr=23 pr=0 pw=0 time=1952 us starts=1 direct read=0 direct write=0 cost=8 size=64 card=1)
      3128       3128       3128      NESTED LOOPS  (cr=23 pr=0 pw=0 time=1700 us starts=1 direct read=0 direct write=0 cost=8 size=64 card=1)
      3128       3128       3128       STATISTICS COLLECTOR  (cr=23 pr=0 pw=0 time=948 us starts=1 direct read=0 direct write=0)
      3128       3128       3128        TABLE ACCESS FULL STATION_DAILY_METRICS (cr=23 pr=0 pw=0 time=416 us starts=1 direct read=0 direct write=0 cost=7 size=25 card=1)
         0          0          0       INDEX UNIQUE SCAN PK_STATIONS (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=0 size=0 card=1)(object id 74489)
         0          0          0      TABLE ACCESS BY INDEX ROWID STATIONS (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=1 size=39 card=1)
        34         34         34     TABLE ACCESS FULL STATIONS (cr=7 pr=0 pw=0 time=21 us starts=1 direct read=0 direct write=0 cost=1 size=39 card=1)


Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate UGA memory from OS                    20        0.00          0.00
********************************************************************************

SQL ID: 8ggw94h7mvxd7 Plan Hash: 0

COMMIT


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute    100      0.01       0.00          0          0        100           0
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total      101      0.01       0.00          0          0        100           0

Misses in library cache during parse: 0
Parsing user id: 136     (recursive depth: 2)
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
Execute    100      0.00       0.00          0          0          0           0
Fetch      100      0.00       0.00          0        100          0         100
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total      201      0.00       0.00          0        100          0         100

Misses in library cache during parse: 0
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 2)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
         1          1          1  SORT AGGREGATE (cr=1 pr=0 pw=0 time=13 us starts=1 direct read=0 direct write=0)
         0          0          0   TABLE ACCESS BY INDEX ROWID HOLIDAYS (cr=1 pr=0 pw=0 time=7 us starts=1 direct read=0 direct write=0 cost=1 size=64 card=1)
         0          0          0    INDEX UNIQUE SCAN UQ_HOLIDAYS_DATE (cr=1 pr=0 pw=0 time=4 us starts=1 direct read=0 direct write=0 cost=1 size=0 card=1)(object id 74542)

********************************************************************************

SQL ID: 3v0bdw8ggkw9k Plan Hash: 176204832

SELECT BATTERY_ID 
FROM
 BATTERIES WHERE TOTAL_SWAPS >= NVL(:B1 , 0)


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          5          0           0
Fetch        1      0.00       0.00          0          7          0         100
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        3      0.00       0.00          0         12          0         100

Misses in library cache during parse: 1
Misses in library cache during execute: 1
Optimizer mode: ALL_ROWS
Parsing user id: 136     (recursive depth: 1)
Number of plan statistics captured: 1

Rows (1st) Rows (avg) Rows (max)  Row Source Operation
---------- ---------- ----------  ---------------------------------------------------
       100        100        100  TABLE ACCESS FULL BATTERIES (cr=7 pr=0 pw=0 time=38 us starts=1 direct read=0 direct write=0 cost=3 size=2500 card=100)

********************************************************************************

SQL ID: afv7t6wk53zdg Plan Hash: 2404164412

SELECT /* OPT_DYN_SAMP */ /*+ ALL_ROWS IGNORE_WHERE_CLAUSE 
  RESULT_CACHE(SNAPSHOT=3600) opt_param('parallel_execution_enabled', 'false')
   NO_PARALLEL(SAMPLESUB) NO_PARALLEL_INDEX(SAMPLESUB) NO_SQL_TUNE */ 
  NVL(SUM(C1),0), NVL(SUM(C2),0) 
FROM
 (SELECT /*+ IGNORE_WHERE_CLAUSE NO_PARALLEL("BATTERIES") FULL("BATTERIES") 
  NO_PARALLEL_INDEX("BATTERIES") */ 1 AS C1, CASE WHEN 
  "BATTERIES"."TOTAL_SWAPS">=NVL(:B1,0) THEN 1 ELSE 0 END AS C2 FROM 
  "FELICIEN_ADMIN"."BATTERIES" "BATTERIES") SAMPLESUB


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
         1          1          1  RESULT CACHE  2hchmjzzsg40b021rcfbnnhzap (cr=0 pr=0 pw=0 time=26 us starts=1 direct read=0 direct write=0)
         0          0          0   SORT AGGREGATE (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0)
         0          0          0    TABLE ACCESS FULL BATTERIES (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=2 size=1066 card=82)


Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate UGA memory from OS                     1        0.00          0.00
********************************************************************************

SQL ID: 0kr4m4n1m7ra1 Plan Hash: 2895126742

SELECT /* OPT_DYN_SAMP */ /*+ ALL_ROWS IGNORE_WHERE_CLAUSE 
  RESULT_CACHE(SNAPSHOT=3600) opt_param('parallel_execution_enabled', 'false')
   NO_PARALLEL(SAMPLESUB) NO_PARALLEL_INDEX(SAMPLESUB) NO_SQL_TUNE */ 
  NVL(SUM(C1),:"SYS_B_0"), NVL(SUM(C2),:"SYS_B_1"), COUNT(DISTINCT C3), 
  NVL(SUM(CASE WHEN C3 IS NULL THEN :"SYS_B_2" ELSE :"SYS_B_3" END),
  :"SYS_B_4") 
FROM
 (SELECT /*+ NO_PARALLEL("S") FULL("S") NO_PARALLEL_INDEX("S") */ :"SYS_B_5" 
  AS C1, :"SYS_B_6" AS C2, "S"."STATION_ID" AS C3 FROM 
  "FELICIEN_ADMIN"."STATIONS" "S") SAMPLESUB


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
         1          1          1  RESULT CACHE  3g1m0bkw5tpbk7m88chrpxsgtv (cr=0 pr=0 pw=0 time=16 us starts=1 direct read=0 direct write=0)
         0          0          0   SORT AGGREGATE (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0)
         0          0          0    VIEW  VW_DAG_0 (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=4 size=15542 card=409)
         0          0          0     HASH GROUP BY (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=4 size=4908 card=409)
         0          0          0      TABLE ACCESS FULL STATIONS (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=3 size=4908 card=409)


Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate CGA memory from OS                     1        0.00          0.00
  Allocate UGA memory from OS                     1        0.00          0.00
********************************************************************************

SQL ID: 6jp1jtv10zsu4 Plan Hash: 95520677

SELECT /* OPT_DYN_SAMP */ /*+ ALL_ROWS IGNORE_WHERE_CLAUSE 
  RESULT_CACHE(SNAPSHOT=3600) opt_param('parallel_execution_enabled', 'false')
   NO_PARALLEL(SAMPLESUB) NO_PARALLEL_INDEX(SAMPLESUB) NO_SQL_TUNE */ 
  NVL(SUM(C1),:"SYS_B_0"), NVL(SUM(C2),:"SYS_B_1"), COUNT(DISTINCT C3), 
  NVL(SUM(CASE WHEN C3 IS NULL THEN :"SYS_B_2" ELSE :"SYS_B_3" END),
  :"SYS_B_4") 
FROM
 (SELECT /*+ NO_PARALLEL("M") FULL("M") NO_PARALLEL_INDEX("M") */ :"SYS_B_5" 
  AS C1, :"SYS_B_6" AS C2, "M"."STATION_ID" AS C3 FROM 
  "FELICIEN_ADMIN"."STATION_DAILY_METRICS" "M") SAMPLESUB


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
         1          1          1  RESULT CACHE  1nvcbvquxzuuw1vmqux1j6z9pt (cr=0 pr=0 pw=0 time=8 us starts=1 direct read=0 direct write=0)
         0          0          0   SORT AGGREGATE (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0)
         0          0          0    VIEW  VW_DAG_0 (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=3 size=3116 card=82)
         0          0          0     HASH GROUP BY (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=3 size=984 card=82)
         0          0          0      TABLE ACCESS FULL STATION_DAILY_METRICS (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=2 size=984 card=82)

********************************************************************************

SQL ID: 6cwqa98nt06xg Plan Hash: 1683414587

SELECT /* OPT_DYN_SAMP */ /*+ ALL_ROWS IGNORE_WHERE_CLAUSE 
  RESULT_CACHE(SNAPSHOT=3600) opt_param('parallel_execution_enabled', 'false')
   NO_PARALLEL(SAMPLESUB) NO_PARALLEL_INDEX(SAMPLESUB) NO_SQL_TUNE */ 
  NVL(SUM(C1),:"SYS_B_0"), NVL(SUM(C2),:"SYS_B_1") 
FROM
 (SELECT /*+ NO_PARALLEL("S") FULL("S") NO_PARALLEL_INDEX("S") */ :"SYS_B_2" 
  AS C1, :"SYS_B_3" AS C2 FROM "FELICIEN_ADMIN"."SWAP_TRANSACTIONS" "S") 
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
         1          1          1  RESULT CACHE  c6rgd5zdum9y50ttat4sb3j3hu (cr=0 pr=0 pw=0 time=6 us starts=1 direct read=0 direct write=0)
         0          0          0   SORT AGGREGATE (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0)
         0          0          0    TABLE ACCESS FULL SWAP_TRANSACTIONS (cr=0 pr=0 pw=0 time=0 us starts=0 direct read=0 direct write=0 cost=3 size=0 card=409)


Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate CGA memory from OS                     2        0.00          0.00
********************************************************************************

SQL ID: 8sst43uk9rk8q Plan Hash: 0

ROLLBACK


call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse        1      0.00       0.00          0          0          0           0
Execute      1      0.00       0.00          0          2        403           0
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        2      0.00       0.00          0          2        403           0

Misses in library cache during parse: 0
Parsing user id: 136     (recursive depth: 1)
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
  Allocate PGA memory from OS                     2        0.00          0.00
********************************************************************************

SQL ID: fx8abbzbhpmyn Plan Hash: 0

SAVEPOINT SP_BEFORE_BATCH_CYCLES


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
Parse        2      0.00       0.00          0         25          0           0
Execute      2      0.00       0.00          0        643          0           1
Fetch        0      0.00       0.00          0          0          0           0
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total        4      0.01       0.01          0        668          0           1

Misses in library cache during parse: 1

Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  SQL*Net message to client                       2        0.00          0.00
  SQL*Net message from client                     2        0.00          0.00
  Allocate CGA memory from OS                     9        0.00          0.00
  Allocate UGA memory from OS                     2        0.00          0.00
  log file sync                                   1        0.05          0.05
  Free private memory to OS                       1        0.00          0.00
  Allocate PGA memory from OS                     2        0.00          0.00


OVERALL TOTALS FOR ALL RECURSIVE STATEMENTS

call     count       cpu    elapsed       disk      query    current        rows
------- ------  -------- ---------- ---------- ---------- ----------  ----------
Parse       27      0.01       0.00          0          8          0           0
Execute    327      0.06       0.06          0        465       1830         202
Fetch      127      0.00       0.00          0        195          0         254
------- ------  -------- ---------- ---------- ---------- ----------  ----------
total      481      0.07       0.08          0        668       1830         456

Misses in library cache during parse: 8
Misses in library cache during execute: 7

Elapsed times include waiting on following events:
  Event waited on                             Times   Max. Wait  Total Waited
  ----------------------------------------   Waited  ----------  ------------
  Allocate CGA memory from OS                     4        0.00          0.00
  Allocate UGA memory from OS                    23        0.00          0.00
  sequence cache replenishment                    2        0.00          0.00
  asynch descriptor resize                        1        0.00          0.00
  Disk file operations I/O                        1        0.00          0.00

   15  user  SQL statements in session.
   10  internal SQL statements in session.
   25  SQL statements in session.
********************************************************************************
Trace file: database/tests/tx2_bulk_analytics.trc
Trace file compatibility: 12.2.0.0
Sort options: prsela  exeela  fchela  
       1  session in tracefile.
      15  user  SQL statements in trace file.
      10  internal SQL statements in trace file.
      25  SQL statements in trace file.
      24  unique SQL statements in trace file.
    1181  lines in trace file.
       0  elapsed seconds in trace file.
```
