# Stage 2: Ostris AI Toolkit Z-Image-Turbo LoRA Training

## 1. Pre-Training VRAM Release Protocol (RTX 5090)

Never kill services to free GPU 0 VRAM. Unload cleanly via their documented APIs:

```bash
# 1. Verify ComfyUI is idle, then unload models & free VRAM
curl -sS http://127.0.0.1:8188/queue
curl -sS -X POST http://127.0.0.1:8188/free \
  -H 'Content-Type: application/json' \
  -d '{"unload_models": true, "free_memory": true}'

# 2. Check Voicebox loaded models and unload if idle
curl -sS http://127.0.0.1:17493/tasks/active
curl -sS http://127.0.0.1:17493/models/status
# For each loaded model (e.g. kokoro):
curl -sS -X POST http://127.0.0.1:17493/models/kokoro/unload

# 3. Verify >= 24 GB free VRAM on RTX 5090 and services still active
sleep 2
nvidia-smi --query-gpu=name,memory.used,memory.free,memory.total --format=csv,noheader
nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv,noheader
```

Note: LM Studio's `llama-server` runs 100% on GPU 1 (AMD Strix Halo) and occupies `0 MiB` on RTX 5090, so it does not interfere with training.

---

## 2. Ostris AI Toolkit API & SQLite Reference

- **Service:** `ai-toolkit.service` at `http://127.0.0.1:8675`
- **Database:** `/home/dennis/work/ai-toolkit/aitk_db.db` (`Job`, `Queue`, `Settings`)
- **Datasets folder:** `/home/dennis/work/ai-toolkit/datasets/<dataset_name>/`
- **Output folder:** `/home/dennis/work/ai-toolkit/output/<job_name>/`

### Key HTTP Endpoints

| Action | Method & Path | Notes |
|---|---|---|
| Create job | `POST /api/jobs` | Body: `{"name", "gpu_ids": "0", "job_config": {...}}`. Creates with `status="stopped"`. **Never auto-starts.** Duplicate name returns `409`. |
| Queue a job | `GET /api/jobs/{jobID}/start` | Sets `status="queued"` (does NOT start queue on its own). |
| Start GPU 0 queue | `GET /api/queue/0/start` | Sets `Queue.is_running = 1`. **Quirk:** returns the pre-update JSON (`is_running: false`) even though it sets `true` in SQLite! Verify via `sqlite3`. |
| Stop running job | `GET /api/jobs/{jobID}/stop` | Requests graceful stop after current step. |
| Clean stopped state | `GET /api/jobs/{jobID}/mark_stopped` | **Important quirk:** Stopping a running job often leaves `status="error"` and pauses `Queue.is_running = 0`. Call `/mark_stopped` after process exits, then queue next job and call `/api/queue/0/start`. |
| Read logs / samples | `GET /api/jobs/{jobID}/log`, `/samples` | Samples also save directly under `/home/dennis/work/ai-toolkit/output/<job_name>/samples/`. |
| Dataset management | `POST /api/datasets/create`, `/delete`, `/upload` | Or write validated files directly under `/home/dennis/work/ai-toolkit/datasets/<name>/`. |

Verify active queue & training state:
```bash
sqlite3 /home/dennis/work/ai-toolkit/aitk_db.db "SELECT id, name, status, step, pid FROM Job ORDER BY created_at DESC LIMIT 10; SELECT * FROM Queue;"
pgrep -af 'ai-toolkit.*run\.py' || echo "no active training"
```

---

## 3. Verified Z-Image-Turbo Style LoRA `job_config` Template

Empirically proven sweet-spot config across 8 style LoRAs on RTX 5090 (~18-25 min per 250 steps, peaks cleanly at step 250-750 with zero face bleed):

```json
{
  "name": "<job_name>",
  "gpu_ids": "0",
  "job_config": {
    "job": "extension",
    "config": {
      "name": "<job_name>",
      "process": [
        {
          "type": "diffusion_trainer",
          "training_folder": "/home/dennis/work/ai-toolkit/output",
          "sqlite_db_path": "/home/dennis/work/ai-toolkit/aitk_db.db",
          "device": "cuda",
          "trigger_word": "<trigger_word>",
          "performance_log_every": 10,
          "network": {
            "type": "lora",
            "linear": 64,
            "linear_alpha": 64,
            "conv": 16,
            "conv_alpha": 16,
            "lokr_full_rank": true,
            "lokr_factor": -1,
            "network_kwargs": { "ignore_if_contains": [] }
          },
          "save": {
            "dtype": "bf16",
            "save_every": 250,
            "max_step_saves_to_keep": 12,
            "save_format": "diffusers",
            "push_to_hub": false
          },
          "datasets": [
            {
              "folder_path": "/home/dennis/work/ai-toolkit/datasets/<dataset_name>",
              "mask_path": null,
              "mask_min_value": 0.1,
              "default_caption": "",
              "caption_ext": "txt",
              "caption_dropout_rate": 0.1,
              "cache_latents_to_disk": false,
              "is_reg": false,
              "network_weight": 1,
              "resolution": [512, 768, 1024, 1280],
              "controls": [],
              "shrink_video_to_frames": true,
              "num_frames": 1,
              "flip_x": false,
              "flip_y": false,
              "num_repeats": 1
            }
          ],
          "train": {
            "batch_size": 2,
            "bypass_guidance_embedding": false,
            "steps": 3000,
            "gradient_accumulation": 1,
            "train_unet": true,
            "train_text_encoder": false,
            "gradient_checkpointing": true,
            "noise_scheduler": "flowmatch",
            "optimizer": "adamw",
            "timestep_type": "weighted",
            "content_or_style": "balanced",
            "optimizer_params": { "weight_decay": 0.0001 },
            "unload_text_encoder": false,
            "cache_text_embeddings": true,
            "lr": 0.0002,
            "ema_config": { "use_ema": false, "ema_decay": 0.99 },
            "skip_first_sample": false,
            "force_first_sample": false,
            "disable_sampling": false,
            "dtype": "bf16",
            "diff_output_preservation": false,
            "diff_output_preservation_multiplier": 1,
            "diff_output_preservation_class": "person",
            "switch_boundary_every": 1,
            "loss_type": "mse",
            "blank_prompt_preservation": true
          },
          "logging": { "log_every": 1, "use_ui_logger": true },
          "model": {
            "name_or_path": "Tongyi-MAI/Z-Image-Turbo",
            "quantize": false,
            "qtype": "qfloat8",
            "quantize_te": true,
            "qtype_te": "qfloat8",
            "arch": "zimage:turbo",
            "low_vram": false,
            "model_kwargs": {},
            "layer_offloading": false,
            "layer_offloading_text_encoder_percent": 1,
            "layer_offloading_transformer_percent": 1,
            "assistant_lora_path": "ostris/zimage_turbo_training_adapter/zimage_turbo_training_adapter_v2.safetensors"
          },
          "sample": {
            "sampler": "flowmatch",
            "sample_every": 250,
            "width": 1024,
            "height": 1024,
            "samples": [
              { "prompt": "<trigger_word>" },
              { "prompt": "<trigger_word> <domain prompt 1>" },
              { "prompt": "<trigger_word> <domain prompt 2>" },
              { "prompt": "<trigger_word> <domain prompt 3>" },
              { "prompt": "<trigger_word> <domain prompt 4>" },
              { "prompt": "<trigger_word> <domain prompt 5>" },
              { "prompt": "<trigger_word> <domain prompt 6>" },
              { "prompt": "<trigger_word> portrait of a bearded man wearing glasses in <domain setting>" }
            ],
            "neg": "",
            "seed": 42,
            "walk_seed": true,
            "guidance_scale": 1,
            "sample_steps": 8,
            "num_frames": 1,
            "fps": 1
          }
        }
      ]
    },
    "meta": { "name": "[name]", "version": "1.0" }
  }
}
```

### Why These Settings Work
- **`lr = 0.0002`, `linear = 64/64`, `conv = 16/16`, `batch_size = 2`**: Half the rank and lower LR than `linear=128, lr=3e-4` prevents early subject/face overfitting while locking in medium texture rapidly.
- **`zimage_turbo_training_adapter_v2.safetensors`**: Required assistant LoRA when training `Tongyi-MAI/Z-Image-Turbo` so 8-step distilled inference stays intact.
- **`cache_text_embeddings = true` + `quantize_te = true`**: Fits comfortably in 32 GB RTX 5090 (~26-28 GB peak) without transformer quantization.
- **Sample prompt #8 (bearded man wearing glasses)**: Dedicated face-bleed canary! If training data contained recurring people, this prompt exposes identity bleed immediately.

---

## 4. Checkpoint Selection & Early-Stopping Guide

Monitor every 20 minutes and visually inspect each 250-step sample grid (`samples/`):

- **Typical peak window:** **Step 500** for 25-40 image datasets (tight 9.0/10 datasets like `sacred_chiaroscuro` can peak as early as **Step 250**; noisier video/collage datasets can peak at **Step 750**).
- **Overcooking tells (time to stop early):**
  - Background flattening, waxy/vectorized over-smoothing, or blown-out highlight bloom.
  - Inset borders, paper margins, or strip/collage fractures appearing on clean scenes.
  - Recurring faces/subjects leaking into the bearded-man canary prompt or unrelated scenes.
- **Early-stop sequence:**
  1. Wait until the step past peak has finished saving (e.g. step 750 saved and visibly degraded vs step 500).
  2. `curl -sS http://127.0.0.1:8675/api/jobs/{id}/stop`
  3. Wait until `pgrep -af 'ai-toolkit.*run\.py'` returns nothing.
  4. `curl -sS http://127.0.0.1:8675/api/jobs/{id}/mark_stopped`
  5. Queue next job (`GET /api/jobs/{next_id}/start`) and restart queue (`GET /api/queue/0/start`).
  6. When all jobs finish, confirm `Queue.is_running = 0` before touching ComfyUI!
