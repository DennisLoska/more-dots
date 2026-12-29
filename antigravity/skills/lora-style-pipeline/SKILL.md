---
name: lora-style-pipeline
description: End-to-end provider-agnostic pipeline for sourcing visual assets (ArtAttack, video stills, books), curating adversarially audited LoRA datasets, training Z-Image-Turbo LoRAs in Ostris AI Toolkit, running ComfyUI experiment matrices, and shipping iteratively benchmarked Image Styles in Telos. Works in Claude Code, OpenCode, Codex, and Antigravity.
---

# LoRA-to-Telos Style Pipeline

Provider-agnostic operational playbook for turning raw visual references into museum-grade datasets, trained Z-Image-Turbo LoRAs, validated ComfyUI recipes, and Haiku/Qwen-benchmarked live Telos Image Styles on `flux`.

Use standard shell, HTTP (`curl`), SQLite (`sqlite3`), PostgreSQL (`psql`), Python (`PIL`/`numpy`), Bun/TypeScript, and any multimodal image viewer. No provider-specific MCP or tool lock-in is required.

## Workstation Topology & Hard Guardrails (`flux`)

| Service | Endpoint / Path | GPU / Placement |
|---|---|---|
| **ArtAttack** | `http://127.0.0.1:3006` / `/home/dennis/work/art-attack/assets/catalog.sqlite` | CPU / read-only vault |
| **Ostris AI Toolkit** | `http://127.0.0.1:8675` / `/home/dennis/work/ai-toolkit/aitk_db.db` | GPU 0 (RTX 5090, 32 GB) |
| **ComfyUI** | `http://127.0.0.1:8188` / `/run/media/dennis/ai/comfy-ui/models/loras/` | GPU 0 (RTX 5090, 32 GB) |
| **Voicebox** | `http://127.0.0.1:17493` (TTS/STT) | GPU 0 (RTX 5090) |
| **Telos Live** | `http://127.0.0.1:3002` / `postgres://postgres:postgres@127.0.0.1:5432/telos` | App CPU; renders via ComfyUI |
| **LM Studio (`qwen4-35b-a3b`)** | `http://127.0.0.1:1234` (Vulkan `llama-server`, `--parallel 3 --context-length 65536`) | GPU 1 (AMD Strix Halo, ~108 GB GTT) |

### Non-Negotiable Safety Rules

1. **Never share GPU 0 between AI Toolkit training and ComfyUI generation.** Before starting any AI Toolkit job, verify ComfyUI queue is idle and unload models cleanly via API (`POST /free` on ComfyUI, `POST /models/{name}/unload` on Voicebox). Never kill services to free VRAM.
2. **Never restart `telos-live.service` during or after benchmark runs.** Run standalone Bun scripts with `cd /home/dennis/work/telos/app && bun run --env-file=.env ...` (never read or print `.env` contents).
3. **Never overwrite or delete pre-existing datasets, LoRAs, ArtAttack files, or active Telos styles.** Add new dataset folders, uniquely versioned LoRA filenames (`<name>_v1_s500.safetensors`), and new style versions (`createStyleVersion`), promoting only after benchmark proof.
4. **Never rely on metadata alone for visual quality.** Visually inspect contact sheets at every gate (dataset curation, 250-step training checkpoints, ComfyUI weight sweeps, and pre-benchmark stress spot-checks).
5. **Never skip the independent Adversarial Review Gate (`>= 7.5/10`) before training.** One contaminated image (watermark, AI impostor, frame/vitrine, border, or wrong style) degrades a 30-image LoRA dramatically.

---

## End-to-End 6-Stage Pipeline

```text
[Stage 1] Source & Curate       -> ArtAttack / FFmpeg / ePub -> 25-40 clean imgs + subject-only captions
    |                              GATE: Independent Adversarial Audit >= 7.5/10
    v
[Stage 2] Train LoRA            -> Free RTX 5090 VRAM -> AI Toolkit Z-Image-Turbo (lr=2e-4, linear=64)
    |                              GATE: Visual check every 250 steps; early-stop after peak (s250-s750)
    v
[Stage 3] Install & Sweep       -> Copy 1 winning .safetensors -> ComfyUI 50-img weight + anchor matrix
    |                              GATE: Inspect contact sheets; pick optimal weights & anchor LoRAs
    v
[Stage 4] Spot-Check Recipes    -> Build Telos style JSON -> Render 4-6 hardest corpus prompts (~90s)
    |                              GATE: 100% full-bleed, zero text/borders/literal-word artifacts
    v
[Stage 5] Benchmark in Telos    -> createStyle / createStyleVersion -> startStyleBenchmarkRun (Haiku)
    |                              GATE: Wait cleanly on DB status + shortId; never restart telos-live
    v
[Stage 6] Iterate & Promote     -> SQL defect + rationale analysis -> Wave 2 / Wave 3 -> promote winners
```

---

## Quick Stage Execution Checklist

### Stage 1: Asset Discovery, Curation & Adversarial Audit
Read [references/stage1-dataset-curation.md](references/stage1-dataset-curation.md).
- Query ArtAttack `catalog.sqlite` (`status = 'curated'`, `aesthetic_score >= 7.5`, `purged_at IS NULL`) or extract video/book frames via FFmpeg / PIL.
- Enforce `min(w, h) >= 900` (`>= 1024` preferred), cap max edge `1920px` (Lanczos, RGB JPEG Q95, `subsampling=0`), zero cross-dataset `sha256` overlap, intra-dataset `dhash >= 10`, and clean uniform border trimming.
- Write **14-28 word ASCII subject-only `.txt` captions** prefixed with `<trigger_word>` (never include artist names or medium/style adjectives so the trigger absorbs the full aesthetic).
- Build high-res contact sheets and run an **independent Adversarial Reviewer** (separate agent/subagent if available, otherwise a fresh blind pass) scoring 1-10. Fix and re-audit until **>= 7.5/10**.

### Stage 2: Ostris AI Toolkit Z-Image-Turbo Training
Read [references/stage2-ai-toolkit.md](references/stage2-ai-toolkit.md).
- Unload ComfyUI (`POST http://127.0.0.1:8188/free`) and Voicebox (`POST http://127.0.0.1:17493/models/<name>/unload`); verify `nvidia-smi` shows >= 24 GB free on RTX 5090.
- Register job via `POST http://127.0.0.1:8675/api/jobs` (always starts `status="stopped"`, never auto-starts). Use verified `zimage:turbo` config (`lr=0.0002`, `linear=64/64`, `conv=16/16`, `batch_size=2`, `zimage_turbo_training_adapter_v2.safetensors`, `cache_text_embeddings=true`, `blank_prompt_preservation=true`, `save_every=250`, `sample_every=250`, plus 1 bearded-man control prompt to detect face bleed).
- Start sequentially (`GET /api/jobs/{id}/start` + `GET /api/queue/0/start`). Inspect every 250-step sample grid; early-stop once quality peaks (typically steps **250-750**) and call `GET /api/jobs/{id}/mark_stopped` before starting the next job.

### Stage 3: ComfyUI Installation & 50-Image Experiment Matrix
Read [references/stage3-comfyui-experiments.md](references/stage3-comfyui-experiments.md).
- Confirm AI Toolkit queue is stopped (`Queue.is_running = 0`, zero `run.py` processes).
- Copy ONLY the winning checkpoint per LoRA into `/run/media/dennis/ai/comfy-ui/models/loras/<name>_v1_s<step>.safetensors`.
- Run a 50-image-per-LoRA Z-Image-Turbo ComfyUI batch (`z_image_turbo_bf16.safetensors`, `qwen_3_4b.safetensors` `lumina2`, `ae.safetensors`, `ModelSamplingAuraFlow shift=3.0`, `LoraLoader` Model+CLIP chain, `1280x720`, 8 steps, `cfg=1.0`, `res_multistep`, `simple`):
  - Weight sweeps (`0.40, 0.55, 0.70, 0.85, 1.00`) + `the_narrator_v0` control portrait.
  - Anchor combos (`ZImage1HST`, `ghibli_z_image_turbo`, `Zimage_pencil_sketch`, `Classic_Painting`, `pixel_art_style`, and cross-LoRA blends).
  - Same-seed head-to-head baselines against prior LoRAs.

### Stage 4 & 5: Pre-Benchmark Spot-Check, Telos Versioning & Benchmarking
Read [references/stage4-telos-benchmarks.md](references/stage4-telos-benchmarks.md).
- Spot-check all candidate style recipes on 4-6 hardest corpus prompts (`P002`, `P036`, `P056`, `P099`) via ComfyUI (~90s for 40 images) and visually verify 100% full-bleed, zero borders, zero text artifacts, and clean medium fidelity before spending benchmark API budget.
- Create/version styles in live Telos via `createStyle` / `createStyleVersion` (keep new iterations as unpromoted candidates until proven!) and render 256x256 thumbnails via `renderStylePreview`.
- Launch Haiku-only (`["anthropic/claude-haiku-5-5"]`, ~5.6 imgs/min, ~3h per 1,000 imgs) or dual-judge benchmarks via `startStyleBenchmarkRun` with explicit `styleVersions` and DB-backed completion polling.

### Stage 6: SQL Diagnosis, Multi-Wave Iteration & Promotion
- Query `style_benchmark_results` in Postgres for per-style avg/median/keep/reject, sub-scores (`styleFidelityScore`, `promptFidelityScore`, `craftScore`), `deterministic_border_detected`, category matrix, and recurring Haiku `improvementNote` patterns.
- Apply targeted weight/anchor/description fixes in Wave 2 and Wave 3.
- Call `promoteStyleVersion` ONLY for versions that strictly beat the style's prior best full-corpus score.

---

## Reference Library

- [references/stage1-dataset-curation.md](references/stage1-dataset-curation.md) - ArtAttack SQL queries, FFmpeg/book extraction, image normalization, subject-only captioning, and adversarial audit rubric.
- [references/stage2-ai-toolkit.md](references/stage2-ai-toolkit.md) - VRAM release APIs, Ostris AI Toolkit HTTP/DB contracts, verified Z-Image-Turbo `job_config` JSON, early-stop quirks, and checkpoint selection.
- [references/stage3-comfyui-experiments.md](references/stage3-comfyui-experiments.md) - ComfyUI Z-Image-Turbo API workflow graph, `LoraLoader` chaining, CLIP prompt assembly, anchor LoRA catalog, and experiment matrix design.
- [references/stage4-telos-benchmarks.md](references/stage4-telos-benchmarks.md) - Live Telos Postgres/Bun APIs, multi-wave benchmark runner pattern, SQL diagnostic queries, and empirical Z-Image-Turbo + Haiku style-tuning laws.
