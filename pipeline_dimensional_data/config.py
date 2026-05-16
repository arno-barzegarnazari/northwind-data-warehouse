"""
config.py
---------
Flow-specific configuration: database name, schema, and dimensional table names.
"""

# ── Database / schema ──────────────────────────────────────────────────────
DATABASE_NAME = "ORDER_DDS"
SCHEMA_NAME   = "dbo"

# ── Config file path (relative to project root) ────────────────────────────
CONFIG_FILE_PATH = "sql_server_config.cfg"

# ── Staging table names ────────────────────────────────────────────────────
STAGING_TABLES = {
    "categories":   "staging_raw_Categories",
    "customers":    "staging_raw_Customers",
    "employees":    "staging_raw_Employees",
    "order_details":"staging_raw_OrderDetails",
    "orders":       "staging_raw_Orders",
    "products":     "staging_raw_Products",
    "region":       "staging_raw_Region",
    "shippers":     "staging_raw_Shippers",
    "suppliers":    "staging_raw_Suppliers",
    "territories":  "staging_raw_Territories",
}

# ── Dimension table names ──────────────────────────────────────────────────
DIM_TABLES = {
    "sor":                  "Dim_SOR",
    "categories":           "DimCategories",
    "customers":            "DimCustomers",
    "employees":            "DimEmployees",
    "products":             "DimProducts",
    "region":               "DimRegion",
    "region_history":       "DimRegion_History",       # SCD4
    "shippers":             "DimShippers",
    "suppliers":            "DimSuppliers",
    "territories":          "DimTerritories",
    "territories_history":  "DimTerritories_History",  # SCD4
}

# ── Fact table names ───────────────────────────────────────────────────────
FACT_TABLES = {
    "orders":       "FactOrders",
    "orders_error": "FactOrders_Error",
}

# ── Query folder (relative to project root) ───────────────────────────────
QUERIES_FOLDER = "pipeline_dimensional_data/queries"
