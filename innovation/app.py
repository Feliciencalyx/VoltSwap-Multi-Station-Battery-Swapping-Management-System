# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""VoltSwap battery swap app."""

import os
import sys
from pathlib import Path
import oracledb
import streamlit as st

APP_DIR = Path(__file__).resolve().parent
if str(APP_DIR) not in sys.path:
    sys.path.insert(0, str(APP_DIR))

from db import connect_pdb, get_session_context  # noqa: E402
from styles import inject_global_css, render_hero  # noqa: E402
from views import (  # noqa: E402
    customers_ledger,
    fleet_inventory,
    overview,
    security_governance,
    stations_analytics,
    swap_terminal,
)

# ============================================================================
# Course:       INSY 8311 – Database Development with PL/SQL
# Instructor:   Eric Maniraguha
# Student Name: NSHIMYUMUKIZA Felicien (ID: 20251SEN197, Group B)
# Project Name: VoltSwap Multi-Station Electric Car Battery Swapping Management System
# File:         innovation/app.py
# ============================================================================

st.set_page_config(
    page_title="VoltSwap",
    page_icon="⚡",
    layout="wide",
    initial_sidebar_state="expanded",
)

inject_global_css()

try:
    APP_SECRETS = st.secrets
except st.errors.StreamlitSecretNotFoundError:
    APP_SECRETS = {}

DB_USER = os.getenv("DB_USER", APP_SECRETS.get("DB_USER", "voltswap_app"))
DB_HOST = os.getenv("DB_HOST", APP_SECRETS.get("DB_HOST", "localhost"))
DB_PORT = os.getenv("DB_PORT", str(APP_SECRETS.get("DB_PORT", "1521")))
DB_SERVICE = os.getenv("DB_SERVICE", APP_SECRETS.get("DB_SERVICE", "b_197_felicien_voltswap_db"))
ENV_PASS = os.getenv("DB_PASS", APP_SECRETS.get("DB_PASS", ""))

# Sidebar Branding & Connection Controls
st.sidebar.markdown(
    """
    <div class="vs-brand">
        <div class="vs-brand-icon">⚡</div>
        <div>
        <div class="vs-brand-name">VoltSwap</div>
        <div class="vs-brand-sub">Battery Swap Operations</div>
        </div>
    </div>
    """,
    unsafe_allow_html=True,
)

with st.sidebar.expander("Database Connection", expanded=not bool(ENV_PASS)):
    st.caption(f"Host: `{DB_HOST}:{DB_PORT}`")
    st.caption(f"Service: `{DB_SERVICE}`")
    st.caption(f"User: `{DB_USER}`")
    db_pass_input = st.text_input(
        "Database Password",
        value=ENV_PASS,
        type="password",
        placeholder="Enter PDB password",
        label_visibility="collapsed",
    )

NAV_ITEMS = [
    ("Overview", overview),
    ("Stations & Reports", stations_analytics),
    ("Process a Swap", swap_terminal),
    ("Batteries & Checks", fleet_inventory),
    ("Drivers & Payments", customers_ledger),
    ("Safety & Activity", security_governance),
]

nav_labels = [item[0] for item in NAV_ITEMS]
selected_label = st.sidebar.radio("Choose a page", nav_labels)

if st.sidebar.button("Refresh Data", width="stretch"):
    st.rerun()

conn, conn_err = connect_pdb(DB_USER, db_pass_input, DB_HOST, DB_PORT, DB_SERVICE)

if conn is None:
    st.sidebar.markdown(
        '<div class="vs-sidebar-pill"><span class="vs-dot-red"></span><strong>Disconnected</strong><br/>Waiting for Oracle PDB credentials</div>',
        unsafe_allow_html=True,
    )
    render_hero(
        kicker="Database Connection",
        title="Connect to VoltSwap",
        subtitle="Use the database settings in the left sidebar to connect and view station activity, process swaps, and manage batteries.",
        badges=[("Database connection required", "warn")],
    )
    st.warning(f"Database Connection Required: {conn_err}")
    st.info("Enter your database password under **Database Connection**, then refresh the page.")
    st.stop()

try:
    ctx = get_session_context(conn)
    gate_ok = ctx["dml_gate"] == "ALLOWED"
    dot_cls = "vs-dot-green" if gate_ok else "vs-dot-amber"
    gate_short = "Available" if gate_ok else "Closed on weekdays or public holidays"

    st.sidebar.markdown(
        f"""
        <div class="vs-sidebar-pill">
            <div><span class="vs-dot-green"></span><strong>Connected:</strong> {ctx['pdb_name']}</div>
            <div><span class="{dot_cls}"></span><strong>Operations:</strong> {gate_short}</div>
            <div style="color:#94A3B8; margin-top:4px;">Today: {ctx['db_date']}</div>
        </div>
        """,
        unsafe_allow_html=True,
    )

    st.sidebar.markdown("---")
    st.sidebar.caption("Start with **Overview** to see station and battery information.")

    view_map = dict(NAV_ITEMS)
    try:
        view_map[selected_label].render(conn, ctx)
    except oracledb.DatabaseError as db_err:
        st.error(f"The app could not load **{selected_label}**. Database message: `{db_err}`")
        st.info(
            "If this is a fresh PDB deployment, ensure `@innovation/grant_app_privileges.sql` has been executed on `b_197_felicien_voltswap_db`."
        )
finally:
    conn.close()
