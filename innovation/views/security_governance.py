# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Security settings and activity history for VoltSwap operators."""

import datetime
import altair as alt
import streamlit as st

from db import call_safe_lookup, eval_dml_gate_for_date, run_query_df
from styles import render_hero, render_kpi_card


def render(conn, ctx: dict[str, str]) -> None:
    gate_ok = ctx["dml_gate"] == "ALLOWED"
    render_hero(
        kicker="System Safety",
        title="Safety and Activity",
        subtitle="See what changed, check when staff can make changes, and search for a driver safely.",
        badges=[
            (f"Today: {ctx['db_date']}", "neutral"),
            ("Changes allowed today" if gate_ok else "Changes blocked today", "ok" if gate_ok else "err"),
        ],
    )

    tab1, tab2, tab3 = st.tabs(
        [
            "Activity Log",
            "Weekday Rules and Holidays",
            "Safe Driver Search",
        ]
    )

    # ---------------------------------------------------------
    # Tab 1: Live Autonomous Audit Log
    # ---------------------------------------------------------
    with tab1:
        row_limit = st.select_slider("Number of actions to show", options=[50, 100, 250, 500], value=100)
        audit_df = run_query_df(
            conn,
            f"""
            SELECT log_id,
                   TO_CHAR(log_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS log_time,
                   db_user,
                   os_user,
                   target_table,
                   action_type,
                   action_result,
                   security_level,
                   record_id,
                   details
            FROM felicien_admin.AUDIT_LOG
            ORDER BY log_id DESC
            FETCH FIRST {int(row_limit)} ROWS ONLY
            """,
        )

        f1, f2, f3 = st.columns(3)
        with f1:
            res_filter = st.multiselect("Action Result", ["ALLOWED", "DENIED"], default=["ALLOWED", "DENIED"], format_func=lambda x: {"ALLOWED":"Allowed", "DENIED":"Blocked"}[x])
        with f2:
            tbl_opts = sorted(audit_df["TARGET_TABLE"].dropna().unique().tolist()) if not audit_df.empty else []
            tbl_filter = st.multiselect("Data Area", tbl_opts, default=tbl_opts)
        with f3:
            sec_opts = sorted(audit_df["SECURITY_LEVEL"].dropna().unique().tolist()) if not audit_df.empty else []
            sec_filter = st.multiselect("Security Level", sec_opts, default=sec_opts)

        flt = audit_df
        if not audit_df.empty:
            flt = audit_df[
                audit_df["ACTION_RESULT"].isin(res_filter)
                & audit_df["TARGET_TABLE"].isin(tbl_filter)
                & audit_df["SECURITY_LEVEL"].isin(sec_filter)
            ]

        total_ev = len(flt)
        allowed_ev = int((flt["ACTION_RESULT"] == "ALLOWED").sum()) if total_ev else 0
        denied_ev = int((flt["ACTION_RESULT"] == "DENIED").sum()) if total_ev else 0
        crit_ev = int(flt["SECURITY_LEVEL"].isin(["VIOLATION", "CRITICAL"]).sum()) if total_ev else 0

        k1, k2, k3, k4 = st.columns(4)
        render_kpi_card(k1, "Actions Shown", f"{total_ev}", "Saved in the activity record", "blue")
        render_kpi_card(k2, "Allowed Actions", f"{allowed_ev}", "Changes that were saved", "emerald")
        render_kpi_card(k3, "Blocked Actions", f"{denied_ev}", "Changes that were stopped", "red" if denied_ev else "slate")
        render_kpi_card(k4, "Serious Alerts", f"{crit_ev}", "Needs staff review", "amber" if crit_ev else "slate")

        st.markdown("<div style='height:0.75rem;'></div>", unsafe_allow_html=True)

        if not flt.empty:
            c1, c2 = st.columns(2)
            with c1:
                agg_tbl = flt.groupby(["TARGET_TABLE", "ACTION_RESULT"]).size().reset_index(name="EVENTS")
                ch_tbl = (
                    alt.Chart(agg_tbl)
                    .mark_bar(cornerRadiusTopLeft=4, cornerRadiusTopRight=4)
                    .encode(
                        x=alt.X("TARGET_TABLE:N", title="Protected Table", axis=alt.Axis(labelAngle=-15)),
                        y=alt.Y("EVENTS:Q", title="Audit Events"),
                        color=alt.Color(
                            "ACTION_RESULT:N",
                            scale=alt.Scale(domain=["ALLOWED", "DENIED"], range=["#587261", "#9A684D"]),
                        ),
                        tooltip=["TARGET_TABLE:N", "ACTION_RESULT:N", "EVENTS:Q"],
                    )
                    .properties(height=230, title="Audit Events by Protected Table & Outcome")
                )
                st.altair_chart(ch_tbl, width="stretch")

            with c2:
                agg_sec = flt.groupby("SECURITY_LEVEL").size().reset_index(name="EVENTS")
                ch_sec = (
                    alt.Chart(agg_sec)
                    .mark_arc(innerRadius=45, outerRadius=90)
                    .encode(
                        theta="EVENTS:Q",
                        color=alt.Color(
                            "SECURITY_LEVEL:N",
                            scale=alt.Scale(
                                domain=["INFO", "WARNING", "VIOLATION", "CRITICAL"],
                                range=["#59778B", "#A77C38", "#9A684D", "#713f32"],
                            ),
                        ),
                        tooltip=["SECURITY_LEVEL:N", "EVENTS:Q"],
                    )
                    .properties(height=230, title="Security Severity Distribution")
                )
                st.altair_chart(ch_sec, width="stretch")

        st.dataframe(flt, width="stretch", hide_index=True, height=360)
        st.download_button(
            "Download Security Audit Log (CSV)",
            data=flt.to_csv(index=False).encode("utf-8"),
            file_name="voltswap_audit_log.csv",
            mime="text/csv",
        )

    # ---------------------------------------------------------
    # Tab 2: Weekday rules and holiday information
    # ---------------------------------------------------------
    with tab2:
        col_sim, col_hol = st.columns([2, 3])
        with col_sim:
            st.subheader("Check if Changes Are Allowed")
            st.caption("Changes are blocked Monday to Friday and on listed public holidays. Other weekend days are open.")
            test_date = st.date_input("Choose a date", value=datetime.date.today())
            verdict = eval_dml_gate_for_date(conn, test_date.strftime("%Y-%m-%d"))
            if verdict == "ALLOWED":
                st.success(f"**{test_date.strftime('%A, %Y-%m-%d')}**: Changes are allowed.")
            else:
                st.error(f"**{test_date.strftime('%A, %Y-%m-%d')}**: Changes are blocked.")

            st.markdown("---")
            st.markdown("**Active protection rules**")
            with st.expander("View the technical protection details"):
                st.markdown(
                    """
                - `TRG_COMPOUND_SWAPS_AUDIT` (`SWAP_TRANSACTIONS`) — Compound trigger evaluating statement-level date rule + row-level SoC >= 90% safety + bulk `AFTER STATEMENT` audit logging.
                - `TRG_GUARD_PAYMENTS_DML` (`PAYMENTS`) — Blocks weekday and holiday changes; keeps completed payments locked.
                - `TRG_GUARD_BATTERIES_DML` (`BATTERIES`) — Guards inventory mutations and records `ALLOWED`/`DENIED`.
                - `TRG_GUARD_STATIONS_DML` (`STATIONS`) — Guards hub metadata mutations and records `ALLOWED`/`DENIED`.
                """
                )

        with col_hol:
            st.subheader("Public Holidays")
            hol_df = run_query_df(
                conn,
                """
                SELECT holiday_id,
                       TO_CHAR(holiday_date, 'YYYY-MM-DD (DY)') AS holiday_date,
                       holiday_name,
                       country_code,
                       is_active
                FROM felicien_admin.HOLIDAYS
                ORDER BY holiday_date
                """,
            )
            st.dataframe(hol_df, width="stretch", hide_index=True)

    # ---------------------------------------------------------
    # Tab 3: Bind-Variable SQL Injection Lab
    # ---------------------------------------------------------
    with tab3:
        st.subheader("Find a Driver")
        st.caption("Search by vehicle plate. The search text cannot run database commands.")

        if "sqli_plate_val" not in st.session_state:
            st.session_state["sqli_plate_val"] = "RAB 101C"

        p1, p2, p3, p4 = st.columns(4)
        if p1.button("Example: RAB 101C", width="stretch"):
            st.session_state["sqli_plate_val"] = "RAB 101C"
        if p2.button("Unsafe test input 1", width="stretch"):
            st.session_state["sqli_plate_val"] = "X' OR '1'='1"
        if p3.button("Unsafe test input 2", width="stretch"):
            st.session_state["sqli_plate_val"] = "' OR 1=1--"
        if p4.button("Unsafe test input 3", width="stretch"):
            st.session_state["sqli_plate_val"] = "'; DROP TABLE CUSTOMERS;--"

        plate_input = st.text_input("Vehicle plate", key="sqli_plate_val")

        if st.button("Search Driver", type="primary"):
            matched = call_safe_lookup(conn, plate_input)
            if matched > 0:
                res_df = run_query_df(
                    conn,
                    """
                    SELECT customer_id, customer_name, customer_phone, vehicle_plate, account_status
                    FROM felicien_admin.CUSTOMERS
                    WHERE UPPER(TRIM(vehicle_plate)) = :b_plate
                    """,
                    {"b_plate": plate_input.strip().upper()},
                )
                st.success(f"Found **{matched}** matching driver record(s):")
                st.dataframe(res_df, width="stretch", hide_index=True)
            else:
                st.warning(f"No driver matched **{plate_input}**. The input was handled safely as plain text.")

        with st.expander("Why this search is safe"):
            st.markdown("The app treats what you type as search text, not as a database command.")
