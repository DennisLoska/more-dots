#!/usr/bin/env bash
set -euo pipefail

# --- Config (edit here) ---
MORE_DOTS_DIR="${MORE_DOTS_DIR:-$HOME/work/more-dots}"
SRC_DIR="${CODEX_HOME:-$HOME/.codex}"
DEST_DIR="$MORE_DOTS_DIR/codex"
SHARED_AGENTS_DIR="${AGENTS_CONFIG_DIR:-$HOME/.config/agents}"
SHARED_AGENTS_DEST="$MORE_DOTS_DIR/agents"

# --- Flags ---
DO_COMMIT=true
DO_PUSH=true
COMMIT_MSG=""
DRY_RUN=false

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

Copies contents of \$SRC_DIR (~/.codex) to \$DEST_DIR (\$MORE_DOTS_DIR/codex),
syncs shared global rules (\$SHARED_AGENTS_DIR -> \$SHARED_AGENTS_DEST) and rewrites
symlinks into \$SHARED_AGENTS_DIR to portable repo-relative links,
excludes auth tokens/SQLite databases/runtime state, redacts any inline secrets,
then optionally git add / commit / push in more-dots.

Options:
  --no-commit          Copy only, skip git add/commit/push
  --no-push            Commit but do not push
  --dry-run            Show what would be done, don't copy or commit
  -m, --commit-msg MSG Custom commit message (default: "backup: codex YYYY-MM-DD HH:MM:SS")
  -h, --help           Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-commit) DO_COMMIT=false; DO_PUSH=false; shift ;;
    --no-push) DO_PUSH=false; shift ;;
    --dry-run) DRY_RUN=true; shift ;;
    -m|--commit-msg) COMMIT_MSG="$2"; shift 2 ;;
    --commit-msg=*) COMMIT_MSG="${1#*=}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 1 ;;
  esac
done

# --- Checks ---
if [[ ! -d "$SRC_DIR" ]]; then
  echo "error: SRC_DIR not found: $SRC_DIR" >&2
  exit 1
fi

if [[ ! -d "$MORE_DOTS_DIR" ]]; then
  echo "error: MORE_DOTS_DIR not found: $MORE_DOTS_DIR" >&2
  exit 1
fi

EXCLUDES=(
  ".git"
  "auth.json"
  "auth.json.lock"
  "auth.lock"
  "mcp-oauth-locks"
  ".credentials.json"
  "credentials.json"
  "*.sqlite"
  "*.sqlite-*"
  ".sqlite-maintenance.lock"
  "history.jsonl"
  "installation_id"
  "models_cache.json"
  "version.json"
  ".sandbox_migration"
  "state"
  ".tmp"
  "tmp"
  "cache"
  "packages"
  "plugins"
  "sessions"
  "/archived_sessions"
  "/session_index.jsonl"
  "/session_index.jsonl.lock"
  "/generated_images"
  "/log"
  "/logs"
  "shell_snapshots"
  "app-server-control"
  "app-server-daemon"
  "thread-writer-locks"
  "tui-thread-reference-capabilities"
  "skills/.system"
  "__pycache__"
  "*.pyc"
  ".env"
  ".env.*"
)

SHARED_AGENTS_EXCLUDES=(
  ".git"
  "state"
  "cache"
  "backups"
  "auth.json"
  ".credentials.json"
  "credentials.json"
  "__pycache__"
  "*.pyc"
  ".env"
  ".env.*"
)

RSYNC_ARGS=(-av --delete)
for ex in "${EXCLUDES[@]}"; do
  RSYNC_ARGS+=(--exclude="$ex")
done

SHARED_RSYNC_ARGS=(-av --delete)
for ex in "${SHARED_AGENTS_EXCLUDES[@]}"; do
  SHARED_RSYNC_ARGS+=(--exclude="$ex")
done

GIT_PATHS=("codex")
if [[ -d "$SHARED_AGENTS_DIR" || -d "$SHARED_AGENTS_DEST" ]]; then
  GIT_PATHS+=("agents")
fi

if [[ "$DRY_RUN" == true ]]; then
  echo "[dry-run] SRC:  $SRC_DIR"
  echo "[dry-run] DEST: $DEST_DIR"
  echo "[dry-run] commit: $DO_COMMIT  push: $DO_PUSH"
  if command -v rsync >/dev/null 2>&1; then
    rsync -n "${RSYNC_ARGS[@]}" "$SRC_DIR/" "$DEST_DIR/"
  else
    echo "[dry-run] cp -a \"$SRC_DIR/.\" \"$DEST_DIR/\""
  fi
  if [[ -d "$SHARED_AGENTS_DIR" ]]; then
    echo "[dry-run] SHARED AGENTS SRC:  $SHARED_AGENTS_DIR"
    echo "[dry-run] SHARED AGENTS DEST: $SHARED_AGENTS_DEST"
    if command -v rsync >/dev/null 2>&1; then
      rsync -n "${SHARED_RSYNC_ARGS[@]}" "$SHARED_AGENTS_DIR/" "$SHARED_AGENTS_DEST/"
    else
      echo "[dry-run] cp -a \"$SHARED_AGENTS_DIR/.\" \"$SHARED_AGENTS_DEST/\""
    fi
    echo "[dry-run] would rewrite symlinks targeting $SHARED_AGENTS_DIR to relative links into agents/"
  fi
  if [[ "$DO_COMMIT" == true && -d "$MORE_DOTS_DIR/.git" ]]; then
    echo "[dry-run] would run: git -C \"$MORE_DOTS_DIR\" status --porcelain -- ${GIT_PATHS[*]}"
    git -C "$MORE_DOTS_DIR" status --porcelain -- "${GIT_PATHS[@]}" || true
  fi
  exit 0
fi

# --- Sync ---
echo "[codex-backup] $SRC_DIR -> $DEST_DIR"
mkdir -p "$DEST_DIR"

if command -v rsync >/dev/null 2>&1; then
  rsync "${RSYNC_ARGS[@]}" "$SRC_DIR/" "$DEST_DIR/"
else
  cp -a "$SRC_DIR/." "$DEST_DIR/"
  rm -rf "$DEST_DIR/auth.json" "$DEST_DIR/auth.json.lock" "$DEST_DIR/auth.lock" \
    "$DEST_DIR/mcp-oauth-locks" "$DEST_DIR/state" "$DEST_DIR/.tmp" "$DEST_DIR/tmp" \
    "$DEST_DIR/cache" "$DEST_DIR/packages" "$DEST_DIR/plugins" "$DEST_DIR/sessions" \
    "$DEST_DIR/archived_sessions" "$DEST_DIR/session_index.jsonl" "$DEST_DIR/session_index.jsonl.lock" \
    "$DEST_DIR/generated_images" "$DEST_DIR/log" "$DEST_DIR/logs" \
    "$DEST_DIR/shell_snapshots" "$DEST_DIR/app-server-control" "$DEST_DIR/app-server-daemon" \
    "$DEST_DIR/thread-writer-locks" "$DEST_DIR/tui-thread-reference-capabilities" \
    "$DEST_DIR/skills/.system" "$DEST_DIR/history.jsonl" "$DEST_DIR/installation_id" \
    "$DEST_DIR/models_cache.json" "$DEST_DIR/version.json" "$DEST_DIR/.sandbox_migration" \
    "$DEST_DIR/.sqlite-maintenance.lock" 2>/dev/null || true
  rm -f "$DEST_DIR"/*.sqlite "$DEST_DIR"/*.sqlite-* 2>/dev/null || true
fi

if [[ -d "$SHARED_AGENTS_DIR" ]]; then
  echo "[codex-backup] $SHARED_AGENTS_DIR -> $SHARED_AGENTS_DEST"
  mkdir -p "$SHARED_AGENTS_DEST"
  if command -v rsync >/dev/null 2>&1; then
    rsync "${SHARED_RSYNC_ARGS[@]}" "$SHARED_AGENTS_DIR/" "$SHARED_AGENTS_DEST/"
  else
    cp -a "$SHARED_AGENTS_DIR/." "$SHARED_AGENTS_DEST/"
    rm -rf "$SHARED_AGENTS_DEST/.git" "$SHARED_AGENTS_DEST/state" "$SHARED_AGENTS_DEST/cache" \
      "$SHARED_AGENTS_DEST/backups" "$SHARED_AGENTS_DEST/auth.json" \
      "$SHARED_AGENTS_DEST/.credentials.json" "$SHARED_AGENTS_DEST/credentials.json" 2>/dev/null || true
  fi
fi

# --- Normalize Shared Symlinks, Sanitize & Verify No Secrets Leaked ---
python3 - "$DEST_DIR" "$SRC_DIR" "$SHARED_AGENTS_DIR" "$SHARED_AGENTS_DEST" <<'PYEOF'
import json, os, re, sys

dest, src_dir, shared_src, shared_dest = sys.argv[1:5]
shared_src_real = os.path.realpath(shared_src) if shared_src and os.path.isdir(shared_src) else None
shared_dest_abs = os.path.abspath(shared_dest)

def normalize_symlink(fp):
    if not shared_src_real or not os.path.islink(fp):
        return
    raw_target = os.readlink(fp)
    if os.path.isabs(raw_target):
        resolved = os.path.realpath(raw_target)
    else:
        orig_fp = os.path.join(src_dir, os.path.relpath(fp, dest))
        resolved = os.path.realpath(os.path.join(os.path.dirname(orig_fp), raw_target))
    if resolved == shared_src_real or resolved.startswith(shared_src_real + os.sep):
        rel_in_shared = os.path.relpath(resolved, shared_src_real)
        repo_target = os.path.join(shared_dest_abs, rel_in_shared)
        if not os.path.exists(repo_target):
            print(f"error: symlink target missing in agents backup: {repo_target}", file=sys.stderr)
            sys.exit(1)
        rel_link = os.path.relpath(repo_target, os.path.dirname(os.path.abspath(fp)))
        if raw_target != rel_link:
            os.unlink(fp)
            os.symlink(rel_link, fp)
            print(f"[codex-backup] linked {os.path.relpath(fp, dest)} -> {rel_link}")

for dp, dn, fn in os.walk(dest, followlinks=False):
    dn[:] = [d for d in dn if d not in (".git", "node_modules")]
    for d in list(dn):
        dp_child = os.path.join(dp, d)
        if os.path.islink(dp_child):
            normalize_symlink(dp_child)
    for f in fn:
        fp = os.path.join(dp, f)
        if os.path.islink(fp):
            normalize_symlink(fp)

secret_val_re = re.compile(
    r"(sk-ant-[a-zA-Z0-9_-]{12,}|sk-[a-zA-Z0-9_-]{16,}|ghp_[a-zA-Z0-9]{20,}|gho_[a-zA-Z0-9]{20,}|github_pat_[a-zA-Z0-9_]{20,}|lin_api_[a-zA-Z0-9]{20,}|AIza[0-9A-Za-z_-]{35}|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}|rt\.[0-9]+\.[A-Za-z0-9_-]{20,}|xox[baprs]-[a-zA-Z0-9-]{10,})"
)
sensitive_key_re = re.compile(r"^(api[_-]?key|access[_-]?token|refresh[_-]?token|id[_-]?token|client[_-]?secret|password|passwd|secret|bearer|private[_-]?key|auth[_-]?token|credentials?|experimental_bearer_token)$", re.I)
toml_secret_line_re = re.compile(r'^(\s*(?:api[_-]?key|access[_-]?token|refresh[_-]?token|bearer[_-]?token|experimental_bearer_token|client[_-]?secret|password|secret|auth[_-]?token)\s*=\s*)(["\'])(.+?)\2(\s*(?:#.*)?)$', re.I)

def is_safe_placeholder(val):
    if not isinstance(val, str):
        return True
    v = val.strip()
    if not v or v in ("<REDACTED>", "null", "none"):
        return True
    if "{env:" in v or "${" in v or v.startswith("env://") or v.startswith("file://"):
        return True
    if v.endswith("..."):
        return True
    return False

def redact_obj(obj):
    changed = False
    if isinstance(obj, dict):
        for k, v in list(obj.items()):
            if isinstance(v, (dict, list)):
                if redact_obj(v):
                    changed = True
            elif isinstance(v, str):
                if sensitive_key_re.match(k) and not is_safe_placeholder(v):
                    obj[k] = "<REDACTED>"
                    changed = True
                elif k.lower() == "authorization" and not is_safe_placeholder(v):
                    obj[k] = "<REDACTED>"
                    changed = True
                elif secret_val_re.search(v) and not is_safe_placeholder(v):
                    obj[k] = secret_val_re.sub("<REDACTED>", v)
                    changed = True
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            if isinstance(v, (dict, list)):
                if redact_obj(v):
                    changed = True
            elif isinstance(v, str) and secret_val_re.search(v) and not is_safe_placeholder(v):
                obj[i] = secret_val_re.sub("<REDACTED>", v)
                changed = True
    return changed

scan_roots = [("codex", dest)]
if os.path.isdir(shared_dest_abs):
    scan_roots.append(("agents", shared_dest_abs))

leaks = []
for label, root in scan_roots:
    for dp, dn, fn in os.walk(root, followlinks=False):
        dn[:] = [d for d in dn if d not in (".git", "node_modules")]
        for f in fn:
            fp = os.path.join(dp, f)
            if os.path.islink(fp):
                continue
            rel_path = f"{label}/{os.path.relpath(fp, root)}"
            if f.endswith(".json"):
                try:
                    with open(fp, "r", encoding="utf-8") as fh:
                        data = json.load(fh)
                    if redact_obj(data):
                        with open(fp, "w", encoding="utf-8") as fh:
                            json.dump(data, fh, indent=2)
                            fh.write("\n")
                        print(f"[codex-backup] redacted sensitive fields in {rel_path}")
                except Exception:
                    pass
            elif f.endswith(".toml"):
                try:
                    with open(fp, "r", encoding="utf-8") as fh:
                        lines = fh.readlines()
                    changed = False
                    new_lines = []
                    for line in lines:
                        m = toml_secret_line_re.match(line)
                        if m and not is_safe_placeholder(m.group(3)):
                            new_lines.append(f"{m.group(1)}{m.group(2)}<REDACTED>{m.group(2)}{m.group(4)}\n")
                            changed = True
                        elif secret_val_re.search(line):
                            new_lines.append(secret_val_re.sub("<REDACTED>", line))
                            changed = True
                        else:
                            new_lines.append(line)
                    if changed:
                        with open(fp, "w", encoding="utf-8") as fh:
                            fh.writelines(new_lines)
                        print(f"[codex-backup] redacted sensitive fields in {rel_path}")
                except Exception:
                    pass
            try:
                with open(fp, "r", encoding="utf-8", errors="ignore") as fh:
                    content = fh.read()
                m = secret_val_re.search(content)
                if m:
                    leaks.append((rel_path, m.group(0)[:10] + "..."))
            except Exception:
                pass

if leaks:
    for rel, snippet in leaks:
        print(f"error: secret pattern detected in {rel} ({snippet})", file=sys.stderr)
    sys.exit(1)
PYEOF

echo "[codex-backup] sync & secret scan done"

# --- Git add / commit / push ---
if [[ "$DO_COMMIT" == false ]]; then
  echo "[codex-backup] --no-commit, stopping after copy"
  exit 0
fi

if [[ ! -d "$MORE_DOTS_DIR/.git" ]]; then
  echo "[codex-backup] no git repo at $MORE_DOTS_DIR, skipping commit"
  exit 0
fi

if [[ -z "$(git -C "$MORE_DOTS_DIR" status --porcelain -- "${GIT_PATHS[@]}")" ]]; then
  echo "[codex-backup] no changes in ${GIT_PATHS[*]}, nothing to commit"
  exit 0
fi

echo "[codex-backup] changes detected, staging ${GIT_PATHS[*]}"
git -C "$MORE_DOTS_DIR" add -- "${GIT_PATHS[@]}"

if git -C "$MORE_DOTS_DIR" diff --cached --quiet; then
  echo "[codex-backup] nothing staged after add, skipping commit"
  exit 0
fi

if [[ -z "$COMMIT_MSG" ]]; then
  COMMIT_MSG="backup: codex $(date '+%Y-%m-%d %H:%M:%S')"
fi

echo "[codex-backup] committing: $COMMIT_MSG"
git -C "$MORE_DOTS_DIR" commit -m "$COMMIT_MSG"

if [[ "$DO_PUSH" == true ]]; then
  echo "[codex-backup] pushing..."
  if ! git -C "$MORE_DOTS_DIR" push; then
    echo "[codex-backup] push failed (maybe no remote or offline)" >&2
    exit 1
  fi
  echo "[codex-backup] push done"
else
  echo "[codex-backup] --no-push, skipping push"
fi
