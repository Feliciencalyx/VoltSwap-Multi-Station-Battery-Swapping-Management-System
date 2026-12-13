# Database Normalization: VoltSwap Operational Model to Third Normal Form (3NF)

**Course:** INSY 8311 – Database Development with PL/SQL  
**Student:** NSHIMYUMUKIZA Felicien (ID: 20251SEN197)  
**Project:** VoltSwap Multi-Station Battery Swapping Management System  

---

## 1. Normalization Strategy & Theoretical Framework

The primary objective of relational normalization is to eliminate update, insertion, and deletion anomalies while eliminating data redundancy. Starting from the denormalized demonstration transaction file `data/raw/raw_battery_swaps.csv`, we progress systematically through **UNF $\rightarrow$ 1NF $\rightarrow$ 2NF $\rightarrow$ 3NF**.

---

## 2. Step 1: Un-Normalized Form (UNF)

In UNF, the raw CSV stores one demonstration swap per row with repeated driver, vehicle, station, battery model, returned and issued pack, payment, and inspection attributes. These rows are synthetic project fixtures, not observed car-swap transactions. The station-day example below abbreviates a hypothetical wide layout for the current 600-station demo; the ellipsis represents the omitted station columns. The values are illustrative generated fixtures from the 2026-08 to 2026-10 telemetry period; 150 operational swap examples in the Oracle staging scripts retain generated 2023-10 transaction timestamps.

### Generated Telemetry Fixture Example (UNF - Wide Format):

| datetukar | KGL_001 | KGL_002 | KGL_003 | KGL_004 | KGL_005 | KGL_006 | KGL_007 | ... | KGL_600 |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| 2026-08-01 | 15 | 22 | 29 | 11 | 14 | 17 | 20 | ... | 30 |
| 2026-08-02 | 18 | 25 | 32 | 14 | 17 | 20 | 23 | ... | 8 |
| 2026-08-03 | 21 | 28 | 10 | 17 | 20 | 23 | 26 | ... | 11 |

*Problem:* Adding a new station requires altering the schema (adding a column), and querying multi-station aggregations is difficult.

---

## 3. Step 2: First Normal Form (1NF)

### Transformation Rule
* Eliminate repeating groups across columns by unpivoting (melting) the 600 station columns in a hypothetical wide version of the current demo into atomic, normalized rows.
* Ensure every attribute holds a single atomic scalar value.
* Establish a Composite Primary Key: `(station_id, operation_date)`.

> **Dependency Removed in 1NF:**  
> *Removed repeating groups across station columns by unpivoting daily telemetry into atomic rows identified by composite key `(station_id, operation_date)`.*

### Generated Telemetry Fixture Example (1NF):

| station_id | operation_date | swap_throughput | unique_batteries | customers_served | total_bays | distance_m | vuln_score |
|:---|:---|:---:|:---:|:---:|:---:|:---:|:---:|
| KGL_001 | 2026-08-01 | 15 | 12 | 9 | 7 | 1093 | 0.370 |
| KGL_002 | 2026-08-01 | 22 | 17 | 12 | 8 | 1686 | 0.540 |
| KGL_003 | 2026-08-01 | 29 | 22 | 15 | 9 | 2279 | 0.710 |
| KGL_001 | 2026-08-02 | 18 | 14 | 11 | 7 | 1093 | 0.370 |
| KGL_002 | 2026-08-02 | 25 | 19 | 14 | 8 | 1686 | 0.540 |

---

## 4. Step 3: Second Normal Form (2NF)

### Transformation Rule
* Satisfy all 1NF conditions.
* Remove **partial functional dependencies**: attributes that depend only on `station_id` (and not on `operation_date`) are separated into the parent entity `STATIONS`.
  * `station_id` $\rightarrow$ `total_bays`, `distance_m`, `vuln_score`, `district`, `station_name`.
  * `(station_id, operation_date)` $\rightarrow$ `swap_throughput`, `unique_batteries`, `customers_served`, `avg_swap_time`, `avg_soc`.

> **Dependency Removed in 2NF:**  
> *Removed partial functional dependencies where station physical specifications and vulnerability ratings depended solely on `station_id` rather than the composite station-day key.*

### Generated Fixture Examples (2NF Relations):

#### Relation 1: `STATIONS`
| station_id | station_code | total_bays | distance_to_hub_m | vulnerability_score | district |
|:---|:---|:---:|:---:|:---:|:---|
| KGL_001 | KGL-001 | 7 | 1093 | 0.370 | Nyarugenge |
| KGL_002 | KGL-002 | 8 | 1686 | 0.540 | Gasabo |
| KGL_003 | KGL-003 | 9 | 2279 | 0.710 | Kicukiro |

#### Relation 2: `STATION_DAILY_METRICS`
| station_id (FK) | operation_date | swap_throughput | unique_batteries_swapped | customers_served |
|:---|:---|:---:|:---:|:---:|
| KGL_001 | 2026-08-01 | 15 | 12 | 9 |
| KGL_002 | 2026-08-01 | 22 | 17 | 12 |
| KGL_003 | 2026-08-01 | 29 | 22 | 15 |

---

## 5. Step 4: Third Normal Form (3NF)

### Transformation Rule
* Satisfy all 2NF conditions.
* Remove **transitive functional dependencies**: non-key attributes depending on other non-key attributes ($X \rightarrow Y \rightarrow Z$) are isolated into independent relational tables:
  * In `BATTERIES`: Model attributes (`capacity_kwh`, `nominal_voltage`, `rated_cycles`) depend on `model_id`, not on physical `battery_id`. Moved to `BATTERY_MODELS`.
  * In `STATIONS`: Operational disruption incidents recorded across months (generated outage fixture) constitute an independent event lifecycle. Moved to `STATION_DISRUPTIONS`.
  * In `SWAP_TRANSACTIONS`: Financial receipts and payment methods depend on the payment event. Moved to `PAYMENTS`.
  * In `SWAP_TRANSACTIONS`: Quality test results depend on the physical inspection event. Moved to `BATTERY_INSPECTIONS`.

> **Dependency Removed in 3NF:**  
> *Removed transitive dependencies where station outage logs, battery model engineering specifications, and financial settlement records depended on intermediate non-key attributes.*

---

## 6. Final 3NF Relations with Generated Fixture Examples

### Table 1: `STATIONS` (600 Generated Rwanda Demonstration Stations)
*Primary Key: `station_id`*

| station_id | station_code | station_name | district | total_bays | distance_to_hub_m | vulnerability_score | status |
|:---|:---|:---|:---|:---:|:---:|:---:|:---|
| KGL_001 | KGL-001 | VoltSwap Kigali Demo Hub 01 | Nyarugenge | 7 | 1093 | 0.370 | ACTIVE |
| KGL_002 | KGL-002 | VoltSwap Kigali Demo Hub 02 | Gasabo | 8 | 1686 | 0.540 | ACTIVE |
| KGL_003 | KGL-003 | VoltSwap Kigali Demo Hub 03 | Kicukiro | 9 | 2279 | 0.710 | ACTIVE |
| KGL_004 | KGL-004 | VoltSwap Kigali Demo Hub 04 | Nyarugenge | 10 | 2872 | 0.880 | ACTIVE |

---

### Table 2: `STATION_DAILY_METRICS` (3,128 Generated Fixture Rows)
*Primary Key: `metric_id` | Foreign Key: `station_id` $\rightarrow$ `STATIONS`*

| metric_id | station_id | operation_date | swap_throughput | unique_batteries_swapped | customers_served | avg_swap_time_min | avg_soc_pct |
|:---:|:---|:---|:---:|:---:|:---:|:---:|:---:|
| 1 | KGL_001 | 2026-08-01 | 15 | 12 | 9 | 2.21 | 14 |
| 2 | KGL_002 | 2026-08-01 | 22 | 17 | 12 | 2.22 | 16 |
| 3 | KGL_003 | 2026-08-01 | 29 | 22 | 15 | 2.23 | 18 |
| 4 | KGL_004 | 2026-08-01 | 11 | 27 | 18 | 2.24 | 20 |

---

### Table 3: `STATION_DISRUPTIONS` (Generated demonstration outage rows)
*Primary Key: `disruption_id` | Foreign Key: `station_id` $\rightarrow$ `STATIONS`*

| disruption_id | station_id | month_recorded | outage_count | remarks |
|:---:|:---|:---|:---:|:---|
| 4 | KGL_004 | 2026-09 | 1 | Generated VoltSwap demonstration outage record |
| 8 | KGL_010 | 2026-09 | 2 | Generated VoltSwap demonstration outage record |
| 12 | KGL_011 | 2026-09 | 1 | Generated VoltSwap demonstration outage record |


---

### Table 4: `BATTERY_MODELS`
*Primary Key: `model_id`*

| model_id | model_name | capacity_kwh | nominal_voltage | rated_cycles |
|:---|:---|:---:|:---|:---:|
| MOD_01 | VoltCar-40kWh | 40 | 400V | 1500 |
| MOD_02 | VoltCar-60kWh | 60 | 400V | 2000 |
| MOD_03 | VoltCar-85kWh | 85 | 800V | 2200 |

---

### Table 5: `BATTERIES`
*Primary Key: `battery_id` | Foreign Keys: `model_id`, `current_station_id`*

| battery_id | serial_number | model_id | current_station_id | current_soc_pct | health_status | total_swaps |
|:---|:---|:---|:---|:---:|:---|:---:|
| BAT_0001 | BAT-0001 | MOD_01 | KGL_001 | 95 | CHARGED | 12 |
| BAT_0002 | BAT-0002 | MOD_01 | KGL_002 | 95 | CHARGED | 12 |
| BAT_0003 | BAT-0003 | MOD_01 | KGL_003 | 15 | PENDING_INSPECTION | 12 |

---

### Table 6: `CUSTOMERS`
*Primary Key: `customer_id`*

| customer_id | customer_name | customer_phone | vehicle_plate | registration_date | account_status |
|:---|:---|:---|:---|:---|:---|
| CUST_1001 | Customer_1001 | +250788000001 | RAB 101C | 2023-09-01 | ACTIVE |
| CUST_1002 | Customer_1002 | +250788000002 | RAB 102K | 2023-09-01 | ACTIVE |
| CUST_1003 | Customer_1003 | +250788000003 | RAC 103K | 2023-09-01 | ACTIVE |

---

### Table 7: `SWAP_TRANSACTIONS`
*Primary Key: `swap_id` | Foreign Keys: `customer_id`, `station_id`, `battery_in_id`, `battery_out_id`*

| swap_id | customer_id | station_id | battery_in_id | battery_out_id | energy_kwh | swap_time | attendant_name |
|:---|:---|:---|:---|:---|:---:|:---|:---|
| SWP_10001 | CUST_1001 | KGL_001 | BAT_0003 | BAT_0001 | 2.56 | 2023-10-01 08:30:00 | Attendant_KGL_001 |
| SWP_10002 | CUST_1002 | KGL_002 | BAT_0006 | BAT_0002 | 2.68 | 2023-10-01 09:15:00 | Attendant_KGL_002 |
