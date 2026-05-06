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
from pipeline_dimensional_data.config import (
    DATABASE_NAME,
    SCHEMA_NAME,
    STAGING_TABLES,
    DIM_TABLES,
    FACT_TABLES,
    QUERIES_FOLDER,
    CONFIG_FILE_PATH,
)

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
    """Read a parametrized SQL file, substitute params, and execute."""
    sql_path = os.path.join(QUERIES_FOLDER, filename)
    sql = utils.read_sql_script(sql_path)
    for key, value in params.items():
        sql = sql.replace(f"{{{key}}}", str(value))
    utils.execute_sql_script(conn, sql)



# Task 1: Load staging tables from source data
def task_load_staging(source_data: dict) -> dict:
    """
    Load raw source data into all staging tables.

    Parameters
    ----------
    source_data : dict
        Mapping of table key -> list of dicts (rows to insert).
        Example: {'categories': [{'CategoryID': 1, 'CategoryName': 'Beverages', ...}]}

    Returns
    -------
    dict  {'success': True}
    """
    # TODO: implement bulk insert logic using pyodbc executemany
    # Hint: iterate source_data items, build INSERT statements dynamically
    raise NotImplementedError("task_load_staging: implement bulk insert logic")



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
        _run_query_file(conn, "update_fact_error.sql", params)
        return {"success": True}
    finally:
        conn.close()
