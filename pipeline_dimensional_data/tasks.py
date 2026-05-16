"""
tasks.py
--------
Flow-specific task functions for the Dimensional Data pipeline.
Each function corresponds to one logical pipeline step and returns
{'success': True} on completion, or raises an exception on failure.

Downstream tasks accept a `prerequisite` argument and will not run
unless the prerequisite result indicates success.
"""

import sys
import os

# Allow imports from the project root
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import utils
from logging_module import get_logger
from pipeline_dimensional_data.config import (
    DATABASE_NAME,
    SCHEMA_NAME,
    STAGING_TABLES,
    DIM_TABLES,
    FACT_TABLES,
    QUERIES_FOLDER,
    CONFIG_FILE_PATH,
)

# Module-level logger (execution_id set per-run via flow.py context)
_logger = get_logger("tasks", utils.generate_execution_id())

# Helper function
def _require_success(prerequisite: dict, task_name: str) -> None:
    """Raise RuntimeError if the prerequisite task did not succeed."""
    if not (prerequisite or {}).get("success"):
        raise RuntimeError(
            f"Task '{task_name}' aborted: prerequisite did not complete successfully."
        )


def _get_connection():
    config = utils.parse_db_config(CONFIG_FILE_PATH)
    return utils.get_db_connection(config)


def _run_query_file(conn, filename: str, params: dict) -> None:
    sql_path = os.path.join(QUERIES_FOLDER, filename)
    sql = utils.read_sql_script(sql_path)
    for key, value in params.items():
        sql = sql.replace(f"{{{key}}}", str(value))
    cursor = conn.cursor()
    batches = sql.replace("\r\n", "\n").split("\nGO")
    for batch in batches:
        batch = batch.strip()
        if batch:
            cursor.execute(batch)
    conn.commit()


# Task 1: Load staging tables from source data
def task_load_staging(source_data: dict) -> dict:
    conn = _get_connection()
    cursor = conn.cursor()
    cursor.fast_executemany = True

    try:
        for table_key, rows in source_data.items():

            if table_key not in STAGING_TABLES:
                raise ValueError(f"Unknown staging table key: {table_key}")

            table_name = STAGING_TABLES[table_key]

            # Skip empty data
            if not rows:
                continue

            # Clear staging table before loading fresh raw data
            cursor.execute(f"DELETE FROM {SCHEMA_NAME}.{table_name}")

            # Get column names from first row
            columns = list(rows[0].keys())

           # Ignore identity/audit columns
            if table_key == "region":
               columns = ["RegionID", "RegionDescription"]
            elif table_key == "territories":
                columns = ["TerritoryID", "TerritoryDescription", "RegionID"]
            else:
               columns = [
                  col for col in columns
                  if col not in ["staging_raw_id_sk", "inserted_at"]
               ]


            col_sql = ", ".join(f"[{col}]" for col in columns)
            placeholders = ", ".join(["?"] * len(columns))

            insert_sql = f"""
                INSERT INTO {SCHEMA_NAME}.{table_name} ({col_sql})
                VALUES ({placeholders})
            """

            values = []

            for row in rows:
                values.append(tuple(row.get(col) for col in columns))

            cursor.executemany(insert_sql, values)

        conn.commit()
        return {"success": True}

    except Exception:
        conn.rollback()
        raise

    finally:
        conn.close()
    



# Task 2: Update dimension tables
def task_update_dimensions(prerequisite: dict = None) -> dict:
    """
    Execute all update_dim_*.sql scripts to populate dimension tables.

    Parameters
    ----------
    prerequisite : dict
        Result from the previous task.

    Returns
    -------
    dict  {'success': True}
    """
    _require_success(prerequisite, "task_update_dimensions")

    conn = _get_connection()
    try:
        common_params = {
            "db_name":     DATABASE_NAME,
            "schema_name": SCHEMA_NAME,
        }

        dim_files = [
            ("update_dim_categories.sql",  {**common_params, "dim_table": DIM_TABLES["categories"],  "staging_table": STAGING_TABLES["categories"]}),
            ("update_dim_customers.sql",   {**common_params, "dim_table": DIM_TABLES["customers"],   "staging_table": STAGING_TABLES["customers"]}),
            ("update_dim_employees.sql",   {**common_params, "dim_table": DIM_TABLES["employees"],   "staging_table": STAGING_TABLES["employees"]}),
            ("update_dim_products.sql",    {**common_params, "dim_table": DIM_TABLES["products"],    "staging_table": STAGING_TABLES["products"]}),
            ("update_dim_region.sql",      {**common_params, "dim_table": DIM_TABLES["region"],      "dim_history_table": DIM_TABLES["region_history"],      "staging_table": STAGING_TABLES["region"]}),
            ("update_dim_shippers.sql",    {**common_params, "dim_table": DIM_TABLES["shippers"],    "staging_table": STAGING_TABLES["shippers"]}),
            ("update_dim_suppliers.sql",   {**common_params, "dim_table": DIM_TABLES["suppliers"],   "staging_table": STAGING_TABLES["suppliers"]}),
            ("update_dim_territories.sql", {**common_params, "dim_table": DIM_TABLES["territories"], "dim_history_table": DIM_TABLES["territories_history"], "staging_table": STAGING_TABLES["territories"]}),
        ]

        for filename, params in dim_files:
            _logger.info(f"Running dimension update: {filename}")
            _run_query_file(conn, filename, params)

        return {"success": True}
    finally:
        conn.close()



# Task 3: Update fact table
def task_update_fact(start_date: str, end_date: str, prerequisite: dict = None) -> dict:
    """
    Execute update_fact.sql to load FactOrders for the given date range.

    Parameters
    ----------
    start_date : str   Format: YYYY-MM-DD
    end_date   : str   Format: YYYY-MM-DD
    prerequisite : dict

    Returns
    -------
    dict  {'success': True}
    """
    _require_success(prerequisite, "task_update_fact")

    conn = _get_connection()
    try:
        params = {
            "db_name":      DATABASE_NAME,
            "schema_name":  SCHEMA_NAME,
            "fact_table":   FACT_TABLES["orders"],
            "start_date":   start_date,
            "end_date":     end_date,
        }
        _logger.info("Running fact update: update_fact.sql")
        _run_query_file(conn, "update_fact.sql", params)
        return {"success": True}
    finally:
        conn.close()



# Task 4: Update fact error table
def task_update_fact_error(start_date: str, end_date: str, prerequisite: dict = None) -> dict:
    """
    Execute update_fact_error.sql to load FactOrders_Error for the given date range.

    Parameters
    ----------
    start_date : str   Format: YYYY-MM-DD
    end_date   : str   Format: YYYY-MM-DD
    prerequisite : dict

    Returns
    -------
    dict  {'success': True}
    """
    _require_success(prerequisite, "task_update_fact_error")

    conn = _get_connection()
    try:
        params = {
            "db_name":      DATABASE_NAME,
            "schema_name":  SCHEMA_NAME,
            "fact_table":   FACT_TABLES["orders_error"],
            "start_date":   start_date,
            "end_date":     end_date,
        }
        _logger.info("Running fact error update: update_fact_error.sql")
        _run_query_file(conn, "update_fact_error.sql", params)
        return {"success": True}
    finally:
        conn.close()
