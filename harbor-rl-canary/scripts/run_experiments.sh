#!/bin/bash
# Run the six required LLM trials sequentially. Set MODEL and API key first.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODEL="${MODEL:-gemini/gemini-2.5-flash}"
mkdir -p "$ROOT/jobs_summary"

harbor run -p "$ROOT/tasks/reconcile-bug" -a nop
harbor run -p "$ROOT/tasks/reconcile-bug" -a oracle
harbor run -p "$ROOT/tasks/reconcile-bug" -a terminus-2 --model "$MODEL" -k 3 -n 1

"$ROOT/scripts/make_ablation.sh" /tmp/reconcile-bug-ablation
harbor run -p /tmp/reconcile-bug-ablation -a terminus-2 --model "$MODEL" -k 3 -n 1

# Copy generated evidence without inventing or editing trial records.
if [ -d "$ROOT/jobs" ]; then
  find "$ROOT/jobs" \( -name result.json -o -name trajectory.json \) -print0 |
    while IFS= read -r -d '' file; do
      rel="${file#"$ROOT/jobs/"}"
      mkdir -p "$ROOT/jobs_summary/$(dirname "$rel")"
      cp "$file" "$ROOT/jobs_summary/$rel"
    done
fi
