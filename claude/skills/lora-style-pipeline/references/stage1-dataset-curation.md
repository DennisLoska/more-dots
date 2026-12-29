# Stage 1: Asset Discovery, Dataset Curation & Adversarial Review

## 1. Sourcing Visual Assets

### A. ArtAttack Curated Vault (Read-Only)
- **Service:** `art-attack-ui.service` (`http://127.0.0.1:3006`, health `GET /api/health`).
- **Database:** `/home/dennis/work/art-attack/assets/catalog.sqlite` (read-only! Never write to `/home/dennis/work/art-attack/`).
- **On-disk curated assets:** `/home/dennis/work/art-attack/assets/curated/` (`rel_path` in `assets` is relative to `/home/dennis/work/art-attack/assets/`).

Useful read-only SQLite query for high-scoring museum candidates:

```sql
SELECT id, rel_path, artist, title, style, media_type, aesthetic_score, width, height, sha256, dhash
FROM assets
WHERE status = 'curated'
  AND purged_at IS NULL
  AND aesthetic_score >= 7.5
  AND MIN(width, height) >= 900
ORDER BY aesthetic_score DESC;
```

**Hard-won ArtAttack caveats:**
- Filter `status = 'curated'` AND `purged_at IS NULL` AND verify the file exists on disk.
- Watch for non-museum impostors even in `curated/`: inspect resolution and aspect ratio (`1024x1536` or `1536x1024` can indicate an AI-generated asset like GPT-Image-1), museum glass vitrines with acrylic clamps, wooden picture frames, book page margins, and sub-crop duplicates of the same fresco.
- Cross-check `style` / `media_type` (`painting`, `engraving`, `manuscript`, `illustration`) visually, because museum tags occasionally mix monochrome plates with color oils.

### B. Video Stills (FFmpeg)
Extract crisp frames from artistic videos while skipping static/duplicate frames:

```bash
ffmpeg -hide_banner -loglevel error -i input.mp4 \
  -vf "fps=1/2,select='gt(scene,0.08)'" -vsync vfr -q:v 2 out_dir/frame_%05d.jpg
```

For fixed-cadence sampling (e.g. every 10 frames on 30fps video):
```bash
ffmpeg -hide_banner -loglevel error -i input.mp4 \
  -vf "select='not(mod(n,10))'" -vsync vfr -q:v 2 out_dir/frame_%05d.jpg
```

Always deduplicate video frames with perceptual hashing (`dhash >= 10`) before human/visual culling, and strip black letterbox bars or subtitle strips.

### C. Books / Zines (ePub / OEBPS / PDF)
- Extract raw raster pages from `OEBPS/Images/` (for `.epub`, unzip into a scratch folder) or `pdfimages -png`.
- Separate clean full-bleed illustrations from text-heavy pages or small vignettes surrounded by wide white book margins.

---

## 2. Dataset Construction Standards (CPU-Only)

Run curation scripts with `/home/dennis/work/ai-toolkit/.venv/bin/python` (PIL + numpy + sqlite3 only; zero CUDA/torch imports when GPU 0 is training).

| Parameter | Target Standard | Why |
|---|---|---|
| **Image count** | **25-40 images** per style LoRA | Below ~20 risks overfitting; 32-39 tight cohesive images train cleanly by step 250-500. |
| **Resolution** | `min(w, h) >= 1024` preferred (`>= 900` min), max edge capped at `1920px` | Avoids upscale blur while keeping multi-resolution bucketing (`[512, 768, 1024, 1280]`) sharp. |
| **Encoding** | RGB `.jpg`, PIL `Lanczos`, `quality=95`, `subsampling=0` | Crisp details, consistent RGB channels, zero alpha/CMYK loader errors. |
| **Deduplication** | Zero cross-dataset `sha256` overlap; intra-dataset `dhash >= 10` (`>= 13` ideal) | Prevents multi-LoRA cross-contamination and single-image dominance. |
| **Border/Frame trimming** | Trim uniform dark/white museum margins (`2-4%` edge crop when needed) | Training even 2 framed/bordered images teaches Z-Image-Turbo to hallucinate borders on every prompt. |
| **Cohesion** | 1 single visual medium per dataset | Never mix monochrome engravings with color paintings or 5 unrelated eras in one dataset. |
| **Pairing** | Exact 1:1 `<stem>.jpg` + `<stem>.txt`, zero hidden/empty/extra files | AI Toolkit pairs images and captions strictly by filename stem. |

---

## 3. Subject-Only Captioning Rules (Critical for Style LoRAs)

Every `.txt` caption MUST follow:
```text
<trigger_word> <14-28 words describing ONLY depicted subjects, pose, setting, lighting direction, and main object colors>
```

**DO:**
- Start every caption with the exact `trigger_word` (e.g., `epic_sublime`, `sacred_chiaroscuro`, `engraved_grimoire`).
- Use pure ASCII (no smart quotes, no emdash U+2014).
- Describe concrete visual content accurately (`epic_sublime snow-dusted alpine peaks rising above a calm valley lake with tall dark pines and sunlit storm clouds`).
- Verify every caption matches the actual pixels (never copy-paste museum titles blindly - museum titles often name mythological figures not clearly visible or omit key foreground objects).

**NEVER:**
- Never write artist names (`Rembrandt`, `Durer`, `Bierstadt`, `Caravaggio`, `Dore`).
- Never write medium or style boilerplate (`oil painting`, `engraving`, `etching`, `chiaroscuro`, `gold leaf`, `watercolor`, `Baroque`, `Romantic`, `mezzotint`, `crosshatched`, `vintage`). If you put the medium in the captions, the text encoder explains away the style instead of binding it to the LoRA trigger!
- Never leave captions blank or under 10 words unless training a pure unconditional style.

---

## 4. Mandatory Visual Inspection & Adversarial Review Gate

Before registering any dataset in AI Toolkit:

1. Generate numbered contact sheets (e.g. `4x5` or `5x4` grid, `>= 512px` per tile, filename + resolution + ArtAttack score labeled above each tile) and inspect EVERY tile using your multimodal image viewer.
2. Dispatch an **independent Adversarial Reviewer** (a fresh reviewer agent/subagent with zero prior attachment to the selection, or a strict checklist self-audit if single-agent) to inspect:
   - Contact sheet visual cohesion (1-10 rating).
   - Watermarks, museum corner marks (e.g. tiny `T` stamps on Dore plates), handwritten pencil margins, text-heavy plates, wooden frames, glass vitrine reflections/clamps, or AI-generated impostors.
   - Extreme aspect ratios (`> 2:1` crops that lose composition under square/16:9 bucketing) and near-duplicate crops of the same artwork.
   - Caption audit: check 100% of `.txt` files for banned style/artist leakage words, word-count bounds (14-28 total words), and visual accuracy against the contact sheet.
3. **Pass Threshold:** Every dataset MUST score **>= 7.5/10** (aim for **8.5-9.0/10**). Replace flagged outliers, fix mismatched captions, rebuild contact sheets, and re-audit until passing.
