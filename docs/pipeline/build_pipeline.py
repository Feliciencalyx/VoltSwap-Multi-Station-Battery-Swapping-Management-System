# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System
"""Build the editable eight-stage data pipeline and its PNG export."""

from pathlib import Path
from xml.etree.ElementTree import Element, SubElement, tostring
from xml.dom import minidom
import html
import textwrap

from PIL import Image, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
PNG_OUT = HERE / "data_pipeline.png"
DRAWIO_OUT = HERE / "data_pipeline.drawio"
WIDTH, HEIGHT = 2000, 1260
BG = "#FBFAF6"
INK = "#343831"
MUTED = "#666B64"
LINE = "#8B9088"
EDGE = "#858A83"
GREEN = "#587261"
CLAY = "#9A684D"
CARD = "#FFFDF9"

STAGES = [
    ("Source data", [
        "huggingface.co/datasets/",
        "qingshufan/GA-EVLRU",
        "GPL-3.0; 26,004 modeled rows",
        "data/raw/ga-evlru-acn/bss.csv",
    ]),
    ("Quality and design", [
        "26,004 checked; no missing or duplicate rows",
        "UNF to 3NF normalization",
        "ERD and data dictionary",
        "Limits listed in the dataset card",
    ]),
    ("Oracle database", [
        "PDB: b_197_felicien_voltswap_db",
        "Admin owner and restricted app user",
        "Project tablespaces",
        "ARCHIVELOG enabled",
    ]),
    ("Clean and load", [
        "Raw CSV to staging, then clean tables",
        "26,004 demand rows loaded as supplied",
        "600 generated Rwanda demo stations",
        "55,200 generated station-day rows",
    ]),
    ("PL/SQL work", [
        "Functions, procedures, and packages",
        "Explicit cursor and bulk operations",
        "Ranking, trends, and running totals",
        "Swap work updates records together",
    ]),
    ("Rules and security", [
        "Triggers allow or deny data changes",
        "Weekday and holiday checks",
        "Audit log records the result",
        "Restricted access and bind variables",
    ]),
    ("Innovation app", [
        "Streamlit 1.65.0; Oracle driver 26.1.0",
        "Connects as voltswap_app",
        "Reads views and calls PL/SQL routines",
        "Local password stays outside Git",
    ]),
    ("User results", [
        "Station status and activity reports",
        "Swap and payment outcomes",
        "Battery checks and audit history",
        "Generated records are labelled as examples",
    ]),
]

# Keep the same snake-shaped path in the PNG and editable Draw.io document.
POSITIONS = [(60, 185), (550, 185), (1040, 185), (1530, 185),
             (1530, 690), (1040, 690), (550, 690), (60, 690)]
BOX_W, BOX_H = 410, 365


def font(name: str, size: int):
    return ImageFont.truetype(rf"C:\Windows\Fonts\{name}.ttf", size)


def arrow(draw: ImageDraw.ImageDraw, start: tuple[int, int], end: tuple[int, int]):
    draw.line((start, end), fill=EDGE, width=4)
    x1, y1 = start
    x2, y2 = end
    if x2 > x1:
        points = [(x2, y2), (x2 - 18, y2 - 10), (x2 - 18, y2 + 10)]
    elif x2 < x1:
        points = [(x2, y2), (x2 + 18, y2 - 10), (x2 + 18, y2 + 10)]
    elif y2 > y1:
        points = [(x2, y2), (x2 - 10, y2 - 18), (x2 + 10, y2 - 18)]
    else:
        points = [(x2, y2), (x2 - 10, y2 + 18), (x2 + 10, y2 + 18)]
    draw.polygon(points, fill=EDGE)


def build_png() -> None:
    image = Image.new("RGB", (WIDTH, HEIGHT), BG)
    draw = ImageDraw.Draw(image)
    title = font("arialbd", 42)
    subtitle = font("arial", 22)
    heading = font("arialbd", 26)
    body = font("arial", 21)
    foot = font("arial", 20)

    draw.text((60, 35), "VoltSwap data pipeline", font=title, fill=INK)
    draw.text((60, 98), "From the source file to the results shown in the app", font=subtitle, fill=MUTED)
    draw.line((60, 145, WIDTH - 60, 145), fill=GREEN, width=3)

    for index, ((name, lines), (x, y)) in enumerate(zip(STAGES, POSITIONS)):
        color = CLAY if index in (0, 7) else GREEN if index in (2, 6) else INK
        draw.rectangle((x, y, x + BOX_W, y + BOX_H), fill=CARD, outline=LINE, width=2)
        draw.text((x + 20, y + 18), f"{index + 1:02d}", font=heading, fill=color)
        draw.text((x + 73, y + 18), name, font=heading, fill=INK)
        draw.line((x + 20, y + 62, x + BOX_W - 20, y + 62), fill="#D4D3CC", width=2)
        cursor_y = y + 88
        for text in lines:
            wrap = textwrap.wrap(text, width=34) or [""]
            for part in wrap:
                draw.text((x + 24, cursor_y), part, font=body, fill=INK)
                cursor_y += 32
            cursor_y += 10

    # Four stages run across the first row; the path turns down and continues back.
    for idx in range(3):
        x, y = POSITIONS[idx]
        arrow(draw, (x + BOX_W + 8, y + BOX_H // 2), (POSITIONS[idx + 1][0] - 8, y + BOX_H // 2))
    x, y = POSITIONS[3]
    arrow(draw, (x + BOX_W // 2, y + BOX_H + 8), (POSITIONS[4][0] + BOX_W // 2, POSITIONS[4][1] - 8))
    for idx in range(4, 7):
        x, y = POSITIONS[idx]
        next_x, next_y = POSITIONS[idx + 1]
        arrow(draw, (x - 8, y + BOX_H // 2), (next_x + BOX_W + 8, next_y + BOX_H // 2))

    note = "GA-EVLRU contains modeled aggregate demand. VoltSwap station, swap, and payment records are generated examples."
    draw.line((60, 1120, WIDTH - 60, 1120), fill="#D4D3CC", width=2)
    draw.text((60, 1145), note, font=foot, fill=MUTED)
    image.save(PNG_OUT)


def build_drawio() -> None:
    mxfile = Element("mxfile", {"host": "app.diagrams.net", "version": "24.7.17", "type": "device"})
    diagram = SubElement(mxfile, "diagram", {"id": "voltswap-pipeline", "name": "VoltSwap Data Pipeline"})
    model = SubElement(diagram, "mxGraphModel", {"dx": "2000", "dy": "1260", "grid": "1", "gridSize": "10", "guides": "1", "tooltips": "1", "connect": "1", "arrows": "1", "fold": "1", "page": "1", "pageScale": "1", "pageWidth": str(WIDTH), "pageHeight": str(HEIGHT), "math": "0", "shadow": "0"})
    root = SubElement(model, "root")
    SubElement(root, "mxCell", {"id": "0"})
    SubElement(root, "mxCell", {"id": "1", "parent": "0"})
    ids = []
    for index, ((name, lines), (x, y)) in enumerate(zip(STAGES, POSITIONS)):
        cell_id = f"stage{index + 1}"
        ids.append(cell_id)
        color = CLAY if index in (0, 7) else GREEN if index in (2, 6) else INK
        label = f"<b><font color='{color}'>{index + 1:02d}</font> &nbsp; {html.escape(name)}</b><hr>{'<br>'.join(html.escape(s) for s in lines)}"
        cell = SubElement(root, "mxCell", {"id": cell_id, "value": label, "style": f"rounded=0;whiteSpace=wrap;html=1;fillColor={CARD};strokeColor={LINE};strokeWidth=2;fontColor={INK};fontSize=18;align=left;verticalAlign=middle;spacingLeft=18;spacingRight=14;spacingTop=10;spacingBottom=10;", "vertex": "1", "parent": "1"})
        SubElement(cell, "mxGeometry", {"x": str(x), "y": str(y), "width": str(BOX_W), "height": str(BOX_H), "as": "geometry"})
    for index in range(7):
        edge = SubElement(root, "mxCell", {"id": f"flow{index + 1}", "value": "", "style": f"edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;strokeColor={EDGE};strokeWidth=2;endArrow=block;endFill=1;", "edge": "1", "parent": "1", "source": ids[index], "target": ids[index + 1]})
        SubElement(edge, "mxGeometry", {"relative": "1", "as": "geometry"})

    raw = tostring(mxfile, encoding="utf-8")
    DRAWIO_OUT.write_bytes(minidom.parseString(raw).toprettyxml(indent="  ", encoding="utf-8"))


if __name__ == "__main__":
    build_png()
    build_drawio()
    print(f"Wrote {PNG_OUT} and {DRAWIO_OUT}")
