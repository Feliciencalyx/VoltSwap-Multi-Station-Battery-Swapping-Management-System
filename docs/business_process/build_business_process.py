# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Create a diagrams.net file that contains the supplied BPM image."""
from base64 import b64encode
from pathlib import Path
from xml.etree.ElementTree import Element, SubElement, tostring
from xml.dom import minidom

BASE = Path(__file__).parent
IMAGE = BASE / "business_process_diagram.png"
OUT = BASE / "business_process_diagram.drawio"
root = Element("mxfile", host="app.diagrams.net", modified="2026-12-12T00:00:00.000Z", agent="VoltSwap Phase I", version="24.7.17", type="device")
diagram = SubElement(root, "diagram", id="voltswap-phase-i", name="VoltSwap BPMN")
model = SubElement(diagram, "mxGraphModel", dx="1428", dy="1188", grid="1", gridSize="10", guides="1", tooltips="1", connect="1", arrows="1", fold="1", page="1", pageScale="1", pageWidth="1428", pageHeight="1188", math="0", shadow="0")
graph = SubElement(model, "root")
SubElement(graph, "mxCell", id="0")
SubElement(graph, "mxCell", id="1", parent="0")
image_data = "data:image/png;base64," + b64encode(IMAGE.read_bytes()).decode("ascii")
cell = SubElement(graph, "mxCell", id="supplied_bpmn", value="", style="shape=image;html=1;aspect=fixed;verticalLabelPosition=bottom;verticalAlign=top;image=" + image_data + ";", vertex="1", parent="1")
SubElement(cell, "mxGeometry", x="0", y="0", width="1428", height="1188", **{"as": "geometry"})
OUT.write_bytes(minidom.parseString(tostring(root, encoding="utf-8")).toprettyxml(indent="  ", encoding="utf-8"))
print(f"Wrote image-backed diagrams.net file: {OUT}")
