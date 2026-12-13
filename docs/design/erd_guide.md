# Phase II/IV Entity Relationship Diagram (ERD)

**Course:** INSY 8311 – Database Development with PL/SQL
**Instructor:** Eric Maniraguha
**Student Name:** NSHIMYUMUKIZA Felicien (ID: 20251SEN197)
**Deliverable:** [`erd.png`](erd.png). The rebuild script stays in the local project folder.

The diagram reflects the VoltSwap operational model. Operational station and swap records are project fixtures. The separate `BSS_HOURLY_DEMAND` source table stores the GA-EVLRU aggregate modeled demand series and is not joined to stations because the source has no station identifiers. See [`data/dataset_card.md`](../../data/dataset_card.md).

---

## 1. Physical Relational ERD

```
        +--------------------------------+
        |      STATION_DISRUPTIONS       |
        +--------------------------------+
        | PK  disruption_id     NUMBER   |
        | FK  station_id        VARCHAR2 |<-------------------------+
        |     month_recorded    VARCHAR2 |                          |
        | CK  outage_count      NUMBER   |                          |
        +--------------------------------+                          |
                                                                    | ON DELETE CASCADE
        +--------------------------------+                          |
        |     STATION_DAILY_METRICS      |                          |
        +--------------------------------+                          |
        | PK  metric_id         NUMBER   |                          |
        | FK  station_id        VARCHAR2 |<-------------------------+
        |     operation_date    DATE     |                          |
        | CK  swap_throughput   NUMBER   |                          |
        | CK  unique_batteries  NUMBER   |                          |
        | CK  customers_served  NUMBER   |                          |
        | CK  avg_swap_time_min NUMBER   |                          |
        | CK  avg_soc_pct       NUMBER   |                          |
        +--------------------------------+                          |
                                                                    |
+--------------------------------+                                  |
|           CUSTOMERS            |                                  |
+--------------------------------+                                  |
| PK  customer_id       VARCHAR2 |                                  |
|     customer_name     VARCHAR2 |                                  |
| UQ  customer_phone    VARCHAR2 |                                  |
| UQ  vehicle_plate     VARCHAR2 |                                  |
| CK  account_status    VARCHAR2 |                                  |
+--------------------------------+                                  |
       |                                                            |
       | NO ACTION                                                  |
       v                                                            |
+--------------------------------+                                  |
|       SWAP_TRANSACTIONS        |                                  |
+--------------------------------+                                  |
| PK  swap_id           VARCHAR2 |                                  |
| FK  customer_id       VARCHAR2 |                                  |
| FK  station_id        VARCHAR2 |>---------------------------------+
| FK  battery_in_id     VARCHAR2 |         NO ACTION                |
| FK  battery_out_id    VARCHAR2 |                                  |
| CK  returned_soc_pct  NUMBER   |                                  |
| CK  issued_soc_pct    NUMBER   |                                  |
| CK  energy_consumed   NUMBER   |                                  v
+--------------------------------+                 +--------------------------------+
       |                                           |            STATIONS            |
       | ON DELETE CASCADE                         +--------------------------------+
       v                                           | PK  station_id        VARCHAR2 |
+--------------------------------+                 | UQ  station_code      VARCHAR2 |
|            PAYMENTS            |                 |     station_name      VARCHAR2 |
+--------------------------------+                 | CK  district          VARCHAR2 |
| PK  payment_id        VARCHAR2 |                 | CK  total_bays        NUMBER   |
| FK,UQ swap_id         VARCHAR2 |                 | CK  distance_to_hub_m NUMBER   |
| CK  amount_rwf        NUMBER   |                 | CK  vulnerability_scr NUMBER   |
| CK  payment_method    VARCHAR2 |                 | CK  station_status    VARCHAR2 |
| CK  payment_status    VARCHAR2 |                 +--------------------------------+
+--------------------------------+                                  |
                                                                    | ON DELETE SET NULL
                                                                    v
+--------------------------------+                 +--------------------------------+
|         BATTERY_MODELS         |                 |           BATTERIES            |
+--------------------------------+                 +--------------------------------+
| PK  model_id          VARCHAR2 |                 | PK  battery_id        VARCHAR2 |
| UQ  model_name        VARCHAR2 |                 | UQ  serial_number     VARCHAR2 |
| CK  capacity_kwh      NUMBER   |<----------------| FK  model_id          VARCHAR2 |
|     nominal_voltage   VARCHAR2 |    NO ACTION    | FK  current_station_id VARCHAR2|
| CK  rated_cycles      NUMBER   |                 | CK  current_soc_pct   NUMBER   |
+--------------------------------+                 | CK  health_status     VARCHAR2 |
                                                   | CK  total_swaps       NUMBER   |
                                                   +--------------------------------+
                                                                    |
                                                                    | ON DELETE CASCADE
                                                                    v
                                                   +--------------------------------+
                                                   |      BATTERY_INSPECTIONS       |
                                                   +--------------------------------+
                                                   | PK  inspection_id     VARCHAR2 |
                                                   | FK  battery_id        VARCHAR2 |
                                                   |     inspector_name    VARCHAR2 |
                                                   |     inspection_date   TIMESTMP |
                                                   | CK  physical_result   VARCHAR2 |
                                                   +--------------------------------+
```

---

## 2. Cardinality, Optionality & Referential Action Rule Summary

| Relationship | Cardinality | Parent End | Child End | Delete Rule | Rationale |
|:---|:---:|:---:|:---:|:---:|:---|
| `STATIONS` $\rightarrow$ `STATION_DAILY_METRICS` | $1 : N$ | Mandatory (1) | Optional ($0..N$) | **`ON DELETE CASCADE`** | Aggregate metrics have no meaning without their physical station. |
| `STATIONS` $\rightarrow$ `STATION_DISRUPTIONS` | $1 : N$ | Mandatory (1) | Optional ($0..N$) | **`ON DELETE CASCADE`** | Outage history belongs strictly to the station. |
| `STATIONS` $\rightarrow$ `BATTERIES` | $1 : N$ | Optional (0..1) | Optional ($0..N$) | **`ON DELETE SET NULL`** | Decommissioning a station sets battery station location to NULL; packs continue to exist. |
| `BATTERY_MODELS` $\rightarrow$ `BATTERIES` | $1 : N$ | Mandatory (1) | Optional ($0..N$) | **`NO ACTION`** | Engineering models cannot be purged if active physical packs reference them. |
| `CUSTOMERS` $\rightarrow$ `SWAP_TRANSACTIONS` | $1 : N$ | Mandatory (1) | Optional ($0..N$) | **`NO ACTION`** | Customer records cannot be deleted if historical swap transactions exist (financial audit retention). |
| `STATIONS` $\rightarrow$ `SWAP_TRANSACTIONS` | $1 : N$ | Mandatory (1) | Optional ($0..N$) | **`NO ACTION`** | Physical stations cannot be dropped if historical swaps occurred there. |
| `BATTERIES` $\rightarrow$ `SWAP_TRANSACTIONS` (In/Out) | $1 : N$ | Mandatory (1) | Optional ($0..N$) | **`NO ACTION`** | Batteries cannot be purged if part of completed vehicle exchange transactions. |
| `SWAP_TRANSACTIONS` $\rightarrow$ `PAYMENTS` | $1 : 1$ | Mandatory (1) | Mandatory (1) | **`ON DELETE CASCADE`** | Deleting a test swap transaction automatically purges its payment receipt. |
| `BATTERIES` $\rightarrow$ `BATTERY_INSPECTIONS` | $1 : N$ | Mandatory (1) | Optional ($0..N$) | **`ON DELETE CASCADE`** | Inspection logs follow the physical pack hardware lifecycle. |
