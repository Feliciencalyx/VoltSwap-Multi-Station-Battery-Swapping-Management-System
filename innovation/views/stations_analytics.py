# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Station status, activity comparisons, and service trends."""

import json
import altair as alt
import pandas as pd
import streamlit as st

from db import check_station_availability, format_rwf, run_query_df, run_scalar
from styles import render_hero, render_kpi_card


def render(conn, ctx: dict[str, str]) -> None:
    render_hero(
        kicker="Stations",
        title="Stations & Reports",
        subtitle="Compare station activity, follow service trends, and identify locations that may need support.",
        badges=[(f"Connected to {ctx['pdb_name']}", "ok")],
    )

    tab1, tab2, tab3, tab4 = st.tabs(
        [
            "Station List",
            "Compare Stations",
            "Changes Over Time",
            "Stations to Check",
        ]
    )

    # ---------------------------------------------------------
    # Tab 1: Leaderboard & Live PL/SQL Hub Inspector
    # ---------------------------------------------------------
    with tab1:
        countries_df = run_query_df(conn, "SELECT country_code, country_name FROM felicien_admin.COUNTRIES ORDER BY country_name")
        country_names = dict(zip(countries_df["COUNTRY_NAME"], countries_df["COUNTRY_CODE"]))
        country_label = st.selectbox("Country", list(country_names), index=list(country_names).index("Rwanda") if "Rwanda" in country_names else 0)
        country_code = country_names[country_label]
        districts_df = run_query_df(conn, "SELECT DISTINCT district FROM felicien_admin.STATIONS WHERE country_code = :cc ORDER BY district", {"cc": country_code})
        district_options = districts_df["DISTRICT"].tolist()
        if not district_options:
            st.info(f"No station locations are registered in {country_label} yet. The country is ready for station records.")
        st.caption("Rwanda stations shown here are sample data. Add station locations to show them in other countries.")
        f1, f2, f3 = st.columns([2, 1, 2])
        with f1:
            districts = st.multiselect(
                "Choose Districts",
                district_options,
                default=district_options,
            )
        with f2:
            status_filter = st.selectbox("Station State", ["ALL", "ACTIVE", "MAINTENANCE", "OFFLINE"], format_func=lambda x: {"ALL":"All", "ACTIVE":"Open", "MAINTENANCE":"Being Repaired", "OFFLINE":"Closed"}[x])
        with f3:
            search_kw = st.text_input("Search Station ID / Name", placeholder="e.g. KGL_001 or Nyabugogo")

        if districts:
            placeholders = ", ".join([f":d{i}" for i in range(len(districts))])
            params = {f"d{i}": d for i, d in enumerate(districts)}
            params["country_code"] = country_code
            extra_where = []
            if status_filter != "ALL":
                extra_where.append("s.station_status = :st_status")
                params["st_status"] = status_filter
            if search_kw.strip():
                extra_where.append("(UPPER(s.station_id) LIKE :kw OR UPPER(s.station_name) LIKE :kw)")
                params["kw"] = f"%{search_kw.strip().upper()}%"

            where_clause = f"WHERE s.country_code = :country_code AND s.district IN ({placeholders})"
            if extra_where:
                where_clause += " AND " + " AND ".join(extra_where)

            hub_df = run_query_df(
                conn,
                f"""
                SELECT
                    s.station_id,
                    s.station_code,
                    s.station_name,
                    s.country_code,
                    s.admin_region,
                    s.district,
                    s.station_status,
                    s.total_bays AS swap_spaces,
                    s.vulnerability_score,
                    NVL(SUM(v.total_swaps_completed), 0) AS total_92d_throughput,
                    ROUND(NVL(AVG(v.avg_daily_throughput), 0), 1) AS avg_daily_swaps,
                    ROUND(NVL(AVG(v.mean_swap_duration_min), 0), 2) AS mean_swap_min,
                    NVL(SUM(v.total_monthly_disruptions), 0) AS total_outages
                FROM felicien_admin.STATIONS s
                LEFT JOIN felicien_admin.vw_station_monthly_summary v ON s.station_id = v.station_id
                {where_clause}
                GROUP BY s.station_id, s.station_code, s.station_name, s.country_code, s.admin_region, s.district,
                         s.station_status, s.total_bays, s.vulnerability_score
                ORDER BY total_92d_throughput DESC
                """,
                params,
            )

            col_tbl, col_insp = st.columns([3, 2])
            with col_tbl:
                st.subheader(f"Station List ({len(hub_df)})")
                st.dataframe(
                    hub_df,
                    width="stretch",
                    hide_index=True,
                    height=430,
                    column_config={
                        "VULNERABILITY_SCORE": st.column_config.ProgressColumn(
                            "Risk Score", min_value=0.0, max_value=5.0, format="%.3f"
                        ),
                        "TOTAL_92D_THROUGHPUT": st.column_config.NumberColumn("92d Throughput", format="%,d"),
                        "AVG_DAILY_SWAPS": st.column_config.NumberColumn("Avg/Day", format="%.1f"),
                    },
                )
                st.download_button(
                    "Download Hub Leaderboard (CSV)",
                    data=hub_df.to_csv(index=False).encode("utf-8"),
                    file_name="voltswap_station_leaderboard.csv",
                    mime="text/csv",
                )

            with col_insp:
                st.subheader("Station Information")
                st.caption("Select a station to see recent swaps, revenue, and charged batteries on hand.")
                if not hub_df.empty:
                    sel_hub = st.selectbox("Select Station Hub", hub_df["STATION_ID"].tolist(), key="insp_hub")
                    raw_json = run_scalar(
                        conn,
                        "SELECT felicien_admin.pkg_voltswap_ops.get_station_summary_json(:sid) FROM dual",
                        {"sid": sel_hub},
                    )
                    parsed = json.loads(raw_json)
                    m1, m2 = st.columns(2)
                    render_kpi_card(m1, "Ledger Swaps", f"{parsed.get('total_swaps', 0)}", f"{parsed.get('district', '')} District", "blue")
                    render_kpi_card(m2, "Station Revenue", format_rwf(parsed.get("revenue_rwf", 0)), f"{parsed.get('energy_kwh', 0)} kWh dispensed", "emerald")

                    st.markdown("<div style='height:0.65rem;'></div>", unsafe_allow_html=True)
                    models_df = run_query_df(conn, "SELECT model_id, model_name, capacity_kwh FROM felicien_admin.BATTERY_MODELS ORDER BY capacity_kwh")
                    st.markdown("**Charged Batteries by Model**")
                    avail_rows = []
                    for _, mr in models_df.iterrows():
                        cnt = check_station_availability(conn, sel_hub, mr["MODEL_ID"])
                        avail_rows.append(
                            {
                                "Model": mr["MODEL_NAME"],
                                "Capacity (kWh)": float(mr["CAPACITY_KWH"]),
                                "Ready Charged Packs (SoC >= 90%)": cnt,
                            }
                        )
                    st.dataframe(pd.DataFrame(avail_rows), width="stretch", hide_index=True)

                    with st.expander("Technical details"):
                        st.json(parsed)
        else:
            st.info("Choose at least one district to see stations.")

    # ---------------------------------------------------------
    # Compare activity across stations.
    # ---------------------------------------------------------
    with tab2:
        st.subheader("Compare Station Activity")
        st.caption("See which stations handled the most swaps over the reporting period.")

        rank_df = run_query_df(
            conn,
            """
            WITH station_totals AS (
                SELECT
                    s.district,
                    s.station_id,
                    s.station_name,
                    s.total_bays AS swap_spaces,
                    SUM(m.swap_throughput) AS total_92d_swaps,
                    ROUND(AVG(m.swap_throughput), 1) AS avg_daily_swaps
                FROM felicien_admin.STATIONS s
                JOIN felicien_admin.STATION_DAILY_METRICS m ON s.station_id = m.station_id
                GROUP BY s.district, s.station_id, s.station_name, s.total_bays
            )
            SELECT
                district,
                station_id,
                station_name,
                swap_spaces,
                total_92d_swaps,
                avg_daily_swaps,
                RANK()       OVER (PARTITION BY district ORDER BY total_92d_swaps DESC) AS district_rank,
                DENSE_RANK() OVER (ORDER BY total_92d_swaps DESC)                      AS network_dense_rank,
                ROW_NUMBER() OVER (PARTITION BY district ORDER BY total_92d_swaps DESC) AS row_num
            FROM station_totals
            ORDER BY district, district_rank
            """,
        )
        chart_rank = (
            alt.Chart(rank_df)
            .mark_bar(cornerRadiusTopRight=4, cornerRadiusBottomRight=4)
            .encode(
                y=alt.Y("STATION_ID:N", sort=alt.EncodingSortField(field="TOTAL_92D_SWAPS", order="descending"), title="Station Hub"),
                x=alt.X("TOTAL_92D_SWAPS:Q", title="Total 92-Day Swaps"),
                color=alt.Color(
                    "DISTRICT:N",
                    scale=alt.Scale(range=["#587261", "#59778B", "#9A684D", "#728C8B", "#A77C38"]),
                ),
                tooltip=[
                    alt.Tooltip("STATION_ID:N", title="Hub"),
                    alt.Tooltip("STATION_NAME:N", title="Name"),
                    alt.Tooltip("DISTRICT:N", title="District"),
                    alt.Tooltip("DISTRICT_RANK:Q", title="District Rank"),
                    alt.Tooltip("NETWORK_DENSE_RANK:Q", title="Network Rank"),
                    alt.Tooltip("TOTAL_92D_SWAPS:Q", title="92-Day Swaps", format=","),
                ],
            )
            .properties(height=540)
        )
        col_rc, col_rt = st.columns([3, 2])
        with col_rc:
            st.altair_chart(chart_rank, width="stretch")
        with col_rt:
            st.dataframe(rank_df, width="stretch", hide_index=True, height=540)

    # ---------------------------------------------------------
    # Review monthly and weekly activity trends.
    # ---------------------------------------------------------
    with tab3:
        st.subheader("Activity and Service Trends")
        all_hubs = run_query_df(conn, "SELECT station_id FROM felicien_admin.STATIONS ORDER BY station_id")["STATION_ID"].tolist()
        default_hubs = [h for h in ["KGL_020", "KGL_024", "KGL_027", "KGL_001", "KGL_002", "KGL_029"] if h in all_hubs]
        sel_mom_hubs = st.multiselect("Compare Stations", all_hubs, default=default_hubs)

        if sel_mom_hubs:
            ph = ", ".join([f":s{i}" for i in range(len(sel_mom_hubs))])
            smap = {f"s{i}": sid for i, sid in enumerate(sel_mom_hubs)}
            mom_df = run_query_df(
                conn,
                f"""
                WITH monthly_perf AS (
                    SELECT
                        s.station_id,
                        s.district,
                        TO_CHAR(m.operation_date, 'YYYY-MM') AS op_month,
                        SUM(m.swap_throughput) AS monthly_swaps,
                        NVL((SELECT SUM(d.outage_count)
                             FROM felicien_admin.STATION_DISRUPTIONS d
                             WHERE d.station_id = s.station_id
                               AND d.month_recorded = TO_CHAR(m.operation_date, 'YYYY-MM')), 0) AS monthly_outages
                    FROM felicien_admin.STATIONS s
                    JOIN felicien_admin.STATION_DAILY_METRICS m ON s.station_id = m.station_id
                    GROUP BY s.station_id, s.district, TO_CHAR(m.operation_date, 'YYYY-MM')
                )
                SELECT
                    station_id,
                    district,
                    op_month,
                    monthly_swaps,
                    LAG(monthly_swaps, 1)  OVER (PARTITION BY station_id ORDER BY op_month) AS prev_month_swaps,
                    LEAD(monthly_swaps, 1) OVER (PARTITION BY station_id ORDER BY op_month) AS next_month_swaps,
                    monthly_swaps - NVL(LAG(monthly_swaps, 1) OVER (PARTITION BY station_id ORDER BY op_month), monthly_swaps) AS mom_delta,
                    monthly_outages
                FROM monthly_perf
                WHERE station_id IN ({ph})
                ORDER BY station_id, op_month
                """,
                smap,
            )
            chart_mom = (
                alt.Chart(mom_df)
                .mark_line(point=True, strokeWidth=2.5)
                .encode(
                    x=alt.X("OP_MONTH:N", title="Month", axis=alt.Axis(labelAngle=0)),
                    y=alt.Y("MONTHLY_SWAPS:Q", title="Monthly Fixture Swaps"),
                    color=alt.Color("STATION_ID:N", title="Station"),
                    tooltip=[
                        alt.Tooltip("STATION_ID:N", title="Station"),
                        alt.Tooltip("OP_MONTH:N", title="Month"),
                        alt.Tooltip("MONTHLY_SWAPS:Q", title="Swaps", format=","),
                        alt.Tooltip("MOM_DELTA:Q", title="MoM Delta", format="+,"),
                        alt.Tooltip("MONTHLY_OUTAGES:Q", title="Outages"),
                    ],
                )
                .properties(height=270)
            )
            st.altair_chart(chart_mom, width="stretch")
            st.dataframe(mom_df, width="stretch", hide_index=True)

        st.markdown("---")
        st.subheader("Network Activity Over Time")
        roll_df = run_query_df(
            conn,
            """
            WITH daily_network AS (
                SELECT
                    operation_date,
                    SUM(swap_throughput) AS daily_network_swaps,
                    SUM(customers_served) AS daily_drivers
                FROM felicien_admin.STATION_DAILY_METRICS
                GROUP BY operation_date
            )
            SELECT
                operation_date,
                daily_network_swaps,
                daily_drivers,
                SUM(daily_network_swaps) OVER (ORDER BY operation_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total_swaps,
                ROUND(AVG(daily_network_swaps) OVER (ORDER BY operation_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS moving_avg_7day
            FROM daily_network
            ORDER BY operation_date
            """,
        )
        roll_df["OPERATION_DATE"] = pd.to_datetime(roll_df["OPERATION_DATE"])
        base = alt.Chart(roll_df).encode(x=alt.X("OPERATION_DATE:T", title="Operation Date"))
        bars = base.mark_bar(opacity=0.35, color="#94A3B8").encode(
            y=alt.Y("DAILY_NETWORK_SWAPS:Q", title="Daily Swaps & 7-Day Moving Avg"),
            tooltip=[
                alt.Tooltip("OPERATION_DATE:T", title="Date"),
                alt.Tooltip("DAILY_NETWORK_SWAPS:Q", title="Daily Swaps", format=","),
                alt.Tooltip("MOVING_AVG_7DAY:Q", title="7-Day MA", format=",.1f"),
                alt.Tooltip("RUNNING_TOTAL_SWAPS:Q", title="Cumulative Swaps", format=","),
            ],
        )
        line = base.mark_line(color="#059669", strokeWidth=2.5).encode(y="MOVING_AVG_7DAY:Q")
        st.altair_chart((bars + line).properties(height=280), width="stretch")

    # ---------------------------------------------------------
    # Identify stations that may need service attention.
    # ---------------------------------------------------------
    with tab4:
        st.subheader("Stations to Review")
        st.caption("These priority scores use generated demonstration data. Review them as examples, not measured risk assessments.")
        vuln_df = run_query_df(
            conn,
            """
            WITH risk_profile AS (
                SELECT
                    s.station_id,
                    s.station_name,
                    s.district,
                    s.total_bays AS swap_spaces,
                    s.distance_to_hub_m,
                    s.vulnerability_score AS vuln_score,
                    NVL((SELECT SUM(d.outage_count) FROM felicien_admin.STATION_DISRUPTIONS d WHERE d.station_id = s.station_id), 0) AS total_outages,
                    NVL((SELECT SUM(m.swap_throughput) FROM felicien_admin.STATION_DAILY_METRICS m WHERE m.station_id = s.station_id), 0) AS total_swaps
                FROM felicien_admin.STATIONS s
            )
            SELECT
                station_id,
                station_name,
                district,
                swap_spaces,
                distance_to_hub_m,
                vuln_score,
                total_outages,
                total_swaps,
                NTILE(4) OVER (ORDER BY vuln_score ASC, total_outages ASC) AS risk_quartile,
                ROUND(PERCENT_RANK() OVER (ORDER BY vuln_score ASC), 2)   AS pct_rank,
                CASE NTILE(4) OVER (ORDER BY vuln_score ASC, total_outages ASC)
                    WHEN 4 THEN 'Q4 CRITICAL PRIORITY'
                    WHEN 3 THEN 'Q3 ELEVATED WATCH'
                    WHEN 2 THEN 'Q2 MODERATE'
                    ELSE        'Q1 RESILIENT'
                END AS priority_tier
            FROM risk_profile
            ORDER BY vuln_score DESC, total_outages DESC
            """,
        )

        tier_palette = {
            "Q4 CRITICAL PRIORITY": "#9A684D",
            "Q3 ELEVATED WATCH": "#A77C38",
            "Q2 MODERATE": "#59778B",
            "Q1 RESILIENT": "#587261",
        }
        scatter = (
            alt.Chart(vuln_df)
            .mark_circle(opacity=0.85, stroke="#303630", strokeWidth=0.6)
            .encode(
                x=alt.X("VULN_SCORE:Q", title="Vulnerability Score (0 - 5)"),
                y=alt.Y("TOTAL_SWAPS:Q", title="92-Day Fixture Throughput"),
                size=alt.Size("TOTAL_OUTAGES:Q", title="Outage Count", scale=alt.Scale(range=[80, 650])),
                color=alt.Color(
                    "PRIORITY_TIER:N",
                    title="Risk Tier",
                    scale=alt.Scale(domain=list(tier_palette.keys()), range=list(tier_palette.values())),
                ),
                tooltip=[
                    alt.Tooltip("STATION_ID:N", title="Hub"),
                    alt.Tooltip("STATION_NAME:N", title="Name"),
                    alt.Tooltip("DISTRICT:N", title="District"),
                    alt.Tooltip("VULN_SCORE:Q", title="Risk Score", format=".3f"),
                    alt.Tooltip("TOTAL_OUTAGES:Q", title="Outages"),
                    alt.Tooltip("PRIORITY_TIER:N", title="Priority Tier"),
                ],
            )
            .properties(height=320)
        )
        st.altair_chart(scatter, width="stretch")

        col_v1, col_v2 = st.columns([3, 2])
        with col_v1:
            st.markdown("**Station Priority List**")
            st.dataframe(vuln_df, width="stretch", hide_index=True, height=320)
        with col_v2:
            st.markdown("**Reported Station Disruptions**")
            disr_df = run_query_df(
                conn,
                """
                SELECT d.station_id, s.district, d.month_recorded, d.outage_count, d.remarks
                FROM felicien_admin.STATION_DISRUPTIONS d
                JOIN felicien_admin.STATIONS s ON d.station_id = s.station_id
                ORDER BY d.outage_count DESC
                """,
            )
            st.dataframe(disr_df, width="stretch", hide_index=True, height=320)
