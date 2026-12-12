# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Create a print-ready PDF from the BPM image supplied by the project owner."""
from pathlib import Path
from reportlab.pdfgen import canvas
from reportlab.lib.utils import ImageReader
from PIL import Image

BASE = Path(__file__).parent
SOURCE = BASE / "business_process_diagram.png"
OUT = BASE / "business_process_diagram.pdf"
with Image.open(SOURCE) as image:
    width, height = image.size
pdf = canvas.Canvas(str(OUT), pagesize=(width, height), pageCompression=1)
pdf.setTitle("VoltSwap Passenger EV Battery Swap BPMN")
pdf.drawImage(ImageReader(str(SOURCE)), 0, 0, width=width, height=height, preserveAspectRatio=True, anchor="c")
pdf.showPage()
pdf.save()
print(f"Wrote {OUT}")
