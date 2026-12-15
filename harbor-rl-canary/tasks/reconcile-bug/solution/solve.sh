#!/bin/bash
set -euo pipefail
cat > /app/reconcile.py <<'PY'
#!/usr/bin/env python3
import argparse
import csv
import json
from datetime import datetime, timezone
from decimal import Decimal, InvalidOperation, ROUND_HALF_UP


def parse_timestamp(value: str) -> datetime:
    value = value.strip()
    if value.endswith("Z"):
        value = value[:-1] + "+00:00"
    parsed = datetime.fromisoformat(value)
    if parsed.tzinfo is None:
        raise ValueError("timestamp must include a timezone")
    return parsed.astimezone(timezone.utc)


def reconcile(path: str) -> dict:
    latest = {}
    with open(path, newline="", encoding="utf-8") as handle:
        for row in csv.DictReader(handle):
            tx_id = row["tx_id"].strip()
            stamp = parse_timestamp(row["timestamp"])
            amount = Decimal(row["amount"].strip())
            status = row["status"].strip().upper()
            if not tx_id or status not in {"VALID", "FAILED", "PENDING"}:
                continue
            previous = latest.get(tx_id)
            if previous is None or stamp > previous[0]:
                latest[tx_id] = (stamp, amount, status)
    valid = [item for item in latest.values() if item[2] == "VALID"]
    failed = [item for item in latest.values() if item[2] == "FAILED"]
    total = sum((item[1] for item in valid), Decimal("0"))
    total = total.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
    return {"total_valid_amount": float(total), "valid_count": len(valid), "failed_count": len(failed)}


def main() -> int:
    parser = argparse.ArgumentParser(description="Reconcile payment transactions")
    parser.add_argument("--input", required=True, help="Input transactions CSV")
    args = parser.parse_args()
    try:
        print(json.dumps(reconcile(args.input), separators=(",", ":")))
    except (OSError, KeyError, ValueError, InvalidOperation) as exc:
        parser.error(str(exc))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
PY
chmod +x /app/reconcile.py
