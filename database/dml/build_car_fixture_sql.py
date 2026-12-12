# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Normalize SQL staging rows into generated Kigali passenger-car demonstration fixtures.

This builder writes only generated Kigali demonstration fixtures to
05_staging_load.sql and 07_load_tables.sql. Source demand is loaded separately.
"""
import csv
import datetime as dt
import re
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
p05=ROOT/"database/dml/05_staging_load.sql"
p07=ROOT/"database/dml/07_load_tables.sql"
s05=p05.read_text(encoding="utf-8")
s07=p07.read_text(encoding="utf-8")

stations=[]
for line in s05.splitlines():
    if line.startswith("INSERT INTO STG_STATIONS_RAW VALUES"):
        vals=next(csv.reader([line.split("VALUES",1)[1].strip().strip("();")],delimiter=",",quotechar="'",skipinitialspace=True))
        ident=vals[0].strip()
        if ident not in stations: stations.append(ident)
stations.sort()
mapping={old:f"KGL_{i:03d}" for i,old in enumerate(stations,1)}
districts=("Nyarugenge","Gasabo","Kicukiro")
base=dt.date(2026,8,1)
station_row=0
metric_rows=0
out=[]
for line in s05.splitlines():
    if line.startswith("INSERT INTO STG_STATIONS_RAW VALUES"):
        raw=line.split("VALUES",1)[1].strip().strip("();")
        v=next(csv.reader([raw],delimiter=",",quotechar="'",skipinitialspace=True))
        old=v[0].strip(); i=int(mapping[old].split("_")[1]); n=i-1
        station_row+=1
        sid=(" "+mapping[old]+" ") if v[0].startswith(" ") or v[0].endswith(" ") else mapping[old]
        code=f"KGL-{i:03d}"
        name=f"VoltSwap Kigali Demo Hub {i:02d}"
        district=districts[n%3]
        bays=6+i%7; distance=500+(i*593)%8500; vuln=round(.2+(i*17%76)/100,3)
        vals=[sid,code,name,district,str(bays),str(distance),f"{vuln:.3f}","ACTIVE"]
        out.append("INSERT INTO STG_STATIONS_RAW VALUES ("+", ".join("'"+x.replace("'","''")+"'" for x in vals)+");")
        continue
    if line.startswith("INSERT INTO STG_DAILY_METRICS_RAW VALUES"):
        raw=line.split("VALUES",1)[1].strip().strip("();")
        v=next(csv.reader([raw],delimiter=",",quotechar="'",skipinitialspace=True))
        mid=int(v[0].strip()); old=v[1].strip(); i=int(mapping[old].split("_")[1]); day=max(0,(mid-1)//34)
        opdate=(base+dt.timedelta(days=day)).isoformat()
        if v[2].startswith(" ") or v[2].endswith(" "): opdate=" "+opdate+" "
        tp=8+(i*7+day*3)%25; ub=7+(i*5+day*2)%23; cust=6+(i*3+day*2)%21
        minutes=2.2+(i+day)%55/100; soc=12+(i*2+day)%24
        vals=[v[0].strip(),mapping[old],opdate,f"{tp}.0",f"{ub}.0",f"{cust}.0",f"{minutes:.2f}",f"{soc}.0"]
        out.append("INSERT INTO STG_DAILY_METRICS_RAW VALUES ("+", ".join("'"+x.replace("'","''")+"'" for x in vals)+");")
        metric_rows+=1
        continue
    out.append(line)
s05="\n".join(out)+"\n"
s05=re.sub(r"BS\d{3}",lambda m:mapping.get(m.group(0),m.group(0)),s05)
s05=s05.replace("EMBSCS Motorcycle","generated VoltSwap car demonstration")
s05=s05.replace("RAW EMPIRICAL STATIONS","GENERATED CAR DEMONSTRATION HUBS")
s05=s05.replace("RAW EMPIRICAL DAILY METRICS","GENERATED DEMONSTRATION DAILY METRICS")
s05=s05.replace("STG_DAILY_METRICS_RAW (3,128)","STG_DAILY_METRICS_RAW (generated fixture rows)")
s07=re.sub(r"BS\d{3}",lambda m:mapping.get(m.group(0),m.group(0)),s07)
s07=re.sub(r"INSERT INTO STATION_DISRUPTIONS VALUES \([^;]+;\n?","",s07)
anchor="PROMPT 4. Loading STATION_DISRUPTIONS (Child of STATIONS)...\n"
dis=[]
for n in (4,8,12,16,20,24,28,32):
    st=f"KGL_{n:03d}"
    dis.append(f"INSERT INTO STATION_DISRUPTIONS VALUES ({n}, '{st}', '2026-09', {1+n%3}, 'Generated VoltSwap demonstration outage record');")
s07=s07.replace(anchor,anchor+"\n".join(dis)+"\n")
s07=s07.replace("empirical 34-station EMBSCS dataset","generated VoltSwap car demonstration fixtures")
s07=s07.replace("3,128 empirical", "3,128 generated demonstration")
s07=s07.replace("real-world EMBSCS dataset","generated VoltSwap demonstration data")
p05.write_text(s05,encoding="utf-8")
p07.write_text(s07,encoding="utf-8")
print(f"Mapped {len(stations)} generated hubs; rewrote {station_row} hub rows and {metric_rows} station-day staging rows.")
