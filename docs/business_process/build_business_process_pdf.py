# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Build a print-ready Phase I business-process explanation PDF."""
from pathlib import Path
from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.pagesizes import landscape, letter
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import inch
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak

OUT = Path(__file__).with_name("business_process_explanation.pdf")
styles = getSampleStyleSheet()
styles.add(ParagraphStyle(name="MainTitle", parent=styles["Title"], fontName="Helvetica-Bold", fontSize=20, leading=24, textColor=colors.HexColor("#163B62"), alignment=TA_CENTER, spaceAfter=10))
styles.add(ParagraphStyle(name="Section", parent=styles["Heading2"], fontSize=13, leading=15, textColor=colors.HexColor("#1D5C83"), spaceBefore=6, spaceAfter=3))
styles.add(ParagraphStyle(name="SmallBody", parent=styles["BodyText"], fontSize=8.5, leading=10.5, spaceAfter=3))
styles.add(ParagraphStyle(name="SmallCell", parent=styles["BodyText"], fontSize=8, leading=10))

def P(text, style="SmallBody"):
    return Paragraph(text, styles[style])

story = [P("VoltSwap Passenger EV Battery Swap", "MainTitle"),
         P("Phase I — Business Process Modeling | INSY 8311 | Felicien Nshimiyumukiza | 20251SEN197", "SmallBody"),
         P("Process purpose", "Section"),
         P("Coordinate a safe passenger-electric-vehicle battery exchange across the VoltSwap station network. The workflow validates the customer, returned pack, compatible charged stock, and payment before recording an atomic swap. The returned pack then enters quality inspection and charging or maintenance."),
         P("Participants and responsibilities", "Section")]
rows = [
 [P("Swimlane", "SmallCell"), P("Responsibility", "SmallCell"), P("Information handled", "SmallCell")],
 [P("EV driver / fleet customer", "SmallCell"), P("Arrives with a depleted pack, presents vehicle/account, reviews quote, authorizes payment, confirms readiness.", "SmallCell"), P("Vehicle plate, customer request, quote and confirmation.", "SmallCell")],
 [P("Station attendant", "SmallCell"), P("Scans vehicle and returned pack, submits request, carries out physical exchange.", "SmallCell"), P("Station, vehicle, returned and issued pack serials.", "SmallCell")],
 [P("VoltSwap system / Oracle", "SmallCell"), P("Checks eligibility/compatibility, reserves stock, calculates fee, records swap/payment, updates pack states and audit.", "SmallCell"), P("Customer, station, model, SoC, inventory, payment, audit rows.", "SmallCell")],
 [P("Battery QC technician", "SmallCell"), P("Inspects returned pack and routes it to charging or maintenance.", "SmallCell"), P("Inspection verdict, remarks, pack status.", "SmallCell")],
 [P("Payment gateway", "SmallCell"), P("Authorizes selected payment and returns approved/declined result.", "SmallCell"), P("Payment method, amount and authorization outcome.", "SmallCell")],
]
t=Table(rows,colWidths=[1.55*inch,4.65*inch,3.4*inch],repeatRows=1)
t.setStyle(TableStyle([("BACKGROUND",(0,0),(-1,0),colors.HexColor("#1D5278")),("TEXTCOLOR",(0,0),(-1,0),colors.white),("GRID",(0,0),(-1,-1),0.45,colors.HexColor("#B7C7D5")),("VALIGN",(0,0),(-1,-1),"TOP"),("ROWBACKGROUNDS",(0,1),(-1,-1),[colors.white,colors.HexColor("#F3F7FA")]),("LEFTPADDING",(0,0),(-1,-1),6),("RIGHTPADDING",(0,0),(-1,-1),6),("TOPPADDING",(0,0),(-1,-1),3),("BOTTOMPADDING",(0,0),(-1,-1),3)]))
story += [t, Spacer(1,6), P("Normal flow", "Section")]
steps = [
    "1. The driver arrives and requests an exchange. The attendant scans the vehicle plate and returned battery serial.",
    "2. Oracle validates the active account, selected station, returned-pack state, and model compatibility. It checks for a charged pack meeting the release threshold.",
    "3. If eligible stock exists, Oracle reserves a matching pack and calculates the fee. The driver reviews the quote.",
    "4. The payment gateway authorizes the selected payment method. If approved, Oracle commits the swap and payment together, changes the issued pack to IN_USE and the returned pack to PENDING_INSPECTION, and records an audit event.",
    "5. The attendant completes the physical exchange. The QC technician inspects the returned pack. A passing pack moves to CHARGING; a failed pack is isolated for maintenance. The driver confirms the vehicle is ready and departs.",
]
story += [P("<br/>".join(steps)), P("Decision and exception paths", "Section"),
          P("Invalid customer/pack, incompatible model, or unavailable charged inventory ends as a denied request with an audit record. A declined payment does not commit swap/payment changes and is recorded as a failure. A failed post-swap inspection routes the returned battery to maintenance rather than charging."),
          P("Data operations and controls", "Section"),
          P("[READ] customer, station, model, pack state, and inventory lookups. [CREATE] swap, payment, inspection, and audit records. [UPDATE] reservation, issued-pack state, returned-pack state, and inspection/charge status. The database procedure applies the transactional data changes atomically; physical bay actions remain operator steps. The diagram records the normal workflow and its exception branches."),
          P("Dataset boundary", "Section"),
          P("GA-EVLRU supplies an aggregate modeled BSS demand series derived from EV charging data. It does not provide individual car swaps, stations, or vehicle classes. This process describes the VoltSwap target workflow; it does not imply that the dataset contains observed records for these steps."),
          P("Reference files: business_process_diagram.drawio (editable) and business_process_diagram.pdf (visual process).", "SmallBody")]

def footer(canvas, doc):
    canvas.saveState(); canvas.setFont("Helvetica",8); canvas.setFillColor(colors.HexColor("#60758A"))
    canvas.drawString(0.55*inch,0.35*inch,"VoltSwap | Phase I Business Process")
    canvas.drawRightString(10.4*inch,0.35*inch,f"Page {doc.page}")
    canvas.restoreState()

doc=SimpleDocTemplate(str(OUT),pagesize=landscape(letter),rightMargin=.55*inch,leftMargin=.55*inch,topMargin=.45*inch,bottomMargin=.6*inch,title="VoltSwap Phase I Business Process")
doc.build(story,onFirstPage=footer,onLaterPages=footer)
print(f"Wrote {OUT}")
