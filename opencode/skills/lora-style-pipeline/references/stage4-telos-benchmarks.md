# Stage 4-6: Live Telos Styles, Multi-Wave Benchmarks & Iterative Tuning

## 1. Live Telos Service & Database Reference

- **Service:** `telos-live.service` (`http://0.0.0.0:3002`, Tailscale `http://$(tailscale ip -4):3002`). **NEVER restart this service during or after runs.**
- **Working directory:** `/home/dennis/work/telos/app`
- **Database:** `postgres://postgres:postgres@127.0.0.1:5432/telos`
- **Primary user ID:** `user_id` in `~/.config/telos/live.conf` (private: never write the value into a skill or repo)
- **Core tables:**
  - `image_styles` (`slug`, `title`, `description`, `hint`, `loras`, `workflow_config`, `example_prompts`, `active_version_number`, `tier`, `preview_file`)
  - `image_style_versions` (`style_slug`, `version_number`, `description`, `hint`, `loras`, `example_prompts`)
  - `style_benchmark_runs` (`id`, `run_number`, `name`, `status`, `completed_count`, `failed_count`, `total_expected`, `judges`, `started_at`, `finished_at`)
  - `style_benchmark_results` (`run_id`, `style_slug`, `style_version_number`, `prompt_key`, `category`, `prompt_text`, `combined_score`, `verdict`, `defects`, `deterministic_border_detected`, `judges`)
  - `style_benchmark_prompts` (`prompt_key`, `corpus_version`, `category`, `prompt`, `expected_figures`, `time_of_day`, `seed`, `active`)

---

## 2. Programmatic Style Creation, Versioning & Benchmark Runner

Run TypeScript orchestration scripts directly via Bun without restarting `telos-live.service`:
```bash
cd /home/dennis/work/telos/app && /home/dennis/.bun/bin/bun run --env-file=.env /path/to/runner.ts --user-id "$(sed -n 's/^user_id=//p' ~/.config/telos/live.conf)"
```

### Sanctioned Telos Library Imports
- `requireCliUser` from `/home/dennis/work/telos/scripts/cliUser.ts`
- `createStyle`, `getStyle` from `/home/dennis/work/telos/app/src/server/lib/styles.ts` (pass `{ userId, triggerPreview: false }` when batching, then render thumbnails sequentially via `renderStylePreview(slug, { seed: 7, userId })`)
- `createStyleVersion`, `promoteStyleVersion` from `/home/dennis/work/telos/app/src/server/lib/styleBenchmarks/versions.ts`
- `startStyleBenchmarkRun`, `getStyleBenchmarkRunProgress` from `/home/dennis/work/telos/app/src/server/lib/styleBenchmarks/worker.ts`
- `getStyleBenchmarkGlobalStats` from `/home/dennis/work/telos/app/src/server/lib/styleBenchmarks/stats.ts`
- `onJobTerminal` from `/home/dennis/work/telos/app/src/server/lib/queue.ts`

### Critical Runner Gotchas (Learned the Hard Way)

1. **Benchmark candidate versions WITHOUT prematurely promoting:**
   `startStyleBenchmarkRun` accepts `styleVersions: Record<string, number>` and optional `promptKeys?: string[]` (for fast stratified waves). Create candidate versions via `createStyleVersion`, benchmark them via `styleVersions`, and call `promoteStyleVersion` ONLY after verifying they beat the style's prior best.
2. **`onJobTerminal` ID mismatch trap:**
   `startStyleBenchmarkRun` returns `jobId` as the 8-char `shortId`, whereas `TerminalJobEvent` puts the UUID in `ev.id` and the 8-char ID in `ev.shortId`! Always check BOTH `ev.id === jobId || ev.shortId === jobId` AND poll `getStyleBenchmarkRunProgress(userId, runId)` every 30s, resolving cleanly whenever `prog.run.status` enters `completed | failed | cancelled | incomplete`.
3. **Judge speed & hardware throughput:**
   - **Haiku-only (`["anthropic/claude-haiku-5-5"]`):** ~5.5-5.6 images/min on RTX 5090 -> **1,000 images in ~3 hours** (GPU-bound, clean fast signal).
   - **Multi-Judge Cloud Council (`["anthropic/claude-haiku-5-5", "opencode-go/gpt-6-luna", "opencode-go/muse-ember-1.1"]`, plus `"gemini/gemini-flash-latest"` when `GEMINI_API_KEY` is configured):** All cloud judges run in parallel via HTTP (~4-10s per image) with zero local Strix Halo bottleneck, delivering 3x-4x richer consensus signal while keeping `anthropic/claude-haiku-5-5` in the panel for apples-to-apples historical comparison.
   - **Local Strix Halo Dual-Judge (`["lmstudio/qwen4-35b-a3b", "anthropic/claude-haiku-5-5"]`):** Strix Halo `qwen4-35b-a3b` thinking traces bottleneck throughput (~1.5-2 images/min) and leave RTX 5090 idle while waiting; prefer cloud-only councils for multi-wave iteration.
   - **Judge calibration:** `anthropic/claude-haiku-5-5` is strict (all-time Telos 100-prompt Haiku range: `3.09-7.09`, median `5.97`; top iterated champions `watercolor v1` = `7.09`, `luna v5` = `6.97`, `void v4` = `6.85`). Multi-judge combined scores run higher than Haiku-only. Always compare Haiku-to-Haiku apples-to-apples alongside the ensemble score!

---

## 3. Empirical Z-Image-Turbo + Haiku Style-Engineering Laws

1. **NEVER use negative phrasing in Z-Image-Turbo hints.**
   Telos's Z-Image-Turbo graph uses `ConditioningZeroOut` (no negative prompt). Words like `"no borders"`, `"zero frames"`, `"no text"`, or `"no margin"` actually prime borders and text in positive CLIP! Always use strictly positive full-bleed phrasing at the end of `hint`:
   `full-bleed edge-to-edge scene extending all the way to every edge and corner`
2. **Avoid literal-object & border-priming trigger nouns:**
   - `"egg-tempera"` -> paints literal Easter eggs into scenes (use `"medieval sacred tempera"`).
   - `"printmaking"`, `"copperplate"`, `"plate"`, `"paper grain"`, `"art-book"`, `"poster"`, `"framed"` -> prime rectangular borders and white paper margins.
3. **Never hard-code time-of-day or single dark palettes in `description`/`hint`:**
   Forced `"moonlight"`, `"twilight"`, `"deep indigo background"`, or `"deep velvety umber shadow covering most of the scene"` clashes with bright spring/indoor corpus prompts and causes automatic `semantic_mismatch` / `style_mismatch` caps at `6 (warn)`.
4. **Calibrate `description` + `hint` strictly to what the LoRA stack produces across ALL 100 prompts:**
   Haiku grades every render against the style's own `description` + `hint`. Over-promising thick impasto, craquelure, or collage cutouts on close-ups and quiet rooms creates `50-88%` `style_mismatch`. Short, medium-faithful copy (like `void v4` and `watercolor v1`) cuts `style_mismatch` below `10%`.
5. **Respect the Proven Champion Triad (`total weight ~0.92-1.10`) & Beware Haiku's Reflexive `improvementNote` Trap:**
   - **Never blindly follow Haiku's text suggestion to "remove `ghibli` and crank custom LoRA to `0.80+`".** Controlled 1,000-image A/B testing proved that cranking 30-image domain LoRAs past `0.65` and starving `ghibli` causes severe photorealism drift on out-of-domain corpus prompts (sand dunes `P023`, portraits `P008`, interiors) AND wakes up dataset border priors (`vk_zine` at `0.66` jumped to `71%` border rejects; `engraved_grimoire` at `0.80` jumped to `17` borders).
   - **Proven Watercolor/Gouache/Ink Triad:** `custom_lora (0.30-0.50)` + `ghibli_z_image_turbo (0.32-0.42)` + `Zimage_pencil_sketch (0.18-0.22)` (`luna_dream_watercolor` climbed every wave: `5.93 -> 6.34 -> 6.58 -> 6.65` Haiku / `6.96` 3-judge / `7.65` GPT-6 Luna / `60%` keep; `sublime_void_parable` hit `6.34` Haiku / `6.54` 3-judge; `luna_universe_ink` hit `6.28` / `45%` keep).
   - **Proven Classical Oil Triad:** `custom_lora (0.48)` + `ghibli_z_image_turbo (0.34)` + `ZImage1HST (0.24)` with **NO `Classic_Painting`** (`epic_sublime_oil` hit `6.14` with **1% reject**; `sacred_chiaroscuro_oil` hit `6.05` with **5% reject**; adding `Classic_Painting 0.22-0.28` hurt all 3 classical styles by `-0.26` to `-1.00`).
   - **Proven Pixel Art Stack:** `pixel_art_style_z_image_turbo (0.64)` FIRST in `loras` + `custom_lora (0.34)` with NO `ghibli` (`luna_pixel_nocturne` hit `6.38` Haiku, `46%` keep, `5%` reject, `7.01` style).
   - **Proven Monochrome Engraving Stack:** `engraved_grimoire (0.64)` + `sacred_chiaroscuro (0.22)` + `ZImage1HST (0.16)` with NO `ghibli` (avoids color bleed) and NO `pencil_sketch` (avoids white borders), dropping border-priming `"etching"`/`"plate"` from hints (`engraved_grimoire_plate` hit `6.06` Haiku, `37%` keep, `0` det borders).

---

## 4. Diagnostic SQL Playbook (Run Between Every Wave)

### A. Per-Style Leaderboard + Sub-Scores + Border/Text Counts
```sql
SELECT
  r.style_slug,
  r.style_version_number AS ver,
  count(*) AS n,
  round(avg(r.combined_score)::numeric, 2) AS avg,
  round(percentile_cont(0.5) WITHIN GROUP (ORDER BY r.combined_score)::numeric, 2) AS med,
  count(*) FILTER (WHERE r.verdict = 'keep') AS keep,
  count(*) FILTER (WHERE r.verdict = 'warn') AS warn,
  count(*) FILTER (WHERE r.verdict = 'reject') AS rej,
  count(*) FILTER (WHERE r.combined_score >= 8) AS s8_plus,
  round(avg((j->>'styleFidelityScore')::float)::numeric, 2) AS style_f,
  round(avg((j->>'promptFidelityScore')::float)::numeric, 2) AS prompt_f,
  round(avg((j->>'craftScore')::float)::numeric, 2) AS craft,
  count(*) FILTER (WHERE r.deterministic_border_detected) AS det_bdr,
  count(*) FILTER (WHERE r.defects::text LIKE '%border%') AS jdg_bdr,
  count(*) FILTER (WHERE r.defects::text LIKE '%text%') AS txt
FROM style_benchmark_results r
JOIN LATERAL jsonb_array_elements(r.judges) j ON j->>'judge' = 'anthropic/claude-haiku-5-5'
WHERE r.run_id = '<RUN_ID>'
GROUP BY r.style_slug, r.style_version_number
ORDER BY avg DESC;
```

### B. Defect Frequencies & Actionable Haiku `improvementNote` Samples
```sql
SELECT r.style_slug, d.defect, count(*) AS cnt
FROM style_benchmark_results r,
LATERAL jsonb_array_elements_text(r.defects) AS d(defect)
WHERE r.run_id = '<RUN_ID>'
GROUP BY r.style_slug, d.defect
ORDER BY r.style_slug, cnt DESC;

SELECT style_slug, prompt_key, combined_score, left(j->>'improvementNote', 260) AS note
FROM (
  SELECT r.style_slug, r.prompt_key, r.combined_score, j,
         row_number() OVER (PARTITION BY r.style_slug ORDER BY r.combined_score ASC, r.prompt_key) AS rn
  FROM style_benchmark_results r, jsonb_array_elements(r.judges) j
  WHERE r.run_id = '<RUN_ID>' AND r.combined_score <= 6
) t
WHERE rn <= 3
ORDER BY style_slug, rn;
```

### C. Promotion Rule (End of Multi-Wave Loop)
For each style, compare all benchmarked full-100-prompt versions (`haiku_avg`, `keep%`, `reject%`, `det_borders`), promote the single highest-performing clean version via `promoteStyleVersion(userId, slug, bestVer)`, and re-render its preview thumbnail via `renderStylePreview(slug, { seed: 7, userId })`.
