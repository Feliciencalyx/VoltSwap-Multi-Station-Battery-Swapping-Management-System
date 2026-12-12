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

The selected open source is GA-EVLRU’s [`acn/bss.csv`](https://huggingface.co/datasets/qingshufan/GA-EVLRU): 26,004 modeled aggregate hourly BSS demand values derived from EV charging datasets, published under GPL-3.0. It supports an EV swap-demand scenario but is not observed passenger-car transactions, does not identify stations, and is not split by vehicle class. VoltSwap station, customer, battery, and swap records are demonstration fixtures. The older Jakarta motorcycle dataset is preserved but excluded from passenger-EV evidence. See [`data/dataset_card.md`](data/dataset_card.md) for provenance, scope, and transformations.

---

## 3. Business Process & Database Design
* **Business Process (Phase I):** A five-lane EV battery swap flow, stored in [`docs/business_process/`](docs/business_process/). The Draw.io file keeps the supplied diagram as one image; its BPMN shapes are not individually editable.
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

### Step 2: Build the schema and run the database scripts (Phases IV–VI)
```sql
CONNECT felicien_admin@localhost:1521/b_197_felicien_voltswap_db;
@database/run_all.sql;
```

SQL*Plus asks for the admin password after `CONNECT`. `run_all.sql` runs the Phase IV table setup and demo-data loading, then deploys and tests the Phase V and VI code in order. It drops and rebuilds project tables, so use it only for a fresh setup or when you are willing to replace the existing project data. `database/migrations/12_international_station_network.sql` is an older upgrade script and is not part of the current setup.

For a focused test run without rebuilding the schema, use `@database/tests/run_phase5_local.sql` or `@database/tests/run_phase6_local.sql` from the project root. Test output is saved under `database/tests/evidence/`.

### Step 3: Load the separate demand file
After `run_all.sql` completes, load the source-backed aggregate demand series with SQL*Loader. In PowerShell, enter the admin password when asked; the password is kept in memory only for this command:

```powershell
$env:DB_USER = "felicien_admin"
$pw = Read-Host "Enter the felicien_admin password" -AsSecureString
$env:DB_PASS = [System.Net.NetworkCredential]::new("", $pw).Password
py -3.10 database/dml/load_bss_demand.py
Remove-Item Env:DB_PASS
Remove-Item Env:DB_USER
Remove-Variable pw
```

### Step 4: Start the app with its restricted user
Install the app packages if needed, then run Streamlit from the project root. Use `voltswap_app` for the app connection; do not leave `felicien_admin` set in `DB_USER`.

```powershell
py -3.10 -m pip install -r innovation/requirements.txt
$env:DB_USER = "voltswap_app"
py -3.10 -m streamlit run innovation/app.py
```

The app asks for the `voltswap_app` password in its connection panel. The detailed deployment order is in [`database/run_all.sql`](database/run_all.sql); do not rerun its individual Phase V/VI scripts after the master script.

---

## 5. PL/SQL, Triggers & Security Summary
* **PL/SQL Design ([`database/plsql/README.md`](database/plsql/README.md)):**
  * **Config:** `pkg_voltswap_config` centralizes tariffs (`350 RWF/kWh`), discounts (`10%`/`15%`), and `90%` minimum release SoC.
  * **Functions (`database/plsql/functions/`):** `fn_calculate_swap_fee`, `fn_validate_battery_ready`, `fn_check_station_availability`, `fn_get_battery_health_grade`.
  * **Procedures (`database/plsql/procedures/`):** `prc_register_customer`, `prc_log_battery_inspection`, `prc_process_battery_swap`, `prc_rebalance_station_stock` (covering `IN`, `OUT`, `IN OUT`, `%TYPE`, and `SAVEPOINT` atomicity).
  * **Package (`database/plsql/packages/`):** `pkg_voltswap_ops` with private helpers (`priv_assert_station_exists`, `priv_format_rwf`), explicit cursor `cur_station_swaps`, and `BULK COLLECT` + `FORALL`.
  * **Window Analytics (`database/plsql/analytics/`):** `RANK`/`DENSE_RANK`, `LAG`/`LEAD`, cumulative `SUM() OVER` + 7-day moving average, and `NTILE(4)` vulnerability quartiles.
* **Triggers, Auditing & Security (`database/plsql/triggers/`, [`docs/phase6_report.pdf`](docs/phase6_report.pdf)):**
  * `HOLIDAYS` table + `fn_check_dml_allowed` blocking employee `INSERT/UPDATE/DELETE` on weekdays (Mon–Fri) and upcoming-month holidays (`ADD_MONTHS`/`LAST_DAY` rollover-safe).
  * Simple triggers on `STATIONS`, `BATTERIES`, `PAYMENTS` plus compound trigger `trg_compound_swaps_audit` on `SWAP_TRANSACTIONS`.
  * Autonomous logger (`PRAGMA AUTONOMOUS_TRANSACTION`) persists every `ALLOWED` and `DENIED` attempt into `AUDIT_LOG`.
  * Least-privilege account `voltswap_clerk` restricted solely to `SELECT ON vw_public_station_telemetry`, bind-variable SQLi prevention (`prc_safe_customer_lookup`), and TKPROF trace comparison in [`database/performance/`](database/performance/).

---

## 6. Innovation Layer
* **Tool:** Python `3.10.7`, Streamlit `1.65.0`, and `python-oracledb` `26.1.0` (Thin Mode) — see [`innovation/`](innovation/) and [`innovation/README.md`](innovation/README.md). These are the versions installed for the local project check.
* **Capabilities:** Live dashboard for the 600-station generated Rwanda network, Attendant Car Swap screen executing `prc_process_battery_swap` directly on `b_197_felicien_voltswap_db`, battery checks, activity log, and safe driver search. The international country list is ready for station records to be added.

---

## 7. Data Pipeline, Challenges & Future Work
* **Data Pipeline:** The eight stages from source data to user results are in [`docs/pipeline/data_pipeline_guide.md`](docs/pipeline/data_pipeline_guide.md) and [`docs/pipeline/data_pipeline.png`](docs/pipeline/data_pipeline.png). The diagram source is [`docs/pipeline/data_pipeline.drawio`](docs/pipeline/data_pipeline.drawio).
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
│   ├── plsql/          (functions/, procedures/, packages/, analytics/, triggers/)
│   ├── queries/        (test_queries.sql, audit_queries.sql)
│   ├── tests/          (database and PL/SQL tests, with evidence/ logs)
│   └── performance/   (run_sql_trace.sql and TKPROF outputs)
├── innovation/         (app.py, views/, README.md, requirements.txt, screenshots/)
├── screenshots/        (ERD, live PDB app captures, source/test excerpts, execution logs)
├── .streamlit/         (non-secret app appearance and server settings)
└── .gitignore
```

---

## 9. References (APA 7th)
* Fan, Q. (2025). *GA-EVLRU* [Data set, GPL-3.0]. Hugging Face / GitHub. https://huggingface.co/datasets/qingshufan/GA-EVLRU
* Ministry of Infrastructure (MININFRA), Republic of Rwanda. (2021). *Strategic Paper on Electric Mobility Adaptation in Rwanda*. Kigali: Government of Rwanda.
* Oracle Corporation. (2025). *Oracle Database PL/SQL Language Reference & Database Security Guide (23ai/26ai)*. Redwood City, CA: Oracle.
* Revankar, S. R., & Kalkhambkar, V. N. (2023). Grid integration and operational scheduling of battery swapping stations: A comprehensive review. *Journal of Energy Storage*, 41, 102834.
* Zheng, Y., Dong, Z. Y., Xu, Y., Meng, K., & Zhao, J. H. (2024). Electric vehicle battery swapping station management and optimal dispatching. *IEEE Transactions on Smart Grid*, 15(2), 1420–1431.
