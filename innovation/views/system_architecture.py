# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Oracle PDB Diagnostics, Centralized PL/SQL Config, and Architecture Diagrams."""

from pathlib import Path
import streamlit as st

from db import run_query_df
from styles import render_hero, render_kpi_card

REPO_ROOT = Path(__file__).resolve().parents[2]


def render(conn, ctx: dict[str, str]) -> None:
    render_hero(
        kicker="Database Infrastructure & Capstone Architecture",
        title="System & Schema Explorer",
        subtitle="Live Oracle 23ai/26ai PDB diagnostics, centralized pkg_voltswap_config tariffs, live row counts across all 10 tables, and project architecture diagrams.",
        badges=[(f"PDB: {ctx['pdb_name']}", "ok"), (f"User: {ctx['session_user']}", "neutral")],
    )

    tab1, tab2 = st.tabs(["PDB Diagnostics & Config", "Architecture Diagrams (ERD / BPMN / Pipeline)"])

    with tab1:
        counts_df = run_query_df(
            conn,
            """
            SELECT 'STATIONS' AS table_name, 'Operational Hub Master (Fixture)' AS role, COUNT(*) AS row_count FROM felicien_admin.STATIONS
            UNION ALL SELECT 'BATTERY_MODELS', 'EV Car Battery Spec Catalog', COUNT(*) FROM felicien_admin.BATTERY_MODELS
            UNION ALL SELECT 'BATTERIES', 'Individual Automotive Pack Inventory', COUNT(*) FROM felicien_admin.BATTERIES
            UNION ALL SELECT 'CUSTOMERS', 'EV Car Drivers & Fleet Accounts', COUNT(*) FROM felicien_admin.CUSTOMERS
            UNION ALL SELECT 'STATION_DAILY_METRICS', '92-Day Generated Station Metrics (Fixture)', COUNT(*) FROM felicien_admin.STATION_DAILY_METRICS
            UNION ALL SELECT 'STATION_DISRUPTIONS', 'Generated Outage Fixtures', COUNT(*) FROM felicien_admin.STATION_DISRUPTIONS
            UNION ALL SELECT 'SWAP_TRANSACTIONS', 'Atomic Car Swap Ledger', COUNT(*) FROM felicien_admin.SWAP_TRANSACTIONS
            UNION ALL SELECT 'PAYMENTS', 'Immutable Settlement Records', COUNT(*) FROM felicien_admin.PAYMENTS
            UNION ALL SELECT 'BATTERY_INSPECTIONS', 'QC Bench Inspection Audit', COUNT(*) FROM felicien_admin.BATTERY_INSPECTIONS
            UNION ALL SELECT 'BSS_HOURLY_DEMAND', 'GA-EVLRU Modeled Aggregate Demand', COUNT(*) FROM felicien_admin.BSS_HOURLY_DEMAND
            UNION ALL SELECT 'HOLIDAYS', 'RW Public Holiday Calendar', COUNT(*) FROM felicien_admin.HOLIDAYS
            UNION ALL SELECT 'AUDIT_LOG', 'Autonomous Security Audit Trail', COUNT(*) FROM felicien_admin.AUDIT_LOG
            """,
        )

        k1, k2, k3, k4 = st.columns(4)
        render_kpi_card(k1, "Active PDB", ctx["pdb_name"], f"Session User: {ctx['session_user']}", "emerald")
        render_kpi_card(k2, "Tracked Tables", f"{len(counts_df)}", "9 operational + 1 source + 2 security", "blue")
        render_kpi_card(k3, "Total Rows", f"{int(counts_df['ROW_COUNT'].sum()):,}", "Live verified counts", "purple")
        render_kpi_card(k4, "Base Tariff Rate", "350 RWF/kWh", "From pkg_voltswap_config", "slate")

        st.markdown("<div style='height:0.75rem;'></div>", unsafe_allow_html=True)
        col_t, col_c = st.columns([3, 2])
        with col_t:
            st.subheader("Live Oracle Table Row Counts")
            st.dataframe(
                counts_df,
                width="stretch",
                hide_index=True,
                column_config={"ROW_COUNT": st.column_config.NumberColumn("Row Count", format="%,d")},
            )

        with col_c:
            st.subheader("Centralized Rules (`pkg_voltswap_config`)")
            import pandas as pd

            with conn.cursor() as cur:
                v_rate = cur.var(float)
                v_priv = cur.var(float)
                v_taxi = cur.var(float)
                v_fleet = cur.var(float)
                v_soc = cur.var(int)
                v_min_e = cur.var(float)
                v_ga = cur.var(float)
                v_gb = cur.var(float)
                v_gc = cur.var(float)
                cur.execute(
                    """
                    BEGIN
                        :rate  := felicien_admin.pkg_voltswap_config.c_base_rate_rwf;
                        :priv  := felicien_admin.pkg_voltswap_config.c_priv_car_discount;
                        :taxi  := felicien_admin.pkg_voltswap_config.c_taxi_discount;
                        :fleet := felicien_admin.pkg_voltswap_config.c_fleet_discount;
                        :soc   := felicien_admin.pkg_voltswap_config.c_min_release_soc_pct;
                        :mine  := felicien_admin.pkg_voltswap_config.c_min_energy_kwh;
                        :ga    := felicien_admin.pkg_voltswap_config.c_grade_a_max_pct;
                        :gb    := felicien_admin.pkg_voltswap_config.c_grade_b_max_pct;
                        :gc    := felicien_admin.pkg_voltswap_config.c_grade_c_max_pct;
                    END;
                    """,
                    {
                        "rate": v_rate,
                        "priv": v_priv,
                        "taxi": v_taxi,
                        "fleet": v_fleet,
                        "soc": v_soc,
                        "mine": v_min_e,
                        "ga": v_ga,
                        "gb": v_gb,
                        "gc": v_gc,
                    },
                )
            cfg_df = pd.DataFrame(
                [
                    ("c_base_rate_rwf", f"{v_rate.getvalue():.2f} RWF/kWh"),
                    ("c_priv_car_discount", f"{v_priv.getvalue() * 100:.0f}%"),
                    ("c_taxi_discount", f"{v_taxi.getvalue() * 100:.0f}%"),
                    ("c_fleet_discount", f"{v_fleet.getvalue() * 100:.0f}%"),
                    ("c_min_release_soc_pct", f"{v_soc.getvalue()}%"),
                    ("c_min_energy_kwh", f"{v_min_e.getvalue():.2f} kWh"),
                    ("c_grade_a_max_pct", f"< {v_ga.getvalue():.0f}% cycles"),
                    ("c_grade_b_max_pct", f"< {v_gb.getvalue():.0f}% cycles"),
                    ("c_grade_c_max_pct", f"< {v_gc.getvalue():.0f}% cycles"),
                ],
                columns=["CONSTANT_NAME", "CONFIGURED_VALUE"],
            )
            st.dataframe(cfg_df, width="stretch", hide_index=True)

    with tab2:
        diagrams = [
            ("Physical 3NF Entity-Relationship Diagram (Phase II / IV)", REPO_ROOT / "docs" / "design" / "erd.png"),
            ("BPMN 5-Swimlane Business Process Diagram (Phase I)", REPO_ROOT / "docs" / "business_process" / "business_process_diagram.png"),
            ("8-Stage Data Engineering & ETL Pipeline (Phase IV)", REPO_ROOT / "docs" / "pipeline" / "data_pipeline.png"),
        ]
        for label, img_path in diagrams:
            with st.expander(label, expanded=(label.startswith("Physical"))):
                if img_path.exists():
                    st.image(str(img_path), width="stretch")
                else:
                    st.info(f"Diagram not found at `{img_path}`.")
