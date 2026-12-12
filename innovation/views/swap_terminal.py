# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Attendant Car Swap Terminal & Live Tariff Simulator."""

import oracledb
import streamlit as st

from db import (
    call_process_swap,
    check_station_availability,
    eval_swap_fee,
    format_rwf,
    run_query_df,
    validate_battery_ready,
)
from styles import render_hero, render_kpi_card


def render(conn, ctx: dict[str, str]) -> None:
    gate_msg = ctx["dml_gate"]
    gate_ok = gate_msg == "ALLOWED"

    render_hero(
        kicker="Battery Swap",
        title="Swap a Battery",
        subtitle="Choose the driver and batteries. The app checks the batteries, shows the fee, and saves the swap.",
        badges=[
            (f"DB Date: {ctx['db_date']}", "neutral"),
            ("Service available" if gate_ok else "Service closed today", "ok" if gate_ok else "err"),
        ],
    )

    if gate_ok:
        st.success(f"Battery swaps are available today ({ctx['db_date']}).")
    else:
        st.warning(f"Battery swaps are blocked today ({ctx['db_date']}) by the weekday or holiday rules.")

    custs_df = run_query_df(
        conn,
        """
        SELECT customer_id, customer_name, vehicle_plate,
               customer_id || ' — ' || customer_name || ' (' || vehicle_plate || ')' AS label
        FROM felicien_admin.CUSTOMERS
        WHERE account_status = 'ACTIVE'
        ORDER BY customer_id
        """,
    )
    charged_df = run_query_df(
        conn,
        """
        SELECT b.battery_id, b.current_station_id, b.model_id, m.model_name, m.capacity_kwh, b.current_soc_pct,
               b.battery_id || ' @ ' || b.current_station_id || ' (' || m.model_name || ', ' || b.current_soc_pct || '%)' AS label
        FROM felicien_admin.BATTERIES b
        JOIN felicien_admin.BATTERY_MODELS m ON b.model_id = m.model_id
        WHERE b.health_status = 'CHARGED' AND b.current_soc_pct >= 90
        ORDER BY b.current_station_id, b.battery_id
        """,
    )

    col_term, col_sim = st.columns([3, 2])

    # ---------------------------------------------------------
    # Left: Live Atomic Swap Terminal
    # ---------------------------------------------------------
    with col_term:
        st.subheader("Swap Details")

        if charged_df.empty:
            st.error("No CHARGED packs with SoC >= 90% are currently available at stations.")
        else:
            sel_ready_lbl = st.selectbox("1. Choose a charged battery to give the driver", charged_df["LABEL"].tolist())
            sel_row = charged_df.loc[charged_df["LABEL"] == sel_ready_lbl].iloc[0]
            sel_bat_out = sel_row["BATTERY_ID"]
            sel_station = sel_row["CURRENT_STATION_ID"]
            sel_model = sel_row["MODEL_ID"]
            sel_out_soc = int(sel_row["CURRENT_SOC_PCT"])

            depleted_df = run_query_df(
                conn,
                """
                SELECT battery_id, current_soc_pct, health_status,
                       battery_id || ' (SoC: ' || current_soc_pct || '% — ' || health_status || ')' AS label
                FROM felicien_admin.BATTERIES
                WHERE current_soc_pct < 90
                  AND health_status = 'PENDING_INSPECTION'
                  AND current_station_id = :station_id
                  AND model_id = :model_id
                ORDER BY battery_id
                """,
                {"station_id": sel_station, "model_id": sel_model},
            )

            col_a, col_b = st.columns(2)
            with col_a:
                sel_cust_lbl = st.selectbox("2. Driver", custs_df["LABEL"].tolist())
                sel_cust = custs_df.loc[custs_df["LABEL"] == sel_cust_lbl, "CUSTOMER_ID"].values[0]
                sel_tier = st.selectbox("3. Driver type", ["PRIVATE_CAR", "COMMERCIAL_TAXI", "CORPORATE_FLEET"], format_func=lambda x: {"PRIVATE_CAR":"Private car", "COMMERCIAL_TAXI":"Taxi", "CORPORATE_FLEET":"Company fleet"}[x])
            with col_b:
                if depleted_df.empty:
                    st.warning(f"No matching returned {sel_model} battery is available at {sel_station}.")
                    sel_bat_in = None
                    sel_in_soc = None
                else:
                    sel_in_lbl = st.selectbox("4. Choose the driver's old battery", depleted_df["LABEL"].tolist())
                    in_row = depleted_df.loc[depleted_df["LABEL"] == sel_in_lbl].iloc[0]
                    sel_bat_in = in_row["BATTERY_ID"]
                    sel_in_soc = int(in_row["CURRENT_SOC_PCT"])
                sel_pay = st.selectbox("5. How will the driver pay?", ["MTN_MOMO", "AIRTEL_MONEY", "CARD", "CASH"], format_func=lambda x: {"MTN_MOMO":"MTN Mobile Money", "AIRTEL_MONEY":"Airtel Money", "CARD":"Bank card", "CASH":"Cash"}[x])

            attendant = st.text_input("6. Staff member", value=f"Operator_{sel_station}")

            # Pre-flight PL/SQL checks
            readiness_msg = validate_battery_ready(conn, sel_bat_out, sel_station)
            if sel_in_soc is not None:
                est_fee = eval_swap_fee(conn, sel_in_soc, sel_out_soc, sel_model, sel_tier)
                net_kwh = round(float(sel_row["CAPACITY_KWH"]) * ((sel_out_soc - sel_in_soc) / 100.0), 2)
                p1, p2, p3 = st.columns(3)
                render_kpi_card(p1, "Battery Check", "Ready" if readiness_msg == "VALID" else "Not Ready", f"Battery {sel_bat_out} at {sel_station}", "emerald" if readiness_msg == "VALID" else "red")
                render_kpi_card(p2, "Energy Added", f"{net_kwh:.2f} kWh", f"Charge: {sel_in_soc}% to {sel_out_soc}%", "blue")
                render_kpi_card(p3, "Swap Fee", format_rwf(est_fee), f"Driver type: {sel_tier.replace('_', ' ').title()}", "purple")
                st.markdown("<div style='height:0.6rem;'></div>", unsafe_allow_html=True)

            if st.button(
                "Complete Swap",
                type="primary",
                width="stretch",
                disabled=(sel_bat_in is None or not attendant.strip()),
            ):
                try:
                    res = call_process_swap(
                        conn,
                        customer_id=sel_cust,
                        station_id=sel_station,
                        battery_in_id=sel_bat_in,
                        battery_out_id=sel_bat_out,
                        payment_method=sel_pay,
                        attendant_name=attendant.strip(),
                        cust_tier=sel_tier,
                    )
                    st.success(f"Swap completed. Reference: {res['swap_id']}")
                    r1, r2, r3 = st.columns(3)
                    r1.metric("Station", sel_station)
                    r2.metric("Battery issued", sel_bat_out)
                    r3.metric("Fee", format_rwf(res["fee_rwf"]))
                except oracledb.DatabaseError as db_err:
                    conn.rollback()
                    st.error("The swap could not be completed. Check the driver, station, and battery selections.")
                    with st.expander("Technical error details"):
                        st.code(str(db_err))
                    st.info("Open **Security & Activity Log** to review the blocked attempt.")

    # ---------------------------------------------------------
    # Right: Tariff Simulator & Bay Readiness Checker
    # ---------------------------------------------------------
    with col_sim:
        st.subheader("Check the Fee and Battery Stock")
        st.caption("Estimate the price and see if a charged battery is available.")

        models_df = run_query_df(conn, "SELECT model_id, model_name, capacity_kwh FROM felicien_admin.BATTERY_MODELS ORDER BY capacity_kwh")
        model_opts = models_df["MODEL_ID"].tolist()
        sim_model = st.selectbox("Car Battery Model", model_opts, key="sim_model")
        cap_kwh = float(models_df.loc[models_df["MODEL_ID"] == sim_model, "CAPACITY_KWH"].values[0])

        s_col1, s_col2 = st.columns(2)
        with s_col1:
            sim_in = st.slider("Charge in returned battery (%)", min_value=5, max_value=85, value=18)
        with s_col2:
            sim_out = st.slider("Charge in replacement battery (%)", min_value=90, max_value=100, value=98)

        sim_tier = st.radio("Driver type", ["PRIVATE_CAR", "COMMERCIAL_TAXI", "CORPORATE_FLEET"], format_func=lambda x: {"PRIVATE_CAR":"Private car", "COMMERCIAL_TAXI":"Taxi", "CORPORATE_FLEET":"Company fleet"}[x], horizontal=False)
        sim_fee = eval_swap_fee(conn, sim_in, sim_out, sim_model, sim_tier)
        sim_kwh = max(0.5, round(cap_kwh * ((sim_out - sim_in) / 100.0), 2))

        st.metric("Estimated swap fee", format_rwf(sim_fee), f"{sim_kwh:.2f} kWh at 350 RWF/kWh")
        st.caption("Account discounts: private 0%, taxi 10%, fleet 15%.")

        st.markdown("---")
        st.subheader("Check Battery Stock at a Station")
        stations_list = run_query_df(conn, "SELECT station_id FROM felicien_admin.STATIONS ORDER BY station_id")["STATION_ID"].tolist()
        probe_stn = st.selectbox("Station ID", stations_list, key="probe_stn")
        avail = check_station_availability(conn, probe_stn, sim_model)
        if avail > 0:
            st.success(f"`{probe_stn}` has **{avail}** ready CHARGED `{sim_model}` pack(s) (`SoC >= 90%`).")
        else:
            st.warning(f"`{probe_stn}` currently has **0** ready `{sim_model}` packs. Use **Stock Rebalancing** to transfer surplus packs.")
