# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Build the Phase II/IV ERD PNG; edit this source to change the diagram."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).with_name("erd.png")
im = Image.new("RGB", (2400, 1900), "#f6f8fb")
d = ImageDraw.Draw(im)
f = ImageFont.truetype(r"C:\Windows\Fonts\arial.ttf", 22)
fb = ImageFont.truetype(r"C:\Windows\Fonts\arialbd.ttf", 25)
ft = ImageFont.truetype(r"C:\Windows\Fonts\arialbd.ttf", 40)
d.text((55, 25), "VoltSwap Physical ERD | Passenger-Car Schema", font=ft, fill="#183253")
d.text((55, 78), "PK primary key | FK foreign key | UQ unique | connectors show 1-to-many unless marked", font=f, fill="#52637a")

cards = [
 ("CUSTOMERS",70,150,["PK customer_id","customer_name","UQ customer_phone","UQ vehicle_plate","registration_date","account_status"]),
 ("BATTERY_MODELS",850,150,["PK model_id","model_name","capacity_kwh","nominal_voltage","rated_cycles"]),
 ("STATIONS",1630,150,["PK station_id","UQ station_code","station_name","FK country_code","admin_region","district","total_bays (swap spaces)","distance_to_hub_m","vulnerability_score","station_status"]),
 ("SWAP_TRANSACTIONS",70,650,["PK swap_id","FK customer_id","FK station_id","FK battery_in_id","FK battery_out_id","returned_soc_pct","issued_soc_pct","energy_consumed_kwh","swap_time","attendant_name"]),
 ("BATTERIES",850,650,["PK battery_id","serial_number","FK model_id","FK current_station_id (nullable)","current_soc_pct","health_status","total_swaps"]),
 ("STATION_DAILY_METRICS",1630,650,["PK metric_id","FK station_id","operation_date","swap_throughput","unique_batteries_swapped","customers_served","avg_swap_time_min","avg_soc_pct"]),
 ("PAYMENTS",460,1190,["PK payment_id","FK,UQ swap_id","amount_rwf","payment_method","payment_status","payment_time"]),
 ("BATTERY_INSPECTIONS",1160,1190,["PK inspection_id","FK battery_id","inspector_name","inspection_date","physical_result","remarks"]),
 ("STATION_DISRUPTIONS",1630,1190,["PK disruption_id","FK station_id","month_recorded","outage_count","remarks"]),
]
cw, lh = 690, 36
boxes = {name:(x,y, y+54+len(fields)*lh+18) for name,x,y,fields in cards}

def rel(points, label, xy):
    d.line(points, fill="#6a819e", width=4, joint="curve")
    x1,y1=points[-2]; x2,y2=points[-1]
    if abs(x2-x1)>abs(y2-y1):
        s=1 if x2>x1 else -1; tri=[(x2,y2),(x2-16*s,y2-9),(x2-16*s,y2+9)]
    else:
        s=1 if y2>y1 else -1; tri=[(x2,y2),(x2-9,y2-16*s),(x2+9,y2-16*s)]
    d.polygon(tri, fill="#6a819e")
    if label: d.text(xy,label,font=f,fill="#405a78")

# Country lookup has one-to-many stations. Route the line through the gap
# between the middle and right columns so it does not cross another table.
rel([(1540,1700),(2350,1700),(2350,250),(2320,250)],"1:N",(2355,1550))
# Connectors first, so table cards remain readable on top.
rel([(415,470),(415,610),(415,650)],"1:N",(425,610))
rel([(1195,370),(1195,610),(1195,650)],"1:N",(1205,605))
rel([(1975,455),(1975,610),(1975,650)],"1:N",(1985,605))
rel([(1630,320),(1580,320),(1580,850),(1630,850)],"station",(1585,575))
rel([(1630,455),(780,455),(780,610),(760,610),(760,650)],"station",(1170,460))
rel([(850,780),(800,780),(800,570),(850,570)],"station",(795,620))
rel([(760,850),(820,850),(820,980),(850,980)],"2 battery FKs",(700,985))
rel([(1540,850),(1595,850),(1595,1120),(1160,1120),(1160,1190)],"1:N",(1510,1125))
rel([(415,1010),(415,1135),(805,1135),(805,1190)],"1:1",(570,1140))
rel([(2320,430),(2370,430),(2370,1460),(2320,1460)],"1:N",(2210,1415))

for name,x,y,fields in cards:
    h=54+len(fields)*lh+18
    d.rounded_rectangle((x,y,x+cw,y+h),radius=15,fill="white",outline="#bac7d8",width=3)
    d.rounded_rectangle((x,y,x+cw,y+54),radius=15,fill="#173a63")
    d.rectangle((x,y+35,x+cw,y+54),fill="#173a63")
    d.text((x+18,y+9),name,font=fb,fill="white")
    for i,line in enumerate(fields): d.text((x+20,y+60+i*lh),line,font=f,fill="#21324a")
# Country reference table for international station locations.
x,y=850,1600
fields=["PK country_code (2 letters)","country_name","currency_code","dialing_code"]
h=54+len(fields)*lh+18
d.rounded_rectangle((x,y,x+cw,y+h),radius=15,fill="white",outline="#91A6BB",width=3)
d.rounded_rectangle((x,y,x+cw,y+54),radius=15,fill="#54718C")
d.rectangle((x,y+35,x+cw,y+54),fill="#54718C")
d.text((x+18,y+9),"COUNTRIES | LOCATION REFERENCE",font=fb,fill="white")
for i,line in enumerate(fields): d.text((x+20,y+60+i*lh),line,font=f,fill="#21324a")
# Independent source table: it has no station identifiers, so it is not joined
# to STATIONS or expanded into car-swap transactions.
x,y=70,1600
fields=["PK demand_timestamp","demand_value","source_name (GA-EVLRU-ACN)","Independent aggregate demand; no station FK"]
h=54+len(fields)*lh+18
d.rounded_rectangle((x,y,x+cw,y+h),radius=15,fill="white",outline="#91A6BB",width=3)
d.rounded_rectangle((x,y,x+cw,y+54),radius=15,fill="#54718C")
d.rectangle((x,y+35,x+cw,y+54),fill="#54718C")
d.text((x+18,y+9),"BSS_HOURLY_DEMAND | SOURCE TABLE",font=fb,fill="white")
for i,line in enumerate(fields): d.text((x+20,y+60+i*lh),line,font=f,fill="#21324a")
d.text((55,1850),"600 Rwanda demo stations: 20 per district. Only Rwanda has seeded stations; operational rows are generated examples.",font=f,fill="#52637a")
im.save(OUT)
print(f"Wrote {OUT}")
