"""Render the editable draw.io graph model to a one-page PDF preview."""
from pathlib import Path
import math
import re
import xml.etree.ElementTree as ET
from html import unescape
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A1, landscape
from reportlab.lib.utils import simpleSplit
from reportlab.lib import colors
from reportlab.pdfbase.pdfmetrics import stringWidth

BASE=Path(__file__).parent
source=BASE/"business_process_diagram.drawio"
out=BASE/"business_process_diagram.pdf"
root=ET.parse(source).getroot()
cells={c.get("id"):c for c in root.iter("mxCell")}
page_w,page_h=landscape(A1)
scale=min((page_w-44)/2020,(page_h-100)/1100)
ox=(page_w-2020*scale)/2
oy_top=48
c=canvas.Canvas(str(out),pagesize=(page_w,page_h),pageCompression=1)
c.setTitle("VoltSwap Business Process BPMN")

def geo(cell):
    g=cell.find("mxGeometry")
    return tuple(float(g.get(k,"0")) for k in ("x","y","width","height"))
def xy(x,y): return ox+x*scale, page_h-oy_top-y*scale
def color_from(style,key,default):
    m=re.search(r"(?:^|;)"+key+r"=([^;]+)",style)
    return colors.HexColor(m.group(1)) if m else colors.HexColor(default)
def label_lines(value):
    return unescape(value or "").replace("<br>","\n").replace("<br/>","\n").split("\n")

# Header
c.setFillColor(colors.HexColor("#15395B")); c.setFont("Helvetica-Bold",18)
c.drawString(ox,page_h-31,"VoltSwap Passenger EV Battery Swap | BPMN swimlanes")
c.setFillColor(colors.HexColor("#5B6B7D")); c.setFont("Helvetica",9)
c.drawString(ox,page_h-44,"Normal flow, exceptions, payment, battery safety, and data operations")

# Swimlane backgrounds and labels
for cell in cells.values():
    style=cell.get("style","")
    if "swimlane" not in style: continue
    x,y,w,h=geo(cell); px,py=xy(x,y+h)
    c.setFillColor(color_from(style,"fillColor","#F3F7FA")); c.setStrokeColor(colors.HexColor("#A9B9CA")); c.setLineWidth(.8)
    c.rect(px,py,w*scale,h*scale,fill=1,stroke=1)
    label=cell.get("id","").removeprefix("lane_")
    names={"driver":"EV DRIVER / FLEET CUSTOMER","attendant":"STATION ATTENDANT","oracle":"VOLTSWAP SYSTEM / ORACLE","technician":"BATTERY QC TECHNICIAN","gateway":"PAYMENT GATEWAY"}
    c.saveState(); c.translate(px+12,py+h*scale/2); c.rotate(90); c.setFillColor(colors.HexColor("#23415F")); c.setFont("Helvetica-Bold",8); c.drawCentredString(0,0,names.get(label,label.upper())); c.restoreState()

# Flow connectors behind activity nodes.
for cell in cells.values():
    if cell.get("edge")!="1": continue
    src=cells.get(cell.get("source")); dst=cells.get(cell.get("target"))
    if not src or not dst: continue
    sx,sy,sw,sh=geo(src); dx,dy,dw,dh=geo(dst)
    # Route sequence lines as right-angle connectors between shape borders.
    # This avoids the diagonal lines through other lanes in the old export.
    scx,scy=sx+sw/2,sy+sh/2; dcx,dcy=dx+dw/2,dy+dh/2
    if dcx >= scx:
        start_xy=(sx+sw,scy); end_xy=(dx,dcy)
    else:
        start_xy=(sx,scy); end_xy=(dx+dw,dcy)
    x1,y1=xy(*start_xy); x2,y2=xy(*end_xy)
    bend=(x1+x2)/2
    points=[(x1,y1),(bend,y1),(bend,y2),(x2,y2)]
    c.setStrokeColor(colors.HexColor("#52718F")); c.setFillColor(colors.HexColor("#52718F")); c.setLineWidth(1.3)
    path=c.beginPath(); path.moveTo(*points[0])
    for point in points[1:]: path.lineTo(*point)
    c.drawPath(path,fill=0,stroke=1)
    ax,ay=points[-1]; px,py=points[-2]; ang=math.atan2(ay-py,ax-px)
    c.saveState(); c.translate(ax,ay); c.rotate(math.degrees(ang)); p=c.beginPath(); p.moveTo(0,0); p.lineTo(-7,3.5); p.lineTo(-7,-3.5); p.close(); c.drawPath(p,fill=1,stroke=0); c.restoreState()
    lab=cell.get("value","")
    if lab:
        c.setFont("Helvetica-Bold",7); c.setFillColor(colors.HexColor("#3B536B")); c.drawCentredString(bend,(y1+y2)/2+5,lab)

# Nodes
for cid,cell in cells.items():
    if cell.get("vertex")!="1" or cid.startswith("lane_") or cid.startswith("label_") or cid in ("title","subtitle","legend"): continue
    x,y,w,h=geo(cell); px,top=xy(x,y); bw=w*scale; bh=h*scale; py=top-bh
    style=cell.get("style",""); fill=color_from(style,"fillColor","#FFFFFF"); stroke=color_from(style,"strokeColor","#2F6F9F")
    c.setFillColor(fill); c.setStrokeColor(stroke); c.setLineWidth(2 if "ellipse" in style or "rhombus" in style else 1.25)
    if "rhombus" in style:
        p=c.beginPath(); p.moveTo(px+bw/2,py+bh); p.lineTo(px+bw,py+bh/2); p.lineTo(px+bw/2,py); p.lineTo(px,py+bh/2); p.close(); c.drawPath(p,fill=1,stroke=1)
    elif "ellipse" in style: c.ellipse(px,py,px+bw,py+bh,fill=1,stroke=1)
    else: c.roundRect(px,py,bw,bh,6,fill=1,stroke=1)
    lines=[]; fs=13.0
    maxw=max(18,bw-16)
    for raw in label_lines(cell.get("value","")):
        lines.extend(simpleSplit(raw,"Helvetica",fs,maxw) or [""])
    while len(lines)*(fs+1.5)>bh-8 and fs>8.5: fs-=0.3
    lh=fs+1.5; total=len(lines)*lh; ty=py+(bh+total)/2-fs
    c.setFillColor(color_from(style,"fontColor","#1F3448")); c.setFont("Helvetica",fs)
    for line in lines:
        c.drawCentredString(px+bw/2,ty,line[:70]); ty-=lh

# Legend
legend="Data operations: [READ] lookup  |  [CREATE] swap, payment, inspection or audit  |  [UPDATE] reservation and pack state. Exception paths stop after a recorded denial."
c.setFillColor(colors.HexColor("#40566D")); c.setFont("Helvetica",8); c.drawString(ox,page_h-oy_top-1000*scale,legend)
c.setFillColor(colors.HexColor("#60758A")); c.setFont("Helvetica",7); c.drawString(ox,22,"VoltSwap | Phase I Business Process")
c.drawRightString(page_w-ox,22,"Editable source: business_process_diagram.drawio")
c.showPage(); c.save()
print(f"Wrote {out}")
