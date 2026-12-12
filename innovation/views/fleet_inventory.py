# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Battery Fleet, Bench QC Inspections, and Multi-Station Stock Rebalancing."""

import altair as alt
import oracledb
import streamlit as st

from db import call_log_inspection, call_rebalance_stock, run_query_df
from styles import STATUS_COLORS, render_hero, render_kpi_card


def render(conn, ctx: dict[str, str]) -> None:
    gate_ok = ctx["dml_gate"] == "ALLOWED"
    render_hero(
        kicker="Battery Service",
        title="Batteries and Checks",
        subtitle="Check battery charge and condition, record a check, or move batteries between stations.",
        badges=[
            ("Connected", "ok"),
            ("Changes allowed today" if gate_ok else "Changes blocked today", "ok" if gate_ok else "warn"),
        ],
    )

    tab1, tab2, tab3 = st.tabs(
        [
            "Battery List",
            "Check a Battery",
            "Move Batteries",
        ]
    )

    # ---------------------------------------------------------
    # Tab 1: Fleet Inventory & Health Grading
    # ---------------------------------------------------------
    with tab1:
        bat_df = run_query_df(
            conn,
            """
            SELECT
                b.battery_id,
                b.serial_number,
                m.model_id,
                m.model_name,
                m.capacity_kwh,
                NVL(b.current_station_id, 'IN_TRANSIT / ON_ROAD') AS station_location,
                b.current_soc_pct,
                b.health_status,
                b.total_swaps,
                m.rated_cycles,
                ROUND((b.total_swaps / NULLIF(m.rated_cycles, 0)) * 100, 1) AS cycle_wear_pct,
                felicien_admin.fn_get_battery_health_grade(b.battery_id) AS lifecycle_grade
            FROM felicien_admin.BATTERIES b
            JOIN felicien_admin.BATTERY_MODELS m ON b.model_id = m.model_id
            ORDER BY b.battery_id
            """,
        )

        f1, f2, f3 = st.columns(3)
        with f1:
            sel_models = st.multiselect("Battery Model", sorted(bat_df["MODEL_NAME"].unique()), default=sorted(bat_df["MODEL_NAME"].unique()))
        with f2:
            sel_statuses = st.multiselect("Health Status", sorted(bat_df["HEALTH_STATUS"].unique()), default=sorted(bat_df["HEALTH_STATUS"].unique()))
        with f3:
            sel_grades = st.multiselect("Battery Life", sorted(bat_df["LIFECYCLE_GRADE"].unique()), default=sorted(bat_df["LIFECYCLE_GRADE"].unique()))

        filtered = bat_df[
            bat_df["MODEL_NAME"].isin(sel_models)
            & bat_df["HEALTH_STATUS"].isin(sel_statuses)
            & bat_df["LIFECYCLE_GRADE"].isin(sel_grades)
        ]

        k1, k2, k3, k4 = st.columns(4)
        ready_cnt = int(((filtered["HEALTH_STATUS"] == "CHARGED") & (filtered["CURRENT_SOC_PCT"] >= 90)).sum())
        pend_cnt = int((filtered["HEALTH_STATUS"] == "PENDING_INSPECTION").sum())
        retire_cnt = int(filtered["LIFECYCLE_GRADE"].isin(["RETIRE_IMMEDIATE", "GRADE_D_RETIRE_CANDIDATE"]).sum())
        mean_soc = float(filtered["CURRENT_SOC_PCT"].mean()) if not filtered.empty else 0.0

        render_kpi_card(k1, "Batteries Shown", f"{len(filtered)}", f"of {len(bat_df)} total batteries", "blue")
        render_kpi_card(k2, "Ready for Swap", f"{ready_cnt}", "At least 90% charge", "emerald")
        render_kpi_card(k3, "Need a Check", f"{pend_cnt}", "Waiting for inspection", "amber")
        render_kpi_card(k4, "Average Charge", f"{mean_soc:.1f}%", f"{retire_cnt} batteries near end of life", "red" if retire_cnt else "slate")

        st.markdown("<div style='height:0.75rem;'></div>", unsafe_allow_html=True)

        c_left, c_right = st.columns(2)
        with c_left:
            grade_counts = filtered.groupby(["LIFECYCLE_GRADE", "HEALTH_STATUS"]).size().reset_index(name="PACKS")
            ch_grade = (
                alt.Chart(grade_counts)
                .mark_bar(cornerRadiusTopLeft=4, cornerRadiusTopRight=4)
                .encode(
                    x=alt.X("LIFECYCLE_GRADE:N", title="PL/SQL Lifecycle Grade", axis=alt.Axis(labelAngle=-15)),
                    y=alt.Y("PACKS:Q", title="Pack Count"),
                    color=alt.Color(
                        "HEALTH_STATUS:N",
                        title="Status",
                        scale=alt.Scale(domain=list(STATUS_COLORS.keys()), range=list(STATUS_COLORS.values())),
                    ),
                    tooltip=["LIFECYCLE_GRADE:N", "HEALTH_STATUS:N", "PACKS:Q"],
                )
                .properties(height=250, title="Lifecycle Grade & Operational Status Distribution")
            )
            st.altair_chart(ch_grade, width="stretch")

        with c_right:
            ch_scatter = (
                alt.Chart(filtered)
                .mark_circle(size=75, opacity=0.8)
                .encode(
                    x=alt.X("TOTAL_SWAPS:Q", title="Lifetime Swap Cycles"),
                    y=alt.Y("CURRENT_SOC_PCT:Q", title="Current SoC (%)", scale=alt.Scale(domain=[0, 105])),
                    color=alt.Color("MODEL_NAME:N", title="Model"),
                    tooltip=["BATTERY_ID:N", "MODEL_NAME:N", "STATION_LOCATION:N", "HEALTH_STATUS:N", "CURRENT_SOC_PCT:Q", "TOTAL_SWAPS:Q", "LIFECYCLE_GRADE:N"],
                )
                .properties(height=250, title="SoC% vs Lifetime Cycles")
            )
            st.altair_chart(ch_scatter, width="stretch")

        st.dataframe(
            filtered,
            width="stretch",
            hide_index=True,
            height=360,
            column_config={
                "CURRENT_SOC_PCT": st.column_config.ProgressColumn("SoC (%)", min_value=0, max_value=100, format="%d%%"),
                "CYCLE_WEAR_PCT": st.column_config.ProgressColumn("Cycle Wear (%)", min_value=0, max_value=100, format="%.1f%%"),
            },
        )
        st.download_button(
            "Download Battery Fleet Report (CSV)",
            data=filtered.to_csv(index=False).encode("utf-8"),
            file_name="voltswap_battery_fleet.csv",
            mime="text/csv",
        )

    # ---------------------------------------------------------
    # Tab 2: QC Bench Inspection Terminal
    # ---------------------------------------------------------
    with tab2:
        st.subheader("Check a Battery")
        st.caption("Save the check result and update the battery’s status.")

        all_bats = run_query_df(
            conn,
            """
            SELECT battery_id, health_status, current_soc_pct, NVL(current_station_id, 'ON_ROAD') AS stn,
                   battery_id || ' [' || health_status || ', ' || current_soc_pct || '% @ ' || NVL(current_station_id, 'ON_ROAD') || ']' AS label
            FROM felicien_admin.BATTERIES
            ORDER BY CASE WHEN health_status = 'PENDING_INSPECTION' THEN 0 ELSE 1 END, battery_id
            """,
        )

        col_form, col_hist = st.columns([2, 3])
        with col_form:
            with st.form("qc_inspection_form"):
                sel_bat_lbl = st.selectbox("Select Battery Pack", all_bats["LABEL"].tolist())
                sel_bat_id = sel_bat_lbl.split(" ")[0]
                inspector = st.text_input("Staff name", value="Tech_Kigali_QC01")
                phys_res = st.selectbox(
                    "What did you find?",
                    ["PASSED", "VOLTAGE_NORMAL", "MINOR_SCRATCH", "TERMINAL_WEAR", "FLAGGED_TEST", "FAILED_DEGRADED"],
                )
                target_status = st.selectbox("Battery status after inspection", ["CHARGED", "CHARGING", "MAINTENANCE", "RETIRED"])
                remarks = st.text_area("Notes", value="Battery check completed.")
                qc_submit = st.form_submit_button("Save Check", type="primary", width="stretch")

            if qc_submit:
                try:
                    res = call_log_inspection(conn, sel_bat_id, inspector.strip(), phys_res, remarks.strip(), target_status)
                    st.success(f"Inspection `{res['inspection_id']}` recorded! Effective battery status: `{res['effective_status']}`.")
                except oracledb.DatabaseError as db_err:
                    conn.rollback()
                    st.error("The inspection could not be saved. Check the battery and inspection details.")
                    with st.expander("Technical error details"):
                        st.code(str(db_err))

        with col_hist:
            st.markdown("**Recent Inspections**")
            insp_df = run_query_df(
                conn,
                """
                SELECT inspection_id, battery_id, inspector_name,
                       TO_CHAR(inspection_date, 'YYYY-MM-DD HH24:MI') AS inspected_at,
                       physical_result, remarks
                FROM felicien_admin.BATTERY_INSPECTIONS
                ORDER BY inspection_date DESC, inspection_id DESC
                FETCH FIRST 40 ROWS ONLY
                """,
            )
            st.dataframe(insp_df, width="stretch", hide_index=True, height=400)

    # ---------------------------------------------------------
    # Tab 3: Multi-Station Stock Rebalancing
    # ---------------------------------------------------------
    with tab3:
        st.subheader("Move Batteries Between Stations")
        st.caption("Only batteries with at least 90% charge can be moved.")

        inv_df = run_query_df(
            conn,
            """
            SELECT s.station_id, s.station_name, s.district, m.model_id, m.model_name,
                   COUNT(CASE WHEN b.health_status = 'CHARGED' AND b.current_soc_pct >= 90 THEN 1 END) AS ready_packs,
                   COUNT(CASE WHEN b.health_status = 'PENDING_INSPECTION' THEN 1 END) AS pending_qc,
                   COUNT(b.battery_id) AS total_docked
            FROM felicien_admin.STATIONS s
            CROSS JOIN felicien_admin.BATTERY_MODELS m
            LEFT JOIN felicien_admin.BATTERIES b
              ON b.current_station_id = s.station_id AND b.model_id = m.model_id
            GROUP BY s.station_id, s.station_name, s.district, m.model_id, m.model_name
            ORDER BY ready_packs DESC, s.station_id, m.model_id
            """,
        )

        col_reb, col_mat = st.columns([2, 3])
        with col_reb:
            station_ids = sorted(inv_df["STATION_ID"].unique().tolist())
            model_ids = sorted(inv_df["MODEL_ID"].unique().tolist())
            surplus_stns = inv_df[inv_df["READY_PACKS"] > 0]["STATION_ID"].unique().tolist() or station_ids

            with st.form("rebalance_form"):
                from_stn = st.selectbox("Move from station", surplus_stns)
                to_stn = st.selectbox("Move to station", [s for s in station_ids if s != from_stn] or station_ids)
                reb_model = st.selectbox("Battery Model", model_ids)
                qty = st.number_input("Number of batteries", min_value=1, max_value=10, value=1)
                reb_submit = st.form_submit_button("Transfer Batteries", type="primary", width="stretch")

            if reb_submit:
                try:
                    res = call_rebalance_stock(conn, from_stn, to_stn, reb_model, int(qty))
                    if res["moved_count"] > 0:
                        st.success(res["status_message"])
                    else:
                        st.warning(res["status_message"])
                except oracledb.DatabaseError as db_err:
                    conn.rollback()
                    st.error("The batteries could not be moved. Check the station stock and weekday or holiday rules.")
                    with st.expander("Technical error details"):
                        st.code(str(db_err))

        with col_mat:
            st.markdown("**Live Hub Stock Matrix (Ready CHARGED Packs vs Pending QC)**")
            st.dataframe(inv_df, width="stretch", hide_index=True, height=400)
