# Phase VII — VoltSwap Data and Application Pipeline

**Diagram:** [`data_pipeline.png`](data_pipeline.png)  
**Editable source:** [`build_pipeline.py`](build_pipeline.py)

| Stage | Deliverable and current evidence |
|---:|---|
| 1. Source | GA-EVLRU `acn/bss.csv`, GPL-3.0, 26,004 aggregate modeled EV battery-swapping-demand observations. It is not observed passenger-car transaction data and has no station IDs or vehicle-class labels. |
| 2. Audit and model | `data/dataset_card.md` records provenance, license, dates, counts, transformation, and limits. Operational station and swap rows are clearly identified as generated demonstration fixtures. |
| 3. Oracle | Local Oracle Free CDB `FREE`, PDB `B_197_FELICIEN_VOLTSWAP_DB`, project tablespaces, ARCHIVELOG, and recovery area verified after restart. |
| 4. Load and validate | Nine operational tables, independent `BSS_HOURLY_DEMAND`, staging/clean/load scripts, 34 demo hubs, 3,128 generated station-day rows, and 26,004 source rows. |
| 5. PL/SQL | Functions, procedures, package, analytics, audit, access-control, and tracing artifacts are present. Prior compilation checks passed; not every course SQL test was rerun after source integration. |
| 6. Innovation | Streamlit app connects as restricted `voltswap_app`; AppTest completed with zero exceptions and the dashboard renders the demand chart. |
| 7. Presentation | Phase I diagram/PDF, project presentation, and Phase VI report are included. |

**Local launch:** from the repository root run `py -3.10 -m streamlit run innovation/app.py`. The local password is stored in the ignored `.streamlit/secrets.toml` and is not committed.

**Source loading:** connect as `felicien_admin`, then run `database/dml/load_bss_demand.py` with that account’s password in `DB_PASS`. The chart remains an aggregate modeled demand view and does not allocate those values across the demonstration hubs.
