# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Draw the project ERD in a plain database-diagram style.

Table and relationship definitions are based on database/ddl/01_create_tables.sql
and database/ddl/02_constraints.sql. Run this file to rebuild erd.png.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).with_name("erd.png")
WIDTH, HEIGHT = 3300, 2000
GRID = 40
TABLE_W = 610
ROW_H = 48
HEADER_H = 58

im = Image.new("RGB", (WIDTH, HEIGHT), "white")
d = ImageDraw.Draw(im)
font = ImageFont.truetype(r"C:\Windows\Fonts\arial.ttf", 26)
small = ImageFont.truetype(r"C:\Windows\Fonts\arial.ttf", 22)
bold = ImageFont.truetype(r"C:\Windows\Fonts\arialbd.ttf", 29)
title_font = ImageFont.truetype(r"C:\Windows\Fonts\arial.ttf", 38)

# Light grid resembles a conventional diagram-editor canvas while staying subtle.
for x in range(0, WIDTH, GRID):
    d.line((x, 0, x, HEIGHT), fill="#eeeeee", width=1)
for y in range(0, HEIGHT, GRID):
    d.line((0, y, WIDTH, y), fill="#eeeeee", width=1)

d.text((65, 35), "VoltSwap database ERD", font=title_font, fill="black")
d.text((65, 88), "PK primary key    FK foreign key    UQ unique key    CK check constraint", font=small, fill="#333333")

# Positions are arranged in columns to leave open space for the relationship lines.
tables = {
    "CUSTOMERS": (90, 190, [
        ("PK", "customer_id"), ("", "customer_name"), ("UQ", "customer_phone"),
        ("UQ", "vehicle_plate"), ("", "registration_date"), ("CK", "account_status"),
    ]),
    "COUNTRIES": (90, 770, [
        ("PK,CK", "country_code"), ("", "country_name"), ("", "currency_code"),
        ("", "dialing_code"),
    ]),
    "BATTERY_MODELS": (1650, 1450, [
        ("PK", "model_id"), ("UQ", "model_name"), ("CK", "capacity_kwh"),
        ("", "nominal_voltage"), ("CK", "rated_cycles"),
    ]),
    "SWAP_TRANSACTIONS": (850, 190, [
        ("PK", "swap_id"), ("FK", "customer_id"), ("FK", "station_id"),
        ("FK", "battery_in_id"), ("FK", "battery_out_id"), ("CK", "returned_soc_pct"),
        ("CK", "issued_soc_pct"), ("CK", "energy_consumed_kwh"), ("", "swap_time"),
        ("", "attendant_name"),
    ]),
    "PAYMENTS": (850, 900, [
        ("PK", "payment_id"), ("FK,UQ", "swap_id"), ("CK", "amount_rwf"),
        ("CK", "payment_method"), ("CK", "payment_status"), ("", "payment_time"),
    ]),
    "STATIONS": (1650, 190, [
        ("PK", "station_id"), ("UQ", "station_code"), ("", "station_name"),
        ("FK", "country_code"), ("", "admin_region"), ("", "district"),
        ("CK", "total_bays"), ("CK", "distance_to_hub_m"),
        ("CK", "vulnerability_score"), ("CK", "station_status"),
    ]),
    "BATTERIES": (1650, 850, [
        ("PK", "battery_id"), ("UQ", "serial_number"), ("FK", "model_id"),
        ("FK", "current_station_id (nullable)"), ("CK", "current_soc_pct"),
        ("CK", "health_status"), ("CK", "total_swaps"),
    ]),
    "STATION_DAILY_METRICS": (2450, 190, [
        ("PK", "metric_id"), ("FK", "station_id"), ("", "operation_date"),
        ("UQ", "station_id + operation_date (pair)"), ("", "swap_throughput"), ("", "unique_batteries_swapped"),
        ("", "customers_served"), ("", "avg_swap_time_min"), ("", "avg_soc_pct"),
    ]),
    "STATION_DISRUPTIONS": (2450, 840, [
        ("PK", "disruption_id"), ("FK", "station_id"), ("", "month_recorded"),
        ("CK", "outage_count"), ("", "remarks"),
    ]),
    "BATTERY_INSPECTIONS": (2450, 1350, [
        ("PK", "inspection_id"), ("FK", "battery_id"), ("", "inspector_name"),
        ("", "inspection_date"), ("CK", "physical_result"), ("", "remarks"),
    ]),
    "BSS_HOURLY_DEMAND": (850, 1510, [
        ("PK", "demand_timestamp"), ("CK", "demand_value"), ("", "source_name"),
    ]),
}

def table_bounds(name):
    x, y, rows = tables[name]
    h = HEADER_H + len(rows) * ROW_H
    return x, y, x + TABLE_W, y + h


def connector(points, label, label_at):
    """Draw a routed relationship and a short cardinality label."""
    line_color = "#77808a"
    d.line(points, fill=line_color, width=3, joint="curve")
    if label:
        lx, ly = label_at
        d.text((lx, ly), label, font=small, fill="#202020", stroke_width=3, stroke_fill="white")


# Relationship lines are drawn before the tables so they do not pass through text.
# Customers, stations, and batteries can each be related to many swap records.
connector([(700, 310), (850, 310)], "1 : many", (710, 270))
connector([(1650, 350), (1535, 350), (1535, 500), (1460, 500)], "1 : many", (1470, 395))
connector([(1650, 1010), (1530, 1010), (1530, 700), (1460, 700)], "battery in / out", (1465, 835))

# One station has many daily metric and disruption rows.
connector([(2260, 300), (2450, 300)], "1 : many", (2280, 260))
connector([(2260, 560), (2300, 560), (2300, 900), (2450, 900)], "1 : many", (2310, 700))

# Batteries can be stored at a station; the station reference is optional on a battery.
connector([(2200, 728), (2200, 850)], "1 : many optional", (2210, 785))

# Parent and child relationships for batteries and inspections.
connector([(1950, 1244), (1950, 1450)], "1 : many", (1960, 1320))
connector([(2260, 1070), (2350, 1070), (2350, 1350), (2450, 1350)], "1 : many", (2280, 1300))
connector([(1155, 728), (1155, 900)], "1 : 0..1", (1165, 790))

# Country codes link to stations. The long route follows the bottom and left margins.
connector([(700, 900), (740, 900), (740, 155), (1570, 155), (1570, 300), (1650, 300)], "country 1 : many", (850, 125))

# Mark the source data as separate: it has no station or swap foreign key.

for name, (x, y, rows) in tables.items():
    right = x + TABLE_W
    bottom = y + HEADER_H + len(rows) * ROW_H
    d.rectangle((x, y, right, bottom), fill="white", outline="black", width=3)
    d.line((x, y + HEADER_H, right, y + HEADER_H), fill="black", width=3)
    d.line((x + 115, y + HEADER_H, x + 115, bottom), fill="black", width=2)
    name_box = d.textbbox((0, 0), name, font=bold)
    name_w = name_box[2] - name_box[0]
    d.text((x + (TABLE_W - name_w) / 2, y + 13), name, font=bold, fill="black")
    for i, (key, field) in enumerate(rows):
        row_y = y + HEADER_H + i * ROW_H
        if i:
            d.line((x, row_y, right, row_y), fill="#c4c4c4", width=1)
        if key:
            key_w = d.textbbox((0, 0), key, font=small)[2]
            d.text((x + 115 - key_w - 12, row_y + 11), key, font=small, fill="black")
        d.text((x + 132, row_y + 10), field, font=font, fill="black")

d.text((90, 1925), "BSS_HOURLY_DEMAND contains aggregate modeled demand and is not linked to generated station or swap records.", font=small, fill="#222222")
im.save(OUT)
print(f"Wrote {OUT}")
