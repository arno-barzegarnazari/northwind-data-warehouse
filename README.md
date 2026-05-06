# DS206 Group Project 2

## Project Structure
```
DS206_Project2_Group/
├── infrastructure_initiation/
│   ├── dimensional_db_creation.sql
│   ├── dimenional_db_table_creation.sql
│   └── staging_raw_table_creation.sql
├── pipeline_dimensional_data/
│   ├── flow.py
│   ├── tasks.py
│   ├── config.py
│   └── queries/
│       ├── update_dim_categories.sql
│       ├── update_dim_customers.sql
│       ├── update_dim_employees.sql
│       ├── update_dim_products.sql
│       ├── update_dim_region.sql
│       ├── update_dim_shippers.sql
│       ├── update_dim_suppliers.sql
│       ├── update_dim_territories.sql
│       ├── update_fact.sql
│       └── update_fact_error.sql
├── logs/
│   └── logs_dimensional_data_pipeline.txt
├── dashboard/
│   └── group_dashboard.pbix  (to be added)
├── tests/
│   └── test_utils.py
├── main.py
├── utils.py
├── logging.py
├── sql_server_config.cfg   ← DO NOT COMMIT (add credentials locally)
└── README.md
```

## Setup
1. Install dependencies: `pip install pyodbc pytest`
2. Fill in `sql_server_config.cfg` with your SQL Server credentials.
3. Run infrastructure SQL scripts in SQL Server Management Studio in this order:
   - `infrastructure_initiation/dimensional_db_creation.sql`
   - `infrastructure_initiation/staging_raw_table_creation.sql`
   - `infrastructure_initiation/dimenional_db_table_creation.sql`
4. Run the pipeline:
   ```
   python main.py --start_date=2024-01-01 --end_date=2024-12-31
   ```
5. Run tests:
   ```
   pytest tests/
   ```
