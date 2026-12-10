"""Design system, custom CSS, and reusable HTML UI components for VoltSwap."""

import html
import streamlit as st

DISTRICT_COLORS = {
    "Nyarugenge": "#059669",
    "Gasabo": "#0284C7",
    "Kicukiro": "#7C3AED",
}

STATUS_COLORS = {
    "CHARGED": "#10B981",
    "IN_USE": "#0284C7",
    "CHARGING": "#3B82F6",
    "PENDING_INSPECTION": "#F59E0B",
    "MAINTENANCE": "#EF4444",
    "RETIRED": "#64748B",
}


def inject_global_css() -> None:
    """Inject enterprise fleet command-center CSS across the Streamlit app."""
    st.markdown(
        """
        <style>
        /* Layout & Typography */
        .block-container {
            padding-top: 1.4rem;
            padding-bottom: 2.5rem;
            max-width: 1440px;
        }
        h1, h2, h3, h4 {
            letter-spacing: -0.02em;
            color: #0F172A;
        }

        /* Dark Executive Sidebar */
        [data-testid="stSidebar"] {
            background: linear-gradient(180deg, #0B1324 0%, #111C33 100%);
            border-right: 1px solid #1E293B;
        }
        [data-testid="stSidebar"] * {
            color: #E2E8F0;
        }
        [data-testid="stSidebar"] .stCaption,
        [data-testid="stSidebar"] small {
            color: #94A3B8 !important;
        }
        [data-testid="stSidebar"] input {
            background-color: #1E293B !important;
            color: #F8FAFC !important;
            border: 1px solid #334155 !important;
            border-radius: 8px !important;
        }
        [data-testid="stSidebar"] .stRadio > div {
            gap: 0.3rem;
        }
        [data-testid="stSidebar"] .stRadio label {
            padding: 0.45rem 0.65rem;
            border-radius: 8px;
            transition: background-color 0.15s ease;
        }
        [data-testid="stSidebar"] .stRadio label:hover {
            background-color: rgba(16, 185, 129, 0.12);
        }
        [data-testid="stSidebar"] button {
            background-color: #1E293B !important;
            color: #F8FAFC !important;
            border: 1px solid #334155 !important;
            border-radius: 8px !important;
        }
        [data-testid="stSidebar"] button:hover {
            border-color: #10B981 !important;
            color: #34D399 !important;
        }

        /* Sidebar Brand Header */
        .vs-brand {
            display: flex;
            align-items: center;
            gap: 0.7rem;
            padding: 0.25rem 0 0.75rem 0;
            border-bottom: 1px solid rgba(148, 163, 184, 0.18);
            margin-bottom: 0.9rem;
        }
        .vs-brand-icon {
            width: 38px;
            height: 38px;
            border-radius: 10px;
            background: linear-gradient(135deg, #10B981, #0284C7);
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 1.25rem;
            font-weight: 800;
            color: #FFFFFF !important;
            box-shadow: 0 4px 12px rgba(16, 185, 129, 0.35);
        }
        .vs-brand-name {
            font-size: 1.15rem;
            font-weight: 700;
            color: #F8FAFC !important;
            line-height: 1.1;
        }
        .vs-brand-sub {
            font-size: 0.74rem;
            color: #94A3B8 !important;
            margin-top: 2px;
        }

        /* Status Pill inside Sidebar */
        .vs-sidebar-pill {
            background: rgba(15, 23, 42, 0.7);
            border: 1px solid rgba(148, 163, 184, 0.22);
            border-radius: 10px;
            padding: 0.65rem 0.75rem;
            margin: 0.55rem 0;
            font-size: 0.8rem;
            line-height: 1.45;
        }
        .vs-dot-green {
            display: inline-block;
            width: 8px; height: 8px;
            border-radius: 50%;
            background: #10B981;
            margin-right: 6px;
            box-shadow: 0 0 8px #10B981;
        }
        .vs-dot-red {
            display: inline-block;
            width: 8px; height: 8px;
            border-radius: 50%;
            background: #EF4444;
            margin-right: 6px;
            box-shadow: 0 0 8px #EF4444;
        }
        .vs-dot-amber {
            display: inline-block;
            width: 8px; height: 8px;
            border-radius: 50%;
            background: #F59E0B;
            margin-right: 6px;
        }

        /* Hero Page Header */
        .vs-hero {
            background: linear-gradient(135deg, #0F172A 0%, #173A63 65%, #0F4C5C 100%);
            border-radius: 14px;
            padding: 1.25rem 1.5rem;
            color: #F8FAFC;
            margin-bottom: 1.15rem;
            display: flex;
            justify-content: space-between;
            align-items: center;
            flex-wrap: wrap;
            gap: 1rem;
            box-shadow: 0 8px 24px rgba(15, 23, 42, 0.12);
        }
        .vs-hero-kicker {
            font-size: 0.72rem;
            text-transform: uppercase;
            letter-spacing: 0.09em;
            font-weight: 700;
            color: #34D399;
            margin-bottom: 0.25rem;
        }
        .vs-hero-title {
            font-size: 1.55rem;
            font-weight: 800;
            color: #FFFFFF;
            margin: 0;
            line-height: 1.2;
        }
        .vs-hero-sub {
            font-size: 0.88rem;
            color: #CBD5E1;
            margin: 0.3rem 0 0 0;
        }
        .vs-hero-badges {
            display: flex;
            gap: 0.5rem;
            flex-wrap: wrap;
            align-items: center;
        }
        .vs-badge {
            padding: 0.35rem 0.75rem;
            border-radius: 999px;
            font-size: 0.76rem;
            font-weight: 600;
            border: 1px solid rgba(255, 255, 255, 0.2);
            background: rgba(255, 255, 255, 0.1);
            color: #F8FAFC;
            white-space: nowrap;
        }
        .vs-badge-ok {
            background: rgba(16, 185, 129, 0.22);
            border-color: rgba(52, 211, 153, 0.5);
            color: #A7F3D0;
        }
        .vs-badge-warn {
            background: rgba(245, 158, 11, 0.22);
            border-color: rgba(251, 191, 36, 0.5);
            color: #FDE68A;
        }
        .vs-badge-err {
            background: rgba(239, 68, 68, 0.24);
            border-color: rgba(248, 113, 113, 0.55);
            color: #FECACA;
        }

        /* Elevated KPI Cards */
        .vs-kpi {
            background: #FFFFFF;
            border: 1px solid #E2E8F0;
            border-radius: 12px;
            padding: 0.95rem 1.05rem;
            box-shadow: 0 2px 8px rgba(15, 23, 42, 0.04);
            border-top: 3px solid #10B981;
            height: 100%;
        }
        .vs-kpi.blue { border-top-color: #0284C7; }
        .vs-kpi.amber { border-top-color: #F59E0B; }
        .vs-kpi.red { border-top-color: #EF4444; }
        .vs-kpi.purple { border-top-color: #7C3AED; }
        .vs-kpi.slate { border-top-color: #334155; }
        .vs-kpi-label {
            font-size: 0.75rem;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 0.04em;
            color: #64748B;
            margin-bottom: 0.35rem;
        }
        .vs-kpi-value {
            font-size: 1.55rem;
            font-weight: 800;
            color: #0F172A;
            font-variant-numeric: tabular-nums;
            line-height: 1.15;
        }
        .vs-kpi-foot {
            font-size: 0.77rem;
            color: #64748B;
            margin-top: 0.35rem;
        }

        /* Section Cards */
        .vs-card {
            background: #FFFFFF;
            border: 1px solid #E2E8F0;
            border-radius: 12px;
            padding: 1rem 1.15rem;
            box-shadow: 0 2px 8px rgba(15, 23, 42, 0.04);
            margin-bottom: 1rem;
        }
        .vs-section-title {
            font-size: 1.02rem;
            font-weight: 700;
            color: #0F172A;
            margin-bottom: 0.25rem;
        }
        .vs-section-sub {
            font-size: 0.82rem;
            color: #64748B;
            margin-bottom: 0.75rem;
        }

        /* Tabs Polish */
        .stTabs [data-baseweb="tab-list"] {
            gap: 0.45rem;
            background: #FFFFFF;
            padding: 0.35rem;
            border-radius: 10px;
            border: 1px solid #E2E8F0;
            margin-bottom: 0.9rem;
        }
        .stTabs [data-baseweb="tab"] {
            border-radius: 8px;
            padding: 0.45rem 0.9rem;
            font-weight: 600;
            color: #475569;
        }
        .stTabs [aria-selected="true"] {
            background: #0F172A !important;
            color: #FFFFFF !important;
        }

        /* Provenance Banner */
        .vs-provenance {
            background: #EFF6FF;
            border: 1px solid #BFDBFE;
            border-left: 4px solid #0284C7;
            border-radius: 8px;
            padding: 0.65rem 0.9rem;
            font-size: 0.82rem;
            color: #1E3A8A;
            margin-bottom: 0.9rem;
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
    """Render a consistent top hero header.

    badges: list of (text, tone) where tone is 'ok', 'warn', 'err', or 'neutral'.
    """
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


def render_kpi_card(
    col,
    label: str,
    value: str,
    footnote: str,
    accent: str = "emerald",
) -> None:
    """Render an elevated KPI stat card inside a Streamlit column."""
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
    """Display a clean data-scope / provenance banner."""
    st.markdown(
        f'<div class="vs-provenance">{html.escape(message)}</div>',
        unsafe_allow_html=True,
    )
