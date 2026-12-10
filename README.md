# VoltSwap: Multi-Station Electric Car Battery Swapping Management System

**Course:** INSY 8311 – Database Development with PL/SQL  
**Academic Year:** 2026–2027 (Semester I)  
**Instructor:** Eric Maniraguha  
**Faculty:** Faculty of Information Technology, Adventist University of Central Africa (AUCA)  
**Student Name:** NSHIMYUMUKIZA Felicien  
**Student ID:** 20251SEN197  
**Group:** Group B  
**Oracle PDB Name:** `b_197_felicien_voltswap_db`  

---

## Phase Completion and Evidence

See [`docs/phase_completion_matrix.md`](docs/phase_completion_matrix.md) for a phase-by-phase deliverable map, data limits, local Oracle evidence, and reproducible run order.

## 1. Problem Statement & Objectives

### Problem Statement
With the rapid adoption of **electric passenger cars, commercial EV taxis, and corporate vehicle fleets**, automated drive-in battery swapping replaces 40–80 minute fast-charging queues with sub-3-minute high-voltage pack exchanges (40–85 kWh). However, multi-station swapping operators face critical data risks when relying on disconnected spreadsheets:
* Manual bay logs cannot prevent issuing depleted (`SoC < 90%`) or uninspected/degraded automotive packs.
* Lack of atomic transaction tracking creates revenue discrepancies between `MTN MoMo`/`Airtel Money`/Card payments and energy dispensed (kWh).
* Operators lack real-time visibility into station outages, bay stock imbalances, and unauthorized weekday/holiday data tampering.

### Aim & Specific Objectives
**Main Objective:** Design, build, secure, and deploy an Oracle 23ai/26ai Pluggable Database and PL/SQL application for safe electric car battery swaps. The generated demonstration network has 600 stations, with 20 in each of Rwanda's 30 districts.

**Specific Objectives:**
1. Model the end-to-end EV car battery swap process in BPMN swimlanes (Phase I).
2. Normalize the VoltSwap operational model into Third Normal Form (3NF), and load a separately identified aggregate EV swap-demand scenario (Phase II & IV).
3. Configure a dedicated PDB (`b_197_felicien_voltswap_db`) with custom tablespaces and archive logging (Phase III).
4. Build reusable PL/SQL procedures, functions, packages, cursors, bulk operations, and window-function analytics (Phase V).
5. Enforce weekday/holiday DML restrictions, autonomous `AUDIT_LOG` tracking, least-privilege roles, bind-variable SQL injection defense, and TKPROF tracing (Phase VI).
6. Connect a live Python Streamlit operational console directly to the Oracle PDB (Phase VII).

---

## 2. Data Source Status

The selected open source is GA-EVLRU’s `acn/bss.csv`: 26,004 modeled aggregate hourly BSS demand values derived from EV charging datasets. It supports an EV swap-demand scenario but is not observed passenger-car transactions, does not identify stations, and is not split by vehicle class. VoltSwap station, customer, battery, and swap records are demonstration fixtures. The older Jakarta motorcycle dataset is preserved but excluded from passenger-EV evidence. See [`data/dataset_card.md`](data/dataset_card.md) for provenance, scope, and transformations.

---

## 3. Business Process & Database Design
* **Business Process (Phase I):** Modeled shape-by-shape in **draw.io** across 5 swimlanes (EV Car Driver, Drive-In Bay Attendant, Charging & QC Technician, Payment Gateway, System/Oracle Database). Documentation in [`docs/business_process/`](docs/business_process/).
* **Database Design (Phase II & IV):**
  * **Normalization:** `UNF -> 1NF -> 2NF -> 3NF` documented in [`docs/design/normalization.md`](docs/design/normalization.md).
  * **ERD:** Crow's-foot schema specification in [`docs/design/erd_guide.md`](docs/design/erd_guide.md) with generated diagram [`docs/design/erd.png`](docs/design/erd.png) and editable source [`docs/design/build_erd.py`](docs/design/build_erd.py).
  * **Data Dictionary & FK Rules:** Column justifications and referential action table (`CASCADE`, `SET NULL`, `NO ACTION`) in [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md).
  * **10 Operational Tables plus 1 Source Table:** `COUNTRIES`, `STATIONS`, `BATTERY_MODELS`, `CUSTOMERS`, `BATTERIES`, `STATION_DAILY_METRICS`, `STATION_DISRUPTIONS`, `SWAP_TRANSACTIONS`, `PAYMENTS`, `BATTERY_INSPECTIONS`, and independent `BSS_HOURLY_DEMAND` (GA-EVLRU modeled aggregate demand).

---

## 4. How to Run (Step-by-Step Execution Order)

> **Local SYSDBA login:** On the database server, open SQL*Plus with operating-system authentication (`sqlplus / as sysdba`). This does not prompt for a SYS password. The setup scripts will still ask you to enter a password for the project database account `felicien_admin`; that account is used to own the project objects and is separate from your SYSDBA login.

### Step 1: Create PDB, Admin User & Tablespaces (as SYSDBA)
```sql
CONNECT / AS SYSDBA;
@database/setup/01_create_pdb.sql;
@database/setup/02_create_user.sql;
@database/setup/03_tablespaces.sql;
@database/setup/04_archive_log.sql;
@database/setup/05_verify.sql;
```

### Step 2: Build Tables, Constraints, Indexes, Views & Load/Clean Data (Phase IV)
```sql
CONNECT felicien_admin/<felicien_admin_password>@localhost:1521/b_197_felicien_voltswap_db;
SET DEFINE OFF;
@database/ddl/01_create_tables.sql;
@database/ddl/02_constraints.sql;
@database/ddl/03_indexes.sql;
@database/ddl/04_views.sql;
@database/dml/05_staging_load.sql;
@database/dml/06_clean.sql;
@database/dml/07_load_tables.sql;
@database/dml/08_bss_demand_setup.sql;
@database/dml/09_seed_demo_station_metrics.sql;
@database/dml/10_rescale_demo_swaps.sql;
@database/dml/11_rekey_demo_hubs.sql;
@database/tests/08_constraint_tests.sql;
@database/tests/09_cascade_tests.sql;
@database/tests/10_validation.sql;
@queries/test_queries.sql;
```

After the SQL scripts complete, load the source-backed aggregate demand series using SQL*Loader (requires the `felicien_admin` account):

```powershell
$env:DB_USER = "felicien_admin"
$env:DB_PASS = "<felicien_admin password>"
py -3.10 database/dml/load_bss_demand.py
Remove-Item Env:DB_PASS
```

### Step 3: Deploy & Test Phase V PL/SQL Business Logic & Analytics
```sql
@plsql/packages/00_pkg_voltswap_config.sql;
@plsql/functions/01_fn_calculate_swap_fee.sql;
@plsql/functions/02_fn_validate_battery_ready.sql;
@plsql/functions/03_fn_check_station_availability.sql;
@plsql/functions/04_fn_get_battery_health_grade.sql;
@plsql/procedures/01_prc_register_customer.sql;
@plsql/procedures/02_prc_log_battery_inspection.sql;
@plsql/procedures/03_prc_process_battery_swap.sql;
@plsql/procedures/04_prc_rebalance_station_stock.sql;
@plsql/packages/01_pkg_voltswap_ops_spec.sql;
@plsql/packages/02_pkg_voltswap_ops_body.sql;
@tests/01_phase5_plsql_tests.sql;
@plsql/analytics/01_rank_stations_by_throughput.sql;
@plsql/analytics/02_mom_throughput_lag_lead.sql;
@plsql/analytics/03_running_total_revenue.sql;
@plsql/analytics/04_quartile_vulnerability_ntile.sql;
```

### Step 4: Deploy & Test Phase VI Triggers, Security, Auditing & SQL Trace
```sql
@plsql/triggers/01_holiday_and_audit_setup.sql;
@plsql/triggers/02_fn_check_dml_allowed.sql;
@plsql/triggers/03_simple_and_compound_triggers.sql;
@plsql/triggers/04_security_roles_and_sqli_guard.sql;
@tests/02_phase6_security_and_trigger_tests.sql;
@queries/audit_queries.sql;
```

---

## 5. PL/SQL, Triggers & Security Summary
* **PL/SQL Design ([`plsql/README.md`](plsql/README.md)):**
  * **Config:** `pkg_voltswap_config` centralizes tariffs (`350 RWF/kWh`), discounts (`10%`/`15%`), and `90%` minimum release SoC.
  * **Functions (`plsql/functions/`):** `fn_calculate_swap_fee`, `fn_validate_battery_ready`, `fn_check_station_availability`, `fn_get_battery_health_grade`.
  * **Procedures (`plsql/procedures/`):** `prc_register_customer`, `prc_log_battery_inspection`, `prc_process_battery_swap`, `prc_rebalance_station_stock` (covering `IN`, `OUT`, `IN OUT`, `%TYPE`, and `SAVEPOINT` atomicity).
  * **Package (`plsql/packages/`):** `pkg_voltswap_ops` with private helpers (`priv_assert_station_exists`, `priv_format_rwf`), explicit cursor `cur_station_swaps`, and `BULK COLLECT` + `FORALL`.
  * **Window Analytics (`plsql/analytics/`):** `RANK`/`DENSE_RANK`, `LAG`/`LEAD`, cumulative `SUM() OVER` + 7-day moving average, and `NTILE(4)` vulnerability quartiles.
* **Triggers, Auditing & Security (`plsql/triggers/`, [`docs/phase6_report.pdf`](docs/phase6_report.pdf)):**
  * `HOLIDAYS` table + `fn_check_dml_allowed` blocking employee `INSERT/UPDATE/DELETE` on weekdays (Mon–Fri) and upcoming-month holidays (`ADD_MONTHS`/`LAST_DAY` rollover-safe).
  * Simple triggers on `STATIONS`, `BATTERIES`, `PAYMENTS` plus compound trigger `trg_compound_swaps_audit` on `SWAP_TRANSACTIONS`.
  * Autonomous logger (`PRAGMA AUTONOMOUS_TRANSACTION`) persists every `ALLOWED` and `DENIED` attempt into `AUDIT_LOG`.
  * Least-privilege account `voltswap_clerk` restricted solely to `SELECT ON vw_public_station_telemetry`, bind-variable SQLi prevention (`prc_safe_customer_lookup`), and TKPROF trace comparison in [`trace/`](trace/).

---

## 6. Innovation Layer
* **Tool:** Python `3.10` + **Streamlit** + **`python-oracledb`** (Thin Mode) — see [`innovation/`](innovation/) and [`innovation/README.md`](innovation/README.md).
* **Capabilities:** Live dashboard for the 600-station generated Rwanda network, Attendant Car Swap screen executing `prc_process_battery_swap` directly on `b_197_felicien_voltswap_db`, battery checks, activity log, and safe driver search. The international country list is ready for station records to be added.

---

## 7. Data Pipeline, Challenges & Future Work
* **Data Pipeline:** 8-stage architecture documented in [`docs/pipeline/data_pipeline_guide.md`](docs/pipeline/data_pipeline_guide.md) (`docs/pipeline/data_pipeline.png`).
* **Real Challenges & Resolutions:**
  1. *Operational fixture CSV:* cleaned through staging and parent-first loading. The separate 26,004-row aggregate demand series is loaded into `BSS_HOURLY_DEMAND` and is not expanded into station transactions.
  2. *Fixture Vulnerability Bounds:* Generated demonstration scores use the documented `[0.000, 5.000]` bounds; they are illustrative values, not measured station risk.
  3. *Trace Directory OS ACLs:* Windows Oracle trace directory denied non-elevated OS reads; resolved cleanly via SQL `V$DIAG_TRACE_FILE_CONTENTS` before formatting with `tkprof.exe`.
  4. *Testing Date Rules on a Weekday:* Implemented `pkg_voltswap_security.set_test_date` so weekend and upcoming-month holiday behavior could be proven locally on Monday `2026-12-07`.
* **Future Work:**
  1. Integrate `DBMS_SCHEDULER` nightly jobs for automatic battery cycle audits and holiday calendar synchronization.
  2. Stream real-time IoT bay telemetry (voltage/temperature sensors) via Oracle REST Data Services (ORDS).
  3. Build automated anomaly alerts for high-outage Quartile 4 hubs.

---

## 8. Repository Structure
```
VoltSwap-Multi-Station-Battery-Swapping-Management-System/
├── README.md
├── data/               (raw/ga-evlru-acn/ + raw/embscs-dataset-main/ + dataset_card.md)
├── docs/
│   ├── research/       (research_log.md)
│   ├── proposal/       (proposal.md)
│   ├── business_process/
│   ├── design/         (normalization.md, data_dictionary.md, erd_guide.md, erd.png)
│   ├── pipeline/       (data_pipeline_guide.md, data_pipeline.png)
│   ├── presentation/   (B_20251SEN197_Felicien_VoltSwap_presentation.pptx)
│   └── phase6_report.pdf
├── database/
│   ├── setup/          (01_create_pdb.sql ... 05_verify.sql)
│   ├── ddl/            (01_create_tables.sql ... 04_views.sql)
│   ├── dml/            (05_staging_load.sql ... 11_rekey_demo_hubs.sql)
│   ├── migrations/     (safe updates for an existing PDB)
│   └── tests/          (database constraints, relationships, validation)
├── plsql/
│   ├── README.md
│   ├── functions/      (01..04)
│   ├── procedures/     (01..04)
│   ├── packages/       (00_pkg_voltswap_config.sql, 01..02 pkg_voltswap_ops)
│   ├── analytics/      (01..04 window function queries)
│   └── triggers/       (01..04 Phase VI triggers, holiday guard & SQLi security)
├── queries/            (test_queries.sql, audit_queries.sql)
├── tests/              (01_phase5_plsql_tests.sql, 02_phase6_security_and_trigger_tests.sql + logs)
├── trace/              (run_sql_trace.sql, TKPROF outputs tkprof_tx1_single_swap.txt & tkprof_tx2_bulk_analytics.txt)
├── innovation/         (app.py, views/, README.md, requirements.txt, screenshots/)
└── screenshots/        (execution proof logs & PDB verification screenshots)
```

---

## 9. References (APA 7th)
* Fan, Q. (2025). *GA-EVLRU* [Data set, GPL-3.0]. Hugging Face / GitHub. https://huggingface.co/datasets/qingshufan/GA-EVLRU
* Ministry of Infrastructure (MININFRA), Republic of Rwanda. (2021). *Strategic Paper on Electric Mobility Adaptation in Rwanda*. Kigali: Government of Rwanda.
* Oracle Corporation. (2025). *Oracle Database PL/SQL Language Reference & Database Security Guide (23ai/26ai)*. Redwood City, CA: Oracle.
* Revankar, S. R., & Kalkhambkar, V. N. (2023). Grid integration and operational scheduling of battery swapping stations: A comprehensive review. *Journal of Energy Storage*, 41, 102834.
* Zheng, Y., Dong, Z. Y., Xu, Y., Meng, K., & Zhao, J. H. (2024). Electric vehicle battery swapping station management and optimal dispatching. *IEEE Transactions on Smart Grid*, 15(2), 1420–1431.
