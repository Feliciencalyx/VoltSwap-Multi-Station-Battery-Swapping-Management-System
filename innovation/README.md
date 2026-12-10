# VoltSwap Innovation Layer: Enterprise EV Operations & Oracle Console

**Course:** INSY 8311 – Database Development with PL/SQL  
**Student:** NSHIMYUMUKIZA Felicien (ID: 20251SEN197, Group B)  
**Instructor:** Eric Maniraguha  
**Grade Component:** Phase VII Innovation Layer (8 of 40 Marks)

---

## 1. Purpose & Tooling Stack
* **Application Stack:** Python `3.10` + **Streamlit** (`streamlit`) + **Altair** (`altair`) + **Oracle Driver (`python-oracledb` Thin Mode)** + **Pandas** (`pandas`).
* **Architectural Separation:** The Streamlit console is a clean, zero-SQL operational UI. **Tariffs (`pkg_voltswap_config`), safety checks, transaction atomicity (`SAVEPOINT`), and weekday/holiday change rules are managed inside Oracle PL/SQL and triggers. Completed payments remain locked from edits.**

---

## 2. Live Oracle PDB Connection Architecture
The console connects directly to PDB **`b_197_felicien_voltswap_db`** via `oracledb.connect(...)` using `.streamlit/secrets.toml`, environment variables, or the sidebar connection panel (no passwords are stored in source control):
* **Host:** `localhost` (override via `DB_HOST`)
* **Port:** `1521` (override via `DB_PORT`)
* **PDB Service Name:** `b_197_felicien_voltswap_db` (override via `DB_SERVICE`)
* **User:** `voltswap_app` (override via `DB_USER`)
* **Password:** Supplied via `.streamlit/secrets.toml`, `DB_PASS`, or the sidebar input.

---

## 3. How to Run the Innovation App

### Step 1: Install Dependencies
```powershell
py -3.10 -m pip install -r innovation/requirements.txt
```

### Step 2: Create or Refresh Least-Privilege App Account Grants
On a new Oracle setup, run `innovation/setup_app_user.sql`. If tables were rebuilt by `database/run_all.sql`, re-apply grants with `innovation/grant_app_privileges.sql`:
```sql
CONNECT felicien_admin/<admin_password>@localhost:1521/b_197_felicien_voltswap_db;
@innovation/grant_app_privileges.sql;
```

### Step 3: Launch Connected to Your Live PDB
```powershell
py -3.10 -m streamlit run innovation/app.py
```
Open `http://localhost:8501` in your browser.

---

## 4. Redesigned Workspaces (7 Modules)
1. **Executive Overview:** 6 live KPI cards, District throughput & capacity chart, Battery lifecycle donut, Payment channel revenue mix, interactive GA-EVLRU modeled aggregate demand explorer (`Daily` / `Weekly` / `Hourly`), and live swap/audit feeds.
2. **34-Hub Network & Analytics:** Filterable leaderboard (`vw_station_monthly_summary`), live PL/SQL hub inspector (`pkg_voltswap_ops.get_station_summary_json` & `fn_check_station_availability`), and all 4 Phase V window-function analytics (`RANK`/`DENSE_RANK`, `LAG`/`LEAD`, `SUM() OVER` + 7-day moving average, and `NTILE(4)` vulnerability risk matrix).
3. **Attendant Swap Terminal:** Pre-flight battery readiness (`fn_validate_battery_ready`), live RWF fee quote (`fn_calculate_swap_fee`), atomic swap execution (`prc_process_battery_swap`) with live Phase VI trigger enforcement, and a standalone tariff & availability simulator.
4. **Battery Fleet, QC & Rebalancing:** 100-pack inventory with `fn_get_battery_health_grade`, progress bars, cycle-wear charts, QC Bench Inspection Terminal (`prc_log_battery_inspection`), and Multi-Station Stock Rebalancing (`prc_rebalance_station_stock`).
5. **Drivers & Transaction Ledger:** Full swap & payment ledger (`vw_swap_detailed_report`) with CSV export plus EV Car Driver directory and onboarding (`prc_register_customer`).
6. **Security, Audit & SQLi Lab:** Autonomous `AUDIT_LOG` analytics & filtering, interactive `HOLIDAYS` + `fn_check_dml_allowed` date-gate evaluator, and side-by-side bind-variable SQL injection lab (`prc_safe_customer_lookup`).
7. **System & Schema Explorer:** Live row counts across all 12 tables, centralized `pkg_voltswap_config` viewer, and embedded ERD / BPMN / Data Pipeline diagrams.

## Current Demo Data and KPI Meaning

The dashboard's `Fixture Throughput` KPI sums `STATION_DAILY_METRICS.swap_throughput` across 3,128 generated station-day fixtures. It is a fixture total, not 62,576 observed swap transactions. The separate transaction ledger contains 150 generated car-swap examples. The demand chart shows 26,004 aggregate modeled GA-EVLRU values and is not joined to the 34 generated Kigali hubs.
