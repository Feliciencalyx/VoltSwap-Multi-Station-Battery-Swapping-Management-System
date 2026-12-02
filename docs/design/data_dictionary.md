# Phase IV Comprehensive Data Dictionary & Relational Design Justification

**Course:** INSY 8311 – Database Development with PL/SQL  
**Instructor:** Eric Maniraguha  
**Academic Year:** 2026–2027 (Semester I), Group B  
**Student Name:** NSHIMYUMUKIZA Felicien  
**Student ID:** 20251SEN197  
**Project Name:** VoltSwap Multi-Station Electric Car Battery Swapping Management System  

---

## Part A: Table Justifications & 3NF Normalization

### 1. `STATIONS`
* **Purpose:** Represents the 34 physical commercial drive-in electric car battery swapping stations deployed across metropolitan districts.
* **Normalization (3NF):** Stores static attributes unique to physical stations (hub location, active drive-in bays, distance to central logistics depot, composite vulnerability score). Isolated from daily operational logs to eliminate redundant storage of station metadata across 3,128 observation dates.
* **Keys:** Natural surrogate key `station_id` (`VARCHAR2(20)`) using canonical industry codes (`BS007`..`BS290`). `station_code` must be unique to prevent duplicate hardware station registrations.

### 2. `BATTERY_MODELS`
* **Purpose:** Catalog of standardized high-voltage automotive electric vehicle battery specifications.
* **Normalization (3NF):** Deconstructs battery engineering parameters (`capacity_kwh`, `nominal_voltage`, `rated_cycles`) from individual physical battery hardware units, eliminating transitive dependencies where battery capacity depended on model rather than the serial number.
* **Keys:** Surrogate key `model_id` (`MOD_01`, `MOD_02`, `MOD_03`). `model_name` must be unique.

### 3. `CUSTOMERS`
* **Purpose:** Registered electric car owners, commercial EV taxi operators, and corporate fleet managers authorized to swap batteries.
* **Normalization (3NF):** Stores customer biographical, contact, and vehicle data. Eliminates partial dependencies by separating customer identities from transactional swap events.
* **Keys:** Surrogate key `customer_id` (`CUST_1001`..`CUST_1040`). `customer_phone` and `vehicle_plate` must be strictly unique to avoid identity fraud and duplicate vehicle registrations.

### 4. `BATTERIES`
* **Purpose:** Individual physical automotive high-voltage battery packs (40 kWh, 60 kWh, 85 kWh) circulating across stations or installed in electric cars.
* **Normalization (3NF):** Holds pack-specific hardware state (serial number, current SoC%, health status, cumulative swap cycles). Links to `BATTERY_MODELS` via foreign key and currently assigned station in `STATIONS`.
* **Keys:** Surrogate key `battery_id` (`BAT_0001`..`BAT_0100`). `serial_number` is a physical barcode that must be unique.

### 5. `STATION_DAILY_METRICS`
* **Purpose:** Empirical daily telemetry holding 3,128 station-day observations across 92 consecutive calendar days from the EMBSCS dataset.
* **Normalization (3NF):** Unpivots the 34-column wide denormalized raw matrix (`PI_1`, `PI_2`, `PI_3`) into 1NF atomic rows, isolating daily throughput, unique batteries, and customer counts. Eliminates partial dependencies on station location.
* **Keys:** Surrogate primary key `metric_id` (`NUMBER`). Composite unique constraint on `(station_id, operation_date)` ensures exactly one aggregate observation per station per day.

### 6. `STATION_DISRUPTIONS`
* **Purpose:** Tracks operational grid outages, equipment downtime, and disruption events per station recorded in the `VEF1` empirical series.
* **Normalization (3NF):** Isolates downtime incidents into a child table linked to `STATIONS`, preventing repeating disruption columns inside station profiles.
* **Keys:** Surrogate primary key `disruption_id` (`NUMBER`).

### 7. `SWAP_TRANSACTIONS`
* **Purpose:** Core transactional entity logging the physical drive-in battery exchange event for an electric car.
* **Normalization (3NF):** Records incoming depleted pack, outgoing fully charged pack, timestamps, net energy dispensed in kWh, and attending bay operator. Decouples financial receipts into `PAYMENTS` and quality checks into `BATTERY_INSPECTIONS`.
* **Keys:** Transactional key `swap_id` (`SWP_2023_00001`..).

### 8. `PAYMENTS`
* **Purpose:** Financial settlement ledger capturing billing receipts for energy replenished.
* **Normalization (3NF):** Isolates financial settlement method, status, amount in RWF, and receipt timestamps from physical swap mechanics.
* **Keys:** Surrogate primary key `payment_id` (`PAY_2023_00001`..). Unique foreign key `swap_id` enforces a $1:1$ relationship between a swap event and its settlement.

### 9. `BATTERY_INSPECTIONS`
* **Purpose:** Quality-control bench diagnostic log tracking thermal safety, high-voltage insulation, and cell degradation for returned automotive battery packs.
* **Normalization (3NF):** Multi-test history entity allowing a single automotive pack to undergo multiple safety checks over its operational lifespan ($1:N$).
* **Keys:** Surrogate primary key `inspection_id` (`INSP_2023_00001`..).

---

## Part B: Column-by-Column Data Dictionary

### Table 1: `STATIONS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `station_id` | `VARCHAR2(20)` | No | `pk_stations` | Primary key: Canonical station code (`BS007`..`BS290`) identifying physical hub. |
| `station_code` | `VARCHAR2(20)` | No | `uq_stations_code` | Unique telemetry code matching EMBSCS station hardware identifiers. |
| `station_name` | `VARCHAR2(100)` | No | `NOT NULL` | Descriptive commercial name of the drive-in swapping hub. |
| `district` | `VARCHAR2(50)` | No | `ck_stations_district` | Administrative district; restricted to Kigali sectors (`Nyarugenge`, `Gasabo`, `Kicukiro`). |
| `total_bays` | `NUMBER(3)` | No | `ck_stations_total_bays`, `DEFAULT 8` | Active automated drive-in swap compartments; must be positive (> 0). |
| `distance_to_hub_m` | `NUMBER(8)` | No | `ck_stations_distance`, `DEFAULT 0` | Road distance in meters to central depot from `VDF8`; non-negative ($\ge 0$). |
| `vulnerability_score` | `NUMBER(5,3)` | No | `ck_stations_vuln`, `DEFAULT 0.500` | Composite vulnerability score from `Table D.1`; bounded between $0.000$ and $5.000$ (empirical values reach $1.574$). |
| `station_status` | `VARCHAR2(20)` | No | `ck_stations_status`, `DEFAULT 'ACTIVE'` | Operational status; restricted to (`ACTIVE`, `DISRUPTED`, `MAINTENANCE`, `OFFLINE`). |

### Table 2: `BATTERY_MODELS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `model_id` | `VARCHAR2(20)` | No | `pk_battery_models` | Primary key: Unique code classifying EV battery specification model. |
| `model_name` | `VARCHAR2(50)` | No | `uq_battery_models_name` | Commercial designation (`VoltCar-40kWh`, `VoltCar-60kWh`, `VoltCar-85kWh`). |
| `capacity_kwh` | `NUMBER(4,2)` | No | `ck_battery_models_capacity` | Total rated energy storage capacity; must be strictly positive (> 0). |
| `nominal_voltage` | `VARCHAR2(10)` | No | `NOT NULL` | Operating electrical voltage rating (`400V`, `800V`). |
| `rated_cycles` | `NUMBER(5)` | No | `ck_battery_models_cycles`, `DEFAULT 1500` | Manufacturer certified charge/discharge cycle life; must be positive (> 0). |

### Table 3: `CUSTOMERS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `customer_id` | `VARCHAR2(20)` | No | `pk_customers` | Primary key: Unique account identifier for electric car owners and fleet drivers. |
| `customer_name` | `VARCHAR2(100)` | No | `NOT NULL` | Full legal name or commercial taxi fleet entity name. |
| `customer_phone` | `VARCHAR2(25)` | No | `uq_customers_phone` | Masked Rwandan telephone contact; unique to prevent duplicate accounts. |
| `vehicle_plate` | `VARCHAR2(20)` | No | `uq_customers_plate` | Vehicle registration plate; unique to guarantee one active car per profile. |
| `registration_date` | `DATE` | No | `DEFAULT SYSDATE` | Calendar date customer joined VoltSwap network; automatically defaults to system date. |
| `account_status` | `VARCHAR2(20)` | No | `ck_customers_status`, `DEFAULT 'ACTIVE'` | Standing; restricted to (`ACTIVE`, `SUSPENDED`, `FLAGGED`). |

### Table 4: `BATTERIES`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `battery_id` | `VARCHAR2(20)` | No | `pk_batteries` | Primary key: Unique hardware identifier for physical automotive pack. |
| `serial_number` | `VARCHAR2(30)` | No | `uq_batteries_serial` | Manufacturer barcode serial engraved on pack casing; strictly unique. |
| `model_id` | `VARCHAR2(20)` | No | `fk_batteries_models` | Foreign key referencing `BATTERY_MODELS(model_id)` with `NO ACTION`. |
| `current_station_id` | `VARCHAR2(20)` | Yes | `fk_batteries_stations` | Foreign key referencing `STATIONS(station_id)` with `ON DELETE SET NULL`. |
| `current_soc_pct` | `NUMBER(3)` | No | `ck_batteries_soc`, `DEFAULT 100` | Real-time State of Charge percentage; bounded between 0 and 100. |
| `health_status` | `VARCHAR2(25)` | No | `ck_batteries_status`, `DEFAULT 'CHARGED'` | Restricted to (`CHARGED`, `CHARGING`, `IN_USE`, `PENDING_INSPECTION`, `MAINTENANCE`, `RETIRED`). |
| `total_swaps` | `NUMBER(6)` | No | `ck_batteries_swaps`, `DEFAULT 0` | Cumulative lifetime swap cycles executed; must be non-negative ($\ge 0$). |

### Table 5: `STATION_DAILY_METRICS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `metric_id` | `NUMBER` | No | `pk_daily_metrics` | Primary key: Surrogate sequence number for daily observation record. |
| `station_id` | `VARCHAR2(20)` | No | `fk_daily_metrics_stations` | Foreign key referencing `STATIONS(station_id)` with `ON DELETE CASCADE`. |
| `operation_date` | `DATE` | No | `NOT NULL` | Calendar date of aggregate telemetry (October 1 – December 31, 2023). |
| `swap_throughput` | `NUMBER(5)` | No | `ck_daily_metrics_throughput` | Total swaps completed in 24-hr period; must be non-negative ($\ge 0$). |
| `unique_batteries_swapped`| `NUMBER(5)` | No | `ck_daily_metrics_batteries` | Distinct physical packs exchanged; must be non-negative ($\ge 0$). |
| `customers_served` | `NUMBER(5)` | No | `ck_daily_metrics_customers` | Distinct EV drivers served on date; must be non-negative ($\ge 0$). |
| `avg_swap_time_min` | `NUMBER(4,2)` | No | `ck_daily_metrics_time`, `DEFAULT 1.35` | Mean swap duration in minutes from `VDF4`; must be positive (> 0). |
| `avg_soc_pct` | `NUMBER(4,1)` | No | `ck_daily_metrics_soc`, `DEFAULT 14.5` | Mean incoming battery SoC from `VDF1`; bounded between 0 and 100. |

### Table 6: `STATION_DISRUPTIONS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `disruption_id` | `NUMBER` | No | `pk_disruptions` | Primary key: Surrogate sequence number for outage log. |
| `station_id` | `VARCHAR2(20)` | No | `fk_disruptions_stations` | Foreign key referencing `STATIONS(station_id)` with `ON DELETE CASCADE`. |
| `month_recorded` | `VARCHAR2(10)` | No | `NOT NULL` | Year and month of disruption observation (`2023-10`, `2023-11`, `2023-12`). |
| `outage_count` | `NUMBER(4)` | No | `ck_disruptions_count` | Cumulative recorded outage/disruption events from `VEF1`; non-negative ($\ge 0$). |
| `remarks` | `VARCHAR2(255)` | Yes | — | Technical description of operational disturbance or grid failure. |

### Table 7: `SWAP_TRANSACTIONS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `swap_id` | `VARCHAR2(25)` | No | `pk_swap_transactions` | Primary key: Unique alphanumeric transaction tracking code. |
| `customer_id` | `VARCHAR2(20)` | No | `fk_swaps_customers` | Foreign key referencing `CUSTOMERS(customer_id)` with `NO ACTION`. |
| `station_id` | `VARCHAR2(20)` | No | `fk_swaps_stations` | Foreign key referencing `STATIONS(station_id)` with `NO ACTION`. |
| `battery_in_id` | `VARCHAR2(20)` | No | `fk_swaps_batin` | Foreign key referencing returned pack `BATTERIES(battery_id)` with `NO ACTION`. |
| `battery_out_id` | `VARCHAR2(20)` | No | `fk_swaps_batout` | Foreign key referencing released pack `BATTERIES(battery_id)` with `NO ACTION`. |
| `returned_soc_pct` | `NUMBER(3)` | No | `ck_swaps_soc_in` | Incoming pack charge level; bounded between 0 and 100. |
| `issued_soc_pct` | `NUMBER(3)` | No | `ck_swaps_soc_out` | Outgoing pack charge level; bounded between 0 and 100 (must be $\ge 90\%$). |
| `energy_consumed_kwh`| `NUMBER(6,2)` | No | `ck_swaps_energy` | Net replenished energy ($SoC_{out} - SoC_{in}$)% $\times$ capacity; non-negative ($\ge 0$). |
| `swap_time` | `TIMESTAMP` | No | `DEFAULT SYSTIMESTAMP` | Date and time drive-in swap executed in bay. |
| `attendant_name` | `VARCHAR2(100)` | No | `NOT NULL` | Identifier of bay operator/attendant on duty. |

### Table 8: `PAYMENTS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `payment_id` | `VARCHAR2(25)` | No | `pk_payments` | Primary key: Unique payment ledger transaction reference. |
| `swap_id` | `VARCHAR2(25)` | No | `fk_payments_swaps`, `uq_payments_swap_id` | Foreign key referencing `SWAP_TRANSACTIONS(swap_id)` with `ON DELETE CASCADE`. |
| `amount_rwf` | `NUMBER(10,2)` | No | `ck_payments_amount` | Billed energy fee in Rwandan Francs; must be non-negative ($\ge 0$). |
| `payment_method` | `VARCHAR2(20)` | No | `ck_payments_method` | Channel; restricted to (`MTN_MOMO`, `AIRTEL_MONEY`, `CARD`, `CASH`). |
| `payment_status` | `VARCHAR2(20)` | No | `ck_payments_status`, `DEFAULT 'COMPLETED'` | Restricted to (`COMPLETED`, `PENDING`, `FAILED`, `REFUNDED`). |
| `payment_time` | `TIMESTAMP` | No | `DEFAULT SYSTIMESTAMP` | Date and time payment settled. |

### Table 9: `BATTERY_INSPECTIONS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `inspection_id` | `VARCHAR2(25)` | No | `pk_battery_inspections`| Primary key: Unique safety audit report code. |
| `battery_id` | `VARCHAR2(20)` | No | `fk_inspections_batteries`| Foreign key referencing `BATTERIES(battery_id)` with `ON DELETE CASCADE`. |
| `inspector_name` | `VARCHAR2(100)` | No | `NOT NULL` | Name of certified high-voltage technician conducting bench test. |
| `inspection_date` | `TIMESTAMP` | No | `DEFAULT SYSTIMESTAMP` | Date and time diagnostic inspection performed. |
| `physical_result` | `VARCHAR2(30)` | No | `ck_inspections_result` | Verdict; restricted to (`PASSED`, `MINOR_SCRATCH`, `VOLTAGE_NORMAL`, `TERMINAL_WEAR`, `FLAGGED_TEST`, `FAILED_DEGRADED`). |
| `remarks` | `VARCHAR2(255)` | No | `DEFAULT 'Standard inspection passed - no remarks recorded'` | Detailed bench remarks or defect observations. |

---

## Part C: Referential Actions & Foreign Key Decisions (Task 4)

### 1. Oracle Referential Action Support

| Rule | Oracle Support | What Happens When the Parent Changes | When and Why to Apply It |
|:---|:---:|:---|:---|
| **`ON DELETE CASCADE`** | **Supported** | All associated child rows referencing the deleted parent are automatically deleted from the child table. | Apply to strictly dependent child entities that have no independent business existence without their parent (e.g. daily metric logs of a deleted test station, or payment receipts of a deleted swap transaction). |
| **`ON DELETE SET NULL`** | **Supported** *(FK column must be nullable)* | The child row's foreign key column is updated to `NULL`, but the child record remains intact. | Apply when child objects can exist independently of the specific parent (e.g. when an electric car battery continues to exist in transport or storage after its assigned station is decommissioned). |
| **`NO ACTION / RESTRICT`** | **Supported** *(Default in Oracle; no clause written)* | Oracle rejects the deletion of the parent row with error `ORA-02292: integrity constraint violated - child record found`. | Apply to critical transactional and financial history where data integrity must be permanently preserved (e.g. historical swap transactions referencing customers or stations). |
| **`ON UPDATE CASCADE`** | **Not Supported in Oracle** *(Available in MySQL/PostgreSQL)* | In other engines, changing the parent primary key automatically updates all child foreign keys. | **Oracle Solution:** Oracle does not support `ON UPDATE CASCADE`. Primary keys in Oracle should be immutable surrogate keys. When a key must be updated, it is handled via PL/SQL using deferred constraints (`SET CONSTRAINTS ALL DEFERRED`), updating the child rows in a single atomic transaction before committing, or using temporary staging tables. |

### 2. Foreign-Key Decision Table for VoltSwap

| Foreign Key Name | Child Table | Parent Table | Rule Chosen | Why This Rule Was Chosen |
|:---|:---|:---|:---:|:---|
| `fk_daily_metrics_stations` | `STATION_DAILY_METRICS` | `STATIONS` | **`ON DELETE CASCADE`** | Daily telemetry has no meaning if a test/temporary station record is purged. |
| `fk_disruptions_stations` | `STATION_DISRUPTIONS` | `STATIONS` | **`ON DELETE CASCADE`** | Disruption incident history is completely owned by the physical station hub. |
| `fk_payments_swaps` | `PAYMENTS` | `SWAP_TRANSACTIONS` | **`ON DELETE CASCADE`** | A payment record cannot exist without its parent swap transaction. |
| `fk_inspections_batteries` | `BATTERY_INSPECTIONS` | `BATTERIES` | **`ON DELETE CASCADE`** | Inspection records pertain exclusively to a specific physical pack; if purged, logs follow. |
| `fk_batteries_stations` | `BATTERIES` | `STATIONS` | **`ON DELETE SET NULL`** | If a station is decommissioned, physical car battery packs are not destroyed; their location becomes `NULL` (in transit or warehouse depot). |
| `fk_batteries_models` | `BATTERIES` | `BATTERY_MODELS` | **`NO ACTION`** | A battery model specification cannot be deleted if active physical automotive packs still reference it. |
| `fk_swaps_customers` | `SWAP_TRANSACTIONS` | `CUSTOMERS` | **`NO ACTION`** | Customer records cannot be deleted if historical car swap transactions exist; transaction history must be preserved for tax and legal audits. |
| `fk_swaps_stations` | `SWAP_TRANSACTIONS` | `STATIONS` | **`NO ACTION`** | Stations cannot be deleted while historical swap transactions exist at that location. |
| `fk_swaps_batin` | `SWAP_TRANSACTIONS` | `BATTERIES` | **`NO ACTION`** | Returned battery cannot be deleted if it forms part of an official exchange transaction record. |
| `fk_swaps_batout` | `SWAP_TRANSACTIONS` | `BATTERIES` | **`NO ACTION`** | Issued battery cannot be deleted if it forms part of an official exchange transaction record. |
