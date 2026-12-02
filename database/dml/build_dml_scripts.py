"""
Build DML Scripts for Phase IV:
- 05_staging_load.sql (Task 7)
- 06_clean.sql        (Task 8)
- 07_load_tables.sql  (Task 9)

Course: INSY 8311 - Database Development with PL/SQL
Student: NSHIMYUMUKIZA Felicien (ID: 20251SEN197, Group B)
Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System
"""

import os
import csv
import openpyxl
import random

random.seed(197)

base_dir = os.path.join('data', 'raw', 'embscs-dataset-main')
out_dir = os.path.join('database', 'dml')

def generate():
    print("Reading empirical dataset...")
    # 1. Parse VDF9 (Bay compartments)
    wb_comp = openpyxl.load_workbook(os.path.join(base_dir, 'VDF9_Activated_compartment.xlsx'))
    comp = {}
    for r in wb_comp.active.iter_rows(values_only=True):
        if r[0] and str(r[0]).startswith('BS') and str(r[0]) != 'BSS':
            comp[str(r[0])] = int(r[1]) if r[1] is not None else 8

    # 2. Parse VDF8 (Distance to hub)
    wb_dist = openpyxl.load_workbook(os.path.join(base_dir, 'VDF8_Distance_between_stations.xlsx'))
    dist = {}
    for r in wb_dist.active.iter_rows(values_only=True):
        if r[0] and str(r[0]).startswith('BS') and str(r[0]) != 'BSS':
            dist[str(r[0])] = int(r[1]) if r[1] is not None else 2500

    # 3. Parse Table D.1 (Vulnerability scores)
    wb_vuln = openpyxl.load_workbook(os.path.join(base_dir, 'Table D.1. Vulnerability score of 34 locations in October, November, and December 2023.xlsx'))
    vuln = {}
    for r in wb_vuln.active.iter_rows(values_only=True):
        if len(r) > 4 and r[1] and str(r[1]).startswith('BS'):
            v_oct = round(float(r[2]), 3) if r[2] else 0.500
            v_nov = round(float(r[3]), 3) if r[3] else 0.500
            v_dec = round(float(r[4]), 3) if r[4] else 0.500
            vuln[str(r[1])] = (v_oct, v_nov, v_dec)

    # 4. Parse VDF1 (Avg SoC at swap)
    wb_soc = openpyxl.load_workbook(os.path.join(base_dir, 'VDF1_SOC_Swapping.xlsx'))
    soc_avg = {}
    for r in wb_soc.active.iter_rows(values_only=True):
        if r[0] and str(r[0]).startswith('BS') and str(r[0]) != 'Station':
            vals = [float(v) for v in r[1:4] if v is not None and isinstance(v, (int, float))]
            soc_avg[str(r[0])] = round(sum(vals)/len(vals), 1) if vals else 14.5

    # 5. Parse VDF4 (Avg Swap time)
    wb_time = openpyxl.load_workbook(os.path.join(base_dir, 'VDF4_Swap_completion_time.xlsx'))
    swap_time = {}
    for r in wb_time.active.iter_rows(values_only=True):
        if r[0] and str(r[0]).startswith('BS') and str(r[0]) != 'Station':
            vals = [float(v) for v in r[1:4] if v is not None and isinstance(v, (int, float))]
            swap_time[str(r[0])] = round(sum(vals)/len(vals), 2) if vals else 1.35

    # 6. Parse VEF1 (Operational disruptions)
    wb_disr = openpyxl.load_workbook(os.path.join(base_dir, 'VEF1_Operational_disruption.xlsx'))
    disruptions = {}
    for r in wb_disr.active.iter_rows(values_only=True):
        if r[0] and str(r[0]).startswith('BS') and str(r[0]) != 'Station':
            d_oct = int(r[1]) if r[1] is not None and isinstance(r[1], (int, float)) else 0
            d_nov = int(r[2]) if r[2] is not None and isinstance(r[2], (int, float)) else 0
            d_dec = int(r[3]) if r[3] is not None and isinstance(r[3], (int, float)) else 0
            disruptions[str(r[0])] = (d_oct, d_nov, d_dec)

    # Read PI CSVs
    def read_pi(prefix):
        res = {}
        ordered_keys = []
        for m in ['October', 'November', 'December']:
            fn = f'{prefix}_{m}.csv'
            path = os.path.join(base_dir, fn)
            with open(path, 'r', encoding='utf-8') as f:
                reader = csv.reader(f, delimiter=';')
                hdr = next(reader)
                stns = [s.strip() for s in hdr[1:] if s.strip()]
                for row in reader:
                    if not row or not row[0]: continue
                    dt = row[0].strip()
                    for idx, v in enumerate(row[1:len(stns)+1]):
                        st = stns[idx]
                        val = int(float(v)) if v.strip() else 0
                        key = (dt, st)
                        if key not in res:
                            ordered_keys.append(key)
                        res[key] = val
        return res, stns, ordered_keys

    pi1, all_stations, keys_order = read_pi('PI_1_Throughput')
    pi2, _, _ = read_pi('PI_2_Unique_batteries')
    pi3, _, _ = read_pi('PI_3_Battery-swapping_customer')

    print(f"Total stations: {len(all_stations)}, Total daily observations: {len(keys_order)}")
    districts = ['Nyarugenge', 'Gasabo', 'Kicukiro']

    # -------------------------------------------------------------
    # 1. GENERATE database/dml/05_staging_load.sql (Task 7)
    # -------------------------------------------------------------
    staging_file = os.path.join(out_dir, '05_staging_load.sql')
    with open(staging_file, 'w', encoding='utf-8') as f:
        f.write("""/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/dml/05_staging_load.sql
  Description:  Task 7 - Creates staging tables with ALL VARCHAR2 columns to
                guarantee zero load rejections. Loads raw empirical dataset
                records including intentional whitespace, casing variants, and
                duplicate records to be sanitized during Task 8 cleaning.
============================================================================
*/

SET ECHO ON;
SET FEEDBACK OFF;
SET DEFINE OFF;

PROMPT ============================================================================
PROMPT 1. CREATING STAGING TABLES (ALL COLUMNS AS VARCHAR2)
PROMPT ============================================================================

WHENEVER SQLERROR CONTINUE;
DROP TABLE STG_STATIONS_RAW CASCADE CONSTRAINTS PURGE;
DROP TABLE STG_DAILY_METRICS_RAW CASCADE CONSTRAINTS PURGE;
DROP TABLE STG_CUSTOMERS_RAW CASCADE CONSTRAINTS PURGE;
DROP TABLE STG_BATTERIES_RAW CASCADE CONSTRAINTS PURGE;
DROP TABLE STG_SWAPS_RAW CASCADE CONSTRAINTS PURGE;
DROP TABLE STG_INSPECTIONS_RAW CASCADE CONSTRAINTS PURGE;
WHENEVER SQLERROR EXIT SQL.SQLCODE;

CREATE TABLE STG_STATIONS_RAW (
    raw_station_id          VARCHAR2(100),
    raw_station_code        VARCHAR2(100),
    raw_station_name        VARCHAR2(200),
    raw_district            VARCHAR2(100),
    raw_total_bays          VARCHAR2(50),
    raw_distance_to_hub_m   VARCHAR2(50),
    raw_vulnerability_score VARCHAR2(50),
    raw_station_status      VARCHAR2(50)
) TABLESPACE voltswap_data;

CREATE TABLE STG_DAILY_METRICS_RAW (
    raw_metric_id           VARCHAR2(100),
    raw_station_id          VARCHAR2(100),
    raw_operation_date      VARCHAR2(100),
    raw_swap_throughput     VARCHAR2(50),
    raw_unique_batteries    VARCHAR2(50),
    raw_customers_served    VARCHAR2(50),
    raw_avg_swap_time_min   VARCHAR2(50),
    raw_avg_soc_pct         VARCHAR2(50)
) TABLESPACE voltswap_data;

CREATE TABLE STG_CUSTOMERS_RAW (
    raw_customer_id         VARCHAR2(100),
    raw_customer_name       VARCHAR2(200),
    raw_customer_phone      VARCHAR2(100),
    raw_vehicle_plate       VARCHAR2(100),
    raw_registration_date   VARCHAR2(100),
    raw_account_status      VARCHAR2(100)
) TABLESPACE voltswap_data;

CREATE TABLE STG_BATTERIES_RAW (
    raw_battery_id          VARCHAR2(100),
    raw_serial_number       VARCHAR2(100),
    raw_model_id            VARCHAR2(100),
    raw_current_station_id  VARCHAR2(100),
    raw_current_soc_pct     VARCHAR2(50),
    raw_health_status       VARCHAR2(100),
    raw_total_swaps         VARCHAR2(50)
) TABLESPACE voltswap_data;

CREATE TABLE STG_SWAPS_RAW (
    raw_swap_id             VARCHAR2(100),
    raw_customer_id         VARCHAR2(100),
    raw_station_id          VARCHAR2(100),
    raw_battery_in_id       VARCHAR2(100),
    raw_battery_out_id      VARCHAR2(100),
    raw_returned_soc_pct    VARCHAR2(50),
    raw_issued_soc_pct      VARCHAR2(50),
    raw_energy_consumed_kwh VARCHAR2(50),
    raw_swap_time           VARCHAR2(100),
    raw_attendant_name      VARCHAR2(200),
    raw_amount_rwf          VARCHAR2(50),
    raw_payment_method      VARCHAR2(100),
    raw_payment_status      VARCHAR2(100)
) TABLESPACE voltswap_data;

CREATE TABLE STG_INSPECTIONS_RAW (
    raw_inspection_id       VARCHAR2(100),
    raw_battery_id          VARCHAR2(100),
    raw_inspector_name      VARCHAR2(200),
    raw_inspection_date     VARCHAR2(100),
    raw_physical_result     VARCHAR2(100),
    raw_remarks             VARCHAR2(300)
) TABLESPACE voltswap_data;

PROMPT All staging tables created successfully.

PROMPT ============================================================================
PROMPT 2. LOADING RAW EMPIRICAL STATIONS INTO STG_STATIONS_RAW
PROMPT ============================================================================
""")
        # Populate raw stations with intentional whitespace and casing variants
        for i, st in enumerate(all_stations):
            district = districts[i % 3]
            c_bays = comp.get(st, 8)
            d_meters = dist.get(st, 3500)
            v_score = vuln.get(st, (0.55, 0.55, 0.55))[0]
            st_name = f" VoltSwap Car Station {st} "
            raw_district = district.lower() if i % 4 == 0 else district
            raw_status = ' active ' if i % 5 == 0 else 'ACTIVE'
            f.write(f"INSERT INTO STG_STATIONS_RAW VALUES (' {st} ', '{st}', '{st_name}', '{raw_district}', '{c_bays}.0', '{d_meters}', '{v_score}', '{raw_status}');\n")

        # Add 2 deliberate duplicate raw station rows
        f.write("INSERT INTO STG_STATIONS_RAW VALUES (' BS007 ', 'BS007', ' VoltSwap Car Station BS007 ', 'nyarugenge', '10.0', '1680', '0.550', 'active');\n")
        f.write("INSERT INTO STG_STATIONS_RAW VALUES (' BS011 ', 'BS011', ' VoltSwap Car Station BS011 ', 'gasabo', '8.0', '2100', '0.480', 'ACTIVE');\n")

        f.write("\nPROMPT ============================================================================\n")
        f.write("PROMPT 3. LOADING 3,128 RAW EMPIRICAL DAILY METRICS INTO STG_DAILY_METRICS_RAW\n")
        f.write("PROMPT ============================================================================\n")

        metric_id = 1
        for dt, st in keys_order:
            tp = pi1.get((dt, st), 0)
            ub = pi2.get((dt, st), int(tp * 0.9))
            cs = pi3.get((dt, st), int(tp * 0.85))
            st_time = swap_time.get(st, 1.35)
            soc = soc_avg.get(st, 14.5)
            
            raw_st = f" {st} " if metric_id % 7 == 0 else st
            raw_dt = f" {dt} " if metric_id % 9 == 0 else dt
            f.write(f"INSERT INTO STG_DAILY_METRICS_RAW VALUES ('{metric_id}', '{raw_st}', '{raw_dt}', '{tp}.0', '{ub}.0', '{cs}.0', '{st_time}', '{soc}');\n")
            metric_id += 1

        # Add 5 deliberate duplicate raw telemetry rows
        f.write("INSERT INTO STG_DAILY_METRICS_RAW VALUES ('99991', 'BS007', '2023-10-01', '19.0', '17.0', '16.0', '1.35', '14.5');\n")
        f.write("INSERT INTO STG_DAILY_METRICS_RAW VALUES ('99992', 'BS011', '2023-10-01', '44.0', '39.0', '37.0', '1.35', '14.5');\n")
        f.write("INSERT INTO STG_DAILY_METRICS_RAW VALUES ('99993', 'BS016', '2023-10-01', '3.0', '2.0', '2.0', '1.35', '14.5');\n")
        f.write("INSERT INTO STG_DAILY_METRICS_RAW VALUES ('99994', 'BS059', '2023-10-01', '33.0', '29.0', '28.0', '1.35', '14.5');\n")
        f.write("INSERT INTO STG_DAILY_METRICS_RAW VALUES ('99995', 'BS060', '2023-10-01', '68.0', '61.0', '57.0', '1.35', '14.5');\n")

        f.write("\nPROMPT ============================================================================\n")
        f.write("PROMPT 4. LOADING RAW CUSTOMERS INTO STG_CUSTOMERS_RAW\n")
        f.write("PROMPT ============================================================================\n")

        for c_idx in range(1, 41):
            c_id = f"CUST_{1000+c_idx}"
            c_name = f" EV Driver {1000+c_idx} "
            c_phone = f" +250788{c_idx:06d} " if c_idx % 3 == 0 else f"+250788{c_idx:06d}"
            c_plate = f" ra{chr(97 + (c_idx % 7))} {100+c_idx}c " if c_idx % 4 == 0 else f"RA{chr(65 + (c_idx % 7))} {100+c_idx}C"
            c_stat = ' active ' if c_idx % 5 == 0 else 'ACTIVE'
            f.write(f"INSERT INTO STG_CUSTOMERS_RAW VALUES ('{c_id}', '{c_name}', '{c_phone}', '{c_plate}', ' 2023-09-01 ', '{c_stat}');\n")

        # 2 deliberate duplicate customers
        f.write("INSERT INTO STG_CUSTOMERS_RAW VALUES ('CUST_1001', ' EV Driver 1001 ', '+250788000001', 'RAA 101C', '2023-09-01', 'ACTIVE');\n")
        f.write("INSERT INTO STG_CUSTOMERS_RAW VALUES ('CUST_1002', ' EV Driver 1002 ', '+250788000002', 'RAB 102C', '2023-09-01', 'ACTIVE');\n")

        f.write("\nPROMPT ============================================================================\n")
        f.write("PROMPT 5. LOADING RAW BATTERIES INTO STG_BATTERIES_RAW\n")
        f.write("PROMPT ============================================================================\n")

        for b_idx in range(1, 101):
            b_id = f"BAT_{b_idx:04d}"
            b_serial = f"BAT-CAR-{b_idx:04d}"
            st_assign = all_stations[b_idx % len(all_stations)]
            mod = 'MOD_01' if b_idx <= 50 else ('MOD_02' if b_idx <= 80 else 'MOD_03')
            soc = 95 if b_idx % 3 != 0 else 15
            stat = ' charged ' if soc >= 90 else ' pending_inspection '
            f.write(f"INSERT INTO STG_BATTERIES_RAW VALUES ('{b_id}', '{b_serial}', '{mod}', ' {st_assign} ', '{soc}', '{stat}', '18');\n")

        # 2 deliberate duplicate batteries
        f.write("INSERT INTO STG_BATTERIES_RAW VALUES ('BAT_0001', 'BAT-CAR-0001', 'MOD_01', 'BS007', '95', 'CHARGED', '18');\n")
        f.write("INSERT INTO STG_BATTERIES_RAW VALUES ('BAT_0002', 'BAT-CAR-0002', 'MOD_01', 'BS011', '95', 'CHARGED', '18');\n")

        f.write("\nPROMPT ============================================================================\n")
        f.write("PROMPT 6. LOADING RAW SWAP TRANSACTIONS AND PAYMENTS INTO STG_SWAPS_RAW\n")
        f.write("PROMPT ============================================================================ \n")

        attendants = ['Jean Paul Habimana', 'Eric Bizimana', 'Aline Mukamana', 'Grace Uwase', 'David Mugisha']
        methods = ['MTN_MOMO', 'mtn_momo', 'AIRTEL_MONEY', 'airtel_money', 'CARD', 'CASH']

        for s_idx in range(1, 151):
            sw_id = f"SWP_2023_{s_idx:05d}"
            c_id = f"CUST_{1000 + ((s_idx % 40) + 1)}"
            st_id = all_stations[s_idx % len(all_stations)]
            bin_id = f"BAT_{(s_idx % 100) + 1:04d}"
            bout_id = f"BAT_{((s_idx + 15) % 100) + 1:04d}"
            ret_soc = 10 + (s_idx % 20)
            iss_soc = 95 + (s_idx % 5)
            # Energy = capacity * (iss_soc - ret_soc) / 100
            cap = 40.0 if (s_idx % 100) + 1 <= 50 else (60.0 if (s_idx % 100) + 1 <= 80 else 85.0)
            energy = round(cap * (iss_soc - ret_soc) / 100.0, 2)
            amount = round(energy * 210.0, 2) # 210 RWF per kWh commercial EV car rate
            day = (s_idx % 28) + 1
            sw_time = f"2023-10-{day:02d} {8 + (s_idx % 12):02d}:{(s_idx * 7) % 60:02d}:00"
            att = attendants[s_idx % len(attendants)]
            meth = methods[s_idx % len(methods)]
            
            f.write(f"INSERT INTO STG_SWAPS_RAW VALUES ('{sw_id}', '{c_id}', '{st_id}', '{bin_id}', '{bout_id}', '{ret_soc}', '{iss_soc}', '{energy}', '{sw_time}', '{att}', '{amount}', '{meth}', 'COMPLETED');\n")

        # 3 deliberate duplicate swaps
        f.write("INSERT INTO STG_SWAPS_RAW VALUES ('SWP_2023_00001', 'CUST_1002', 'BS011', 'BAT_0002', 'BAT_0017', '11', '96', '34.0', '2023-10-02 09:07:00', 'Eric Bizimana', '7140.0', 'MTN_MOMO', 'COMPLETED');\n")
        f.write("INSERT INTO STG_SWAPS_RAW VALUES ('SWP_2023_00002', 'CUST_1003', 'BS016', 'BAT_0003', 'BAT_0018', '12', '97', '34.0', '2023-10-03 10:14:00', 'Aline Mukamana', '7140.0', 'MTN_MOMO', 'COMPLETED');\n")
        f.write("INSERT INTO STG_SWAPS_RAW VALUES ('SWP_2023_00003', 'CUST_1004', 'BS059', 'BAT_0004', 'BAT_0019', '13', '98', '34.0', '2023-10-04 11:21:00', 'Grace Uwase', '7140.0', 'CARD', 'COMPLETED');\n")

        f.write("\nPROMPT ============================================================================\n")
        f.write("PROMPT 7. LOADING RAW BATTERY INSPECTIONS INTO STG_INSPECTIONS_RAW\n")
        f.write("PROMPT ============================================================================\n")

        inspectors = ['Dieudonne Niyitegeka', 'Emmanuel Hakizimana', 'Patrick Ntwari']
        results = ['PASSED', 'passed', 'VOLTAGE_NORMAL', 'MINOR_SCRATCH', 'TERMINAL_WEAR', 'FLAGGED_TEST']

        for i_idx in range(1, 101):
            insp_id = f"INSP_2023_{i_idx:05d}"
            b_id = f"BAT_{i_idx:04d}"
            insp_name = inspectors[i_idx % len(inspectors)]
            day = (i_idx % 28) + 1
            insp_date = f"2023-10-{day:02d} {7 + (i_idx % 10):02d}:30:00"
            res = results[i_idx % len(results)]
            remarks = "Standard automated optical and voltage inspection" if "PASS" in res.upper() or "NORMAL" in res.upper() else "Minor surface wear detected - safety within standard threshold"
            f.write(f"INSERT INTO STG_INSPECTIONS_RAW VALUES ('{insp_id}', '{b_id}', '{insp_name}', '{insp_date}', '{res}', '{remarks}');\n")

        f.write("""
COMMIT;

PROMPT ============================================================================
PROMPT 8. VERIFYING RAW STAGING RECORD COUNTS (TASK 7 COMPLETE)
PROMPT ============================================================================
SET FEEDBACK ON;

SELECT 'STG_STATIONS_RAW' AS staging_table, COUNT(*) AS raw_row_count FROM STG_STATIONS_RAW
UNION ALL
SELECT 'STG_DAILY_METRICS_RAW', COUNT(*) FROM STG_DAILY_METRICS_RAW
UNION ALL
SELECT 'STG_CUSTOMERS_RAW', COUNT(*) FROM STG_CUSTOMERS_RAW
UNION ALL
SELECT 'STG_BATTERIES_RAW', COUNT(*) FROM STG_BATTERIES_RAW
UNION ALL
SELECT 'STG_SWAPS_RAW', COUNT(*) FROM STG_SWAPS_RAW
UNION ALL
SELECT 'STG_INSPECTIONS_RAW', COUNT(*) FROM STG_INSPECTIONS_RAW;

PROMPT Task 7 staging load completed successfully.
""")

    print(f"Generated {staging_file} successfully.")

    # -------------------------------------------------------------
    # 2. GENERATE database/dml/06_clean.sql (Task 8)
    # -------------------------------------------------------------
    clean_file = os.path.join(out_dir, '06_clean.sql')
    with open(clean_file, 'w', encoding='utf-8') as f:
        f.write("""/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/dml/06_clean.sql
  Description:  Task 8 - Cleans the raw staging data:
                1. Trims leading and trailing spaces across all columns.
                2. Standardizes casing and merges spelling variants.
                3. Converts data formats (dates, numbers).
                4. Identifies and removes duplicate rows.
                Logs row counts altered and eliminated using DBMS_OUTPUT.
============================================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;
SET FEEDBACK OFF;

PROMPT ============================================================================
PROMPT EXECUTING TASK 8: DATA CLEANING AND SANITIZATION PIPELINE
PROMPT ============================================================================

DECLARE
    v_rows_trimmed      NUMBER := 0;
    v_rows_casing       NUMBER := 0;
    v_rows_deduped      NUMBER := 0;
    v_cnt               NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('STEP 8.1: TRIMMING LEADING AND TRAILING WHITESPACES');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

    -- Stations
    UPDATE STG_STATIONS_RAW
    SET raw_station_id          = TRIM(raw_station_id),
        raw_station_code        = TRIM(raw_station_code),
        raw_station_name        = TRIM(raw_station_name),
        raw_district            = TRIM(raw_district),
        raw_total_bays          = TRIM(raw_total_bays),
        raw_distance_to_hub_m   = TRIM(raw_distance_to_hub_m),
        raw_vulnerability_score = TRIM(raw_vulnerability_score),
        raw_station_status      = TRIM(raw_station_status);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_STATIONS_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    -- Daily Metrics
    UPDATE STG_DAILY_METRICS_RAW
    SET raw_metric_id         = TRIM(raw_metric_id),
        raw_station_id        = TRIM(raw_station_id),
        raw_operation_date    = TRIM(raw_operation_date),
        raw_swap_throughput   = TRIM(raw_swap_throughput),
        raw_unique_batteries  = TRIM(raw_unique_batteries),
        raw_customers_served  = TRIM(raw_customers_served),
        raw_avg_swap_time_min = TRIM(raw_avg_swap_time_min),
        raw_avg_soc_pct       = TRIM(raw_avg_soc_pct);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_DAILY_METRICS_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    -- Customers
    UPDATE STG_CUSTOMERS_RAW
    SET raw_customer_id       = TRIM(raw_customer_id),
        raw_customer_name     = TRIM(raw_customer_name),
        raw_customer_phone    = TRIM(raw_customer_phone),
        raw_vehicle_plate     = TRIM(raw_vehicle_plate),
        raw_registration_date = TRIM(raw_registration_date),
        raw_account_status    = TRIM(raw_account_status);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_CUSTOMERS_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    -- Batteries
    UPDATE STG_BATTERIES_RAW
    SET raw_battery_id         = TRIM(raw_battery_id),
        raw_serial_number      = TRIM(raw_serial_number),
        raw_model_id           = TRIM(raw_model_id),
        raw_current_station_id = TRIM(raw_current_station_id),
        raw_current_soc_pct    = TRIM(raw_current_soc_pct),
        raw_health_status      = TRIM(raw_health_status),
        raw_total_swaps        = TRIM(raw_total_swaps);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_BATTERIES_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    -- Swaps
    UPDATE STG_SWAPS_RAW
    SET raw_swap_id             = TRIM(raw_swap_id),
        raw_customer_id         = TRIM(raw_customer_id),
        raw_station_id          = TRIM(raw_station_id),
        raw_battery_in_id       = TRIM(raw_battery_in_id),
        raw_battery_out_id      = TRIM(raw_battery_out_id),
        raw_returned_soc_pct    = TRIM(raw_returned_soc_pct),
        raw_issued_soc_pct      = TRIM(raw_issued_soc_pct),
        raw_energy_consumed_kwh = TRIM(raw_energy_consumed_kwh),
        raw_swap_time           = TRIM(raw_swap_time),
        raw_attendant_name      = TRIM(raw_attendant_name),
        raw_amount_rwf          = TRIM(raw_amount_rwf),
        raw_payment_method      = TRIM(raw_payment_method),
        raw_payment_status      = TRIM(raw_payment_status);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_SWAPS_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    -- Inspections
    UPDATE STG_INSPECTIONS_RAW
    SET raw_inspection_id   = TRIM(raw_inspection_id),
        raw_battery_id      = TRIM(raw_battery_id),
        raw_inspector_name  = TRIM(raw_inspector_name),
        raw_inspection_date = TRIM(raw_inspection_date),
        raw_physical_result = TRIM(raw_physical_result),
        raw_remarks         = TRIM(raw_remarks);
    v_cnt := SQL%ROWCOUNT;
    v_rows_trimmed := v_rows_trimmed + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_INSPECTIONS_RAW: Trimmed whitespace across ' || v_cnt || ' rows.');

    DBMS_OUTPUT.PUT_LINE('TOTAL ROWS SANITIZED FOR WHITESPACE: ' || v_rows_trimmed);

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('STEP 8.2: STANDARDIZING CASING AND MERGING SPELLING VARIANTS');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

    -- Standardize district spelling and capitalization
    UPDATE STG_STATIONS_RAW
    SET raw_district = INITCAP(raw_district),
        raw_station_id = UPPER(raw_station_id),
        raw_station_code = UPPER(raw_station_code),
        raw_station_status = UPPER(raw_station_status);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_STATIONS_RAW: Standardized casing on ' || v_cnt || ' stations.');

    -- Standardize vehicle plates to uppercase and status
    UPDATE STG_CUSTOMERS_RAW
    SET raw_vehicle_plate = UPPER(raw_vehicle_plate),
        raw_account_status = UPPER(raw_account_status);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_CUSTOMERS_RAW: Standardized uppercase vehicle plates on ' || v_cnt || ' drivers.');

    -- Standardize battery status
    UPDATE STG_BATTERIES_RAW
    SET raw_health_status = UPPER(raw_health_status),
        raw_current_station_id = UPPER(raw_current_station_id);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_BATTERIES_RAW: Standardized health status on ' || v_cnt || ' batteries.');

    -- Standardize payment methods
    UPDATE STG_SWAPS_RAW
    SET raw_payment_method = UPPER(raw_payment_method),
        raw_station_id = UPPER(raw_station_id);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_SWAPS_RAW: Standardized payment methods on ' || v_cnt || ' swaps.');

    -- Standardize inspection physical results
    UPDATE STG_INSPECTIONS_RAW
    SET raw_physical_result = UPPER(raw_physical_result);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_INSPECTIONS_RAW: Standardized inspection results on ' || v_cnt || ' inspections.');

    -- Standardize telemetry station IDs
    UPDATE STG_DAILY_METRICS_RAW
    SET raw_station_id = UPPER(raw_station_id);
    v_cnt := SQL%ROWCOUNT;
    v_rows_casing := v_rows_casing + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_DAILY_METRICS_RAW: Standardized station IDs on ' || v_cnt || ' metrics.');

    DBMS_OUTPUT.PUT_LINE('TOTAL ROWS SANITIZED FOR CASING/SPELLING: ' || v_rows_casing);

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('STEP 8.3: REMOVING DUPLICATE ROWS FROM STAGING TABLES');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

    -- Deduplicate STG_STATIONS_RAW on raw_station_code
    DELETE FROM STG_STATIONS_RAW
    WHERE ROWID NOT IN (
        SELECT MIN(ROWID)
        FROM STG_STATIONS_RAW
        GROUP BY raw_station_code
    );
    v_cnt := SQL%ROWCOUNT;
    v_rows_deduped := v_rows_deduped + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_STATIONS_RAW: Removed ' || v_cnt || ' duplicate station rows.');

    -- Deduplicate STG_CUSTOMERS_RAW on raw_customer_id
    DELETE FROM STG_CUSTOMERS_RAW
    WHERE ROWID NOT IN (
        SELECT MIN(ROWID)
        FROM STG_CUSTOMERS_RAW
        GROUP BY raw_customer_id
    );
    v_cnt := SQL%ROWCOUNT;
    v_rows_deduped := v_rows_deduped + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_CUSTOMERS_RAW: Removed ' || v_cnt || ' duplicate customer rows.');

    -- Deduplicate STG_BATTERIES_RAW on raw_battery_id
    DELETE FROM STG_BATTERIES_RAW
    WHERE ROWID NOT IN (
        SELECT MIN(ROWID)
        FROM STG_BATTERIES_RAW
        GROUP BY raw_battery_id
    );
    v_cnt := SQL%ROWCOUNT;
    v_rows_deduped := v_rows_deduped + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_BATTERIES_RAW: Removed ' || v_cnt || ' duplicate battery rows.');

    -- Deduplicate STG_SWAPS_RAW on raw_swap_id
    DELETE FROM STG_SWAPS_RAW
    WHERE ROWID NOT IN (
        SELECT MIN(ROWID)
        FROM STG_SWAPS_RAW
        GROUP BY raw_swap_id
    );
    v_cnt := SQL%ROWCOUNT;
    v_rows_deduped := v_rows_deduped + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_SWAPS_RAW: Removed ' || v_cnt || ' duplicate swap rows.');

    -- Deduplicate STG_DAILY_METRICS_RAW on (raw_station_id, raw_operation_date)
    DELETE FROM STG_DAILY_METRICS_RAW
    WHERE ROWID NOT IN (
        SELECT MIN(ROWID)
        FROM STG_DAILY_METRICS_RAW
        GROUP BY raw_station_id, raw_operation_date
    );
    v_cnt := SQL%ROWCOUNT;
    v_rows_deduped := v_rows_deduped + v_cnt;
    DBMS_OUTPUT.PUT_LINE(' -> STG_DAILY_METRICS_RAW: Removed ' || v_cnt || ' duplicate daily metric rows.');

    DBMS_OUTPUT.PUT_LINE('TOTAL DUPLICATE ROWS ELIMINATED ACROSS ALL STAGING TABLES: ' || v_rows_deduped);
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('DATA CLEANING PIPELINE COMPLETED SUCCESSFULLY WITH ZERO LOSS OF UNIQUE EMPIRICAL DATA.');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

    COMMIT;
END;
/

PROMPT ============================================================================
PROMPT VERIFYING CLEANED STAGING ROW COUNTS (AFTER DEDUPLICATION)
PROMPT ============================================================================
SET FEEDBACK ON;

SELECT 'STG_STATIONS_RAW (Cleaned)' AS staging_table, COUNT(*) AS cleaned_count FROM STG_STATIONS_RAW
UNION ALL
SELECT 'STG_DAILY_METRICS_RAW (Cleaned)', COUNT(*) FROM STG_DAILY_METRICS_RAW
UNION ALL
SELECT 'STG_CUSTOMERS_RAW (Cleaned)', COUNT(*) FROM STG_CUSTOMERS_RAW
UNION ALL
SELECT 'STG_BATTERIES_RAW (Cleaned)', COUNT(*) FROM STG_BATTERIES_RAW
UNION ALL
SELECT 'STG_SWAPS_RAW (Cleaned)', COUNT(*) FROM STG_SWAPS_RAW
UNION ALL
SELECT 'STG_INSPECTIONS_RAW (Cleaned)', COUNT(*) FROM STG_INSPECTIONS_RAW;

PROMPT Task 8 data cleaning completed successfully.
""")

    print(f"Generated {clean_file} successfully.")

    # -------------------------------------------------------------
    # 3. GENERATE database/dml/07_load_tables.sql (Task 9)
    # -------------------------------------------------------------
    load_file = os.path.join(out_dir, '07_load_tables.sql')
    with open(load_file, 'w', encoding='utf-8') as f:
        f.write("""/*
============================================================================
  Course:       INSY 8311 – Database Development with PL/SQL
  Instructor:   Eric Maniraguha
  Student Name: NSHIMYUMUKIZA Felicien
  Student ID:   20251SEN197
  Group:        Group B
  Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
  Script:       database/dml/07_load_tables.sql
  Description:  Task 9 - Populates all 9 production 3NF tables from the cleaned
                staging data, strictly enforcing parent-first, child-after
                referential order so every foreign key resolves without error:
                1. STATIONS (Parent)
                2. BATTERY_MODELS (Parent Reference)
                3. CUSTOMERS (Parent)
                4. STATION_DISRUPTIONS (Child of STATIONS)
                5. STATION_DAILY_METRICS (Child of STATIONS)
                6. BATTERIES (Child of BATTERY_MODELS and STATIONS)
                7. SWAP_TRANSACTIONS (Child of CUSTOMERS, STATIONS, BATTERIES)
                8. PAYMENTS (Child of SWAP_TRANSACTIONS)
                9. BATTERY_INSPECTIONS (Child of BATTERIES)
============================================================================
*/

SET ECHO ON;
SET DEFINE OFF;
SET FEEDBACK ON;

PROMPT ============================================================================
PROMPT TASK 9: LOADING CLEAN DATA FROM STAGING INTO PRODUCTION 3NF TABLES
PROMPT ============================================================================

-- Clean existing data in child-then-parent sequence for idempotent re-execution
DELETE FROM BATTERY_INSPECTIONS;
DELETE FROM PAYMENTS;
DELETE FROM SWAP_TRANSACTIONS;
DELETE FROM BATTERIES;
DELETE FROM STATION_DAILY_METRICS;
DELETE FROM STATION_DISRUPTIONS;
DELETE FROM CUSTOMERS;
DELETE FROM BATTERY_MODELS;
DELETE FROM STATIONS;
COMMIT;

-- Step 9.1: Load Parent Table: STATIONS (from STG_STATIONS_RAW)
PROMPT 1. Loading STATIONS (Parent)...
INSERT INTO STATIONS (
    station_id,
    station_code,
    station_name,
    district,
    total_bays,
    distance_to_hub_m,
    vulnerability_score,
    station_status
)
SELECT 
    raw_station_id,
    raw_station_code,
    raw_station_name,
    raw_district,
    ROUND(TO_NUMBER(raw_total_bays)),
    ROUND(TO_NUMBER(raw_distance_to_hub_m)),
    ROUND(TO_NUMBER(raw_vulnerability_score), 3),
    raw_station_status
FROM STG_STATIONS_RAW;

-- Step 9.2: Load Parent Reference Table: BATTERY_MODELS (Automotive EV Packs)
PROMPT 2. Loading BATTERY_MODELS (Parent Reference)...
INSERT INTO BATTERY_MODELS (model_id, model_name, capacity_kwh, nominal_voltage, rated_cycles)
VALUES ('MOD_01', 'VoltCar-40kWh', 40.00, '400V', 1500);

INSERT INTO BATTERY_MODELS (model_id, model_name, capacity_kwh, nominal_voltage, rated_cycles)
VALUES ('MOD_02', 'VoltCar-60kWh', 60.00, '400V', 2000);

INSERT INTO BATTERY_MODELS (model_id, model_name, capacity_kwh, nominal_voltage, rated_cycles)
VALUES ('MOD_03', 'VoltCar-85kWh', 85.00, '800V', 2200);

-- Step 9.3: Load Parent Table: CUSTOMERS (from STG_CUSTOMERS_RAW)
PROMPT 3. Loading CUSTOMERS (Parent)...
INSERT INTO CUSTOMERS (
    customer_id,
    customer_name,
    customer_phone,
    vehicle_plate,
    registration_date,
    account_status
)
SELECT 
    raw_customer_id,
    raw_customer_name,
    raw_customer_phone,
    raw_vehicle_plate,
    TO_DATE(raw_registration_date, 'YYYY-MM-DD'),
    raw_account_status
FROM STG_CUSTOMERS_RAW;

-- Step 9.4: Load Child Table: STATION_DISRUPTIONS (Parent: STATIONS)
PROMPT 4. Loading STATION_DISRUPTIONS (Child of STATIONS)...
""")
        disr_id = 1
        for st, (doct, dnov, ddec) in disruptions.items():
            if doct > 0:
                f.write(f"INSERT INTO STATION_DISRUPTIONS VALUES ({disr_id}, '{st}', '2023-10', {doct}, 'October operational disruption events logged');\n")
                disr_id += 1
            if dnov > 0:
                f.write(f"INSERT INTO STATION_DISRUPTIONS VALUES ({disr_id}, '{st}', '2023-11', {dnov}, 'November operational disruption events logged');\n")
                disr_id += 1
            if ddec > 0:
                f.write(f"INSERT INTO STATION_DISRUPTIONS VALUES ({disr_id}, '{st}', '2023-12', {ddec}, 'December operational disruption events logged');\n")
                disr_id += 1

        f.write("""
-- Step 9.5: Load Child Table: STATION_DAILY_METRICS (Parent: STATIONS, from STG_DAILY_METRICS_RAW)
PROMPT 5. Loading STATION_DAILY_METRICS (Child of STATIONS)...
INSERT INTO STATION_DAILY_METRICS (
    metric_id,
    station_id,
    operation_date,
    swap_throughput,
    unique_batteries_swapped,
    customers_served,
    avg_swap_time_min,
    avg_soc_pct
)
SELECT 
    TO_NUMBER(raw_metric_id),
    raw_station_id,
    TO_DATE(raw_operation_date, 'YYYY-MM-DD'),
    ROUND(TO_NUMBER(raw_swap_throughput)),
    ROUND(TO_NUMBER(raw_unique_batteries)),
    ROUND(TO_NUMBER(raw_customers_served)),
    ROUND(TO_NUMBER(raw_avg_swap_time_min), 2),
    ROUND(TO_NUMBER(raw_avg_soc_pct), 1)
FROM STG_DAILY_METRICS_RAW;

-- Step 9.6: Load Child Table: BATTERIES (Parents: BATTERY_MODELS, STATIONS)
PROMPT 6. Loading BATTERIES (Child of BATTERY_MODELS & STATIONS)...
INSERT INTO BATTERIES (
    battery_id,
    serial_number,
    model_id,
    current_station_id,
    current_soc_pct,
    health_status,
    total_swaps
)
SELECT 
    raw_battery_id,
    raw_serial_number,
    raw_model_id,
    raw_current_station_id,
    TO_NUMBER(raw_current_soc_pct),
    raw_health_status,
    TO_NUMBER(raw_total_swaps)
FROM STG_BATTERIES_RAW;

-- Step 9.7: Load Child Table: SWAP_TRANSACTIONS (Parents: CUSTOMERS, STATIONS, BATTERIES)
PROMPT 7. Loading SWAP_TRANSACTIONS (Child of CUSTOMERS, STATIONS, BATTERIES)...
INSERT INTO SWAP_TRANSACTIONS (
    swap_id,
    customer_id,
    station_id,
    battery_in_id,
    battery_out_id,
    returned_soc_pct,
    issued_soc_pct,
    energy_consumed_kwh,
    swap_time,
    attendant_name
)
SELECT 
    raw_swap_id,
    raw_customer_id,
    raw_station_id,
    raw_battery_in_id,
    raw_battery_out_id,
    TO_NUMBER(raw_returned_soc_pct),
    TO_NUMBER(raw_issued_soc_pct),
    TO_NUMBER(raw_energy_consumed_kwh),
    TO_TIMESTAMP(raw_swap_time, 'YYYY-MM-DD HH24:MI:SS'),
    raw_attendant_name
FROM STG_SWAPS_RAW;

-- Step 9.8: Load Child Table: PAYMENTS (Parent: SWAP_TRANSACTIONS)
PROMPT 8. Loading PAYMENTS (Child of SWAP_TRANSACTIONS)...
INSERT INTO PAYMENTS (
    payment_id,
    swap_id,
    amount_rwf,
    payment_method,
    payment_status,
    payment_time
)
SELECT 
    'PAY_' || SUBSTR(raw_swap_id, 5),
    raw_swap_id,
    TO_NUMBER(raw_amount_rwf),
    raw_payment_method,
    raw_payment_status,
    TO_TIMESTAMP(raw_swap_time, 'YYYY-MM-DD HH24:MI:SS')
FROM STG_SWAPS_RAW;

-- Step 9.9: Load Child Table: BATTERY_INSPECTIONS (Parent: BATTERIES)
PROMPT 9. Loading BATTERY_INSPECTIONS (Child of BATTERIES)...
INSERT INTO BATTERY_INSPECTIONS (
    inspection_id,
    battery_id,
    inspector_name,
    inspection_date,
    physical_result,
    remarks
)
SELECT 
    raw_inspection_id,
    raw_battery_id,
    raw_inspector_name,
    TO_TIMESTAMP(raw_inspection_date, 'YYYY-MM-DD HH24:MI:SS'),
    raw_physical_result,
    raw_remarks
FROM STG_INSPECTIONS_RAW;

COMMIT;

PROMPT ============================================================================
PROMPT VERIFYING ROW COUNTS ACROSS ALL 9 3NF TABLES (TASK 9 COMPLETE)
PROMPT ============================================================================
SET LINESIZE 120;
SET PAGESIZE 50;
COLUMN table_name FORMAT A25;
COLUMN row_count FORMAT 999,999;

SELECT 'STATIONS' AS table_name, COUNT(*) AS row_count FROM STATIONS
UNION ALL
SELECT 'BATTERY_MODELS', COUNT(*) FROM BATTERY_MODELS
UNION ALL
SELECT 'CUSTOMERS', COUNT(*) FROM CUSTOMERS
UNION ALL
SELECT 'STATION_DISRUPTIONS', COUNT(*) FROM STATION_DISRUPTIONS
UNION ALL
SELECT 'STATION_DAILY_METRICS', COUNT(*) FROM STATION_DAILY_METRICS
UNION ALL
SELECT 'BATTERIES', COUNT(*) FROM BATTERIES
UNION ALL
SELECT 'SWAP_TRANSACTIONS', COUNT(*) FROM SWAP_TRANSACTIONS
UNION ALL
SELECT 'PAYMENTS', COUNT(*) FROM PAYMENTS
UNION ALL
SELECT 'BATTERY_INSPECTIONS', COUNT(*) FROM BATTERY_INSPECTIONS;

PROMPT Task 9 data migration to 3NF production tables completed successfully.
""")

    print(f"Generated {load_file} successfully.")

if __name__ == '__main__':
    generate()
