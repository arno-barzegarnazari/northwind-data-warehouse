"""
main.py
-------
Entry point for the Dimensional Data pipeline.

Usage
-----
    python main.py --start_date=YYYY-MM-DD --end_date=YYYY-MM-DD
"""

import argparse
import os
import utils
from pipeline_dimensional_data.flow import DimensionalDataFlow


def parse_args():
    parser = argparse.ArgumentParser(description="DS206 Dimensional Data Pipeline")
    parser.add_argument(
        "--start_date",
        required=True,
        help="Start date for ingestion window (YYYY-MM-DD)",
    )
    parser.add_argument(
        "--end_date",
        required=True,
        help="End date for ingestion window (YYYY-MM-DD)",
    )
    parser.add_argument(
        "--source_file",
        default="raw_data_source.xlsx",
        help="Path to the source Excel file (default: raw_data_source.xlsx)",
    )
    return parser.parse_args()


if __name__ == "__main__":
    args = parse_args()

    # Load raw data from Excel into a dict keyed by staging table key
    print(f"Loading source data from: {args.source_file}")
    source_data = utils.load_excel_source(args.source_file)
    print(f"Loaded tables: {list(source_data.keys())}")

    flow = DimensionalDataFlow()
    flow.exec(
        start_date=args.start_date,
        end_date=args.end_date,
        source_data=source_data,
    )
