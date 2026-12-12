# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Load the sourced aggregate EV battery-swap demand series into Oracle."""
import csv
import datetime as dt
import os
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "data" / "raw" / "ga-evlru-acn" / "bss.csv"
SQLLDR = Path(os.environ.get("ORACLE_HOME", r"C:\Oracle26ai\dbhomeFree")) / "bin" / "sqlldr.exe"


def main():
    user = os.environ.get("DB_USER", "felicien_admin")
    password = os.environ.get("DB_PASS")
    host = os.environ.get("DB_HOST", "localhost")
    port = os.environ.get("DB_PORT", "1521")
    service = os.environ.get("DB_SERVICE", "b_197_felicien_voltswap_db")
    if not password:
        raise SystemExit("Set DB_PASS to the local Oracle schema password before loading.")
    if not SQLLDR.exists():
        raise SystemExit(f"SQL*Loader not found at {SQLLDR}; set ORACLE_HOME.")

    with tempfile.TemporaryDirectory(prefix="voltswap_bss_") as temp:
        temp = Path(temp)
        csv_path, ctl_path = temp / "bss_load.csv", temp / "bss_load.ctl"
        count = 0
        with SOURCE.open(newline="", encoding="utf-8-sig") as inp, csv_path.open("w", newline="", encoding="utf-8") as out:
            reader = csv.DictReader(inp)
            writer = csv.writer(out)
            for row in reader:
                stamp = dt.datetime(*(int(row[k]) for k in ("year", "month", "day", "hour", "minute", "second")))
                writer.writerow((stamp.strftime("%Y-%m-%d %H:%M:%S"), row["Demand"]))
                count += 1
        ctl_path.write_text(
            f'''OPTIONS (DIRECT=TRUE, ERRORS=0)\nLOAD DATA\nINFILE '{csv_path.as_posix()}'\nREPLACE INTO TABLE BSS_HOURLY_DEMAND\nFIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'\n(demand_timestamp TIMESTAMP "YYYY-MM-DD HH24:MI:SS", demand_value DECIMAL EXTERNAL)\n''',
            encoding="ascii",
        )
        par_path = temp / "loader.par"
        # Keep the local password out of the visible process command line.
        par_path.write_text(
            f'userid={user}/"{password}"@{host}:{port}/{service}\ncontrol=\'{ctl_path.as_posix()}\'\nlog=\'{(temp / "loader.log").as_posix()}\'\nbad=\'{(temp / "loader.bad").as_posix()}\'\n',
            encoding="utf-8",
        )
        result = subprocess.run([str(SQLLDR), f"parfile={par_path}"], text=True, capture_output=True)
        if result.returncode:
            raise SystemExit((result.stdout + "\n" + result.stderr + "\n" + (temp / "loader.log").read_text(errors="replace"))[-6000:])
        print(f"Loaded {count:,} source rows into BSS_HOURLY_DEMAND.")
        print((temp / "loader.log").read_text(errors="replace")[-1200:])


if __name__ == "__main__":
    main()
