# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Build the print-ready Phase VI report from its Markdown source."""
from pathlib import Path
import re

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    BaseDocTemplate, Frame, PageTemplate, Paragraph, Spacer, Table, TableStyle,
    PageBreak, KeepTogether,
)

ROOT = Path(__file__).resolve().parent
SOURCE = ROOT / "phase6_report.md"
OUTPUT = ROOT / "phase6_report.pdf"


def inline(text: str) -> str:
    text = text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    text = re.sub(r"`([^`]+)`", r'<font name="Courier">\1</font>', text)
    text = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", text)
    text = re.sub(r"\*(.+?)\*", r"<i>\1</i>", text)
    return text


styles = getSampleStyleSheet()
styles.add(ParagraphStyle(name="TitleCustom", parent=styles["Title"], fontName="Helvetica-Bold", fontSize=18, leading=22, textColor=colors.black, alignment=TA_CENTER, spaceAfter=11))
styles.add(ParagraphStyle(name="H2Custom", parent=styles["Heading2"], fontName="Helvetica-Bold", fontSize=12, leading=15, textColor=colors.black, spaceBefore=9, spaceAfter=5, keepWithNext=True))
styles.add(ParagraphStyle(name="H3Custom", parent=styles["Heading3"], fontName="Helvetica-Bold", fontSize=10.5, leading=13, textColor=colors.black, spaceBefore=6, spaceAfter=3, keepWithNext=True))
styles.add(ParagraphStyle(name="BodyCustom", parent=styles["BodyText"], fontSize=9.1, leading=13, spaceAfter=5))
styles.add(ParagraphStyle(name="BulletCustom", parent=styles["BodyText"], fontSize=9.1, leading=12.5, leftIndent=14, firstLineIndent=-8, spaceAfter=3))
styles.add(ParagraphStyle(name="CodeCustom", parent=styles["Code"], fontName="Courier", fontSize=7.7, leading=10, leftIndent=10, rightIndent=10, textColor=colors.black, backColor=colors.white, borderPadding=4, spaceBefore=4, spaceAfter=7))
styles.add(ParagraphStyle(name="TableCustom", parent=styles["BodyText"], fontSize=7.4, leading=9.5))


def draw_page(canvas, doc):
    canvas.saveState()
    width, height = A4
    canvas.setStrokeColor(colors.HexColor("#888888"))
    canvas.line(18 * mm, 15 * mm, width - 18 * mm, 15 * mm)
    canvas.setFont("Helvetica", 8)
    canvas.setFillColor(colors.black)
    canvas.drawString(18 * mm, 10 * mm, "VoltSwap | Phase VI Advanced Programming and Auditing")
    canvas.drawRightString(width - 18 * mm, 10 * mm, f"Page {doc.page}")
    canvas.restoreState()


class ReportDoc(BaseDocTemplate):
    def __init__(self, path):
        super().__init__(str(path), pagesize=A4, rightMargin=18*mm, leftMargin=18*mm, topMargin=17*mm, bottomMargin=21*mm, title="VoltSwap Phase VI Report", author="NSHIMYUMUKIZA Felicien")
        frame = Frame(self.leftMargin, self.bottomMargin, self.width, self.height, id="normal")
        self.addPageTemplates([PageTemplate(id="main", frames=frame, onPage=draw_page)])


def parse_markdown(text):
    lines = text.splitlines()
    story, paragraph, code = [], [], False
    table_rows = []

    def flush_paragraph():
        if paragraph:
            story.append(Paragraph(inline(" ".join(part.strip() for part in paragraph)), styles["BodyCustom"]))
            paragraph.clear()

    def flush_table():
        if not table_rows:
            return
        rows = []
        for idx, row in enumerate(table_rows):
            cells = [c.strip() for c in row.strip().strip("|").split("|")]
            if cells and all(re.fullmatch(r":?-{3,}:?", c.replace(" ", "")) for c in cells):
                continue
            rows.append([Paragraph(inline(c), styles["TableCustom"]) for c in cells])
        if rows:
            n = max(len(r) for r in rows)
            widths = [None] * n
            tab = Table(rows, colWidths=widths, repeatRows=1, hAlign="LEFT")
            tab.setStyle(TableStyle([
                ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#EEEEEE")),
                ("TEXTCOLOR", (0, 0), (-1, -1), colors.black),
                ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                ("GRID", (0, 0), (-1, -1), 0.35, colors.HexColor("#B9C8D0")),
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("LEFTPADDING", (0, 0), (-1, -1), 4),
                ("RIGHTPADDING", (0, 0), (-1, -1), 4),
                ("TOPPADDING", (0, 0), (-1, -1), 3),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
            ]))
            story.extend([Spacer(1, 3), tab, Spacer(1, 7)])
        table_rows.clear()

    for line in lines:
        if line.strip().startswith("```"):
            flush_paragraph()
            if code:
                story.append(Paragraph("<br/>".join(inline(x) or "&nbsp;" for x in code), styles["CodeCustom"]))
                code = False
            else:
                flush_table()
                code = []
            continue
        if isinstance(code, list):
            code.append(line)
            continue
        if not line.strip():
            flush_paragraph()
            flush_table()
            continue
        if line.startswith("|"):
            flush_paragraph()
            table_rows.append(line)
            continue
        flush_table()
        if line.startswith("# "):
            flush_paragraph()
            story.append(Paragraph(inline(line[2:]), styles["TitleCustom"]))
        elif line.startswith("## "):
            flush_paragraph()
            story.append(Paragraph(inline(line[3:]), styles["H2Custom"]))
        elif line.startswith("### "):
            flush_paragraph()
            story.append(Paragraph(inline(line[4:]), styles["H3Custom"]))
        elif line.startswith("---"):
            flush_paragraph()
            story.append(Spacer(1, 4))
        elif line.startswith("* ") or re.match(r"\d+\. ", line):
            flush_paragraph()
            body = line[2:] if line.startswith("* ") else re.sub(r"^\d+\. ", "", line)
            marker = "•" if line.startswith("* ") else "–"
            story.append(Paragraph(f"{marker} {inline(body)}", styles["BulletCustom"]))
        elif line.startswith("> "):
            flush_paragraph()
            story.append(Paragraph(f'<i>{inline(line[2:])}</i>', styles["BodyCustom"]))
        else:
            paragraph.append(line)
    flush_paragraph()
    flush_table()
    return story


if __name__ == "__main__":
    doc = ReportDoc(OUTPUT)
    doc.build(parse_markdown(SOURCE.read_text(encoding="utf-8")))
    print(f"Wrote {OUTPUT}")
