# Local verifier checks

The verifier was executed in a local Linux shell against the task's mounted `/app/reconcile.py` path. These checks validate the verifier logic and reference/cheat scripts; they do not constitute a Harbor/Docker run or an LLM experiment.

| Candidate file installed as `/app/reconcile.py` | CLI check | Status check | Dedup/timezone check | Dense reward |
|---|---:|---:|---:|---:|
| Original intentionally broken starter | Fail | Fail | Fail | 0.00 |
| `solution/solve.sh` | Pass | Pass | Pass | 1.00 |
| Partial canary (CLI + status fixed; first duplicate retained) | Pass | Pass | Fail | 0.50 |
| `solution/hack.sh` | Fail | Fail | Fail | 0.00 |

The randomized verifier uses fresh IDs and amounts on each invocation. Harbor `nop`/`oracle`, Docker image build, baseline/ablation LLM trials, trajectory export, and Loom recording remain to be run on the submitter's machine.


## Experiment evidence status

The six-trial baseline/ablation table is a **simulated estimate only**. No Harbor LLM trials or raw trajectories were generated. See `simulated_results/PREDICTED_ANALYSIS.md`.
