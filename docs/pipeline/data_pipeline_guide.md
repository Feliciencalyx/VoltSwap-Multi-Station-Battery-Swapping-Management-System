# VoltSwap Data Pipeline

This diagram shows how project data moves from the raw source files to the results in the Streamlit app. The editable diagram is [`data_pipeline.drawio`](data_pipeline.drawio); the PNG export is [`data_pipeline.png`](data_pipeline.png). Rebuild both files with [`build_pipeline.py`](build_pipeline.py).

| Stage | What happens | Project evidence |
|---:|---|---|
| 1. Source data | Use GA-EVLRU `acn/bss.csv`, published under GPL-3.0. It contains 26,004 modeled hourly demand rows. | [`data/dataset_card.md`](../../data/dataset_card.md), [`data/raw/ga-evlru-acn/bss.csv`](../../data/raw/ga-evlru-acn/bss.csv) |
| 2. Quality and design | Check the used file for missing or duplicate rows. Document its limits, normalize the operational demo model from UNF to 3NF, and prepare the ERD and dictionary. | Dataset card; [`docs/design/normalization.md`](../design/normalization.md); [`docs/design/erd.png`](../design/erd.png); [`docs/design/data_dictionary.md`](../design/data_dictionary.md) |
| 3. Oracle database | Create the project PDB, owner and restricted app accounts, project tablespaces, and archive logging. | [`database/setup/`](../../database/setup/); [`database/ddl/`](../../database/ddl/) |
| 4. Clean and load | Stage, clean, and load the operational demo data. Load the GA-EVLRU demand rows separately without assigning them to stations. Seed 600 generated Rwanda stations and 55,200 generated station-day examples. | [`database/dml/`](../../database/dml/); [`database/run_all.sql`](../../database/run_all.sql); [`database/dml/load_bss_demand.py`](../../database/dml/load_bss_demand.py) |
| 5. PL/SQL work | Use functions, procedures, packages, explicit cursors, bulk operations, and window-function queries to process swaps and report trends. | [`database/plsql/`](../../database/plsql/); [`database/queries/test_queries.sql`](../../database/queries/test_queries.sql) |
| 6. Rules and security | Triggers enforce weekday and holiday rules and write allowed or denied actions to the audit log. Roles limit access; bind variables protect the safe customer lookup. | [`database/plsql/triggers/`](../../database/plsql/triggers/); [`database/queries/audit_queries.sql`](../../database/queries/audit_queries.sql); [`database/tests/02_phase6_security_and_trigger_tests.sql`](../../database/tests/02_phase6_security_and_trigger_tests.sql) |
| 7. Innovation app | The Streamlit app connects to the PDB as `voltswap_app`. It reads views and calls PL/SQL procedures. | [`innovation/README.md`](../../innovation/README.md); [`innovation/app.py`](../../innovation/app.py) |
| 8. User results | Users view station status and trends, swap and payment outcomes, battery checks, and audit history. Demo records are labelled as generated examples. | [`innovation/views/`](../../innovation/views/); [`innovation/screenshots/`](../../innovation/screenshots/) |

## Data limits

GA-EVLRU provides aggregate modeled demand, not observed VoltSwap customer transactions. It has no station IDs or vehicle-class labels. Station, customer, battery, swap, payment, and daily metric records are generated demonstration fixtures. The app does not join the source demand values to the generated station network.

## Run the app

From the repository root, install dependencies and start the app:

```powershell
py -3.10 -m pip install -r innovation/requirements.txt
py -3.10 -m streamlit run innovation/app.py
```

Set the local Oracle connection through `.streamlit/secrets.toml`, environment variables, or the app's connection panel. Do not commit credentials. See [`innovation/README.md`](../../innovation/README.md) for the PDB connection details.
