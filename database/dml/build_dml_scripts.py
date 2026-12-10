"""Legacy generator retired after replacing motorcycle-derived station data.

The checked-in staging scripts are the reproducible fixture-load scripts.
Use 09_seed_demo_station_metrics.sql for generated station metrics and
load_bss_demand.py for the separate GA-EVLRU aggregate demand source.
"""
raise SystemExit(
    "This generator depended on the incompatible EMBSCS motorcycle dataset. "
    "It has been retired; use the checked-in Phase IV SQL scripts."
)
