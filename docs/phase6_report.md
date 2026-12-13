# Phase VI — Advanced Programming, Auditing & Security Report

**Course:** INSY 8311 – Database Development with PL/SQL  
**Instructor:** Eric Maniraguha  
**Academic Year:** 2026–2027 (Semester I) | **Group:** Group B  
**Student Name:** NSHIMYUMUKIZA Felicien  
**Student ID:** 20251SEN197  
**Project Name:** VoltSwap Multi-Station Electric Car Battery Swapping Management System  
**Target PDB:** `B_197_FELICIEN_VOLTSWAP_DB` (`FELICIEN_ADMIN`)  

---

## 1. Holidays: How does your function decide which holidays belong to "the upcoming month", and what happens at the end of a month or a year?

In `database/ddl/02_fn_check_dml_allowed.sql`, `fn_check_dml_allowed` determines the upcoming month window dynamically from `SYSDATE` using Oracle's calendar-safe date functions:

```sql
v_upcoming_start := TRUNC(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1), 'MM');
v_upcoming_end   := LAST_DAY(v_upcoming_start);
```

* **End-of-Month Safety:** Using `TRUNC(SYSDATE, 'MM')` resets the reference date to the 1st of the current month before calling `ADD_MONTHS(..., 1)`, avoiding day-of-month clamping pitfalls (e.g., January 31 -> February 28/29). `LAST_DAY` accurately handles 28-, 29- (leap year), 30-, and 31-day months.
* **End-of-Year Safety:** With the local regression run on `2026-12-07`, `ADD_MONTHS(DATE '2026-12-01', 1)` rolls over to `2027-01-01` (`v_upcoming_end = 2027-01-31`), matching `2027-01-01` (New Year's Day) and `2027-01-02` (Day After New Year's) in `HOLIDAYS`. Manually adding `+ 30` or `EXTRACT(MONTH) + 1` would fail at month 12 (`13` is invalid).

---

## 2. Triggers: Why did you need a compound trigger? What problem would you face if you used only simple triggers?

VoltSwap uses **simple row-level triggers** (`trg_guard_stations_dml`, `trg_guard_batteries_dml`, `trg_guard_payments_dml`) for master/reference tables and a **compound trigger** (`trg_compound_swaps_audit` in `database/ddl/03_simple_and_compound_triggers.sql`) on `SWAP_TRANSACTIONS`:

1. **Eliminating `ORA-04091` (Table Is Mutating):** In a simple `FOR EACH ROW` trigger on `SWAP_TRANSACTIONS`, querying `SWAP_TRANSACTIONS` (for example, checking multi-row batch volume or buffering affected swap IDs across a statement) raises `ORA-04091: table FELICIEN_ADMIN.SWAP_TRANSACTIONS is mutating`. The compound trigger safely gathers row IDs in `AFTER EACH ROW` into a collection (`g_affected_swaps`) and acts in `AFTER STATEMENT`.
2. **Statement-Level Efficiency:** Evaluating `fn_check_dml_allowed()` once inside `BEFORE STATEMENT` blocks forbidden weekday/holiday bulk DML immediately before any row is touched, instead of re-querying `HOLIDAYS` 150 times in a row-level loop.
3. **Consolidated Batch Auditing:** One summary `ALLOWED` entry is emitted in `AFTER STATEMENT` reporting the exact batch row count.

---

## 3. Auditing: When an action is denied, the change is cancelled. How do you make sure the denied attempt is still saved in the audit log?

`log_audit_event` (`database/ddl/01_holiday_and_audit_setup.sql`) is declared with **`PRAGMA AUTONOMOUS_TRANSACTION;`**:

* Before raising `RAISE_APPLICATION_ERROR(-20100..-20103, ...)`, the trigger calls `log_audit_event(..., p_action_result => 'DENIED')`.
* Because `log_audit_event` runs in an independent autonomous transaction, its `INSERT INTO AUDIT_LOG` + `COMMIT` persists permanently on disk **even after the outer triggering DML statement rolls back due to the exception**.
* The latest run in [`database/tests/phase6_test_results.md`](../database/tests/phase6_test_results.md) records the expected weekday/holiday `DENIED` cases, the weekend `ALLOWED` station and swap cases, and the certified-battery/payment-integrity denials. Autonomous audit rows remain after the test transaction rollback. The latest regression used a local SYSDBA connection scoped to the target PDB with `CURRENT_SCHEMA=FELICIEN_ADMIN`, so those new rows identify `SYS` as `DB_USER`; the separate [`database/tests/phase6_access_control_results.md`](../database/tests/phase6_access_control_results.md) records the least-privilege clerk check.

---

## 4. Performance: TKPROF Comparison of Two Traced Transactions

Both transactions were traced in Oracle PDB `B_197_FELICIEN_VOLTSWAP_DB` using `ALTER SESSION SET EVENTS '10046 trace name context forever, level 8'`, exported via `V$DIAG_TRACE_FILE_CONTENTS`, and formatted with `tkprof.exe sys=no`:

* **Transaction 1 (`docs/phase6_trace_tx1.md`):** Single EV car swap via `prc_process_battery_swap` (updating `SWAP_TRANSACTIONS`, `PAYMENTS`, and `BATTERIES` + firing simple and compound triggers).
* **Transaction 2 (`docs/phase6_trace_tx2.md`):** Bulk cycle synchronization (`pkg_voltswap_ops.batch_update_battery_cycles` using `BULK COLLECT` + `FORALL` across 100 battery packs) followed by a window-function `RANK()` aggregation across 3,128 generated station-day fixture rows.

| Metric (Recursive + Non-Recursive) | TX1: Single Swap + Triggers | TX2: Bulk `FORALL` + 3,128-Row Analytics | Observation |
|:---|---:|---:|:---|
| **Recursive Parse Count** | 67 (`0.02s`) | 27 (`0.01s`) | TX1 parses 2.5x more statements across trigger & lookup calls. |
| **Recursive Library Cache Misses (Parse)** | 34 | 8 | `FORALL` reuses one parsed cursor across 100 rows. |
| **Recursive Execute Count** | 158 (`0.06s`) | 327 (`0.06s`) | TX2 executes >2x DML calls in the exact same `0.06s` CPU/elapsed. |
| **Recursive Fetch Count / Query Gets** | 209 (`506` gets) | 127 (`195` gets) | TX1 fetches more dictionary/row checks across triggers. |
| **Non-Recursive Execute Consistent Gets** | 0 (`0.01s`) | 643 (`0.01s`) | TX2 scans 3,128 daily metrics cleanly in memory (`0` disk reads). |
| **Total Disk Reads** | 0 | 0 | 100% buffer cache hit ratio in both workloads. |

**Recommended Optimizations Based on TKPROF:**
1. Pin hot packages (`pkg_voltswap_config`, `pkg_voltswap_ops`, `pkg_voltswap_security`) in the shared pool with `DBMS_SHARED_POOL.KEEP` to drop TX1's 34 parse misses near zero.
2. Combine the outgoing battery `BATTERIES` and `BATTERY_MODELS` lookup inside `prc_process_battery_swap` into one `JOIN` query to cut recursive fetches.

---

## 5. Access Control: Who can do what in your database, and how did you enforce it?

* **`FELICIEN_ADMIN` (PDB Administrator):** Schema owner and DBA inside `b_197_felicien_voltswap_db`, subject to business-rule triggers on weekdays and holidays.
* **`VOLTSWAP_CLERK` (Least-Privilege Application/Kiosk Account):** Created in `database/ddl/04_security_roles_and_sqli_guard.sql` with **only** `CREATE SESSION` and `SELECT ON felicien_admin.vw_public_station_telemetry` (a `WITH READ ONLY` view).
* **Live Verification ([`database/tests/phase6_access_control_results.md`](../database/tests/phase6_access_control_results.md)):** The saved access-control capture is from the earlier 34-station setup. In the expanded demo, the telemetry view covers 600 stations. The clerk can query it and fails with `ORA-00942` when attempting `DELETE FROM felicien_admin.PAYMENTS` or `INSERT INTO felicien_admin.STATIONS`.

---

## 6. SQL Injection: Where could it happen, how did you test it, and how did you prevent it?

* **Risk Point:** Dynamic SQL lookups by vehicle license plate (`CUSTOMERS.vehicle_plate`) or station code if user input were concatenated into a string.
* **Test Proof ([`database/tests/phase6_test_results.md`](../database/tests/phase6_test_results.md)):**
  * Vulnerable pattern (`prc_demo_vulnerable_lookup`): Passing `'X'' OR ''1''=''1'` broke out of the string literal and leaked **41 rows** (entire table).
  * Secure pattern (`prc_safe_customer_lookup`): Uses bind variable `EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM CUSTOMERS WHERE UPPER(TRIM(vehicle_plate)) = :b_plate' INTO p_out_matches USING UPPER(TRIM(p_plate_input))`. Passing the exact same payload returned **`0` rows** (injection treated strictly as literal data).

---

## 7. Testing: How did you test weekend and holiday behavior on a normal weekday?

The latest local regression ran on Monday, `2026-12-07`. Rather than changing the OS clock, `pkg_voltswap_security` provides `set_test_date(p_date)` / `clear_test_date` (`g_simulated_date`), evaluated by `fn_check_dml_allowed`:
1. **Weekday (`SYSDATE = 2026-12-07` Monday):** `INSERT`, `UPDATE`, `DELETE` all blocked with `ORA-20101` / `ORA-20102` / `ORA-20100` and logged `DENIED`.
2. **Simulated Weekend (`2026-12-05` Saturday, non-holiday):** `INSERT` into `STATIONS` (`KGL_TEST_998`) and `SWAP_TRANSACTIONS` (`SWP_WKND_01`) succeeded and logged `ALLOWED`, then rolled back cleanly.
3. **Simulated Upcoming-Month Holiday (`2027-01-02` Saturday, stored in `HOLIDAYS`):** Blocked with `ORA-20101` (`DENIED`), proving public holidays override weekend windows.

---

## 8. Feedback on Phase VI

* **What worked well:** Autonomous logging via `PRAGMA AUTONOMOUS_TRANSACTION` preserved every `DENIED` audit trail cleanly even across exceptions and `ROLLBACK`, and `V$DIAG_TRACE_FILE_CONTENTS` allowed clean extraction of trace files on Windows for `tkprof.exe`.
* **What was challenging:** Oracle Windows trace directory permissions restrict direct OS read access for non-elevated users, requiring SQL-level extraction via `V$DIAG_TRACE_FILE_CONTENTS` before formatting with `tkprof.exe`.
* **Future improvement:** Add `DBMS_SCHEDULER` automated jobs to refresh annual Rwandan holiday calendars and email security digest alerts on repeated `CRITICAL` / `VIOLATION` audit events.
