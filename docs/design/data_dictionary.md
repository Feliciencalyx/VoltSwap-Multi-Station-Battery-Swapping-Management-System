# Phase IV Comprehensive Data Dictionary & Relational Design Justification

**Course:** INSY 8311 – Database Development with PL/SQL  
**Instructor:** Eric Maniraguha  
**Academic Year:** 2026–2027 (Semester I), Group B  
**Student Name:** NSHIMYUMUKIZA Felicien  
**Student ID:** 20251SEN197  
**Project Name:** VoltSwap Multi-Station Electric Car Battery Swapping Management System  

---

## Part A: Table Justifications & 3NF Normalization

### 1. `COUNTRIES`
* **Purpose:** Stores the country code, name, currency code, and phone dialing code used to describe station locations. Rwanda and five neighboring countries are listed; only Rwanda currently has stations.
* **Normalization (3NF):** Country details are stored once and referenced by stations through `country_code`.
* **Keys:** Primary key `country_code` (`CHAR(2)`, ISO-style uppercase code).

### 2. `STATIONS`
* **Purpose:** Represents 600 generated demonstration battery swap stations across Rwanda's 30 districts, with at least 20 modeled stations per district. These are fixtures, not verified real operating sites.
* **Normalization (3NF):** Stores station location (`country_code`, `admin_region`, `district`), swap space count, distance to depot, and example vulnerability score. Country details remain in `COUNTRIES`; daily records remain in `STATION_DAILY_METRICS`.
* **Keys:** Primary key `station_id` (`VARCHAR2(20)`). Existing IDs `KGL_001`..`KGL_034` remain for linked swaps; added records use `RW_035`..`RW_600`. Unique `station_code` values use `RW-001`..`RW-600`.

### 3. `BATTERY_MODELS`
* **Purpose:** Catalog of standardized high-voltage automotive electric vehicle battery specifications.
* **Normalization (3NF):** Deconstructs battery engineering parameters (`capacity_kwh`, `nominal_voltage`, `rated_cycles`) from individual physical battery hardware units, eliminating transitive dependencies where battery capacity depended on model rather than the serial number.
* **Keys:** Surrogate key `model_id` (`MOD_01`, `MOD_02`, `MOD_03`). `model_name` must be unique.

### 4. `CUSTOMERS`
* **Purpose:** Registered electric car owners, commercial EV taxi operators, and corporate fleet managers authorized to swap batteries.
* **Normalization (3NF):** Stores customer biographical, contact, and vehicle data. Eliminates partial dependencies by separating customer identities from transactional swap events.
* **Keys:** Surrogate key `customer_id` (`CUST_1001`..`CUST_1040`). `customer_phone` and `vehicle_plate` must be strictly unique to avoid identity fraud and duplicate vehicle registrations.

### 5. `BATTERIES`
* **Purpose:** Individual physical automotive high-voltage battery packs (40 kWh, 60 kWh, 85 kWh) circulating across stations or installed in electric cars.
* **Normalization (3NF):** Holds pack-specific hardware state (serial number, current SoC%, health status, cumulative swap cycles). Links to `BATTERY_MODELS` via foreign key and currently assigned station in `STATIONS`.
* **Keys:** Surrogate key `battery_id` (`BAT_0001`..`BAT_0100`). `serial_number` is a physical barcode that must be unique.

### 6. `STATION_DAILY_METRICS`
* **Purpose:** Generated demo metrics holding 55,200 station-day rows across 600 modeled stations and 92 dates. Values are project fixtures, not source observations.
* **Normalization (3NF):** Stores one atomic metric row for each station/date pair and keeps station attributes in `STATIONS`.
* **Keys:** Surrogate primary key `metric_id` (`NUMBER`). Composite unique constraint on `(station_id, operation_date)` ensures exactly one aggregate observation per station per day.

### 7. `STATION_DISRUPTIONS`
* **Purpose:** Tracks generated demonstration outage events per modeled station. These are generated project fixtures, not source observations.
* **Normalization (3NF):** Isolates downtime incidents into a child table linked to `STATIONS`, preventing repeating disruption columns inside station profiles.
* **Keys:** Surrogate primary key `disruption_id` (`NUMBER`).

### 8. `SWAP_TRANSACTIONS`
* **Purpose:** Core transactional entity logging the physical drive-in battery exchange event for an electric car.
* **Normalization (3NF):** Records incoming depleted pack, outgoing fully charged pack, timestamps, net energy dispensed in kWh, and attending bay operator. Decouples financial receipts into `PAYMENTS` and quality checks into `BATTERY_INSPECTIONS`.
* **Keys:** Transactional key `swap_id` (`SWP_2023_00001`..).

### 9. `PAYMENTS`
* **Purpose:** Financial settlement ledger capturing billing receipts for energy replenished.
* **Normalization (3NF):** Isolates financial settlement method, status, amount in RWF, and receipt timestamps from physical swap mechanics.
* **Keys:** Surrogate primary key `payment_id` (`PAY_2023_00001`..). Unique foreign key `swap_id` enforces a $1:1$ relationship between a swap event and its settlement.

### 10. `BATTERY_INSPECTIONS`
* **Purpose:** Quality-control bench diagnostic log tracking thermal safety, high-voltage insulation, and cell degradation for returned automotive battery packs.
* **Normalization (3NF):** Multi-test history entity allowing a single automotive pack to undergo multiple safety checks over its operational lifespan ($1:N$).
* **Keys:** Surrogate primary key `inspection_id` (`INSP_2023_00001`..).

---

## Part B: Column-by-Column Data Dictionary

### Table 1: `COUNTRIES`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `country_code` | `CHAR(2)` | No | `pk_countries`, `ck_countries_code` | Uppercase country code used by stations. |
| `country_name` | `VARCHAR2(80)` | No | `NOT NULL` | Country name for menus and reports. |
| `currency_code` | `CHAR(3)` | No | `NOT NULL` | Country's listed currency code. Current payment calculations and reports still use RWF. |
| `dialing_code` | `VARCHAR2(8)` | No | `NOT NULL` | International phone prefix, such as `+250` for Rwanda. |

### Table 2: `STATIONS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `station_id` | `VARCHAR2(20)` | No | `pk_stations` | Primary key. Original IDs `KGL_001`..`KGL_034` remain; added demo IDs use `RW_035`..`RW_600`. |
| `station_code` | `VARCHAR2(20)` | No | `uq_stations_code` | Unique station code (`RW-001`..`RW-600`). |
| `station_name` | `VARCHAR2(100)` | No | `NOT NULL` | Descriptive commercial name of the drive-in swapping hub. |
| `country_code` | `CHAR(2)` | No | `fk_stations_countries`, `DEFAULT 'RW'` | Country for this station; links to `COUNTRIES(country_code)`. |
| `admin_region` | `VARCHAR2(80)` | No | `DEFAULT 'Kigali City'` | Province or main region inside the country. |
| `district` | `VARCHAR2(50)` | No | `NOT NULL` | District or local area. District names are not limited to Kigali. |
| `total_bays` | `NUMBER(3)` | No | `ck_stations_total_bays`, `DEFAULT 8` | Number of battery swap spaces at the station; must be positive (> 0). |
| `distance_to_hub_m` | `NUMBER(8)` | No | `ck_stations_distance`, `DEFAULT 0` | Generated road-distance example in meters to the modeled central depot; non-negative ($\ge 0$). |
| `vulnerability_score` | `NUMBER(5,3)` | No | `ck_stations_vuln`, `DEFAULT 0.500` | Generated demonstration score, bounded between $0.000$ and $5.000$; not an observed risk measure. |
| `station_status` | `VARCHAR2(20)` | No | `ck_stations_status`, `DEFAULT 'ACTIVE'` | Operational status; restricted to (`ACTIVE`, `DISRUPTED`, `MAINTENANCE`, `OFFLINE`). |

### Table 3: `BATTERY_MODELS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `model_id` | `VARCHAR2(20)` | No | `pk_battery_models` | Primary key: Unique code classifying EV battery specification model. |
| `model_name` | `VARCHAR2(50)` | No | `uq_battery_models_name` | Commercial designation (`VoltCar-40kWh`, `VoltCar-60kWh`, `VoltCar-85kWh`). |
| `capacity_kwh` | `NUMBER(4,2)` | No | `ck_battery_models_capacity` | Total rated energy storage capacity; must be strictly positive (> 0). |
| `nominal_voltage` | `VARCHAR2(10)` | No | `NOT NULL` | Operating electrical voltage rating (`400V`, `800V`). |
| `rated_cycles` | `NUMBER(5)` | No | `ck_battery_models_cycles`, `DEFAULT 1500` | Manufacturer certified charge/discharge cycle life; must be positive (> 0). |

### Table 4: `CUSTOMERS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `customer_id` | `VARCHAR2(20)` | No | `pk_customers` | Primary key: Unique account identifier for electric car owners and fleet drivers. |
| `customer_name` | `VARCHAR2(100)` | No | `NOT NULL` | Full legal name or commercial taxi fleet entity name. |
| `customer_phone` | `VARCHAR2(25)` | No | `uq_customers_phone` | Masked Rwandan telephone contact; unique to prevent duplicate accounts. |
| `vehicle_plate` | `VARCHAR2(20)` | No | `uq_customers_plate` | Vehicle registration plate; unique to guarantee one active car per profile. |
| `registration_date` | `DATE` | No | `DEFAULT SYSDATE` | Calendar date customer joined VoltSwap network; automatically defaults to system date. |
| `account_status` | `VARCHAR2(20)` | No | `ck_customers_status`, `DEFAULT 'ACTIVE'` | Standing; restricted to (`ACTIVE`, `SUSPENDED`, `FLAGGED`). |

### Table 5: `BATTERIES`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `battery_id` | `VARCHAR2(20)` | No | `pk_batteries` | Primary key: Unique hardware identifier for physical automotive pack. |
| `serial_number` | `VARCHAR2(30)` | No | `uq_batteries_serial` | Manufacturer barcode serial engraved on pack casing; strictly unique. |
| `model_id` | `VARCHAR2(20)` | No | `fk_batteries_models` | Foreign key referencing `BATTERY_MODELS(model_id)` with `NO ACTION`. |
| `current_station_id` | `VARCHAR2(20)` | Yes | `fk_batteries_stations` | Foreign key referencing `STATIONS(station_id)` with `ON DELETE SET NULL`. |
| `current_soc_pct` | `NUMBER(3)` | No | `ck_batteries_soc`, `DEFAULT 100` | Real-time State of Charge percentage; bounded between 0 and 100. |
| `health_status` | `VARCHAR2(25)` | No | `ck_batteries_status`, `DEFAULT 'CHARGED'` | Restricted to (`CHARGED`, `CHARGING`, `IN_USE`, `PENDING_INSPECTION`, `MAINTENANCE`, `RETIRED`). |
| `total_swaps` | `NUMBER(6)` | No | `ck_batteries_swaps`, `DEFAULT 0` | Cumulative lifetime swap cycles executed; must be non-negative ($\ge 0$). |

### Table 6: `STATION_DAILY_METRICS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `metric_id` | `NUMBER` | No | `pk_daily_metrics` | Primary key: Surrogate sequence number for daily observation record. |
| `station_id` | `VARCHAR2(20)` | No | `fk_daily_metrics_stations` | Foreign key referencing `STATIONS(station_id)` with `ON DELETE CASCADE`. |
| `operation_date` | `DATE` | No | `NOT NULL` | Date of generated station telemetry; fixture span is 2026-08-01 through 2026-10-31. |
| `swap_throughput` | `NUMBER(5)` | No | `ck_daily_metrics_throughput` | Total swaps completed in 24-hr period; must be non-negative ($\ge 0$). |
| `unique_batteries_swapped`| `NUMBER(5)` | No | `ck_daily_metrics_batteries` | Distinct physical packs exchanged; must be non-negative ($\ge 0$). |
| `customers_served` | `NUMBER(5)` | No | `ck_daily_metrics_customers` | Distinct EV drivers served on date; must be non-negative ($\ge 0$). |
| `avg_swap_time_min` | `NUMBER(4,2)` | No | `ck_daily_metrics_time`, `DEFAULT 1.35` | Generated mean swap duration in minutes; must be positive (> 0). |
| `avg_soc_pct` | `NUMBER(4,1)` | No | `ck_daily_metrics_soc`, `DEFAULT 14.5` | Generated example mean return SoC percentage; bounded between 0 and 100. |

### Table 7: `STATION_DISRUPTIONS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `disruption_id` | `NUMBER` | No | `pk_disruptions` | Primary key: Surrogate sequence number for outage log. |
| `station_id` | `VARCHAR2(20)` | No | `fk_disruptions_stations` | Foreign key referencing `STATIONS(station_id)` with `ON DELETE CASCADE`. |
| `month_recorded` | `VARCHAR2(10)` | No | `NOT NULL` | Year and month of the generated outage fixture (`2026-09`). |
| `outage_count` | `NUMBER(4)` | No | `ck_disruptions_count` | Generated demonstration outage count; non-negative ($\ge 0$), not measured grid events. |
| `remarks` | `VARCHAR2(255)` | Yes | — | Technical description of operational disturbance or grid failure. |

### Table 8: `SWAP_TRANSACTIONS`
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

### Table 9: `PAYMENTS`
| Column | Data Type | Null? | Constraint | Why / Description |
|:---|:---|:---:|:---|:---|
| `payment_id` | `VARCHAR2(25)` | No | `pk_payments` | Primary key: Unique payment ledger transaction reference. |
| `swap_id` | `VARCHAR2(25)` | No | `fk_payments_swaps`, `uq_payments_swap_id` | Foreign key referencing `SWAP_TRANSACTIONS(swap_id)` with `ON DELETE CASCADE`. |
| `amount_rwf` | `NUMBER(10,2)` | No | `ck_payments_amount` | Billed energy fee in Rwandan Francs; must be non-negative ($\ge 0$). |
| `payment_method` | `VARCHAR2(20)` | No | `ck_payments_method` | Channel; restricted to (`MTN_MOMO`, `AIRTEL_MONEY`, `CARD`, `CASH`). |
| `payment_status` | `VARCHAR2(20)` | No | `ck_payments_status`, `DEFAULT 'COMPLETED'` | Restricted to (`COMPLETED`, `PENDING`, `FAILED`, `REFUNDED`). |
| `payment_time` | `TIMESTAMP` | No | `DEFAULT SYSTIMESTAMP` | Date and time payment settled. |

### Table 10: `BATTERY_INSPECTIONS`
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
| `fk_stations_countries` | `STATIONS` | `COUNTRIES` | **`NO ACTION`** | A country cannot be removed while stations still use it. |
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

### 11. `BSS_HOURLY_DEMAND` (Independent Source Table)

* **Purpose:** Preserves the GA-EVLRU aggregate modeled battery-swapping-station demand series at its source observation grain (one timestamp and demand value).
* **Normalization:** A timestamp identifies exactly one source observation. `source_name` records provenance; the table intentionally has no foreign key to `STATIONS` because the dataset does not supply station identifiers.
* **Scope:** 26,004 source rows from April 2018 through April 2021. Modeled aggregate EV demand, not observed car swaps.
