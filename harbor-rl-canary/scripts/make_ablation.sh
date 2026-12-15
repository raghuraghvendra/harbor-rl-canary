#!/bin/bash
# Creates a separate ablation task variant; the baseline task remains unchanged.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="${1:-/tmp/reconcile-bug-ablation}"
rm -rf "$DEST"
mkdir -p "$(dirname "$DEST")"
cp -R "$ROOT/tasks/reconcile-bug" "$DEST"
cat > "$DEST/environment/sample_transactions.csv" <<'CSV'
tx_id,timestamp,amount,status
sample-1,2026-01-01T10:00:00Z,12.50,VALID
sample-2,2026-01-01T11:00:00+01:00,4.25,FAILED
sample-3,2026-01-01T12:00:00Z,99.99,PENDING
CSV
printf '\nCOPY sample_transactions.csv /app/sample_transactions.csv\n' >> "$DEST/environment/Dockerfile"
echo "Ablation task created at: $DEST"
echo "Single controlled change: added /app/sample_transactions.csv as an inspectable local fixture."
