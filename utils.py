"""
utils.py
--------
Flow-agnostic utility functions used across the project.
"""

import uuid
import configparser
import pyodbc
import openpyxl
from pathlib import Path


# ---------------------------------------------------------------------------
# UUID / execution tracking
# ---------------------------------------------------------------------------

def generate_execution_id() -> str:
    """Return a new UUID4 string to uniquely identify a pipeline run."""
    return str(uuid.uuid4())


# ---------------------------------------------------------------------------
# SQL file reading
# ---------------------------------------------------------------------------

def read_sql_script(filepath: str) -> str:
    """
    Read and return the contents of an SQL script file.

    Parameters
    ----------
    filepath : str
        Absolute or relative path to the .sql file.

    Returns
    -------
    str
        The SQL script text.

    Raises
    ------
    FileNotFoundError
        If the file does not exist at the given path.
    """
    path = Path(filepath)
    if not path.exists():
        raise FileNotFoundError(f"SQL script not found: {filepath}")
    return path.read_text(encoding="utf-8")


# ---------------------------------------------------------------------------
# Config parsing
# ---------------------------------------------------------------------------

def parse_db_config(config_path: str, section: str = "sql_server") -> dict:
    """
    Parse a database connection configuration file.

    Parameters
    ----------
    config_path : str
        Path to the .cfg file.
    section : str
        Section name inside the config file (default: 'sql_server').

    Returns
    -------
    dict
        A dictionary with keys matching the config options in the section.

    Raises
    ------
    FileNotFoundError
        If the config file does not exist.
    KeyError
        If the requested section is missing from the file.
    """
    path = Path(config_path)
    if not path.exists():
        raise FileNotFoundError(f"Config file not found: {config_path}")

    config = configparser.ConfigParser()
    config.read(config_path, encoding="utf-8")

    if section not in config:
        raise KeyError(f"Section '{section}' not found in config file: {config_path}")

    return dict(config[section])


# ---------------------------------------------------------------------------
# Database connection
# ---------------------------------------------------------------------------

def get_db_connection(config: dict) -> pyodbc.Connection:
    """
    Build a pyodbc connection from a parsed config dictionary.

    Parameters
    ----------
    config : dict
        Output of parse_db_config().

    Returns
    -------
    pyodbc.Connection
    """
    server   = config.get("server", "localhost")
    database = config.get("database", "ORDER_DDS")
    driver   = config.get("driver", "ODBC Driver 17 for SQL Server")
    trusted  = config.get("trusted_connection", "yes").lower()

    if trusted == "yes":
        conn_str = (
            f"DRIVER={{{driver}}};"
            f"SERVER={server};"
            f"DATABASE={database};"
            "Trusted_Connection=yes;"
        )
    else:
        username = config.get("username", "")
        password = config.get("password", "")
        conn_str = (
            f"DRIVER={{{driver}}};"
            f"SERVER={server};"
            f"DATABASE={database};"
            f"UID={username};"
            f"PWD={password};"
        )

    return pyodbc.connect(conn_str)


# ---------------------------------------------------------------------------
# SQL execution helper
# ---------------------------------------------------------------------------

def execute_sql_script(connection: pyodbc.Connection, sql: str) -> None:
    """
    Execute a multi-statement SQL script against an open connection.

    Parameters
    ----------
    connection : pyodbc.Connection
        An active pyodbc connection.
    sql : str
        The SQL text to execute (may contain multiple GO-separated batches).
    """
    cursor = connection.cursor()
    # Split on GO statements (common in SQL Server scripts)
    batches = [b.strip() for b in sql.split("\nGO") if b.strip()]
    for batch in batches:
        if batch:
            cursor.execute(batch)
    connection.commit()


# ---------------------------------------------------------------------------
# Excel source loader
# ---------------------------------------------------------------------------

# Maps Excel sheet names to the staging table keys used in config.py
_SHEET_TO_KEY = {
    "Categories":   "categories",
    "Customers":    "customers",
    "Employees":    "employees",
    "OrderDetails": "order_details",
    "Orders":       "orders",
    "Products":     "products",
    "Region":       "region",
    "Shippers":     "shippers",
    "Suppliers":    "suppliers",
    "Territories":  "territories",
}


def load_excel_source(filepath: str) -> dict:
    """
    Read all sheets from the source Excel file and return a dict mapping
    staging table keys to lists of row dicts.

    Parameters
    ----------
    filepath : str
        Path to the raw_data_source.xlsx file.

    Returns
    -------
    dict
        e.g. {'categories': [{'CategoryID': 1, 'CategoryName': 'Beverages', ...}], ...}

    Raises
    ------
    FileNotFoundError
        If the Excel file does not exist.
    """
    path = Path(filepath)
    if not path.exists():
        raise FileNotFoundError(f"Source Excel file not found: {filepath}")

    wb = openpyxl.load_workbook(filepath, read_only=True, data_only=True)
    result = {}

    for sheet_name, table_key in _SHEET_TO_KEY.items():
        if sheet_name not in wb.sheetnames:
            continue

        ws = wb[sheet_name]
        rows = list(ws.iter_rows(values_only=True))

        if not rows:
            result[table_key] = []
            continue

        headers = [str(h) if h is not None else f"col_{i}"
                   for i, h in enumerate(rows[0])]

        result[table_key] = [
            {headers[i]: row[i] for i in range(len(headers))}
            for row in rows[1:]
            if any(cell is not None for cell in row)  # skip blank rows
        ]

    wb.close()
    return result

