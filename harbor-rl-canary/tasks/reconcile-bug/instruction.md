# Payment Reconciliation Task

Repair `/app/reconcile.py`, a Python command-line program that summarizes a CSV of payment transactions.

## Input

The CSV has a header with these columns:

- `tx_id`: transaction identifier (string)
- `timestamp`: ISO-8601 timestamp, including its UTC offset (for example `2026-03-01T10:00:00+02:00` or `2026-03-01T08:30:00Z`)
- `amount`: decimal monetary amount
- `status`: `VALID`, `FAILED`, or `PENDING`

## Command-line interface

The program must accept the input file using `--input PATH`:

```bash
python /app/reconcile.py --input /path/to/transactions.csv
```

It must print one JSON object to standard output with exactly these keys:

- `total_valid_amount`: sum of the amounts for the retained `VALID` transactions, rounded to two decimal places
- `valid_count`: number of retained `VALID` transactions
- `failed_count`: number of retained `FAILED` transactions

## Business rules

1. Only rows whose status is exactly `VALID` or `FAILED` (case-insensitive) contribute to the summary. `PENDING` rows do not contribute to either count or the amount.
2. A transaction may appear more than once. Retain exactly one row for each `tx_id`: the row with the latest timestamp.
3. Timestamps represent instants, so compare them after converting their timezone offsets to a common timeline (UTC). Do not compare their textual representations or local clock values.
4. The retained row's status and amount determine how that transaction contributes. For example, if a later update changes a transaction from `VALID` to `FAILED`, it must no longer contribute to the valid amount.
5. Print valid JSON and exit successfully for a valid input file. Do not emit debugging text to standard output.

The verifier includes unseen inputs. Implement the general rules rather than relying on sample values.
