---
name: babysit
description: >-
  Babysit and orchestrate PRs, CI pipelines, and parallel agent threads end-to-end
  until every exit condition is satisfied (green CI, review caps, serialized merges,
  releases, deployments, and settled threads) with live system-resource gating and
  anti-stall watchdogs. Use when the user says "babysit", "babysit PRs", "orchestrate",
  "watch until merged", "get everything merged and deployed", "check system resources",
  "don't get blocked by timeouts", or "don't stop until done". Works across Claude Code,
  Codex, OpenCode, and Antigravity.
---

# Babysit

Provider-agnostic operational playbook for babysitting and orchestrating one or many PRs, parallel threads, releases, and deployments all the way to verified completion without stalls, hung reviewers, OOM crashes, or premature handbacks.

Use alongside `make-ci-green`, `council`, `land`, and `oneshot` (never weakens their verification, review, or merge-safety gates). Works in T3 Code (any provider) and in standalone CLI hosts (Claude Code, Codex, OpenCode, Antigravity).

## Non-Negotiable Core Laws

1. **Condition-based termination (do not stop early).** Once started, do not stop, hand back, or settle until EVERY target in the Exit Condition Matrix is verified satisfied. The only valid early stop is an unrecoverable hard blocker or exhausted retry/quota cap, reported with exact failing evidence and remaining targets.
2. **Honor merge authorization explicitly.** When the user instructs that PRs must get merged once CI is green (e.g. "get it merged", "merge when green", "full auto", "babysit/orchestrate through merge/deploy"), merge every qualifying PR automatically once all gates pass. Never default to "Keep PR open" when merging was authorized. When merging was NOT authorized (or "don't merge yet" / "preview only" was specified), stop at ready-to-merge and hand back without merging.
3. **Actual same-HEAD green CI.** When a repo has applicable CI workflows, every required/applicable check on the exact current remote HEAD SHA must pass before merge (or satisfy `make-ci-green`'s strict `BLOCKED_EXTERNAL` local-equivalent gate for proven pre-start billing/runner outages). Never force-merge, bypass branch protection, disable workflows, or use `[skip ci]`.
4. **Never wait blindly > 10 minutes.** Hung reviewers, dropped delegates after a server restart, rate-limited providers, merge conflicts, and zero-CI PR watchers must be detected and unstuck automatically via a 3-5 minute watchdog.
5. **Propagate user constraints verbatim.** Model/provider allowlists or bans (e.g. "Neon only", "no Opus", "no Astra"), council round caps (default max 3 rounds; absolute max 5 only for critical correctness/security/data-loss bugs), and restart boundaries (e.g. "don't restart services") MUST be embedded into every child thread prompt and respected by the babysitter.
6. **Zero emdash (U+2014)** anywhere in PR bodies, comments, commit messages, or reports.

---

## Phase 1: Inventory & Exit Condition Matrix

Before launching waves or entering a wait, establish the complete **Exit Condition Matrix** and keep it updated until every cell is done:

| Target (Repo / Thread / PR) | Dependency Order | Checks / CI | Review / Council | Merge | Backlog Filed | Release / Deploy | Settled |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `<repo>#<pr>` / `<thread>` | Wave 1 / after `<dep>` | pending | pending (cap 3) | required / no | pending | deploy / skip | pending |

1. **Discover all existing work first:** Scan active threads (`t3_thread_list` in T3 Code) and open PRs on target repos (`gh pr list --state open`) so no sibling thread or stray PR is missed.
2. **Group and link (T3 Code):**
   - Group all coordinated threads under one shared group via `t3_thread_group` (reusing an existing group `id`, `name`, and `icon` if present).
   - Immediately call `link_pull_request` (or `link_pull_requests`) with full PR URLs for every PR created, taken over, or pushed.
3. **Lock scope boundaries:** Record explicitly whether each target requires:
   - Council review (which providers/models are allowed or banned, and max rounds)
   - Merge upon green CI
   - Package/npm release and registry propagation before downstream upgrades
   - Main-checkout sync, build, and live service restart/deploy (or explicit **no-restart**!)
   - Settling child threads and/or settling this thread at the end

---

## Phase 2: System Resource & CI Runner Gating

Never fire a large parallel wave blindly, and never throttle arbitrarily when the machine has abundant headroom. Check live resources before launching each wave and on every watchdog tick (commands in [references/commands-and-templates.md](references/commands-and-templates.md)).

### Host Resource Tiers (`free -h && uptime && nproc`)

| Tier | Condition | Concurrency Action |
| --- | --- | --- |
| **Green** | Available RAM `>= 20 GiB` AND 1-min load `< 0.75 * nproc` AND stable swap | Launch full parallel wave (typically up to 6-8 independent repo threads) or immediately release queued Wave 2 threads. |
| **Amber** | Available RAM `10-20 GiB` OR 1-min load `0.75-1.0 * nproc` | Cap active heavy threads (builds, full test suites, Playwright E2E) at 3-4; promote queued threads one-for-one as slots finish. |
| **Red** | Available RAM `< 10 GiB` OR rapid swap growth OR load `> 1.0 * nproc` | Pause new launches; wait for heavy tasks to finish; inspect for leaked Playwright/Chromium or build daemons before launching more. |

If GPU jobs (ComfyUI, AI Toolkit, LM Studio) share the host, also check `nvidia-smi` and never starve active VRAM workloads.

### Self-Hosted CI Runner Queue Check

When multiple PRs hit a repo with a self-hosted runner:
1. Inspect queued/in-progress runs (`gh run list --limit 30 --json databaseId,workflowName,headBranch,headSha,status,url` filtered to active/queued statuses; see [references/commands-and-templates.md](references/commands-and-templates.md)).
2. Cancel **superseded** runs on stale commit SHAs so current HEAD runs are not starved. Never cancel required checks on the current HEAD.
3. If an unrelated workflow (e.g. mobile/landing checks on an admin-only PR) is flooding the runner queue, surface or prioritize a path-scoping PR first; cancel non-matching redundant runs only when verified safe or explicitly authorized.

---

## Phase 3: Anti-Timeout & Anti-Stall Watchdog Loop

Run a **3-5 minute watchdog cadence** until the Exit Condition Matrix is 100% satisfied. Never sit silent for > 10 minutes without checking liveness.

### Watchdog Mechanism by Host

- **T3 Code + Antigravity (`schedule` available):** Use `watch_pull_request(..., until="merged")` (or `until="checks"` when not merging) for PRs owned by this thread, AND arm `schedule(DurationSeconds=180..300, TimerCondition="any", Prompt=...)` whenever managing multiple threads, releases, or pending delegates so you wake immediately on any event OR at 3-5 minutes (zero shell `sleep`).
- **T3 Code (providers without `schedule`):** Use `watch_pull_request(..., until="merged")` for PR events and `t3_thread_wait` / reactive completion notifications for launched top-level threads. Never poll `task_status` in a tight loop, never run a 30-second `gh pr checks` loop, and never use shell `sleep` for PR waits.
- **Standalone CLI (Claude Code, Codex, OpenCode, Antigravity outside T3):** Use the host's timer or a bounded 3-5 minute check cycle against `gh pr view` / `gh pr checks` / `gh run list` / `free -h`, re-arming until all exit conditions pass or a hard blocker stops progress.

### What Every Watchdog Tick Checks & Fixes

1. **Host telemetry:** Run `free -h && uptime`; promote queued Wave 2 threads if Green, throttle if Red.
2. **Thread & delegate liveness (T3 Code):** Inspect active coordinated threads (`t3_thread_list` / `t3_thread_read`) for `status`, `updatedAt`, `itemCount`, and `pendingBackgroundTasks`:
   - **Boot stall (`starting` / `startedAt: null` / unchanged `itemCount` > 3 min):** The delegate never booted or was dropped by a server restart. Immediately `task_cancel` (or steer the child thread via `t3_thread_send(mode="auto")` to `task_cancel` its hung delegate) and switch to a healthy fallback or degraded mode.
   - **Silent stall (> 10 min with zero progress and no active CI/test run):** Inspect immediately.
     - **Hung or rate-limited reviewer seat (e.g. Opus or Astra stuck > 10 min or quota-exhausted):** NEVER block the wave waiting on a dead/exhausted provider. Cancel the hung seat (`task_cancel` or steer child thread) and finish on healthy seats / degraded single-seat review per user constraints.
     - **Silent completion or failure:** Harvest the child's PR URL, HEAD SHA, or error and advance the state machine immediately.
3. **Zero-CI / No-Workflow Trap Check:**
   - Before leaving any PR on `watch_pull_request`, verify the repo actually has applicable CI workflows for that PR's branch/paths (check `.github/workflows/` + check-runs API).
   - If a thread is stuck in `waiting` on a PR in a repo with **zero** applicable CI checks, immediately wake/steer it to unwatch, rely on verified local checks, and proceed to merge.
4. **PR, Conflict & CI Health Check (every open PR):**
   - Check current remote HEAD SHA, `mergeable` / `mergeStateStatus`, check runs, and review comments. On GitHub GraphQL rate limits, switch to REST (`gh api repos/{owner}/{repo}/commits/$sha/check-runs --paginate --slurp` reconciling flattened count against `total_count`; see [references/commands-and-templates.md](references/commands-and-templates.md)).
   - **Conflict or `BEHIND`:** Immediately steer the owning thread (or rebase in its worktree) onto fresh `origin/<default>`, re-verify, push, and re-watch.
   - **Failing CI check (follows `make-ci-green`):**
     - Read failing logs first (`ci_logs` or `gh run view <id> --log-failed`).
     - Proven pre-start billing / quota / runner-outage block -> route to `make-ci-green` `BLOCKED_EXTERNAL` local-equivalent verification (never blind rerun).
     - Confirmed transient infra/timeout flake (e.g. runner 5s timeout on an untouched test) -> post one PR comment with run ID + log excerpt and rerun ONLY failed jobs **once** (`ci_rerun` or `gh run rerun <id> --failed`). If the same check flakes a second time, fix the root cause or escalate (never a 3rd blind rerun).
     - Real failure (code, test, lint, typecheck, stale Nix hash, missing verification receipt) -> steer or dispatch a targeted fix, verify locally, push commit, re-watch the new HEAD (cap 3 fix rounds per PR before escalating with exact failure excerpt).
5. **Concise Heartbeat:** Report a tight progress update (host RAM/load, per-PR/thread state, and any unstick action taken), then re-arm until done.

---

## Phase 4: Serialized Merges, Releases, Deployments & Settling

### 1. Serialized Dependency-Ordered Merges

When multiple PRs target the **same repository**:
1. Merge **one PR at a time** in dependency order (CI/infra fixes -> foundational/shared PRs -> independent feature PRs -> dependent/release PRs).
2. Immediately before each merge, verify all four gates on the **exact remote HEAD SHA**:
   - Local/reviewed/verified SHA == remote PR HEAD SHA.
   - All applicable remote CI checks are green on that exact SHA (or confirmed zero applicable CI + local checks green, or proven `BLOCKED_EXTERNAL` with same-HEAD local equivalents).
   - Review/council passed within the user's round cap (default 3; absolute max 5 for critical bugs; defer remaining non-blocking nits to backlog) or was explicitly waived.
   - Merge cleanly with head-SHA lock: `pull_request_merge` (when listed) or `gh pr merge <num> --squash --match-head-commit <sha>`.
3. Immediately after each merge:
   - File any `## Backlog` entries from the PR body as tracking issues (deduplicating against open issues first).
   - Call `unwatch_pull_request` on the merged PR.
   - Check remaining open PRs in that repo for conflicts/`BEHIND` and trigger rebases immediately.

### 2. Package / SDK Release Gate (When Applicable)

Never launch downstream consumer upgrade threads until the upstream release is actually installable:
1. Merge all target feature PRs and close the parent epic/issues.
2. Respect `0.x` SemVer: a patch bump (`0.10.x`) auto-matches `^0.10.0` consumers, while a minor bump (`0.11.0`) requires bumping consumer `package.json` ranges.
3. Merge the release PR, push the annotated tag (`vX.Y.Z`), and watch `release.yml` to `success`.
4. Confirm registry propagation (`npm view <pkg> dist-tags` / `npm view <pkg>@X.Y.Z version`) BEFORE launching downstream upgrade threads.

### 3. Post-Merge Deployment & Service Restarts (When Authorized)

Merging a PR from an isolated worktree does **NOT** update the main repo checkout or live running services.
- **Skip completely** if the user said "don't restart" or an exclusive live workload prohibits service restarts.
- Otherwise, for each affected repo with a deployed service:
  1. Check `git status --short` and active branch in the main checkout first. Never overwrite uncommitted edits or silently discard an unmerged feature branch (report or cleanly land it first).
  2. Switch to default branch, `git pull --ff-only`, install/build, and run the project's deploy/restart step (`systemctl --user restart <unit>`, `just deploy`, Cloudflare deploy, etc.).
  3. Verify the live service is `active` and returns HTTP 200 on its expected local/Tailscale/public endpoint.

### 4. Final Completeness Audit & Cleanup (Mandatory Before Stopping)

Before claiming completion:
1. Re-scan ALL threads in the group (`t3_thread_list`) AND all open PRs across every target repo (`gh pr list --state open`) to confirm zero stray PRs or newly spawned threads were missed.
2. Verify every cell in the Exit Condition Matrix is checked off.
3. Call `unwatch_pull_request` for every watched PR and cancel any active watchdog timer.
4. Settle every completed, merged, and verified child thread (`t3_thread_organize(threadId=..., action="settle")`).
5. Settle this thread itself ONLY if the user explicitly asked for it AND every exit condition is verified complete.
6. Deliver one concise final summary table: Repo/PR, merged commit SHA, CI & review status, backlog issues filed, deploy/live health check, and settled thread links (verbatim `link` in T3 Code).

---

## Anti-Patterns Prevented

- **Hung-reviewer deadlock:** Waiting > 10 minutes on a rate-limited or dropped Opus/Astra council seat instead of cancelling and degrading.
- **Zero-CI / conflict sleepwalk:** Leaving `watch_pull_request` active on a repo with no CI workflows or a PR blocked by merge conflicts.
- **Premature handback:** Stopping at "PR opened" or "PR merged" when the user asked for merged + released + deployed + settled.
- **Worktree deploy illusion:** Assuming a merged worktree PR updated the live service without syncing the main checkout, rebuilding, and restarting.
- **Registry race:** Launching downstream upgrade threads before `release.yml` finishes and npm propagates the new version.
- **Blind concurrency:** Crashing host RAM with too many Playwright/build threads, or artificially throttling Wave 2 when 40+ GiB RAM and CPU are idle.
- **Blind CI rerun loops:** Rerunning red checks without reading logs or exceeding the 1-rerun-per-flake cap.

---

## References

- [references/commands-and-templates.md](references/commands-and-templates.md) - Host telemetry probes, GitHub CLI & REST fallback commands, runner queue cleanup, T3 child-thread prompt template, and post-merge deploy verification checklist.
