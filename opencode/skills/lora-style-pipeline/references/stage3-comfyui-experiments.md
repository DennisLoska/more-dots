# Stage 3: ComfyUI Z-Image-Turbo Installation & Experiment Matrix

## 1. Installing Winning LoRA Checkpoints

Verify AI Toolkit is completely idle (`Queue.is_running = 0`, zero `run.py` processes, `nvidia-smi` free VRAM >= 24 GB), then copy ONLY the winning `.safetensors` per job without overwriting existing files:

```bash
cp -n /home/dennis/work/ai-toolkit/output/<job>/<job>_000000500.safetensors \
      /run/media/dennis/ai/comfy-ui/models/loras/<job>_s500.safetensors
```

Verify ComfyUI sees the new LoRA (ComfyUI reads disk dynamically on `object_info` lookup):
```bash
curl -sS http://127.0.0.1:8188/object_info/LoraLoader | jq '.LoraLoader.input.required.lora_name[0][]' | rg '<job>_s500'
```

---

## 2. Exact Z-Image-Turbo ComfyUI API Workflow Graph

Matches Telos's production template at `/home/dennis/work/telos/workflows/z_image_turbo.json`:

| Node Role | `class_type` | Exact Production Settings |
|---|---|---|
| Base UNET | `UNETLoader` | `unet_name: "z_image_turbo_bf16.safetensors"`, `weight_dtype: "default"` |
| Text Encoder | `CLIPLoader` | `clip_name: "qwen_3_4b.safetensors"`, `type: "lumina2"` |
| VAE | `VAELoader` | `vae_name: "ae.safetensors"` |
| LoRA Chain (0..N) | `LoraLoader` (Model + CLIP) | `strength_model = strength_clip = weight`. Chain `UNET -> Lora1 -> Lora2 -> ModelSamplingAuraFlow` and `CLIP -> Lora1 -> Lora2 -> CLIPTextEncode`. **Never use `LoraLoaderModelOnly`.** |
| AuraFlow Shift | `ModelSamplingAuraFlow` | `shift: 3.0` |
| Positive Prompt | `CLIPTextEncode` | Exact CLIP order below |
| Negative Prompt | `ConditioningZeroOut` | Zeroed conditioning (`cfg = 1.0` distilled model; negative prompts are NOT evaluated!) |
| Latent | `EmptySD3LatentImage` | `width: 1280`, `height: 720`, `batch_size: 1` |
| Sampler | `KSampler` | `steps: 8`, `cfg: 1.0`, `sampler_name: "res_multistep"`, `scheduler: "simple"`, `denoise: 1.0` |
| Decode & Save | `VAEDecode` -> `SaveImage` | Fetch via `GET /history/{prompt_id}` then `GET /view?filename=...&subfolder=...&type=output` |

### Exact CLIP Prompt Order (Must Match Telos `buildBatchPrompt`)

```text
<unique LoRA triggers in stack order>, ["a man" if narrator LoRA & unspecified], <subject prompt>, <style hint>
```

Putting the dominant style's trigger first in the `loras` array front-loads it in CLIP conditioning (critical for strong medium commitment like `Pixel art style`).

---

## 3. Proven Anchor & Utility LoRAs on `flux`

| Role | Filename in ComfyUI `loras/` | Trigger | Empirically Proven Usage |
|---|---|---|---|
| **Oil / Fine-Art Grain Anchor** | `ZImage1HST.safetensors` | `""` (none) | `0.16-0.25`. Best non-anime oil canvas texture anchor for classical oils, chiaroscuro, and medieval tempera. **Pair WITH `ghibli_z_image_turbo` (`0.32-0.36`)**, not solo - without `ghibli`, out-of-domain prompts drift toward photorealism. |
| **Universal Non-Photo Anchor** | `ghibli_z_image_turbo.safetensors` | `4ty789` | `0.26-0.42` (or `0.50-0.55` for storybook). **Critical anti-photorealism foundation** across 100 diverse B-roll prompts (babies, hands, tea rooms, dunes, whales). Empirical A/B proof (2,000 Haiku renders): dropping `ghibli` below `0.20` on painterly/oil/gouache styles causes `style_mismatch` spikes and `-0.10` to `-0.50` score drops! Exception: pure 16-bit pixel art (`pixel_art_style` serves as its own non-photo anchor) and strict monochrome engravings (where `ghibli` re-introduces color). |
| **Ink / Sketch Texture** | `Zimage_pencil_sketch.safetensors` | `""` (leave blank to avoid border bias) | `0.14-0.24`. Pairs cleanly with watercolor (`watercolor v1` = `0.22`) and ink/zine styles. **Watch for white paper margins and sketchbook signatures** above `0.20` on dark skies (`P023`) or light interiors (`P036`); drop on pure oils and monochrome engravings. |
| **Classical Oil Booster** | `Classic_Painting_Z_Image_Turbo_v1_renderartist_1750.safetensors` | `class1cpa1nt` | **Use with caution (`0.28-0.45` only when NO custom museum oil LoRA is present).** Empirical Wave 3 proof: stacking `Classic_Painting` on top of custom-trained museum LoRAs (`epic_sublime`, `sacred_chiaroscuro`, `alchemical_codex`) consistently degraded Haiku scores by `-0.26` to `-1.00` and increased rejects/text leaks vs `custom + ghibli + ZImage1HST`. Useful as an edge-to-edge paint anchor for border-prone zine LoRAs (`vk_zine`). |
| **16-bit Pixel Art** | `pixel_art_style_z_image_turbo.safetensors` | `Pixel art style` | `0.58-0.68` (put FIRST in `loras` array!). Eliminates photographic hand/background drift when blending with softer style LoRAs. |
| **Narrator Identity Control** | `the_narrator_v0.safetensors` | `the_narrator` | Use in matrix tests to confirm new style LoRAs preserve character likeness without identity distortion. |

---

## 4. Designing the 50-Image-Per-LoRA Experiment Matrix

Before authoring Telos styles, generate ~50 images per new LoRA (~10-15 min for 400 images on RTX 5090 at 8 steps `1280x720`):

1. **Weight sweep (`0.40, 0.55, 0.70, 0.85, 1.00`)** across 4-5 diverse prompts (landscape, interior, moody portrait, close-up object, plus 1 `the_narrator_v0` control portrait).
2. **Anchor combo grid:** test the new LoRA at its sweep sweet spot combined with `ZImage1HST`, `ghibli`, `Zimage_pencil_sketch`, `Classic_Painting`, `pixel_art_style`, and cross-pairs with other new LoRAs.
3. **Same-seed head-to-head comparison** against previous LoRAs (`void_vision_v4`, `luna_art_v2`) to prove tangible improvement.
4. **Contact sheet audit:** assemble `4xN` labeled JPEG contact sheets (`640x360` per tile) and visually inspect EVERY sheet to pick winning weights and prune muddy/bordered combinations.

---

## 5. Fast 4-Prompt Pre-Benchmark Stress Spot-Check

Before launching any 1,000-image benchmark wave (~3 hours + cloud judge spend), render 4 notorious failure-probe prompts per style (**40 images = ~3 minutes on RTX 5090**) using the exact Telos `z_image_turbo.json` graph:
- **`P002`** (bright sunlit spring morning child in forest-green pinafore) -> exposes forced night/indigo palette bias and monochrome color leaks.
- **`P036`** (minimalist Japanese tea room with shoji screens) -> exposes inset frames/borders and white-paper corner fade.
- **`P056`** (close-up musician's hands on violin) -> exposes photographic drift in stylized/pixel/ink LoRAs and anatomy defects.
- **`P099`** (gnarled olive tree under golden storm light) -> exposes stray text/signature/watermark leaks.

Never launch a full benchmark wave until 100% of spot-check tiles are clean, full-bleed, and faithful to the style description.
