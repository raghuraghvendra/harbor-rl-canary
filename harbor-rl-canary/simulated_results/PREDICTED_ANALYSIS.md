# Experiment Analysis (Predicted Results)

> **Important:** These are illustrative predictions, not observed Harbor runs. No Harbor agent trials, Docker execution, or LLM trajectories produced these values.

## Predicted summary

| Condition | Mean binary reward | Mean dense reward |
|---|---:|---:|
| Baseline | 0.000 | 0.300 |
| Ablation (sample fixture exposed) | 0.333 | 0.667 |

The ablation hypothesis is that an inspectable sample fixture helps an agent infer the input schema and validate changes. The estimate assumes one of three ablation trials reaches a complete solution, while two repair the CLI and status logic but miss timezone-aware deduplication. This is not evidence of a causal improvement.

## Trial-level estimates and advantages

| Condition | Trial | Binary | Dense | Binary advantage | Dense advantage |
|---|---:|---:|---:|---:|---:|
| Baseline | 1 | 0 | 0.20 | 0.000 | -0.100 |
| Baseline | 2 | 0 | 0.50 | 0.000 | +0.200 |
| Baseline | 3 | 0 | 0.20 | 0.000 | -0.100 |
| Ablation | 1 | 0 | 0.50 | -0.333 | -0.167 |
| Ablation | 2 | 1 | 1.00 | +0.667 | +0.333 |
| Ablation | 3 | 0 | 0.50 | -0.333 | -0.167 |

Advantages use `A_i = R_i - mean(R_group)`.

## Interpretation

The predicted baseline mean dense reward of 0.30 represents partial progress without a complete pass. The predicted ablation mean dense reward of 0.667 reflects one complete pass and two partial passes. Three trials per condition are too few for a strong statistical conclusion. A real comparison must hold model, prompt, time budget, concurrency, and scoring fixed, changing only fixture availability.

## Trajectory interpretation (hypothetical)

The accompanying trajectory sketches are narrative examples, not machine-generated Harbor trajectory files. The predicted failure mode is string-based timestamp comparison that fails when equivalent instants use different UTC offsets.

## Limitations

- Values are manually constructed estimates, not measured outcomes.
- The predicted difference must not be interpreted causally.
- Replace this section with actual Harbor `result.json` and `trajectory.json` summaries when available.
