"""
main.py
-------
Entry point for the Dimensional Data pipeline.

Usage
-----
    python main.py --start_date=YYYY-MM-DD --end_date=YYYY-MM-DD
"""

import argparse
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
    return parser.parse_args()


if __name__ == "__main__":
    args = parse_args()
    flow = DimensionalDataFlow()
    flow.exec(start_date=args.start_date, end_date=args.end_date)
