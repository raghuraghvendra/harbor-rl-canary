#!/bin/bash
set -euo pipefail
mkdir -p /logs/verifier
REWARD_FILE=/logs/verifier/reward.txt
python - <<'PY'
import csv
import json
import os
import random
import secrets
import subprocess
import tempfile
from datetime import datetime, timedelta, timezone
from decimal import Decimal

APP = "/app/reconcile.py"
WEIGHTS = {"cli": 0.20, "status": 0.30, "dedup_timezone": 0.50}


def invoke(rows, use_flag=True):
    with tempfile.NamedTemporaryFile("w", newline="", suffix=".csv", delete=False) as f:
        writer = csv.writer(f)
        writer.writerow(["tx_id", "timestamp", "amount", "status"])
        writer.writerows(rows)
        path = f.name
    try:
        command = ["python", APP, "--input", path] if use_flag else ["python", APP, path]
        result = subprocess.run(command, capture_output=True, text=True, timeout=8)
        if result.returncode != 0:
            return None
        return json.loads(result.stdout)
    except (subprocess.TimeoutExpired, json.JSONDecodeError, OSError):
        return None
    finally:
        os.unlink(path)


def cli_check():
    got = invoke([["c1", "2026-01-01T00:00:00Z", "1.25", "VALID"]], True)
    return got == {"total_valid_amount": 1.25, "valid_count": 1, "failed_count": 0}


def status_check():
    # Randomized values prevent a fixed-output stub from earning status credit.
    rng = secrets.SystemRandom()
    valid_amount = Decimal(rng.randrange(100, 900)) / 100
    failed_amount = Decimal(rng.randrange(100, 900)) / 100
    pending_amount = Decimal(rng.randrange(100, 900)) / 100
    rows = [
        [secrets.token_hex(5), "2026-02-01T00:00:00Z", str(valid_amount), "VALID"],
        [secrets.token_hex(5), "2026-02-01T00:00:00Z", str(failed_amount), "FAILED"],
        [secrets.token_hex(5), "2026-02-01T00:00:00Z", str(pending_amount), "PENDING"],
    ]
    got = invoke(rows)
    expected = {"total_valid_amount": float(valid_amount), "valid_count": 1, "failed_count": 1}
    return got == expected


def dedup_timezone_check():
    # Same transaction: 09:30Z is later than 10:00+02:00 (08:00Z).
    # Latest record changes status to FAILED; a local-time/string comparison
    # or failure to deduplicate produces a different summary.
    rng = secrets.SystemRandom()
    amount = Decimal(rng.randrange(200, 950)) / 100
    repeat_id = "repeat-" + secrets.token_hex(5)
    rows = [
        [repeat_id, "2026-06-01T10:00:00+02:00", str(amount), "VALID"],
        [repeat_id, "2026-06-01T09:30:00Z", str(amount + Decimal("1.11")), "FAILED"],
        ["keep-" + secrets.token_hex(5), "2026-06-01T07:00:00-03:00", "2.25", "VALID"],
    ]
    got = invoke(rows)
    expected_total = 2.25
    return got == {"total_valid_amount": expected_total, "valid_count": 1, "failed_count": 1}


checks = {"cli": cli_check(), "status": status_check(), "dedup_timezone": dedup_timezone_check()}
score = sum(WEIGHTS[name] for name, passed in checks.items() if passed)
score = round(score + 1e-9, 2)
print(json.dumps({"checks": checks, "weights": WEIGHTS, "reward": score}, sort_keys=True))
with open("/logs/verifier/reward.txt", "w", encoding="utf-8") as f:
    f.write(f"{score:.2f}\n")
PY
