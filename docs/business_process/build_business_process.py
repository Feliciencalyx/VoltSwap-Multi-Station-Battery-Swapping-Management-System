"""Build an editable, left-to-right BPMN-style VoltSwap process diagram."""
from pathlib import Path
from xml.etree.ElementTree import Element, SubElement, tostring
from xml.dom import minidom

OUT = Path(__file__).with_name("business_process_diagram.drawio")
root = Element("mxfile", host="app.diagrams.net", modified="2026-12-10T00:00:00.000Z", agent="VoltSwap Phase I", version="24.7.17", type="device")
dia = SubElement(root, "diagram", id="voltswap-phase-i", name="VoltSwap BPMN")
model = SubElement(dia, "mxGraphModel", dx="1980", dy="1120", grid="1", gridSize="10", guides="1", tooltips="1", connect="1", arrows="1", fold="1", page="1", pageScale="1", pageWidth="2020", pageHeight="1100", math="0", shadow="0")
rt = SubElement(model, "root")
SubElement(rt, "mxCell", id="0")
SubElement(rt, "mxCell", id="1", parent="0")

def vertex(cid, value, style, x, y, w, h):
    value = value.replace("\n", "<br>")
    c = SubElement(rt, "mxCell", id=cid, value=value, style=style, vertex="1", parent="1")
    SubElement(c, "mxGeometry", x=str(x), y=str(y), width=str(w), height=str(h), **{"as": "geometry"})

def edge(cid, src, dst, label=""):
    style = "edgeStyle=orthogonalEdgeStyle;rounded=1;orthogonalLoop=1;jettySize=auto;html=1;endArrow=block;endFill=1;strokeWidth=2;strokeColor=#52718F;fontSize=12;fontStyle=1;fontColor=#344E67;labelBackgroundColor=#FFFFFF;"
    c = SubElement(rt, "mxCell", id=cid, value=label, style=style, edge="1", parent="1", source=src, target=dst)
    SubElement(c, "mxGeometry", relative="1", **{"as": "geometry"})

vertex("title", "VoltSwap | Passenger EV Battery Swap", "text;html=1;align=left;verticalAlign=middle;whiteSpace=wrap;fontSize=26;fontStyle=1;fontColor=#15395B;", 40, 18, 1750, 48)
vertex("subtitle", "Business process model: request, payment, battery exchange, and inspection", "text;html=1;align=left;verticalAlign=middle;whiteSpace=wrap;fontSize=15;fontColor=#5B6B7D;", 42, 62, 1750, 30)

lanes = [
    ("driver", "EV Driver / Fleet Customer", 110, "#EAF4FF"),
    ("attendant", "Station Attendant", 285, "#F2F7FC"),
    ("oracle", "VoltSwap System / Oracle", 460, "#EAF7F0"),
    ("technician", "Battery QC Technician", 635, "#FFF6E8"),
    ("gateway", "Payment Gateway", 810, "#F6F0FF"),
]
for lid, name, y, fill in lanes:
    vertex("lane_" + lid, "", "swimlane;horizontal=0;startSize=42;html=1;rounded=0;fillColor=" + fill + ";swimlaneFillColor=" + fill + ";strokeColor=#A9B9CA;fontColor=#23415F;fontStyle=1;fontSize=15;", 24, y, 1945, 155)
    vertex("label_" + lid, name, "text;html=1;align=left;verticalAlign=middle;whiteSpace=wrap;fontSize=15;fontStyle=1;fontColor=#23415F;rotation=270;", 28, y + 8, 30, 139)

task = "rounded=1;whiteSpace=wrap;html=1;arcSize=12;fillColor=#FFFFFF;strokeColor=#2F6F9F;strokeWidth=2;fontColor=#1F3448;fontSize=22;spacing=8;"
good = task + "fillColor=#E7F5EA;strokeColor=#3F8A56;"
bad = task + "fillColor=#FFF0ED;strokeColor=#BC594A;"
diamond = "rhombus;whiteSpace=wrap;html=1;fillColor=#FFF8DB;strokeColor=#C7951B;strokeWidth=2;fontColor=#463914;fontSize=19;"
start = "ellipse;whiteSpace=wrap;html=1;aspect=fixed;fillColor=#D9F1DE;strokeColor=#32814A;strokeWidth=3;fontColor=#23432C;fontSize=12;"
end = "ellipse;whiteSpace=wrap;html=1;aspect=fixed;fillColor=#FCE1E1;strokeColor=#A43D3D;strokeWidth=4;fontColor=#532828;fontSize=12;"

# The normal flow moves from left to right. Each decision sends a labeled
# exception branch downward or to an ending event, away from the main route.
nodes = [
    ("start", "Start", start, 90, 155, 55, 55),
    ("request", "Arrive and request a swap", task, 180, 140, 190, 86),
    ("scan", "Scan vehicle and pack\n[READ]", task, 405, 322, 210, 86),
    ("validate", "Check account, station,\nbattery and stock [READ]", task, 650, 493, 240, 92),
    ("ready", "Valid request and\ncharged pack available?", diamond, 930, 490, 130, 100),
    ("deny", "Reject and audit\n[CREATE]", bad, 1095, 558, 205, 52),
    ("quote", "Reserve battery and\ncalculate fee", task, 1100, 480, 215, 72),
    ("approve", "Review quote and\napprove payment", task, 1360, 140, 205, 86),
    ("gateway", "Authorize payment", task, 1360, 845, 205, 78),
    ("paid", "Payment\napproved?", diamond, 1605, 833, 125, 100),
    ("fail", "Stop and audit\npayment failure", bad, 1760, 845, 200, 50),
    ("commit", "Save swap and payment\n[CREATE] records\n[UPDATE] battery states", good, 1430, 493, 235, 98),
    ("exchange", "Exchange the packs", task, 1675, 322, 210, 86),
    ("inspect", "Inspect returned pack\n[CREATE] check record", task, 1665, 670, 220, 82),
    ("passed", "Inspection\npassed?", diamond, 1400, 660, 125, 100),
    ("charge", "Send to charging rack\n[UPDATE] status", good, 1180, 660, 200, 64),
    ("repair", "Send to maintenance\n[UPDATE] status", bad, 1180, 727, 200, 58),
    ("ready_vehicle", "Confirm vehicle is ready", task, 1675, 140, 210, 86),
    ("finish", "Complete", end, 1890, 155, 55, 55),
    ("denied_end", "Request stopped", end, 1325, 555, 55, 55),
    ("failed_end", "Swap stopped", end, 1840, 900, 55, 55),
]
for n in nodes:
    vertex(*n)

edges = [
    ("e1", "start", "request", ""),
    ("e2", "request", "scan", ""),
    ("e3", "scan", "validate", ""),
    ("e4", "validate", "ready", ""),
    ("e5", "ready", "deny", "No"),
    ("e6", "ready", "quote", "Yes"),
    ("e7", "quote", "approve", ""),
    ("e8", "approve", "gateway", ""),
    ("e9", "gateway", "paid", ""),
    ("e10", "paid", "fail", "No"),
    ("e11", "paid", "commit", "Yes"),
    ("e12", "commit", "exchange", ""),
    ("e13", "exchange", "inspect", ""),
    ("e13b", "exchange", "ready_vehicle", ""),
    ("e14", "inspect", "passed", ""),
    ("e15", "passed", "charge", "Yes"),
    ("e16", "passed", "repair", "No"),
    ("e17", "ready_vehicle", "finish", ""),
    ("e18", "deny", "denied_end", ""),
    ("e19", "fail", "failed_end", ""),
]
for e in edges:
    edge(*e)

vertex("legend", "Normal flow runs left to right. Red steps show stopped requests. Green steps show approved work. [READ] look up  |  [CREATE] save a record  |  [UPDATE] change a record.", "text;html=1;align=left;verticalAlign=middle;whiteSpace=wrap;fontSize=13;fontColor=#40566D;", 45, 1000, 1800, 36)
OUT.write_bytes(minidom.parseString(tostring(root, encoding="utf-8")).toprettyxml(indent="  ", encoding="utf-8"))
print(f"Wrote {OUT}")
