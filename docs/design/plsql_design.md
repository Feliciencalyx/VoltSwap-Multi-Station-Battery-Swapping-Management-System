# Phase V — PL/SQL Business Logic Design Documentation

**Course:** INSY 8311 – Database Development with PL/SQL  
**Instructor:** Eric Maniraguha  
**Academic Year:** 2026–2027 (Semester I) | **Group:** Group B  
**Student Name:** NSHIMYUMUKIZA Felicien  
**Student ID:** 20251SEN197  
**Project Name:** VoltSwap Multi-Station Electric Car Battery Swapping Management System  
**Target PDB:** `b_197_felicien_voltswap_db` (`felicien_admin`)  

---

## Design Questions & Architectural Answers

### 1. Which business problem does each of your procedures and functions solve, and why should that logic live in the database rather than in the application?

| Object | Type | Business Problem Solved |
|:---|:---|:---|
| `pkg_voltswap_config` | Package (Spec) | Centralizes tunable operational parameters (base RWF/kWh rate, minimum release SoC, commercial discounts, lifecycle retirement thresholds) in a single compiled Oracle object. |
| `fn_calculate_swap_fee` | Function (Calculation) | Computes accurate swap billing in RWF from net energy dispensed ($(SoC_{out} - SoC_{in})\% \times \text{Capacity}_{kWh}$), applying customer tier discounts (`PRIVATE_CAR` 0%, `COMMERCIAL_TAXI` 10%, `CORPORATE_FLEET` 15%). |
| `fn_validate_battery_ready` | Function (Validation) | Pre-screens an automotive battery pack before physical release to verify it exists, sits at the requested station, holds `CHARGED` status, and meets the $\ge 90\%$ safety SoC threshold. |
| `fn_check_station_availability` | Function (Lookup) | Counts immediately swappable EV car packs matching a requested battery model (`MOD_01`, `MOD_02`, `MOD_03`) at any of the 600 generated demonstration stations. |
| `fn_get_battery_health_grade` | Function (Lookup/Grade) | Evaluates cycle wear against manufacturer `rated_cycles` and checks `BATTERY_INSPECTIONS` for `FAILED_DEGRADED` flags to grade packs from `GRADE_A_EXCELLENT` to `RETIRE_IMMEDIATE`. |
| `prc_register_customer` | Procedure | Onboards new electric car drivers and taxi operators while enforcing Rwandan phone formats (`+2507...` / `07...`), uppercase license plates, and duplicate prevention. |
| `prc_log_battery_inspection` | Procedure | Records technician bench diagnostics in `BATTERY_INSPECTIONS` and transitions battery state (`CHARGING` vs `MAINTENANCE`), returning the effective assigned status via an `IN OUT` parameter. |
| `prc_process_battery_swap` | Procedure | Executes an atomic 4-table battery swap (`SWAP_TRANSACTIONS` insert, `PAYMENTS` insert, incoming pack $\rightarrow$ `PENDING_INSPECTION`, outgoing pack $\rightarrow$ `IN_USE`) guarded by a `SAVEPOINT`. |
| `prc_rebalance_station_stock` | Procedure | Transfers surplus `CHARGED` battery packs from one station to an under-supplied station using an explicit cursor and `IN OUT` transfer counter. |
| `pkg_voltswap_ops` | Package | Groups reporting, bulk maintenance (`BULK COLLECT` + `FORALL` cycle recalculation), parameterized swap cursor (`cur_station_swaps`), network health KPI, JSON summary export, and private formatting/validation helpers. |

**Why this logic belongs in the database rather than the application:**
1. **Single Source of Truth Across Clients:** VoltSwap serves bay attendant POS terminals, Streamlit dashboards, and mobile telemetry feeds. Placing billing, SoC validation, and inventory state transitions in PL/SQL guarantees no client can compute an inconsistent tariff or bypass the 90% release threshold.
2. **Atomicity & Reduced Network Round-Trips:** `prc_process_battery_swap` executes 4 DML operations inside one server-side execution call, eliminating multi-hop latency and partial-commit corruption if a client disconnects mid-swap.
3. **Zero-Bypass Integrity:** Triggers and stored subprograms enforce rules even if an operator runs ad-hoc SQL.

---

### 2. How will your code keep working if the data type or size of a column changes later?

Every PL/SQL variable, parameter, and cursor record uses Oracle anchored declarations:
* **Column Anchoring (`%TYPE`):** e.g., `p_station_id IN STATIONS.station_id%TYPE`, `v_capacity BATTERY_MODELS.capacity_kwh%TYPE`, `v_amount PAYMENTS.amount_rwf%TYPE`. If `station_id` expands from `VARCHAR2(20)` to `VARCHAR2(40)` or `amount_rwf` expands from `NUMBER(10,2)` to `NUMBER(14,2)`, all procedures, functions, and packages automatically adapt upon recompilation with zero code edits.
* **Row Anchoring (`%ROWTYPE`):** e.g., `v_swap_row cur_station_swaps%ROWTYPE` inside `pkg_voltswap_ops.generate_daily_reconciliation`, ensuring cursor fetches never fail due to column width changes.

---

### 3. Which values in your code might change in the future, and how will you avoid writing them directly into the code?

Business values that change over time include:
* Base energy tariff (`350` RWF/kWh)
* Minimum safe release SoC (`90%`)
* Commercial taxi (`10%`) and corporate fleet (`15%`) discount percentages
* Minimum nominal energy fee (`0.50` kWh) and battery retirement cycle thresholds (`40%`, `75%`, `95%`)
* Battery model capacities (`40`, `60`, `85` kWh) and rated cycle lives (`1500`, `2000`, `2200`)

**How hardcoding is avoided:**
1. Operational rules and tariffs are centralized as constants in **`PKG_VOLTSWAP_CONFIG`** ([`database/ddl/00_pkg_voltswap_config.sql`](../../database/ddl/00_pkg_voltswap_config.sql)). Updating the electricity tariff requires changing one constant line in `PKG_VOLTSWAP_CONFIG` rather than hunting through multiple procedures/functions.
2. Hardware specifications (`capacity_kwh`, `rated_cycles`) are queried dynamically from the **`BATTERY_MODELS`** reference table rather than hardcoded inside `IF model = 'MOD_01'` branches.

---

### 4. Which Oracle errors can each subprogram raise, and how will you turn them into messages a user can understand?

| Subprogram | Potential Oracle Errors | Handled Exceptions & User-Friendly Messages |
|:---|:---|:---|
| `fn_calculate_swap_fee` | `NO_DATA_FOUND`, `VALUE_ERROR` | `e_invalid_soc` (`-20010`): *"Issued battery SoC (%) must be strictly greater than returned battery SoC (%)."*; `NO_DATA_FOUND` (`-20011`): *"Battery model `<id>` was not found in the catalog."* |
| `fn_validate_battery_ready` | `NO_DATA_FOUND` | Returns `'INVALID: Battery <id> does not exist in inventory.'`, `'INVALID: Station mismatch...'`, `'INVALID: Status is <status>...'`, or `'INVALID: Charge <soc>% is below 90% threshold.'` |
| `fn_check_station_availability` | `NO_DATA_FOUND` | `e_unknown_station` (`-20013`) and `e_unknown_model` (`-20014`) verify parent keys first and return clear non-technical messages. |
| `fn_get_battery_health_grade` | `NO_DATA_FOUND`, `ZERO_DIVIDE` | Uses `NULLIF(v_rated_cycles, 0)` to prevent `ZERO_DIVIDE` and catches `NO_DATA_FOUND` returning `'BATTERY_NOT_FOUND'`. |
| `prc_register_customer` | `DUP_VAL_ON_INDEX`, `ORA-02290` | `e_invalid_phone` (`-20030`): *"Invalid Rwandan phone format..."*; `DUP_VAL_ON_INDEX` (`-20031`): *"A driver with this phone number or vehicle plate is already registered."* |
| `prc_log_battery_inspection` | `NO_DATA_FOUND`, `ORA-02290` (`ck_inspections_result`) | `PRAGMA EXCEPTION_INIT(e_check_violated, -2290)` translates check constraint violations into *"Invalid inspection verdict. Allowed: PASSED, VOLTAGE_NORMAL, MINOR_SCRATCH, TERMINAL_WEAR, FLAGGED_TEST, FAILED_DEGRADED."* |
| `prc_process_battery_swap` | `NO_DATA_FOUND`, `DUP_VAL_ON_INDEX`, `ORA-02290`, `ORA-20050/20051` | Catches inactive customers (`-20020`), unavailable/uncharged packs (`-20021`..`-20023`), rolls back cleanly to `SAVEPOINT sp_before_swap`, and raises clear operator diagnostics (`-20025`). |
| `prc_rebalance_station_stock` | `NO_DATA_FOUND`, `VALUE_ERROR` | `e_same_station` (`-20035`) rejects transferring to the same hub; `e_invalid_qty` (`-20036`) rejects `<= 0` pack requests; rolls back to `SAVEPOINT sp_before_rebalance` on unexpected error. |
| `pkg_voltswap_ops` | `NO_DATA_FOUND`, `CURSOR_ALREADY_OPEN`, `ORA-24381` (FORALL bulk errors) | Safely checks `%ISOPEN` before closing cursors on error and catches `FORALL` bulk exceptions cleanly. |

---

### 5. Where should each `COMMIT` happen: inside the procedure or in the program that calls it? Why?

In VoltSwap:
* **Caller-Controlled Commit Flag (`p_auto_commit IN BOOLEAN DEFAULT FALSE`) or Outer Test/App Control:** Inside reusable building-block procedures (`prc_log_battery_inspection`, `prc_rebalance_station_stock`, `prc_process_battery_swap`), we use **`SAVEPOINT`** at entry and **`ROLLBACK TO SAVEPOINT`** in the exception handler so that any partial failure leaves earlier work untouched while letting a caller compose multiple steps inside one unit of work.
* **Why Caller-Controlled `COMMIT` Matters:** If a caller wants to perform *Register Customer* + *Process First Swap* in one business transaction and undo both if the swap fails, a hardcoded `COMMIT` inside `prc_register_customer` would prevent full rollback. Therefore, `prc_register_customer`, `prc_log_battery_inspection`, `prc_process_battery_swap`, and `prc_rebalance_station_stock` protect their own atomicity via `SAVEPOINT` and leave final `COMMIT` / `ROLLBACK` authority to the calling transaction block (unless `p_commit => TRUE` is explicitly requested, or in batch package jobs where autonomous/batch commits are isolated).

---

### 6. What does each window-function result tell you about your business, and what decision could someone make from it?

1. **District & Network Throughput Ranking (`RANK`, `DENSE_RANK`, `ROW_NUMBER` in `01_rank_stations_by_throughput.sql`):** Ranks the 600 generated demonstration stations by station-day fixture throughput within district; the ranking demonstrates the SQL logic and is not an observed operating result. *Decision:* Reallocate spare charged battery packs and deploy extra bay technicians from rank #10–11 stations to rank #1–3 stations during peak hours.
2. **Month-over-Month Growth & Disruption Delta (`LAG` and `LEAD` in `02_mom_throughput_lag_lead.sql`):** Compares generated station-day throughput across August–October 2026 with generated disruption fixtures. *Decision:* Demonstrates how modeled throughput and outage indicators can inform a future maintenance plan; no causal or empirical finding is claimed.
3. **Cumulative Revenue & 7-Day Moving Average (`SUM() OVER` and `AVG() OVER ROWS BETWEEN 6 PRECEDING AND CURRENT ROW` in `03_running_total_revenue.sql`):** Tracks running daily swap revenue and smooths weekday vs weekend demand volatility. *Decision:* Enables fleet treasury to forecast weekly cashflow and schedule preventive maintenance on low moving-average troughs.
4. **Vulnerability Quartiles & Percentile Ranking (`NTILE(4)` and `PERCENT_RANK` in `04_quartile_vulnerability_ntile.sql`):** Segments all 600 stations into 4 risk quartiles (`Q4 Critical` down to `Q1 Resilient`) based on generated vulnerability scores and generated disruption fixtures. These outputs demonstrate analytic logic only and are not measured risks or outage history.

---

### 7. How will you prove that every object you created compiled without errors?

Every compilation run executes `SHOW ERRORS;` immediately after each `CREATE OR REPLACE` statement and concludes with a data dictionary verification query checking `USER_OBJECTS` (`status = 'VALID'` vs `'INVALID'`) and `USER_ERRORS` (`COUNT(*) = 0`) across all procedures, functions, and packages.

---

### 8. What naming convention will you use for procedures, functions, packages, cursors, exceptions, parameters and variables, and why does a convention matter?

| Element | Prefix | Example |
|:---|:---|:---|
| Procedures | `prc_` | `prc_process_battery_swap`, `prc_register_customer` |
| Functions | `fn_` | `fn_calculate_swap_fee`, `fn_validate_battery_ready` |
| Packages | `pkg_` | `pkg_voltswap_config`, `pkg_voltswap_ops` |
| Private Package Helpers | `priv_` | `priv_assert_station_active`, `priv_format_currency_rwf` |
| Explicit Cursors | `cur_` | `cur_station_swaps`, `cur_surplus_batteries` |
| User Exceptions | `e_` | `e_invalid_soc`, `e_same_station` |
| `IN` Parameters | `p_` | `p_station_id`, `p_returned_soc` |
| `OUT` Parameters | `p_out_` | `p_out_swap_id`, `p_out_fee_rwf` |
| `IN OUT` Parameters | `p_io_` | `p_io_customer_tier`, `p_io_target_status` |
| Local Variables | `v_` | `v_net_energy_kwh`, `v_cust_status` |
| Constants | `c_` | `c_base_rate_rwf`, `c_min_release_soc` |
| Record / Collection Types | `t_` | `t_station_summary_rec`, `t_bat_id_list` |
| Savepoints | `sp_` | `sp_before_swap`, `sp_before_rebalance` |

**Why a convention matters:** Consistent prefixes eliminate SQL column-vs-variable name shadowing bugs (e.g., `WHERE station_id = p_station_id` never collides with column `station_id`), communicate parameter direction (`IN` vs `OUT` vs `IN OUT`) at call sites, and make code immediately readable for reviewers and examiners.
