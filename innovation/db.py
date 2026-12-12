# Course: INSY 8311 - Database Development with PL/SQL
# Student: NSHIMYUMUKIZA Felicien | ID: 20251SEN197 | Group B
# Project: VoltSwap Multi-Station Electric Car Battery Swapping Management System

"""Oracle PDB connection, query helpers, and PL/SQL subprogram wrappers."""

from typing import Any
import oracledb
import pandas as pd


def connect_pdb(user: str, password: str, host: str, port: str, service: str):
    """Establish a python-oracledb Thin-mode connection to the Oracle PDB."""
    if not password:
        return None, "Enter Oracle password in the sidebar (or configure .streamlit/secrets.toml / DB_PASS)."
    try:
        dsn = f"{host}:{port}/{service}"
        conn = oracledb.connect(user=user, password=password, dsn=dsn)
        return conn, None
    except Exception as ex:
        return None, str(ex)


def run_query_df(conn, sql: str, params: dict[str, Any] | None = None) -> pd.DataFrame:
    """Execute a parameterized SELECT query and return a DataFrame with uppercase columns."""
    with conn.cursor() as cur:
        cur.execute(sql, params or {})
        cols = [d[0] for d in cur.description]
        rows = cur.fetchall()
        return pd.DataFrame(rows, columns=cols)


def run_scalar(conn, sql: str, params: dict[str, Any] | None = None) -> Any:
    """Execute a scalar query and return the first column of the first row."""
    with conn.cursor() as cur:
        cur.execute(sql, params or {})
        row = cur.fetchone()
        return row[0] if row else None


def get_session_context(conn) -> dict[str, str]:
    """Return active PDB container name, database user, and DML gate status."""
    with conn.cursor() as cur:
        cur.execute(
            """
            SELECT
                SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name,
                SYS_CONTEXT('USERENV', 'SESSION_USER') AS session_user,
                TO_CHAR(SYSDATE, 'YYYY-MM-DD (DY)') AS db_date,
                felicien_admin.fn_check_dml_allowed() AS dml_gate
            FROM dual
            """
        )
        pdb_name, session_user, db_date, dml_gate = cur.fetchone()
    return {
        "pdb_name": pdb_name or "UNKNOWN",
        "session_user": session_user or "UNKNOWN",
        "db_date": db_date or "",
        "dml_gate": dml_gate or "UNKNOWN",
    }


def eval_dml_gate_for_date(conn, date_str: str) -> str:
    """Evaluate fn_check_dml_allowed for a specific YYYY-MM-DD date without mutating state."""
    return run_scalar(
        conn,
        "SELECT felicien_admin.fn_check_dml_allowed(TO_DATE(:d, 'YYYY-MM-DD')) FROM dual",
        {"d": date_str},
    )


def eval_swap_fee(conn, returned_soc: int, issued_soc: int, model_id: str, tier: str) -> float:
    """Call PL/SQL fn_calculate_swap_fee."""
    val = run_scalar(
        conn,
        """
        SELECT felicien_admin.fn_calculate_swap_fee(:soc_in, :soc_out, :model_id, :tier)
        FROM dual
        """,
        {
            "soc_in": int(returned_soc),
            "soc_out": int(issued_soc),
            "model_id": model_id,
            "tier": tier,
        },
    )
    return float(val)


def validate_battery_ready(conn, battery_id: str, station_id: str) -> str:
    """Call PL/SQL fn_validate_battery_ready."""
    return run_scalar(
        conn,
        "SELECT felicien_admin.fn_validate_battery_ready(:bat_id, :stn_id) FROM dual",
        {"bat_id": battery_id, "stn_id": station_id},
    )


def check_station_availability(conn, station_id: str, model_id: str) -> int:
    """Call PL/SQL fn_check_station_availability."""
    val = run_scalar(
        conn,
        "SELECT felicien_admin.fn_check_station_availability(:stn_id, :model_id) FROM dual",
        {"stn_id": station_id, "model_id": model_id},
    )
    return int(val or 0)


def call_process_swap(
    conn,
    customer_id: str,
    station_id: str,
    battery_in_id: str,
    battery_out_id: str,
    payment_method: str,
    attendant_name: str,
    cust_tier: str,
) -> dict[str, Any]:
    """Execute felicien_admin.prc_process_battery_swap atomically."""
    with conn.cursor() as cur:
        io_tier = cur.var(oracledb.DB_TYPE_VARCHAR, 30)
        io_tier.setvalue(0, cust_tier)
        out_swap_id = cur.var(oracledb.DB_TYPE_VARCHAR, 25)
        out_fee = cur.var(oracledb.DB_TYPE_NUMBER)
        cur.callproc(
            "felicien_admin.prc_process_battery_swap",
            [
                customer_id,
                station_id,
                battery_in_id,
                battery_out_id,
                payment_method,
                attendant_name,
                io_tier,
                out_swap_id,
                out_fee,
            ],
        )
        conn.commit()
    return {
        "swap_id": out_swap_id.getvalue(),
        "applied_tier": io_tier.getvalue(),
        "fee_rwf": float(out_fee.getvalue()),
    }


def call_register_customer(conn, name: str, phone: str, plate: str) -> str:
    """Execute felicien_admin.prc_register_customer and commit."""
    with conn.cursor() as cur:
        out_cust_id = cur.var(oracledb.DB_TYPE_VARCHAR, 20)
        cur.callproc("felicien_admin.prc_register_customer", [name, phone, plate, out_cust_id])
        conn.commit()
        return out_cust_id.getvalue()


def call_log_inspection(
    conn,
    battery_id: str,
    inspector_name: str,
    physical_result: str,
    remarks: str,
    target_status: str,
) -> dict[str, str]:
    """Execute felicien_admin.prc_log_battery_inspection and commit."""
    with conn.cursor() as cur:
        io_status = cur.var(oracledb.DB_TYPE_VARCHAR, 25)
        io_status.setvalue(0, target_status)
        out_insp_id = cur.var(oracledb.DB_TYPE_VARCHAR, 25)
        cur.callproc(
            "felicien_admin.prc_log_battery_inspection",
            [battery_id, inspector_name, physical_result, remarks, io_status, out_insp_id],
        )
        conn.commit()
    return {
        "inspection_id": out_insp_id.getvalue(),
        "effective_status": io_status.getvalue(),
    }


def call_rebalance_stock(
    conn,
    from_station: str,
    to_station: str,
    model_id: str,
    pack_count: int,
) -> dict[str, Any]:
    """Execute felicien_admin.prc_rebalance_station_stock and commit."""
    with conn.cursor() as cur:
        io_count = cur.var(oracledb.DB_TYPE_NUMBER)
        io_count.setvalue(0, int(pack_count))
        out_msg = cur.var(oracledb.DB_TYPE_VARCHAR, 400)
        cur.callproc(
            "felicien_admin.prc_rebalance_station_stock",
            [from_station, to_station, model_id, io_count, out_msg],
        )
        conn.commit()
    return {
        "moved_count": int(io_count.getvalue() or 0),
        "status_message": out_msg.getvalue(),
    }


def call_safe_lookup(conn, plate_input: str) -> int:
    """Execute felicien_admin.prc_safe_customer_lookup using bind variables."""
    with conn.cursor() as cur:
        out_cnt = cur.var(oracledb.DB_TYPE_NUMBER)
        cur.callproc("felicien_admin.prc_safe_customer_lookup", [plate_input, out_cnt])
        return int(out_cnt.getvalue() or 0)


def format_rwf(amount: float | int | None) -> str:
    """Format Rwandan Franc amounts cleanly."""
    if amount is None:
        return "0 RWF"
    return f"{round(float(amount)):,} RWF"
