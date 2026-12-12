# VoltSwap screenshots

These screenshots were captured from the running Streamlit app connected to the local project PDB. The sidebar shows the PDB name. The records shown are demonstration fixtures, except for the separately labeled modeled demand dataset.

| File | What it shows |
|---|---|
| `01_telemetry_kpis.png` | Overview with station, swap, payment, battery, and demand summaries. |
| `02_swap_terminal.png` | Swap screen with station and vehicle inputs; no swap was submitted during capture. |
| `03_audit_log_live.png` | Saved audit activity, including an earlier blocked weekday action. |
| `04_sqli_guard.png` | Driver search treating `X' OR '1'='1` as ordinary input through the bound-variable lookup. |
| `05_station_list.png` | Connected station list with sample rows from the 600-station demo network. |
| `06_code_excerpt.png` | Clearly labeled excerpt rendered from the safe lookup PL/SQL source file. |
| `07_test_log_excerpt.png` | Clearly labeled excerpt rendered from the saved Phase VI test log (recorded 2026-12-07). |
| `08_station_summary_query.png` | VS Code SQL worksheet result: PDB name, 600 stations, 30 districts and 5,400 swap spaces. |
| `09_swap_details_query.png` | VS Code SQL worksheet result: six recent swap records with customer, district, energy use and payment details. |

The first five images and the last two query images are app captures. Images 06 and 07 are labeled source and test-log excerpts, not app screenshots. Captures do not include passwords or connection secrets. The live presentation still needs to be demonstrated from the student's machine.
