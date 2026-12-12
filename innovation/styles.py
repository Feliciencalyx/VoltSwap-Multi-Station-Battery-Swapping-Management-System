# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""VoltSwap app styling in a simple, low contrast palette."""

import html

import streamlit as st


DISTRICT_COLORS = {
    "Nyarugenge": "#587261",
    "Gasabo": "#59778B",
    "Kicukiro": "#9A684D",
}

STATUS_COLORS = {
    "CHARGED": "#587261",
    "IN_USE": "#59778B",
    "CHARGING": "#728C8B",
    "PENDING_INSPECTION": "#A77C38",
    "MAINTENANCE": "#A24E3D",
    "RETIRED": "#77756E",
}


def inject_global_css() -> None:
    """Use a quiet, practical style for the operations screens."""
    st.markdown(
        """
        <style>
        :root {
            --ink: #303630;
            --muted: #686e67;
            --line: #d9d8d1;
            --paper: #f7f6f2;
            --accent: #587261;
            --accent-soft: #e8eee8;
            --clay: #9a684d;
        }
        .block-container {
            max-width: 1360px;
            padding-top: 1.35rem;
            padding-bottom: 2.5rem;
        }
        body, [data-testid="stAppViewContainer"] {
            color: var(--ink);
            background: var(--paper);
        }
        h1, h2, h3, h4 { color: var(--ink); letter-spacing: 0; }
        [data-testid="stSidebar"] {
            background: #efeee8;
            border-right: 1px solid var(--line);
        }
        [data-testid="stSidebar"] * { color: var(--ink); }
        [data-testid="stSidebar"] .stCaption,
        [data-testid="stSidebar"] small { color: var(--muted) !important; }
        [data-testid="stSidebar"] input {
            background: #fff !important;
            color: var(--ink) !important;
            border: 1px solid var(--line) !important;
            border-radius: 4px !important;
        }
        [data-testid="stSidebar"] .stRadio > div { gap: 0.2rem; }
        [data-testid="stSidebar"] .stRadio label {
            padding: 0.38rem 0.55rem;
            border-radius: 3px;
        }
        [data-testid="stSidebar"] .stRadio label:hover { background: var(--accent-soft); }
        [data-testid="stSidebar"] button {
            background: #fff !important;
            color: var(--ink) !important;
            border: 1px solid var(--line) !important;
            border-radius: 4px !important;
        }
        [data-testid="stSidebar"] button:hover { border-color: var(--accent) !important; }

        .vs-brand {
            display: flex; align-items: center; gap: 0.65rem;
            padding: 0.25rem 0 0.8rem; border-bottom: 1px solid var(--line);
            margin-bottom: 0.9rem;
        }
        .vs-brand-icon {
            width: 34px; height: 34px; display: flex; align-items: center;
            justify-content: center; font-size: 1.1rem; color: #fff !important;
            background: var(--accent); border-radius: 4px;
        }
        .vs-brand-name { font-size: 1.1rem; font-weight: 700; color: var(--ink) !important; }
        .vs-brand-sub { font-size: 0.76rem; color: var(--muted) !important; }
        .vs-sidebar-pill {
            padding: 0.6rem 0.7rem; margin: 0.5rem 0; font-size: 0.82rem;
            line-height: 1.45; background: #fff; border: 1px solid var(--line);
            border-radius: 4px;
        }
        .vs-dot-green, .vs-dot-red, .vs-dot-amber {
            display: inline-block; width: 8px; height: 8px; border-radius: 50%; margin-right: 6px;
        }
        .vs-dot-green { background: #587261; }
        .vs-dot-red { background: #a24e3d; }
        .vs-dot-amber { background: #a77c38; }

        .vs-hero {
            padding: 1rem 1.2rem; margin-bottom: 1rem; color: var(--ink);
            background: #fff; border: 1px solid var(--line); border-left: 4px solid var(--accent);
            display: flex; justify-content: space-between; align-items: center;
            flex-wrap: wrap; gap: 0.8rem;
        }
        .vs-hero-kicker {
            font-size: 0.72rem; font-weight: 700; color: var(--accent);
            margin-bottom: 0.25rem;
        }
        .vs-hero-title { font-size: 1.55rem; font-weight: 700; color: var(--ink); margin: 0; line-height: 1.2; }
        .vs-hero-sub { font-size: 0.9rem; color: var(--muted); margin: 0.3rem 0 0; }
        .vs-hero-badges { display: flex; gap: 0.35rem; flex-wrap: wrap; align-items: center; }
        .vs-badge {
            padding: 0.25rem 0.5rem; font-size: 0.75rem; color: var(--ink);
            background: #f3f2ed; border: 1px solid var(--line); border-radius: 3px;
        }
        .vs-badge-ok { background: var(--accent-soft); border-color: #c5d2c5; color: #3d5a45; }
        .vs-badge-warn { background: #f5efe2; border-color: #dfcfaa; color: #765b27; }
        .vs-badge-err { background: #f5e9e5; border-color: #dfc1b7; color: #873f33; }

        .vs-kpi {
            background: #fff; border: 1px solid var(--line); border-top: 2px solid var(--accent);
            padding: 0.8rem 0.9rem; height: 100%;
        }
        .vs-kpi.blue { border-top-color: #59778b; }
        .vs-kpi.amber { border-top-color: #a77c38; }
        .vs-kpi.red { border-top-color: #a24e3d; }
        .vs-kpi.purple { border-top-color: #746579; }
        .vs-kpi.slate { border-top-color: #77756e; }
        .vs-kpi-label { font-size: 0.75rem; color: var(--muted); margin-bottom: 0.3rem; }
        .vs-kpi-value { font-size: 1.5rem; font-weight: 700; color: var(--ink); line-height: 1.15; }
        .vs-kpi-foot { font-size: 0.77rem; color: var(--muted); margin-top: 0.3rem; }
        .vs-card {
            background: #fff; border: 1px solid var(--line); padding: 0.9rem 1rem;
            margin-bottom: 0.9rem;
        }
        .vs-section-title { font-size: 1rem; font-weight: 700; color: var(--ink); margin-bottom: 0.25rem; }
        .vs-section-sub { font-size: 0.82rem; color: var(--muted); margin-bottom: 0.7rem; }
        .stTabs [data-baseweb="tab-list"] {
            gap: 0.35rem; background: transparent; padding: 0;
            border-bottom: 1px solid var(--line); margin-bottom: 0.85rem;
        }
        .stTabs [data-baseweb="tab"] { padding: 0.45rem 0.7rem; color: var(--muted); }
        .stTabs [aria-selected="true"] { color: var(--ink) !important; border-bottom: 2px solid var(--accent); }
        .vs-provenance {
            background: #f2f0e9; border: 1px solid var(--line); border-left: 3px solid var(--clay);
            padding: 0.6rem 0.8rem; font-size: 0.82rem; color: #4c4b45; margin-bottom: 0.85rem;
        }
        </style>
        """,
        unsafe_allow_html=True,
    )


def render_hero(
    kicker: str,
    title: str,
    subtitle: str,
    badges: list[tuple[str, str]] | None = None,
) -> None:
    """Render a plain heading with optional connection status labels."""
    badge_html = ""
    if badges:
        parts = []
        for text, tone in badges:
            cls = {
                "ok": "vs-badge vs-badge-ok",
                "warn": "vs-badge vs-badge-warn",
                "err": "vs-badge vs-badge-err",
            }.get(tone, "vs-badge")
            parts.append(f'<span class="{cls}">{html.escape(text)}</span>')
        badge_html = f'<div class="vs-hero-badges">{"".join(parts)}</div>'

    st.markdown(
        f"""
        <div class="vs-hero">
            <div>
                <div class="vs-hero-kicker">{html.escape(kicker)}</div>
                <h1 class="vs-hero-title">{html.escape(title)}</h1>
                <p class="vs-hero-sub">{html.escape(subtitle)}</p>
            </div>
            {badge_html}
        </div>
        """,
        unsafe_allow_html=True,
    )


def render_kpi_card(col, label: str, value: str, footnote: str, accent: str = "emerald") -> None:
    """Render one metric with a short label and explanation."""
    accent_cls = "" if accent == "emerald" else f" {accent}"
    col.markdown(
        f"""
        <div class="vs-kpi{accent_cls}">
            <div class="vs-kpi-label">{html.escape(label)}</div>
            <div class="vs-kpi-value">{html.escape(value)}</div>
            <div class="vs-kpi-foot">{html.escape(footnote)}</div>
        </div>
        """,
        unsafe_allow_html=True,
    )


def render_provenance_note(message: str) -> None:
    """Explain what source data or example values mean."""
    st.markdown(
        f'<div class="vs-provenance">{html.escape(message)}</div>',
        unsafe_allow_html=True,
    )
