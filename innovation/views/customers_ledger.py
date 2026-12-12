# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Swap & Payment Ledger plus EV Car Driver Directory & Onboarding."""

import altair as alt
import oracledb
import streamlit as st

from db import call_register_customer, format_rwf, run_query_df
from styles import render_hero, render_kpi_card


def render(conn, ctx: dict[str, str]) -> None:
    render_hero(
        kicker="Drivers",
        title="Drivers and Payments",
        subtitle="Find drivers, view battery swaps and payments, or add a driver.",
        badges=[("Connected", "ok")],
    )

    tab1, tab2 = st.tabs(["Swap History and Payments", "Driver List"])

    # ---------------------------------------------------------
    # Tab 1: Swap & Payment Ledger
    # ---------------------------------------------------------
    with tab1:
        ledger_df = run_query_df(
            conn,
            """
            SELECT
                swap_id,
                swap_time,
                customer_id,
                customer_name,
                vehicle_plate,
                station_id,
                station_name,
                station_district,
                battery_model,
                capacity_kwh,
                battery_in_id,
                returned_soc_pct,
                battery_out_id,
                issued_soc_pct,
                energy_consumed_kwh,
                amount_rwf,
                payment_method,
                payment_status,
                bay_operator AS swap_staff
            FROM felicien_admin.vw_swap_detailed_report
            ORDER BY swap_time DESC, swap_id DESC
            """,
        )

        f1, f2, f3, f4 = st.columns(4)
        with f1:
            d_opts = sorted(ledger_df["STATION_DISTRICT"].dropna().unique().tolist())
            sel_d = st.multiselect("District", d_opts, default=d_opts)
        with f2:
            p_opts = sorted(ledger_df["PAYMENT_METHOD"].dropna().unique().tolist())
            sel_p = st.multiselect("Payment Type", p_opts, default=p_opts)
        with f3:
            m_opts = sorted(ledger_df["BATTERY_MODEL"].dropna().unique().tolist())
            sel_m = st.multiselect("Battery Model", m_opts, default=m_opts)
        with f4:
            kw = st.text_input("Search Swap ID / Plate / Driver", placeholder="e.g. RAB 101C or SWP_")

        flt = ledger_df[
            ledger_df["STATION_DISTRICT"].isin(sel_d)
            & ledger_df["PAYMENT_METHOD"].isin(sel_p)
            & ledger_df["BATTERY_MODEL"].isin(sel_m)
        ]
        if kw.strip():
            q = kw.strip().upper()
            flt = flt[
                flt["SWAP_ID"].str.upper().str.contains(q, na=False)
                | flt["VEHICLE_PLATE"].str.upper().str.contains(q, na=False)
                | flt["CUSTOMER_NAME"].str.upper().str.contains(q, na=False)
                | flt["STATION_ID"].str.upper().str.contains(q, na=False)
            ]

        total_rev = float(flt["AMOUNT_RWF"].fillna(0).sum())
        total_kwh = float(flt["ENERGY_CONSUMED_KWH"].fillna(0).sum())
        avg_ticket = total_rev / len(flt) if len(flt) else 0.0

        k1, k2, k3, k4 = st.columns(4)
        render_kpi_card(k1, "Swaps Found", f"{len(flt):,}", f"of {len(ledger_df):,} total swaps", "blue")
        render_kpi_card(k2, "Energy Used", f"{total_kwh:,.2f} kWh", "Based on the battery charge change", "purple")
        render_kpi_card(k3, "Payments Received", format_rwf(total_rev), "For completed swaps", "emerald")
        render_kpi_card(k4, "Average Swap Cost", format_rwf(avg_ticket), "Base price: 350 RWF per kWh", "slate")

        st.markdown("<div style='height:0.75rem;'></div>", unsafe_allow_html=True)

        if not flt.empty:
            c1, c2 = st.columns(2)
            with c1:
                by_pay = flt.groupby("PAYMENT_METHOD", as_index=False)["AMOUNT_RWF"].sum()
                ch1 = (
                    alt.Chart(by_pay)
                    .mark_bar(cornerRadiusTopLeft=5, cornerRadiusTopRight=5)
                    .encode(
                        x=alt.X("PAYMENT_METHOD:N", title="Payment Method", axis=alt.Axis(labelAngle=0)),
                        y=alt.Y("AMOUNT_RWF:Q", title="Revenue (RWF)"),
                        color=alt.Color("PAYMENT_METHOD:N", legend=None, scale=alt.Scale(range=["#587261", "#9A684D", "#728C8B", "#77756E"])),
                        tooltip=["PAYMENT_METHOD:N", alt.Tooltip("AMOUNT_RWF:Q", title="Revenue (RWF)", format=",.0f")],
                    )
                    .properties(height=230, title="Revenue by Payment Channel")
                )
                st.altair_chart(ch1, width="stretch")
            with c2:
                by_model = flt.groupby("BATTERY_MODEL", as_index=False).agg(SWAPS=("SWAP_ID", "count"), ENERGY=("ENERGY_CONSUMED_KWH", "sum"))
                ch2 = (
                    alt.Chart(by_model)
                    .mark_bar(cornerRadiusTopLeft=5, cornerRadiusTopRight=5)
                    .encode(
                        x=alt.X("BATTERY_MODEL:N", title="Car Battery Model", axis=alt.Axis(labelAngle=0)),
                        y=alt.Y("ENERGY:Q", title="Total Energy Dispensed (kWh)"),
                        color=alt.Color("BATTERY_MODEL:N", legend=None, scale=alt.Scale(range=["#59778B", "#587261", "#9A684D", "#77756E"])),
                        tooltip=["BATTERY_MODEL:N", "SWAPS:Q", alt.Tooltip("ENERGY:Q", title="kWh", format=",.2f")],
                    )
                    .properties(height=230, title="Energy Dispensed by Battery Class")
                )
                st.altair_chart(ch2, width="stretch")

        st.dataframe(
            flt,
            width="stretch",
            hide_index=True,
            height=380,
            column_config={
                "AMOUNT_RWF": st.column_config.NumberColumn("Amount (RWF)", format="%,.0f"),
                "ENERGY_CONSUMED_KWH": st.column_config.NumberColumn("Energy (kWh)", format="%.2f"),
                "RETURNED_SOC_PCT": st.column_config.NumberColumn("In SoC%", format="%d%%"),
                "ISSUED_SOC_PCT": st.column_config.NumberColumn("Out SoC%", format="%d%%"),
            },
        )
        st.download_button(
            "Export Filtered Ledger (CSV)",
            data=flt.to_csv(index=False).encode("utf-8"),
            file_name="voltswap_transaction_ledger.csv",
            mime="text/csv",
        )

    # ---------------------------------------------------------
    # Tab 2: EV Driver Directory & Onboarding
    # ---------------------------------------------------------
    with tab2:
        drivers_df = run_query_df(
            conn,
            """
            SELECT
                c.customer_id,
                c.customer_name,
                c.customer_phone,
                c.vehicle_plate,
                TO_CHAR(c.registration_date, 'YYYY-MM-DD') AS registered_on,
                c.account_status,
                COUNT(sw.swap_id) AS lifetime_swaps,
                NVL(SUM(p.amount_rwf), 0) AS lifetime_spend_rwf
            FROM felicien_admin.CUSTOMERS c
            LEFT JOIN felicien_admin.SWAP_TRANSACTIONS sw ON c.customer_id = sw.customer_id
            LEFT JOIN felicien_admin.PAYMENTS p ON sw.swap_id = p.swap_id
            GROUP BY c.customer_id, c.customer_name, c.customer_phone,
                     c.vehicle_plate, c.registration_date, c.account_status
            ORDER BY lifetime_swaps DESC, c.customer_id
            """,
        )

        col_dir, col_reg = st.columns([3, 2])
        with col_dir:
            st.subheader(f"Registered EV Car Drivers ({len(drivers_df)})")
            drv_search = st.text_input("Filter Drivers by Name, Plate, or Phone", placeholder="e.g. RAB or +2507")
            view_drv = drivers_df
            if drv_search.strip():
                dq = drv_search.strip().upper()
                view_drv = drivers_df[
                    drivers_df["CUSTOMER_NAME"].str.upper().str.contains(dq, na=False)
                    | drivers_df["VEHICLE_PLATE"].str.upper().str.contains(dq, na=False)
                    | drivers_df["CUSTOMER_PHONE"].str.upper().str.contains(dq, na=False)
                ]
            st.dataframe(
                view_drv,
                width="stretch",
                hide_index=True,
                height=420,
                column_config={
                    "LIFETIME_SPEND_RWF": st.column_config.NumberColumn("Lifetime Spend (RWF)", format="%,.0f"),
                },
            )

        with col_reg:
            st.subheader("Register a Driver")
            st.caption("Enter the driver’s name, phone number, and vehicle plate.")
            with st.form("register_driver_form"):
                d_name = st.text_input("Full Driver / Fleet Name", placeholder="e.g. Jean Paul Mugisha")
                d_phone = st.text_input("Rwanda phone number", placeholder="+250788123456")
                d_plate = st.text_input("EV Vehicle Plate", placeholder="e.g. RAB 901Z")
                reg_btn = st.form_submit_button("Register Driver", type="primary", width="stretch")

            if reg_btn:
                try:
                    new_id = call_register_customer(conn, d_name, d_phone, d_plate)
                    st.success(f"Driver onboarded successfully! Assigned Customer ID: `{new_id}`.")
                except oracledb.DatabaseError as db_err:
                    conn.rollback()
                    st.error("The driver could not be registered. Check the phone number and vehicle plate, or look for an existing record.")
                    with st.expander("Technical error details"):
                        st.code(str(db_err))
