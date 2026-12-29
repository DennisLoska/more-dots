# Babysit Reference: Commands & Templates

Provider-agnostic shell commands, GitHub REST fallbacks, and child-thread launch templates for `babysit`.

## 1. Host Resource & Runaway Process Probes

Run before launching parallel waves and on every 3-5 minute watchdog tick:

```bash
free -h && uptime && nproc
```

Optional GPU check when GPU workloads (ComfyUI, AI Toolkit, LM Studio) share the machine:

```bash
nvidia-smi --query-gpu=name,memory.used,memory.free,utilization.gpu --format=csv,noheader
```

If host enters **Red** pressure (`available RAM < 10 GiB` or `load > nproc`), inspect top memory/CPU consumers before spawning more threads:

```bash
ps -eo pid,ppid,%cpu,%mem,etime,comm --sort=-%mem | head -n 15
```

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

# Read failed step logs first (use T3 ci_logs when available)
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
# Use T3 pull_request_merge when available; otherwise:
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

## 4. T3 Code Child-Thread Launch Prompt Template

Embed these clauses into every `t3_thread_launch` prompt so child threads never stall on hung reviewers, ignore merge rules, or violate user constraints:

```markdown
## Execution & Orchestration Rules (MANDATORY)
- **Autonomy:** Full auto mode. Do not pause for interactive approval gates.
- **Model constraints:** <exact user constraint, e.g. "Implementation: Gemini Neon only. Council: Gemini Neon + GPT-6.3 Astra (NO Opus).">
- **Anti-stall breaker:** Never wait more than 10 minutes on any hung, dropped, or rate-limited delegate or council reviewer seat (especially a seat stuck in `starting` > 3 min). Cancel the hung delegate via `task_cancel` and fall back to healthy seats / degraded single-seat review rather than blocking.
- **Review cap:** Max 3 council rounds (absolute max 5 only for critical correctness, security, or data-loss bugs). Defer remaining non-blocking style/follow-up nits to `## Backlog` so they can be filed as tracking issues after merge.
- **CI & PR rules:**
  - Verify all local checks before pushing.
  - Link the PR immediately via `link_pull_request`.
  - Check whether this repo has applicable CI workflows before calling `watch_pull_request`; do not watch a PR when zero CI workflows apply.
  - On merge conflicts or `BEHIND` state, rebase onto fresh `origin/<default>`, re-verify, and push.
- **Merge & deploy ownership:**
  - <Choose ONE:>
    - **Coordinator-owned merge (same-repo parallel wave):** Leave the PR open in ready-to-merge state (green CI + council PASS) and return PR URL, head SHA, verification/council evidence, and any blockers. Do NOT merge directly.
    - **Self-merge (independent repo):** Once CI is green on the exact reviewed HEAD SHA and council passes, squash-merge with `--match-head-commit <sha>`, file `## Backlog` items as issues, unwatch the PR, and <deploy/restart instructions OR "do NOT restart live services">.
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
