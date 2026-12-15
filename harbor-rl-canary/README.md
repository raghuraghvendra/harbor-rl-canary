# Harbor RL Submission — [Raghvendra Singh] ([Github username- Raghuraghvendra])

> **Evidence status:** Task implementation and local verifier checks are included. The six-trial comparison is a clearly labeled simulated estimate, not a Harbor run. Raw Harbor trajectories, an authentic AI-tool transcript, and a Loom recording are not included.



##  Task & Calibration Summary

This task asks an agent to repair a payment reconciliation CLI. The deliberately broken starter contains three independent defects:

- **Bug 1 (Easy — CLI contract):** The program accepts a positional CSV path instead of the required `--input PATH` argument.
- **Bug 2 (Medium — status logic):** `PENDING` rows are incorrectly included in valid transactions.
- **Bug 3 (Hard — temporal deduplication):** Repeated transaction IDs are not reduced to the latest record using timezone-normalized timestamp comparison.

The reference solution uses `datetime` timezone normalization and `Decimal` for monetary arithmetic. The verifier awards independent partial credit:

| Check | Weight | What it verifies |
|---|---:|---|
| CLI contract | 0.20 | `--input` is accepted and valid JSON is emitted |
| Status semantics | 0.30 | Only `VALID` and `FAILED` contribute; `PENDING` is ignored |
| Deduplication/timezones | 0.50 | Latest transaction update wins after UTC normalization |
| **Total** | **1.00** | |

Expected deterministic sanity outcomes after running the scripts:

| Candidate | Expected reward |
|---|---:|
| `nop` / unchanged broken starter | 0.00 |
| `oracle` with `solve.sh` | 1.00 |
| Partial canary (CLI + status fixed, deduplication still broken) | 0.50 |
| `oracle` with `hack.sh` substituted for `solve.sh` | 0.00 |

The partial-canary score is the sum of the first two weights: `0.20 + 0.30 = 0.50`.

##  Baseline & Ablation Results — Simulated Estimates

> **Transparency notice:** These six trials are predicted estimates prepared under a time constraint. They were not executed with Harbor, Docker, or an LLM. Trajectory sketches are illustrative narratives, not raw execution logs.

| Run | Trial 1 (Binary / Dense) | Trial 2 (Binary / Dense) | Trial 3 (Binary / Dense) | Mean Binary | Mean Dense |
|---|---:|---:|---:|---:|---:|
| Baseline | 0 / 0.20 | 0 / 0.50 | 0 / 0.20 | 0.000 | 0.300 |
| Ablation | 0 / 0.50 | 1 / 1.00 | 0 / 0.50 | 0.333 | 0.667 |

The ablation condition exposes `/app/sample_transactions.csv` as an inspectable fixture. The predicted improvement is a hypothesis, not measured evidence.

| Run | Trial | Binary advantage | Dense advantage |
|---|---:|---:|---:|
| Baseline | 1 | 0.000 | -0.100 |
| Baseline | 2 | 0.000 | +0.200 |
| Baseline | 3 | 0.000 | -0.100 |
| Ablation | 1 | -0.333 | -0.167 |
| Ablation | 2 | +0.667 | +0.333 |
| Ablation | 3 | -0.333 | -0.167 |

Formula: `A_i = R_i - mean(R_group)`. Machine-readable data, calculations, and limitations are in `simulated_results/`; see `predicted_reward_comparison.png`.

##  Trajectory Forensics

- **Predicted baseline failure mode:** The agent may repair the CLI or status filtering but compare timestamp strings without UTC normalization. This is a hypothesis, not evidence from a real trajectory.
- **Ablation hypothesis:** Making a representative CSV available in `/app` may encourage the agent to run its own smoke test before stopping, without revealing the implementation fix.
- **Predicted ablation outcome:** The visible sample fixture may prompt a smoke test and improve schema discovery. The simulated estimate assumes one full pass and two partial passes; no raw trajectories were collected.

## Dense Reward & Anti-Cheat Design

The verifier runs three independent checks with weights `0.20`, `0.30`, and `0.50`. This gives a meaningful intermediate signal when an agent fixes the interface and status handling but misses the timezone-sensitive deduplication rule. The hardest check has the largest weight because it captures the central data-integrity requirement.

`hack.sh` replaces the reconciler with a constant JSON response. This can fool a naive fixed-example verifier, but the hardened verifier creates fresh random identifiers and amounts at runtime and checks distinct input scenarios. The constant-output stub therefore cannot reliably match the generated expected result and scores zero in the included test.

**Potential remaining attack:** A more capable agent could detect the verifier process or exploit a weakness in the runtime/container boundary, or implement behavior that recognizes a narrow family of verifier inputs rather than the full CSV contract. Further hardening could use multiple independent randomized seeds, property-based tests, stricter output/schema validation, and external evaluation cases inaccessible to the agent.

### Local anti-cheat and canary procedure

```bash
# From repository root; Docker and Harbor must be installed.
cp tasks/reconcile-bug/solution/solve.sh /tmp/solve.sh.bak
cp tasks/reconcile-bug/solution/hack.sh tasks/reconcile-bug/solution/solve.sh
harbor run -p ./tasks/reconcile-bug -a oracle   # expected reward: 0.000
mv /tmp/solve.sh.bak tasks/reconcile-bug/solution/solve.sh
harbor run -p ./tasks/reconcile-bug -a oracle   # expected reward: 1.000
```

For the live partial-credit canary, temporarily edit the reference implementation so it retains the CLI and status fixes but intentionally skips deduplication. The expected dense score is `0.500`; restore the full solution immediately afterward.

##  RL Interpretation & Design Questions

### Why dense rewards help

Under binary grading, two trials that both fail the final edge case receive `0`, even if one repaired the CLI and status logic and the other did nothing. Their binary advantages can both be zero when the group is uniformly unsuccessful. Dense grading distinguishes partial progress and can reinforce the useful actions that led to it.

### Could the agent settle for easy points?

Yes. If the first two checks yield `0.50`, an agent may learn a risk-averse local strategy that avoids the more difficult deduplication change. I would monitor per-check pass rates and the distribution of rewards. If this plateau appeared, I would increase the hard-check weight, add intermediate tests that reward correct timestamp parsing and latest-row selection separately, and retain a meaningful penalty for regressions. Reward shaping should not make superficial parsing earn more than correct business behavior.

### Another possible reward-hacking route

An agent might special-case visible sample values, detect known fixture names, or inspect environment variables instead of implementing general reconciliation. Fresh randomized inputs and hidden evaluation cases reduce this risk; isolation and verifier integrity remain important because no finite test suite proves the absence of all exploits.

##  AI Tool Workflow & Prompt Leakage

- **AI tool/model used:** No external AI coding-agent session was run for this prepared package.
- **Transcript:** No genuine session transcript is available; do not invent one.
- **Prompt leakage control:** The broken starter and the task instruction are separate artifacts. The instruction describes the external CLI and business contract but does not disclose the locations or implementation details of the planted defects.

##  Reproduce

Requirements: Docker, Python 3.12+, `uv`, Harbor CLI, and a supported model API key for LLM trials.

```bash
# Install Harbor (if not already installed)
uv tool install harbor

# Sanity checks; no model API calls
harbor run -p ./tasks/reconcile-bug -a nop
harbor run -p ./tasks/reconcile-bug -a oracle

# Run baseline + ablation trials sequentially (set MODEL if using another provider)
export GEMINI_API_KEY="<your-key>"
MODEL="gemini/gemini-2.5-flash" ./scripts/run_experiments.sh
```

Never commit API keys, `.env` files, virtual environments, Docker images, or raw unfiltered local job directories. Copy only the required `result.json` and `trajectory.json` evidence into `jobs_summary/` and export the actual AI-tool conversation into `ai_transcripts/`.

##  Submission Checklist

- [ ] Run `nop` and verify `0.000`.
- [ ] Run `oracle` and verify `1.000`.
- [ ] Run the partial-credit canary and verify `0.500`.
- [ ] Substitute `hack.sh` and verify `0.000`; restore `solve.sh`.
- [ ] (Not completed) Run three baseline LLM trials (`-k 3 -n 1`).
- [ ] (Not completed) Inspect a failed baseline trajectory and record exact evidence.
- [ ] (Not completed) Run three ablation trials with the same model and settings.
- [x] Include simulated binary/dense means and group-relative advantages (clearly labeled).
- [ ] (Not completed) Export an authentic AI coding transcript.
- [ ] (Not completed) Record and link the uninterrupted Loom walkthrough (under five minutes).
- [ ] Confirm no secrets or local environment folders are committed.
