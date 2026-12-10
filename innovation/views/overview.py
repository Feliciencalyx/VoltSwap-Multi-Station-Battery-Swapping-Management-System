"""Plain-language operational overview for VoltSwap station staff."""

import altair as alt
import pandas as pd
import streamlit as st

from db import format_rwf, run_query_df
from styles import DISTRICT_COLORS, STATUS_COLORS, render_hero, render_kpi_card, render_provenance_note


def render(conn, ctx: dict[str, str]) -> None:
    gate_ok = ctx["dml_gate"] == "ALLOWED"
    badges = [
        ("Changes allowed today" if gate_ok else "Changes blocked today", "ok" if gate_ok else "warn"),
    ]
    render_hero(
        kicker="VoltSwap",
        title="Overview",
        subtitle="See station activity, battery readiness, completed swaps, payments, and demand in one place.",
        badges=badges,
    )

    with st.expander("About the dashboard data"):
        render_provenance_note(
            "Station activity, customer, battery, and swap figures are demonstration records. "
            "The separate demand chart contains 26,004 modeled regional demand values; it is not linked to the station records."
        )
    with st.expander("Simple word guide"):
        st.markdown(
            "- **Station:** a place where drivers swap a low battery for a charged one.\n"
            "- **Battery swap:** returning a low battery and taking a charged battery.\n"
            "- **Charge (%):** how much energy is left in a battery.\n"
            "- **Sample data:** made-up records used to show how the project works.\n"
            "- **RWF:** Rwanda francs, the money used in Rwanda."
        )
    st.caption("Use this page to check stations, swap a battery, or record a battery check.")

    kpi_df = run_query_df(
        conn,
        """
        SELECT
            (SELECT COUNT(*) FROM felicien_admin.STATIONS) AS total_stations,
            (SELECT SUM(total_bays) FROM felicien_admin.STATIONS) AS total_bays,
            (SELECT NVL(SUM(swap_throughput), 0) FROM felicien_admin.STATION_DAILY_METRICS) AS fixture_throughput,
            (SELECT ROUND(AVG(avg_swap_time_min), 2) FROM felicien_admin.STATION_DAILY_METRICS) AS avg_swap_min,
            (SELECT COUNT(*) FROM felicien_admin.SWAP_TRANSACTIONS) AS live_swaps,
            (SELECT NVL(SUM(amount_rwf), 0) FROM felicien_admin.PAYMENTS WHERE payment_status = 'COMPLETED') AS total_revenue_rwf,
            (SELECT NVL(SUM(energy_consumed_kwh), 0) FROM felicien_admin.SWAP_TRANSACTIONS) AS total_energy_kwh,
            (SELECT COUNT(*) FROM felicien_admin.BATTERIES) AS total_batteries,
            (SELECT COUNT(*) FROM felicien_admin.BATTERIES WHERE health_status = 'CHARGED' AND current_soc_pct >= 90) AS ready_batteries,
            (SELECT felicien_admin.pkg_voltswap_ops.get_network_health_index FROM dual) AS health_index,
            (SELECT COUNT(*) FROM felicien_admin.AUDIT_LOG) AS audit_total,
            (SELECT COUNT(*) FROM felicien_admin.AUDIT_LOG WHERE action_result = 'DENIED') AS audit_denied
        FROM dual
        """,
    )
    k = kpi_df.iloc[0]

    total_bat = int(k["TOTAL_BATTERIES"])
    ready_bat = int(k["READY_BATTERIES"])
    ready_pct = (ready_bat / total_bat * 100.0) if total_bat else 0.0

    c1, c2, c3, c4, c5, c6 = st.columns(6)
    render_kpi_card(c1, "Swap Stations", f"{int(k['TOTAL_STATIONS'])}", f"{int(k['TOTAL_BAYS'])} swap spaces", "emerald")
    render_kpi_card(c2, "Example Station Swaps", f"{int(k['FIXTURE_THROUGHPUT']):,}", f"Average time: {float(k['AVG_SWAP_MIN']):.2f} min", "blue")
    render_kpi_card(c3, "Completed Swaps", f"{int(k['LIVE_SWAPS']):,}", f"{float(k['TOTAL_ENERGY_KWH']):,.1f} kWh dispensed", "purple")
    render_kpi_card(c4, "Payments Collected", format_rwf(k["TOTAL_REVENUE_RWF"]), "Completed payments", "emerald")
    render_kpi_card(c5, "Batteries Ready", f"{ready_bat}/{total_bat} ({ready_pct:.0f}%)", f"Network score: {float(k['HEALTH_INDEX']):.1f}%", "blue")
    render_kpi_card(c6, "Recorded Actions", f"{int(k['AUDIT_TOTAL']):,}", f"{int(k['AUDIT_DENIED']):,} blocked actions", "amber" if int(k["AUDIT_DENIED"]) > 0 else "slate")

    st.markdown("<div style='height: 0.9rem;'></div>", unsafe_allow_html=True)

    # Row 1 Charts: District Throughput & Battery Status Breakdown
    col_l, col_r = st.columns([3, 2])

    with col_l:
        st.subheader("Station Swaps by District")
        dist_df = run_query_df(
            conn,
            """
            SELECT s.district,
                   COUNT(DISTINCT s.station_id) AS hubs,
                   SUM(s.total_bays) AS bays,
                   NVL((SELECT SUM(m.swap_throughput)
                        FROM felicien_admin.STATION_DAILY_METRICS m
                        JOIN felicien_admin.STATIONS s2 ON m.station_id = s2.station_id
                        WHERE s2.district = s.district), 0) AS total_swaps,
                   ROUND(AVG(s.vulnerability_score), 3) AS avg_vuln
            FROM felicien_admin.STATIONS s
            GROUP BY s.district
            ORDER BY total_swaps DESC
            """,
        )
        chart_dist = (
            alt.Chart(dist_df)
            .mark_bar(cornerRadiusTopLeft=6, cornerRadiusTopRight=6)
            .encode(
                x=alt.X("DISTRICT:N", title="District", sort="-y", axis=alt.Axis(labelAngle=0)),
                y=alt.Y("TOTAL_SWAPS:Q", title="Example swaps in 92 days"),
                color=alt.Color(
                    "DISTRICT:N",
                    scale=alt.Scale(domain=list(DISTRICT_COLORS.keys()), range=list(DISTRICT_COLORS.values())),
                    legend=None,
                ),
                tooltip=[
                    alt.Tooltip("DISTRICT:N", title="District"),
                    alt.Tooltip("HUBS:Q", title="Stations"),
                    alt.Tooltip("BAYS:Q", title="Swap Spaces"),
                    alt.Tooltip("TOTAL_SWAPS:Q", title="92-Day Throughput", format=","),
                    alt.Tooltip("AVG_VULN:Q", title="Avg Vulnerability", format=".3f"),
                ],
            )
            .properties(height=280)
        )
        st.altair_chart(chart_dist, width="stretch")

    with col_r:
        st.subheader("Battery Status")
        bat_status_df = run_query_df(
            conn,
            """
            SELECT health_status, COUNT(*) AS pack_count, ROUND(AVG(current_soc_pct), 1) AS mean_soc
            FROM felicien_admin.BATTERIES
            GROUP BY health_status
            ORDER BY pack_count DESC
            """,
        )
        chart_bat = (
            alt.Chart(bat_status_df)
            .mark_arc(innerRadius=55, outerRadius=105)
            .encode(
                theta=alt.Theta("PACK_COUNT:Q"),
                color=alt.Color(
                    "HEALTH_STATUS:N",
                    title="Pack Status",
                    scale=alt.Scale(domain=list(STATUS_COLORS.keys()), range=list(STATUS_COLORS.values())),
                ),
                tooltip=[
                    alt.Tooltip("HEALTH_STATUS:N", title="Status"),
                    alt.Tooltip("PACK_COUNT:Q", title="Packs"),
                    alt.Tooltip("MEAN_SOC:Q", title="Mean SoC (%)", format=".1f"),
                ],
            )
            .properties(height=280)
        )
        st.altair_chart(chart_bat, width="stretch")

    # Row 2: Payment Channel Mix & Modeled Aggregate Demand
    col_p, col_d = st.columns([2, 3])

    with col_p:
        st.subheader("Payments by Channel")
        pay_df = run_query_df(
            conn,
            """
            SELECT payment_method, COUNT(*) AS tx_count, SUM(amount_rwf) AS revenue_rwf
            FROM felicien_admin.PAYMENTS
            GROUP BY payment_method
            ORDER BY revenue_rwf DESC
            """,
        )
        chart_pay = (
            alt.Chart(pay_df)
            .mark_bar(cornerRadiusTopRight=6, cornerRadiusBottomRight=6)
            .encode(
                y=alt.Y("PAYMENT_METHOD:N", title=None, sort="-x"),
                x=alt.X("REVENUE_RWF:Q", title="Settled Revenue (RWF)"),
                color=alt.Color("PAYMENT_METHOD:N", legend=None, scale=alt.Scale(scheme="tealblues")),
                tooltip=[
                    alt.Tooltip("PAYMENT_METHOD:N", title="Channel"),
                    alt.Tooltip("TX_COUNT:Q", title="Transactions"),
                    alt.Tooltip("REVENUE_RWF:Q", title="Revenue (RWF)", format=",.0f"),
                ],
            )
            .properties(height=260)
        )
        st.altair_chart(chart_pay, width="stretch")

    with col_d:
        st.subheader("Regional Battery-Swap Demand")
        st.caption("Modeled regional data shown separately from the station activity records.")
        granularity = st.radio(
            "Aggregation Granularity",
            ["Daily Mean", "Weekly Mean", "Raw Hourly (Sampled Latest 1,500h)"],
            horizontal=True,
            key="overview_demand_gran",
        )
        if granularity == "Daily Mean":
            demand_df = run_query_df(
                conn,
                """
                SELECT TRUNC(demand_timestamp) AS period_dt,
                       ROUND(AVG(demand_value), 3) AS avg_demand,
                       ROUND(MAX(demand_value), 3) AS peak_demand
                FROM felicien_admin.BSS_HOURLY_DEMAND
                GROUP BY TRUNC(demand_timestamp)
                ORDER BY period_dt
                """,
            )
            y_col = "AVG_DEMAND:Q"
            y_title = "Daily Mean Demand"
        elif granularity == "Weekly Mean":
            demand_df = run_query_df(
                conn,
                """
                SELECT TRUNC(demand_timestamp, 'IW') AS period_dt,
                       ROUND(AVG(demand_value), 3) AS avg_demand,
                       ROUND(MAX(demand_value), 3) AS peak_demand
                FROM felicien_admin.BSS_HOURLY_DEMAND
                GROUP BY TRUNC(demand_timestamp, 'IW')
                ORDER BY period_dt
                """,
            )
            y_col = "AVG_DEMAND:Q"
            y_title = "Weekly Mean Demand"
        else:
            demand_df = run_query_df(
                conn,
                """
                SELECT demand_timestamp AS period_dt, demand_value AS avg_demand, demand_value AS peak_demand
                FROM (
                    SELECT demand_timestamp, demand_value
                    FROM felicien_admin.BSS_HOURLY_DEMAND
                    ORDER BY demand_timestamp DESC
                    FETCH FIRST 1500 ROWS ONLY
                )
                ORDER BY period_dt
                """,
            )
            y_col = "AVG_DEMAND:Q"
            y_title = "Hourly Demand"

        if not demand_df.empty:
            demand_df["PERIOD_DT"] = pd.to_datetime(demand_df["PERIOD_DT"])
            area = (
                alt.Chart(demand_df)
                .mark_area(
                    line={"color": "#0284C7", "strokeWidth": 1.8},
                    color=alt.Gradient(
                        gradient="linear",
                        stops=[
                            alt.GradientStop(color="rgba(2, 132, 199, 0.35)", offset=1),
                            alt.GradientStop(color="rgba(2, 132, 199, 0.02)", offset=0),
                        ],
                        x1=1, x2=1, y1=1, y2=0,
                    ),
                )
                .encode(
                    x=alt.X("PERIOD_DT:T", title="Timestamp"),
                    y=alt.Y(y_col, title=y_title),
                    tooltip=[
                        alt.Tooltip("PERIOD_DT:T", title="Period"),
                        alt.Tooltip("AVG_DEMAND:Q", title="Mean Demand", format=".3f"),
                        alt.Tooltip("PEAK_DEMAND:Q", title="Peak Demand", format=".3f"),
                    ],
                )
                .properties(height=220)
            )
            st.altair_chart(area, width="stretch")

    # Row 3: Live Activity Feeds
    st.markdown("---")
    f_left, f_right = st.columns([3, 2])
    with f_left:
        st.subheader("Recent Swaps")
        recent_swaps = run_query_df(
            conn,
            """
            SELECT swap_id, TO_CHAR(swap_time, 'YYYY-MM-DD HH24:MI') AS swap_time,
                   station_id, vehicle_plate, battery_model, energy_consumed_kwh, amount_rwf, payment_method
            FROM felicien_admin.vw_swap_detailed_report
            ORDER BY swap_time DESC, swap_id DESC
            FETCH FIRST 8 ROWS ONLY
            """,
        )
        st.dataframe(
            recent_swaps,
            width="stretch",
            hide_index=True,
            column_config={
                "AMOUNT_RWF": st.column_config.NumberColumn("Fee (RWF)", format="%,.0f"),
                "ENERGY_CONSUMED_KWH": st.column_config.NumberColumn("kWh", format="%.2f"),
            },
        )

    with f_right:
        st.subheader("Latest Activity Alerts")
        recent_audit = run_query_df(
            conn,
            """
            SELECT TO_CHAR(log_timestamp, 'MM-DD HH24:MI:SS') AS log_time,
                   target_table, action_type, action_result, security_level
            FROM felicien_admin.AUDIT_LOG
            ORDER BY log_id DESC
            FETCH FIRST 8 ROWS ONLY
            """,
        )
        st.dataframe(recent_audit, width="stretch", hide_index=True)
