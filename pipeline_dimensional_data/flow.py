"""
flow.py
-------
DimensionalDataFlow class: orchestrates all pipeline tasks in sequence.
"""
import pandas as pd
import sys
import os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import utils
import logging as _logging_module
from logging_module import get_logger   # our custom logging.py (renamed import)

from pipeline_dimensional_data.tasks import (
    task_load_staging,
    task_update_dimensions,
    task_update_fact,
    task_update_fact_error,
)


class DimensionalDataFlow:
    """
    Orchestrates the end-to-end dimensional data pipeline.

    Usage
    -----
    flow = DimensionalDataFlow()
    flow.exec(start_date="2024-01-01", end_date="2024-12-31")
    """

    def __init__(self):
        self.execution_id: str = utils.generate_execution_id()
        self.logger = get_logger("DimensionalDataFlow", self.execution_id)
        self.logger.info("Pipeline instance created.")

    def exec(self, start_date: str, end_date: str) -> None:
        """
        Execute all pipeline tasks sequentially.

        Parameters
        ----------
        start_date : str   Format: YYYY-MM-DD
        end_date   : str   Format: YYYY-MM-DD
        """
        self.logger.info(f"Pipeline started | start_date={start_date} | end_date={end_date}")

        try:
            # Step 1: staging load
            self.logger.info("Step 1/4 – Loading staging tables …")

            excel_path = "raw_data_source.xlsx"

            source_data = {
                "categories": pd.read_excel(excel_path, sheet_name="Categories").to_dict("records"),
                "customers": pd.read_excel(excel_path, sheet_name="Customers").to_dict("records"),
                "employees": pd.read_excel(excel_path, sheet_name="Employees").to_dict("records"),
                "order_details": pd.read_excel(excel_path, sheet_name="OrderDetails").to_dict("records"),
                "orders": pd.read_excel(excel_path, sheet_name="Orders").to_dict("records"),
                "products": pd.read_excel(excel_path, sheet_name="Products").to_dict("records"),
                "region": pd.read_excel(excel_path, sheet_name="Region").to_dict("records"),
                "shippers": pd.read_excel(excel_path, sheet_name="Shippers").to_dict("records"),
                "suppliers": pd.read_excel(excel_path, sheet_name="Suppliers").to_dict("records"),
                "territories": pd.read_excel(excel_path, sheet_name="Territories").to_dict("records"),
            }

            result_staging = task_load_staging(source_data=source_data)

            # Step 2: dimensions
            self.logger.info("Step 2/4 – Updating dimension tables …")
            result_dims = task_update_dimensions(prerequisite=result_staging)

            # Step 3: fact table
            self.logger.info("Step 3/4 – Updating fact table …")
            result_fact = task_update_fact(
                start_date=start_date,
                end_date=end_date,
                prerequisite=result_dims,
            )

            # Step 4: fact error table
            self.logger.info("Step 4/4 – Updating fact error table …")
            task_update_fact_error(
                start_date=start_date,
                end_date=end_date,
                prerequisite=result_fact,
            )

            self.logger.info("Pipeline completed successfully.")

        except Exception as exc:
            self.logger.error(f"Pipeline failed: {exc}", exc_info=True)
            raise
