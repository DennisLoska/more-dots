# Babysit Reference: Commands & Templates

Shell commands, GitHub REST fallbacks, and child-thread templates for `babysit`. Everything here works without `epic-gate`, except where a command names it.

## 1. Host Resource & Runaway Process Probes

Run before launching parallel waves and on every 3-5 minute watchdog tick:

```bash
free -h && uptime && nproc
df -P /tmp "${TMPDIR:-/tmp}"
```

Postgres, only when a target needs it. The states match `epic-gate` and Kaiba mission control:

```bash
pg_state() {
  command -v pg_isready >/dev/null 2>&1 || { echo unknown; return; }
  local status=0
  pg_isready -q -t 3 || status=$?
  case "$status" in
    0) echo accepting ;;
    1) echo rejecting ;;
    2) echo no-response ;;
    *) echo unknown ;;
  esac
}
pg_state
```

Leases held on this host, when `epic-gate` is installed:

```bash
epic-gate lease list
```

Optional GPU check on a host with an NVIDIA GPU that other workloads share:

```bash
nvidia-smi --query-gpu=name,memory.used,memory.free,utilization.gpu --format=csv,noheader
```

If the host enters **Red** pressure (RAM `< 10 GiB`, load `> nproc`, or temp disk `>= 80%`), inspect top memory/CPU consumers before spawning more threads:

```bash
ps -eo pid,ppid,%cpu,%mem,etime,comm --sort=-%mem | head -n 15
du -xsh "${TMPDIR:-/tmp}"/* 2>/dev/null | sort -rh | head -n 15
```

Stop or delete only what this run started or created.

---

## 2. GitHub CLI & GraphQL-Rate-Limit REST Fallbacks

### Inspect Open PRs & Mergeability

```bash
gh pr list --state open --json number,title,headRefName,headRefOid,mergeable,mergeStateStatus,url
gh pr view <num> --json state,headRefOid,mergeable,mergeStateStatus,reviews,statusCheckRollup,url
```

### Check Applicable Workflows (Avoid Zero-CI Watcher Trap)

```bash
ls -la .github/workflows/ 2>/dev/null || echo "NO_WORKFLOWS"
gh pr checks <num>
```

### REST Fallback (When GraphQL Rate Limits Hit)

Resolve `sha` from the PR first (`{owner}` and `{repo}` are `gh api` placeholders; `$sha` must be substituted explicitly):

```bash
sha=$(gh api "repos/{owner}/{repo}/pulls/<num>" --jq '.head.sha')

# Aggregate ALL check-run pages and reconcile against total_count
gh api --paginate --slurp "repos/{owner}/{repo}/commits/$sha/check-runs" \
  | jq '{
      total_count: .[0].total_count,
      fetched: ([.[].check_runs[]] | length),
      incomplete: ([.[].check_runs[] | select(.status != "completed")] | length),
      failed: ([.[].check_runs[] | select(.status == "completed" and (.conclusion != "success" and .conclusion != "skipped" and .conclusion != "neutral"))] | map({name, conclusion, html_url}))
    }'

# Combined commit statuses (for external status checks)
gh api "repos/{owner}/{repo}/commits/$sha/status" --jq '{state, total_count, statuses: [.statuses[] | {context, state}]}'
```

Never infer green when `fetched != total_count` or when expected workflow jobs never emitted a check run.

### Inspect Failing Logs & Single Evidence-Backed Flake Rerun

```bash
# List runs for current PR head
gh run list --commit "$sha" --json databaseId,name,status,conclusion,workflowName,url

# Read failed step logs first (use ci_logs when available)
gh run view <run-id> --log-failed | tail -n 120

# Rerun ONLY failed jobs, at most ONCE per check after commenting with log evidence
gh run rerun <run-id> --failed
```

### Self-Hosted Runner Queue Inspection & Stale-SHA Cleanup

```bash
gh run list --limit 30 \
  --json databaseId,workflowName,headBranch,headSha,status,createdAt,url \
  --jq '[.[] | select(.status == "queued" or .status == "in_progress" or .status == "waiting" or .status == "pending")]'

# Cancel ONLY superseded runs on stale SHAs (never cancel required checks on current HEAD)
gh run cancel <stale-run-id>
```

### Head-Locked Squash Merge

```bash
# Use pull_request_merge when available. Run the merge gate of section 6 first.
gh pr merge <num> --squash --match-head-commit "$sha"
```

---

## 3. npm / Package Release Propagation Check

Before launching downstream consumer upgrade threads after pushing `vX.Y.Z`:

```bash
# 1. Confirm release workflow succeeded
gh run list --workflow release.yml --limit 5 --json databaseId,headBranch,status,conclusion,url

# 2. Confirm package version is live on npm registry
npm view <package-name> dist-tags --json
npm view <package-name>@<version> version
```

Only launch downstream upgrade threads once `npm view <package-name>@<version> version` returns `<version>`.

---

## 4. Child-Thread Launch Prompt Template

For threads outside an epic, embed these clauses into every launch prompt so child threads never stall on hung reviewers, ignore merge rules, or violate user constraints:

```markdown
## Execution & Orchestration Rules (MANDATORY)
- **Autonomy:** Do not pause for interactive planning gates. This never authorizes a merge, release or deployment.
- **Models:** route by role through `PROVIDERS.md`. User constraints, verbatim: <constraints or "none">.
- **Scope:** max 2 PRs. Report further work as a new issue.
- **No permission tokens:** do not ask for or wait for one. Report a missing capability as a blocker.
- **Anti-stall breaker:** Never wait more than 10 minutes on any hung, dropped, or rate-limited delegate or council reviewer seat (cancel a delegate that has not started after 45 seconds). Cancel it and fall back to healthy seats / degraded single-seat review rather than blocking.
- **Review cap:** Max 3 council rounds (absolute max 5 only for critical correctness, security, or data-loss bugs). Defer remaining non-blocking style/follow-up nits to `## Backlog` so they can be filed after merge.
- **CI & PR rules:**
  - Verify all local checks before pushing.
  - Link the PR immediately via `link_pull_request` where available.
  - Check whether this repo has applicable CI workflows before calling `watch_pull_request`; do not watch a PR when zero CI workflows apply.
  - On merge conflicts or `BEHIND` state, rebase onto fresh `origin/<default>` only if you merge this PR yourself or the coordinator asks for it. Then, in this order: verify, push, CI green, fresh review of the new HEAD.
- **Merge, release & deploy ownership:**
  - <Choose ONE. Use the first unless the user explicitly authorized merging:>
    - **Keep PR open (merge not authorized):** Stop at ready-to-merge. Return PR URL, head SHA, verification/council evidence, and any blockers.
    - **Coordinator-owned merge (same-repo parallel wave):** Leave the PR open in ready-to-merge state (green CI + council PASS) and return the same. Do NOT merge directly.
    - **Self-merge (independent repo, merge explicitly authorized):** Once CI is green on the exact reviewed HEAD SHA and council passes, run the merge gate <paste section 6, with the absolute `epic-gate` path if installed> and squash-merge with `--match-head-commit <sha>`. Then file `## Backlog` items per `backlog_tracker` (default `github`; `none` leaves them in the PR) and unwatch the PR.
  - Release: <authorized: exact scope | NOT authorized: no release PR, no version tag>. Deploy and restarts: <authorized: exact steps | NOT authorized>.
```

---

## 5. Post-Merge Main-Checkout Sync & Deploy Checklist

Run only when deployment/service restart was requested (skip completely if user requested no restart):

1. Check main checkout state first:
   ```bash
   git -C <repo-path> status --short
   git -C <repo-path> rev-parse --abbrev-ref HEAD
   ```
   If dirty or on an unmerged feature branch, DO NOT clobber or force-checkout; report or land that branch first.
2. Sync default branch and rebuild:
   ```bash
   git -C <repo-path> checkout <default-branch> && git -C <repo-path> pull --ff-only
   # Run project install/build (e.g. bun install --frozen-lockfile && bun run build)
   ```
3. Restart the target service using its project-native deploy mechanism (`systemctl --user restart <unit>`, `just deploy`, Cloudflare deploy, etc.; never `pkill`/`killall`).
4. Verify live health:
   ```bash
   systemctl --user is-active <unit>
   curl -fsSI --max-time 5 <health-or-root-url> | head -n 5
   ```

---

## 6. Merge Gate

Set `repo`, `pr`, `default` and an `owner` that is unique on the host, such as the thread ID. Resolve `sha` as in section 2 and confirm that it is the commit you verified.

### With `epic-gate`

```bash
epic-gate lease acquire repo-release --scope "$repo" --owner "$owner"
epic-gate pre-merge --repo "$repo" --pr "$pr" --head "$sha" --owner "$owner"
gh pr merge "$pr" --repo "$repo" --squash --match-head-commit "$sha"
epic-gate lease release repo-release --scope "$repo" --owner "$owner"
```

Run each command only when the one before it exits with 0. Once the lease is held, always release it. In an epic, add `--epic "$epic"` to all three `epic-gate` commands and `--issue "$key"` to `pre-merge`.

### Plain-shell fallback

Only when `epic-gate` cannot be found. Run it inside a checkout of the target repo. The lock covers every worktree of that clone, not other clones or hosts.

```bash
lock="$(git rev-parse --path-format=absolute --git-common-dir)/info/babysit-merge.lock"

merge_lock() {
  mkdir -p "$(dirname "$lock")"
  if mkdir "$lock" 2>/dev/null; then
    printf '%s\n' "$owner" >"$lock/owner"
  else
    echo "merge lock held by $(cat "$lock/owner" 2>/dev/null || echo unknown)" >&2
    return 3
  fi
}

merge_unlock() {
  [ "$(cat "$lock/owner" 2>/dev/null)" = "$owner" ] || return 1
  rm -- "$lock/owner" && rmdir -- "$lock"
}

pre_merge() {
  local view
  view="$(gh pr view "$pr" --repo "$repo" --json state,isDraft,headRefOid,mergeable,mergeStateStatus,body)" || return 6
  [ "$(jq -r .headRefOid <<<"$view")" = "$sha" ] || { echo "remote HEAD moved" >&2; return 5; }
  jq -e '.state == "OPEN" and (.isDraft | not) and .mergeable == "MERGEABLE"
    and (.mergeStateStatus | IN("CLEAN", "HAS_HOOKS"))' <<<"$view" >/dev/null ||
    { echo "not mergeable" >&2; return 1; }
  jq -e '.body // "" | test("(^|\n)## (verification|test plan)"; "i")' <<<"$view" >/dev/null ||
    { echo "no evidence section" >&2; return 1; }
}
```

Then, in order:

1. `merge_lock`. On 3, wait for the next tick. A lock whose owner is gone is reported to the user, never removed on a guess.
2. `pre_merge`.
3. The check-run and commit-status queries of section 2: `fetched` equals `total_count`, `incomplete` is 0, `failed` is empty, and the combined status is not `failure` or `pending` while `total_count` is above 0. Zero checks count as green only when no workflow applies to this PR.
4. The review: council PASS on `$sha`, a documented exemption, or an explicit waiver by the user.
5. `gh pr merge "$pr" --repo "$repo" --squash --match-head-commit "$sha"`.
6. `merge_unlock`, on failure too.
