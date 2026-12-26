#!/usr/bin/env bash
# Manage and verify the LM Studio AMD Strix Halo (Vulkan1) Qwen4 35B-A3B setup on flux.
#
# Hardware split:
#   - AMD Strix Halo (Vulkan1): runs shared local LLM/VLM instance (qwen4-35b-a3b) for Telos + Vortex
#   - NVIDIA RTX 5090 (GPU 1): disabled in LM Studio hardware-config.json (reserved for ComfyUI + Voicebox)
#
# Usage:
#   ./scripts/lmstudio-strix-halo.sh [--check | --backup | --restore | --load]
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
BACKUP_DIR="$REPO_ROOT/lmstudio"
LMSTUDIO_DIR="${LMSTUDIO_DIR:-$HOME/.lmstudio}"
INTERNAL_DIR="$LMSTUDIO_DIR/.internal"
LMS_BIN="${LMS_BIN:-$LMSTUDIO_DIR/bin/lms}"
if ! command -v "$LMS_BIN" >/dev/null 2>&1; then
  LMS_BIN="lms"
fi

MODEL_ID="qwen4-35b-a3b"
CONTEXT_LENGTH="262144"
PARALLEL="1"
RETIRED_MODEL="google/gemma-4-26b-a4b"

MODE="check"

usage() {
  cat <<EOF
Usage: $(basename "$0") [--check | --backup | --restore | --load]

Options:
  --check     Verify live ~/.lmstudio config and loaded model state against backup (default, read-only)
  --backup    Sync sanitized non-secret configs from ~/.lmstudio into repo lmstudio/
  --restore   Restore hardware/backend/http-server configs and merge sanitized settings into ~/.lmstudio
  --load      Load $MODEL_ID at ${CONTEXT_LENGTH} context (--parallel $PARALLEL) via lms CLI
  -h, --help  Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check) MODE="check"; shift ;;
    --backup) MODE="backup"; shift ;;
    --restore) MODE="restore"; shift ;;
    --load) MODE="load"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 1 ;;
  esac
done

require_python3() {
  if ! command -v python3 >/dev/null 2>&1; then
    echo "error: python3 is required for JSON comparison/sanitization" >&2
    exit 1
  fi
}

json_equal() {
  python3 - "$1" "$2" <<'PY'
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as f1, open(sys.argv[2], "r", encoding="utf-8") as f2:
    sys.exit(0 if json.load(f1) == json.load(f2) else 1)
PY
}

settings_subset_equal() {
  python3 - "$1" "$2" <<'PY'
import json, sys

with open(sys.argv[1], "r", encoding="utf-8") as f:
    expected = json.load(f)
with open(sys.argv[2], "r", encoding="utf-8") as f:
    actual = json.load(f)

def check_subset(exp, act, path=""):
    diffs = []
    if isinstance(exp, dict):
        if not isinstance(act, dict):
            return [f"{path or '<root>'}: expected object, got {type(act).__name__}"]
        for k, v in exp.items():
            sub_path = f"{path}.{k}" if path else k
            if k not in act:
                diffs.append(f"{sub_path}: missing in live settings.json")
            else:
                diffs.extend(check_subset(v, act[k], sub_path))
    else:
        if exp != act:
            diffs.append(f"{path}: expected {exp!r}, got {act!r}")
    return diffs

diffs = check_subset(expected, actual)
if diffs:
    for d in diffs:
        print(f"    DIFF: {d}")
    sys.exit(1)
sys.exit(0)
PY
}

sanitize_settings() {
  python3 - "$1" "$2" <<'PY'
import json, sys

STRIP_TOP_KEYS = {
    "downloadsFolder",
    "hfSearchToken",
    "hfDownloadToken",
    "cloudInference",
    "dismissedModals",
    "dismissedConversationSnackbars",
    "pre030ChatsMigrated",
    "appFirstLoad",
    "appPostUpdateNotificationPending",
    "appIntroAcceptedForBuild",
    "toggledConfigDropdowns",
    "cliInstalled",
}

STRIP_DEV_KEYS = {
    "attemptedInstallLmsCliOnStartup",
}

with open(sys.argv[1], "r", encoding="utf-8") as f:
    data = json.load(f)

clean = {k: v for k, v in data.items() if k not in STRIP_TOP_KEYS}
if isinstance(clean.get("developer"), dict):
    clean["developer"] = {
        k: v for k, v in clean["developer"].items() if k not in STRIP_DEV_KEYS
    }

with open(sys.argv[2], "w", encoding="utf-8") as f:
    json.dump(clean, f, indent=2)
    f.write("\n")
PY
}

merge_settings() {
  python3 - "$1" "$2" <<'PY'
import json, os, sys

backup_path, live_path = sys.argv[1], sys.argv[2]
with open(backup_path, "r", encoding="utf-8") as f:
    backup = json.load(f)

if os.path.exists(live_path):
    with open(live_path, "r", encoding="utf-8") as f:
        live = json.load(f)
else:
    live = {}

def deep_merge(dst, src):
    for k, v in src.items():
        if isinstance(v, dict) and isinstance(dst.get(k), dict):
            deep_merge(dst[k], v)
        else:
            dst[k] = v

deep_merge(live, backup)
os.makedirs(os.path.dirname(live_path), exist_ok=True)
with open(live_path, "w", encoding="utf-8") as f:
    json.dump(live, f, indent=2)
    f.write("\n")
PY
}

check_secrets() {
  python3 - "$BACKUP_DIR" <<'PY'
import os, re, sys

root = sys.argv[1]
patterns = [
    re.compile(r"hf_[A-Za-z0-9]{20,}"),
    re.compile(r"sk-[A-Za-z0-9_-]{20,}"),
    re.compile(r"ghp_[A-Za-z0-9]{20,}"),
    re.compile(r"Bearer\s+[A-Za-z0-9._-]{16,}"),
    re.compile(r'"(?:hfSearchToken|hfDownloadToken|apiKey|accessToken|refreshToken)"\s*:\s*"[^"]+"'),
]
hits = []
for dirpath, _, filenames in os.walk(root):
    for name in filenames:
        path = os.path.join(dirpath, name)
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            text = f.read()
        for pat in patterns:
            if pat.search(text):
                hits.append((path, pat.pattern))
if hits:
    for path, pat in hits:
        print(f"error: potential secret in {path} (matched {pat})", file=sys.stderr)
    sys.exit(1)
PY
}

check_state() {
  require_python3
  local failures=0

  echo "[lmstudio-strix-halo] Checking hardware-config.json (RTX 5090 disabledGpus: [1])"
  if [[ -f "$INTERNAL_DIR/hardware-config.json" ]] && json_equal "$BACKUP_DIR/hardware-config.json" "$INTERNAL_DIR/hardware-config.json"; then
    echo "  OK: $INTERNAL_DIR/hardware-config.json matches repo backup"
  else
    echo "  FAIL: $INTERNAL_DIR/hardware-config.json missing or differs from $BACKUP_DIR/hardware-config.json"
    failures=$((failures + 1))
  fi

  echo "[lmstudio-strix-halo] Checking backend-preferences-v2.json (Vulkan AVX2)"
  if [[ -f "$INTERNAL_DIR/backend-preferences-v2.json" ]] && json_equal "$BACKUP_DIR/backend-preferences-v2.json" "$INTERNAL_DIR/backend-preferences-v2.json"; then
    echo "  OK: $INTERNAL_DIR/backend-preferences-v2.json matches repo backup"
  else
    echo "  FAIL: $INTERNAL_DIR/backend-preferences-v2.json missing or differs from $BACKUP_DIR/backend-preferences-v2.json"
    failures=$((failures + 1))
  fi

  echo "[lmstudio-strix-halo] Checking http-server-config.json (127.0.0.1:1234)"
  if [[ -f "$INTERNAL_DIR/http-server-config.json" ]] && json_equal "$BACKUP_DIR/http-server-config.json" "$INTERNAL_DIR/http-server-config.json"; then
    echo "  OK: $INTERNAL_DIR/http-server-config.json matches repo backup"
  else
    echo "  FAIL: $INTERNAL_DIR/http-server-config.json missing or differs from $BACKUP_DIR/http-server-config.json"
    failures=$((failures + 1))
  fi

  echo "[lmstudio-strix-halo] Checking sanitized settings.json keys"
  if [[ -f "$LMSTUDIO_DIR/settings.json" ]] && settings_subset_equal "$BACKUP_DIR/settings.json" "$LMSTUDIO_DIR/settings.json"; then
    echo "  OK: live settings.json matches all backed-up keys"
  else
    echo "  FAIL: live settings.json missing or differs from $BACKUP_DIR/settings.json"
    failures=$((failures + 1))
  fi

  echo "[lmstudio-strix-halo] Checking launcher script sync (~/scripts/lm-studio-amd.sh)"
  if [[ -f "$HOME/scripts/lm-studio-amd.sh" ]]; then
    if cmp -s "$REPO_ROOT/scripts/lm-studio-amd.sh" "$HOME/scripts/lm-studio-amd.sh"; then
      echo "  OK: ~/scripts/lm-studio-amd.sh matches scripts/lm-studio-amd.sh"
    else
      echo "  FAIL: ~/scripts/lm-studio-amd.sh differs from scripts/lm-studio-amd.sh"
      failures=$((failures + 1))
    fi
  else
    echo "  WARN: ~/scripts/lm-studio-amd.sh not installed"
  fi

  echo "[lmstudio-strix-halo] Checking loaded model via lms ps"
  if command -v "$LMS_BIN" >/dev/null 2>&1; then
    local ps_json
    ps_json="$("$LMS_BIN" ps --json 2>/dev/null || echo "[]")"
    if python3 - "$ps_json" "$MODEL_ID" "$CONTEXT_LENGTH" "$PARALLEL" "$RETIRED_MODEL" <<'PY'
import json, sys

models = json.loads(sys.argv[1])
target_id = sys.argv[2]
target_ctx = int(sys.argv[3])
target_par = int(sys.argv[4])
retired = sys.argv[5]

ok = True
found = [m for m in models if m.get("identifier") == target_id or m.get("modelKey") == target_id]
if not found:
    print(f"  FAIL: {target_id} is not loaded")
    ok = False
else:
    m = found[0]
    ctx = m.get("contextLength")
    par = m.get("parallel")
    vision = m.get("vision")
    if ctx == target_ctx and par == target_par and vision is True:
        print(f"  OK: {target_id} loaded (context={ctx}, parallel={par}, vision={vision})")
    else:
        print(f"  FAIL: {target_id} loaded with context={ctx} (expected {target_ctx}), parallel={par} (expected {target_par}), vision={vision}")
        ok = False

if any(m.get("modelKey") == retired or m.get("identifier") == retired for m in models):
    print(f"  FAIL: retired model {retired} is still loaded")
    ok = False
else:
    print(f"  OK: retired model {retired} not loaded")

sys.exit(0 if ok else 1)
PY
    then
      :
    else
      failures=$((failures + 1))
    fi
  else
    echo "  WARN: lms CLI not found; skipping live model check"
  fi

  echo "[lmstudio-strix-halo] Running secret scan on $BACKUP_DIR"
  if check_secrets; then
    echo "  OK: no secret patterns detected"
  else
    failures=$((failures + 1))
  fi

  if [[ "$failures" -gt 0 ]]; then
    echo "[lmstudio-strix-halo] FAILED ($failures issue(s))"
    return 1
  fi
  echo "[lmstudio-strix-halo] All checks passed"
}

backup_state() {
  require_python3
  mkdir -p "$BACKUP_DIR"

  for f in hardware-config.json backend-preferences-v2.json http-server-config.json; do
    if [[ ! -f "$INTERNAL_DIR/$f" ]]; then
      echo "error: missing $INTERNAL_DIR/$f" >&2
      exit 1
    fi
    python3 - "$INTERNAL_DIR/$f" "$BACKUP_DIR/$f" <<'PY'
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as src:
    data = json.load(src)
with open(sys.argv[2], "w", encoding="utf-8") as dst:
    json.dump(data, dst, indent=2)
    dst.write("\n")
PY
    echo "[lmstudio-strix-halo] Backed up $f"
  done

  if [[ ! -f "$LMSTUDIO_DIR/settings.json" ]]; then
    echo "error: missing $LMSTUDIO_DIR/settings.json" >&2
    exit 1
  fi
  sanitize_settings "$LMSTUDIO_DIR/settings.json" "$BACKUP_DIR/settings.json"
  echo "[lmstudio-strix-halo] Backed up sanitized settings.json"

  check_secrets
  echo "[lmstudio-strix-halo] Secret scan passed"
}

restore_state() {
  require_python3
  mkdir -p "$INTERNAL_DIR"

  for f in hardware-config.json backend-preferences-v2.json http-server-config.json; do
    cp "$BACKUP_DIR/$f" "$INTERNAL_DIR/$f"
    echo "[lmstudio-strix-halo] Restored $INTERNAL_DIR/$f"
  done

  merge_settings "$BACKUP_DIR/settings.json" "$LMSTUDIO_DIR/settings.json"
  echo "[lmstudio-strix-halo] Merged sanitized settings into $LMSTUDIO_DIR/settings.json"
  echo "[lmstudio-strix-halo] Restart LM Studio if running so updated hardware/backend configs take effect"
}

load_model() {
  if ! command -v "$LMS_BIN" >/dev/null 2>&1; then
    echo "error: lms CLI not found (checked $LMS_BIN)" >&2
    exit 1
  fi

  echo "[lmstudio-strix-halo] Loading $MODEL_ID on Strix Halo (Vulkan1): context=$CONTEXT_LENGTH parallel=$PARALLEL"
  "$LMS_BIN" load "$MODEL_ID" \
    --context-length "$CONTEXT_LENGTH" \
    --parallel "$PARALLEL" \
    --identifier "$MODEL_ID" \
    -y

  echo "[lmstudio-strix-halo] Loaded. Client reasoning parameters: effort=high, --reasoning-budget 4096"
}

case "$MODE" in
  check) check_state ;;
  backup) backup_state ;;
  restore) restore_state ;;
  load) load_model ;;
esac
