"""Build the Phase VII pipeline PNG; edit the stages below to update it."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).with_name("data_pipeline.png")
im = Image.new("RGB", (2000, 1260), "#f5f8fc")
d = ImageDraw.Draw(im)
f = ImageFont.truetype(r"C:\Windows\Fonts\arial.ttf", 22)
fb = ImageFont.truetype(r"C:\Windows\Fonts\arialbd.ttf", 26)
ft = ImageFont.truetype(r"C:\Windows\Fonts\arialbd.ttf", 42)
d.text((60, 35), "VoltSwap Data and Application Pipeline", font=ft, fill="#193657")
d.text((60, 95), "Current local build status | EV demand source, Oracle ARCHIVELOG, and application verified", font=f, fill="#52637a")
stages = [
 ("1 | Source data", "GA-EVLRU / GPL-3.0\n26,004 aggregate BSS\ndemand observations\nModeled EV demand", "#315d86"),
 ("2 | Audit and design", "Preserve source files\nDocument scope and limits\nNormalize demo swap model\nERD and dictionary", "#315d86"),
 ("3 | Oracle setup", "Local Oracle Free\nPDB: VoltSwap\nTablespaces configured\nARCHIVELOG + FRA active", "#2d7a59"),
 ("4 | Load and validate", "9 operational + source table\nBSS_HOURLY_DEMAND loaded\n34 fixture hubs / 3,128 days\nConstraints validated", "#315d86"),
 ("5 | PL/SQL", "Functions and procedures\nAtomic swap processing\nPackages and analytics\nInvalid legacy objects compiled", "#315d86"),
 ("6 | Security and audit", "Weekday / holiday guard\nAutonomous audit logging\nLeast-privilege app user\nBind-variable lookup", "#315d86"),
 ("7 | Innovation app", "Streamlit console\nRestricted Oracle account\nDashboard and swap UI\nLocal PDB connection verified", "#2d7a59"),
 ("8 | Defence outputs", "Phase reports and traces\nPresentation included\nDiagram sources included\nApp and test evidence", "#a36b22"),
]
positions=[(60,190),(550,190),(1040,190),(1530,190),(1530,700),(1040,700),(550,700),(60,700)]
bw,bh=410,340
for i,((head,body,color),(x,y)) in enumerate(zip(stages,positions)):
    d.rounded_rectangle((x,y,x+bw,y+bh),radius=20,fill="white",outline=color,width=4)
    d.rounded_rectangle((x,y,x+bw,y+66),radius=20,fill=color)
    d.rectangle((x,y+43,x+bw,y+66),fill=color)
    d.text((x+18,y+15),head,font=fb,fill="white")
    for j,line in enumerate(body.splitlines()): d.text((x+22,y+95+j*45),line,font=f,fill="#21324a")
    if i<3:
        d.line((x+bw,y+bh//2,x+bw+70,y+bh//2),fill="#6a819e",width=5)
        d.polygon([(x+bw+70,y+bh//2),(x+bw+53,y+bh//2-10),(x+bw+53,y+bh//2+10)],fill="#6a819e")
    elif i==3:
        d.line((x+bw//2,y+bh,x+bw//2,640),fill="#6a819e",width=5)
        d.polygon([(x+bw//2,640),(x+bw//2-10,623),(x+bw//2+10,623)],fill="#6a819e")
    elif i in (4,5,6):
        d.line((x,y+bh//2,x-70,y+bh//2),fill="#6a819e",width=5)
        d.polygon([(x-70,y+bh//2),(x-53,y+bh//2-10),(x-53,y+bh//2+10)],fill="#6a819e")
d.text((60, 1170),"GA-EVLRU provides aggregate modeled demand only; the station and transaction examples are generated demonstration fixtures.",font=f,fill="#52637a")
im.save(OUT)
print(f"Wrote {OUT}")
