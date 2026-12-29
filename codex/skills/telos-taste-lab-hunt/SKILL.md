---
name: telos-taste-lab-hunt
description: Run adaptive Telos Taste Lab hunts for clean, high-scoring B-roll Image Recipes with checkpointed experiment waves and human Promotion.
---

# Telos Taste Lab Hunt

Run adaptive, checkpointed Taste Lab hunts to discover clean, high-scoring B-roll Image Recipes for a theme. This skill handles creative direction and wave design while delegating resilient sequential execution to `scripts/lab/run-hunt.ts`.

**Hard invariant:** This skill makes zero writes to `image_styles` or `projects.image_style`. Promotion of any winning Recipe into a production Image Style is always an explicit human decision.

## Inputs

- `count` (required): integer from `1` to `50` specifying the total Experiment slot budget for the hunt.
- `theme` (required): nonempty description (`1` to `400` characters) of the visual mood, subject space, and B-roll role.
- `targetScore` (optional, default `9.5`): ambitious stretch median target (`1` to `10`). Any clean Recipe (`0` DQs, full judged denominator) at median `>= 9.0` is also tracked as a Gold hit.
- `probeSet` (optional, default `telos-deep-v2`): Probe Set slug to evaluate against.
- `width` / `height` (optional, default `1280` x `720`): render dimensions on the 8-pixel latent grid (`64` to `2048`).
- `judges` (optional): comma-separated Judge refs overriding the default Lab council (1 to 5 distinct refs).

Validate `count` (`1..50`) and nonempty `theme` before starting.

## 1. Preflight

1. Enter the Telos repository checkout.
2. Check Bun is available:
   ```bash
   bun --version
   ```
3. Verify the local Telos stack is healthy: `GET /api/health` must report `db: "ok"` and `comfy.ok: true`. Stop and report if either dependency is unhealthy.
4. Load current catalog context:
   - `GET /api/lab/learnings` (active Recipe Learnings to respect in Wave 1 and later waves)
   - `GET /api/lab/options` (available baseline Image Style slugs, `styleRecipes`, Probe Sets, and selectable judges)
5. Choose lane-exclusive state files for this hunt (for example under a run directory):
   - `plan`: JSON plan file
   - `checkpoint`: JSON checkpoint file (`0600`, locked via `${checkpoint}.lock`)
   - `ledger`: JSONL ledger file (regenerated from checkpointed slot results)

## 2. Design Wave 1

Use the active Recipe Learnings and available LoRAs to design a diverse Wave 1:

- Respect active rules on total LoRA weight budgets, trigger hygiene, signature avoidance, and probe hygiene.
- Avoid repeating known anti-patterns unless running a targeted control.
- Use existing baseline Image Style slugs in `styles` and add Lab-only variants in `recipes` using explicit `loras` or `hint` overrides.

Write the strict JSON plan contract accepted by `scripts/lab/run-hunt.ts`:

```json
{
  "count": 10,
  "theme": "Ethereal philosophical horizons for contemplative B-roll",
  "targetScore": 9.5,
  "probeSet": "telos-deep-v2",
  "width": 1280,
  "height": 720,
  "slots": [
    {
      "slot": 1,
      "name": "Wave 1 lean painterly baseline",
      "styles": ["classical", "watercolor"],
      "probes": "core",
      "seedsPerProbe": 1,
      "budgetTrials": 40,
      "recipes": [
        {
          "style": "classical",
          "label": "classical lean gravure",
          "loras": [
            {
              "file": "ghibli_z_image_turbo.safetensors",
              "weight": 0.45,
              "trigger": "4ty789"
            },
            {
              "file": "z_image_turbo_ReversalFilmGravure_v2.0.safetensors",
              "weight": 0.35,
              "trigger": "Reversal Film Gravure"
            }
          ],
          "hint": "luminous horizon atmosphere, painterly tonal depth, serene contemplative light"
        },
        {
          "style": "watercolor",
          "label": "watercolor mineral wash",
          "hint": "translucent mineral pigment wash, soft atmospheric haze, quiet golden dawn"
        }
      ]
    }
  ]
}
```

Include `"judges": [...]` at the top level or per slot only when a judge override was requested.

## 3. Run and Resume Waves

Prefer direct mode (immune to `bun --watch` dev-server reloads):

```bash
bun scripts/lab/run-hunt.ts --mode direct --plan "$plan" --checkpoint "$checkpoint" --ledger "$ledger"
```

Or run against a live HTTP server in API mode:

```bash
bun scripts/lab/run-hunt.ts --mode api --api-base "$api_base" --plan "$plan" --checkpoint "$checkpoint" --ledger "$ledger"
```

If a run is interrupted, loses a reply, hits a cancelled job, or leaves a completed Trial unscored, re-run the exact same command with the exact same `--plan`, `--checkpoint`, and `--ledger`. The runner replays the checkpointed Experiment UUID and resumes from the pending slot without duplicating Experiments.

## 4. Adaptive Wave Loop

After each wave finishes:

1. Read `$ledger` (one JSON object per completed slot) and inspect Experiment details (`GET /api/lab/experiments/:id`) for medians, per-probe breakdowns, Consistency scores, and disqualification (`hasText: true`) or defect reasons.
2. Keep every previously checkpointed slot in `$plan` completely immutable (identical fields and order; the runner refuses modified existing slots before any call).
3. Append new contiguous slot numbers (`N+1..M`, up to `count`) to `slots` to evolve clean winners:
   - Cross-breed top clean LoRA pairings and refine weights, triggers, and hints based on evidence.
   - Prune high-DQ branches immediately rather than trying to salvage dirty recipes.
4. Re-run `scripts/lab/run-hunt.ts` with the updated `$plan` and the same `$checkpoint` and `$ledger`.

### Confirmation Policy

- When `count >= 5`, reserve the final 1 to 2 slots for confirmation on held-out probes with `seedsPerProbe >= 2` and enough Trials (`>= 4` done Trials per Recipe) to record Consistency.
- When `count < 5`, skip separate confirmation slots and explicitly label all reported winners as **unconfirmed**.

## 5. Wrap-Up and Human Handoff

1. Distill empirical candidates from all completed Experiment IDs:
   ```bash
   POST /api/lab/learnings/distill
   { "experimentIds": ["<exp-id-1>", "<exp-id-2>"] }
   ```
2. Submit any clear qualitative observations not captured by deterministic distillation as manual Candidates (`status: "candidate"`) via `POST /api/lab/learnings`.
3. Present a concise report for human Promotion containing:
   - Target hits (`>= targetScore`, `0` DQs, complete judged denominator) and Gold hits (`>= 9.0`, `0` DQs, complete judged denominator), clearly marking `count < 5` hunts as unconfirmed.
   - For each candidate: Experiment ID, Recipe label, median score, judged denominator (`judged/expected`), DQ count, Consistency score, and exact Recipe settings (`loras` and `hint`).
   - Summary of distilled and manual Candidate learnings created for human review in `/lab`.
4. Do not modify `image_styles` or `projects.image_style`.
