#!/usr/bin/env python3
"""Intentionally flawed payment reconciliation CLI for the Harbor task."""
import argparse
import csv
import json
import sys
from datetime import datetime


def main() -> int:
    parser = argparse.ArgumentParser(description="Reconcile payment transactions")
    # BUG 1 (easy): the task contract requires --input, but only a positional
    # argument is accepted here. The agent should restore the documented CLI.
    parser.add_argument("csv_file", help="Input transactions CSV")
    args = parser.parse_args()

    with open(args.csv_file, newline="", encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))

    # BUG 3 (hard): rows are not deduplicated by tx_id and timestamps are not
    # compared after timezone normalization. A later version must win.
    latest = rows

    # BUG 2 (medium): PENDING is incorrectly treated as a valid payment.
    valid = [row for row in latest if row.get("status", "").upper() in {"VALID", "PENDING"}]
    failed = [row for row in latest if row.get("status", "").upper() == "FAILED"]
    total = round(sum(float(row["amount"]) for row in valid), 2)
    print(json.dumps({"total_valid_amount": total, "valid_count": len(valid), "failed_count": len(failed)}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
