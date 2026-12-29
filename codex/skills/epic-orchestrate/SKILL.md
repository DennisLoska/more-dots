---
name: epic-orchestrate
description: >-
  Orchestrate an entire multi-PR GitHub Epic end-to-end across parallel agent threads:
  safety snapshot & baseline measurement, parallel discovery scout swarm, lead-architect
  Epic & Wave DAG curation, resource-gated worktree execution, council review, serialized
  merges, optional package release & downstream fleet rollout, live deployment & real-world
  acceptance verification, and closeout with an executive summary. Use when the user asks
  to "orchestrate an epic", "run an epic", "create an epic and swarm it", "curate an epic
  and work on it end-to-end", "epic-orchestrate", or launches a multi-workstream overhaul,
  refactor, redesign, or cross-repo initiative. Works across Claude Code, Codex, OpenCode,
  and Antigravity.
---

# Epic Orchestrate

End-to-end coordinator playbook for planning, swarming, executing, verifying, merging, deploying, and closing a multi-PR GitHub Epic across parallel worktree threads without stalls, scope drift, or premature handbacks.

Composes cleanly with **`babysit`** (3-5 min watchdog, host resource gating, CI fixing, serialized merges, settling), **`oneshot`** (optional per-child SDLC harness), **`council`**, **`make-ci-green`**, and **`land`**. Never weakens their verification, review, or merge-safety gates.

## Non-Negotiable Core Laws

1. **Condition-based termination.** Do not stop, hand back, or settle until every child issue, PR, deploy, and real-world acceptance gate in the Epic is verified complete (or an unrecoverable hard blocker / exhausted retry cap is reached and reported with exact evidence).
2. **Coordinate; do not bottleneck.** The orchestrator maps, curates, dispatches, unblocks, merges, and verifies live outcomes. Implementation lives in isolated worktree child threads.
3. **Measure before touching anything.** Capture quantitative baselines (LOC, test counts, CI duration, eval scores) and create a revert safety tag before Wave 1 so the final report proves real deltas and rollback is one command away.
4. **Propagate user constraints verbatim.** Model/provider roles, reasoning floors, banned models (e.g. no Astra / no Haiku), council round caps, scope/breakthrough rules, and restart boundaries MUST be embedded into every child thread prompt.
5. **Real-world verification, never mocked.** Live evals, rendered media, Lighthouse/DevTools checks, Playwright/Maestro flows, and live HTTP health checks must run against the actual deployed build.
6. **Zero emdash (U+2014)** anywhere in issues, PRs, commit messages, skill prompts, or reports.

---

## Phase 0: Charter, Safety Snapshot & Host Preparation

Before spawning scouts or creating issues:

1. **Lock the Epic Charter** from the user's request (in full-auto mode, do not pause to ask questions):
   - **Goal & measurable exit criteria:** e.g. LOC reduction target, CI speedup, >= 85% live eval accuracy, N live artifacts, Lighthouse 100, or downstream consumer rollout.
   - **Role-to-model routing:** Apply the user's explicit model rules verbatim. Default pattern when the user asks for an Opus-led swarm:
     - *Coordinator:* current orchestrator thread (e.g. Antigravity Gemini Neon).
     - *Lead Architect / Epic Curator & Primary Implementers:* Claude Opus (`high` or `xhigh`).
     - *Discovery Scouts, Test Runners & Mechanical Patchers:* Gemini Helium (`high`) or Neon.
     - *Council Reviewers:* 2-seat default (Claude Opus `xhigh` + Gemini Neon `xhigh`); optional 3rd seat only if available and never blocking on rate-limited/banned providers.
   - **Council round cap:** Default max 3 rounds; allow up to 5 rounds only when the user authorizes it for critical correctness/security/data-loss epics.
   - **Scope & breakthrough rule:** Record whether child threads may open new critical/breakthrough issues directly into the Epic (auto-expanding waves) or must strictly defer non-blocking ideas to backlog.
   - **Parity invariants:** Explicit "do not break / do not touch" list (e.g. consumer API compatibility, frozen UI surfaces, zero behavior regressions).
   - **Merge, release & deploy authorization:** Confirm auto-merge on green CI, package publishing, service restarts (or explicit **no-restart**), and settling.
2. **Create a revert safety tag** on the default branch for large refactors/redesigns:
   ```bash
   git fetch origin && git tag -a "pre-<epic-slug>-$(date +%Y-%m-%d)" "origin/<default>" -m "Pre-epic baseline" && git push origin "pre-<epic-slug>-$(date +%Y-%m-%d)"
   ```
3. **Record quantitative baselines:** Capture exact starting numbers (prod/test/e2e/script LOC, test suite count & runtime, CI wall-clock time, eval pass rates) and keep them in the Epic body.
4. **Prepare host & check sibling initiatives:**
   - Check `free -h && uptime && nproc` (and `nvidia-smi` if GPU workloads exist). If an idle local LLM (e.g. LM Studio) is holding large unified RAM needed for parallel builds/emulators and no active workload uses it, unload it cleanly before heavy waves.
   - Scan active threads (`t3_thread_list`) and open PRs (`gh pr list --state open`) to spot parallel initiatives on the same repo(s) (so workstreams coordinate file boundaries and rebase cleanly).
5. **Group the Epic (T3 Code):** Create one shared thread group via `t3_thread_group` (descriptive `name`, `id`, and `icon`) and add the coordinator thread immediately.

---

## Phase 1: Parallel Discovery Swarm (Scouting)

Never guess the decomposition from memory. Fan out **4-6 parallel read-only discovery scouts** (default: Gemini Helium `high`, or user-specified scout model) across orthogonal domains:

| Scout Slice | Focus |
| --- | --- |
| 1. Core / Server & Shared | Architecture, dead code, duplication, domain boundaries, LOC reduction map |
| 2. Frontend / Mobile UI | Views, design-system alignment, layout/motion/perf, component consolidation |
| 3. Security & Multi-User | Auth/authz, tenant isolation, SSRF/XSS/ReDoS, headers, privacy/store compliance |
| 4. Tests, CI & Build | Redundant tests, coverage parity, workflow speedups, caching, emulator perf |
| 5. Scripts, Deps & Hygiene | Unused deps, stale scripts/artifacts, stray local files, repo config |
| 6. Domain Engine / Consumers | Specialized pipelines (rendering, AI tools, evals) or downstream app usage |

Drop irrelevant slices and add domain-specific ones as needed. Require every scout to return exact file paths, measured counts/LOC, severity-ranked findings, non-overlapping slice proposals, and any high-leverage **breakthroughs** (use the prompt template in [references/templates.md](references/templates.md)).

---

## Phase 2: Lead Architect Synthesis & GitHub Epic Curation

Feed all scout dossiers into the **Lead Architect / Planner** (default: Claude Opus `high`/`xhigh`, or user-specified planner) to produce the actionable Epic blueprint:

1. **Non-overlapping workstreams:** Partition work into bounded, mergeable child issues with explicit owned paths so parallel worktrees rarely collide.
2. **Wave Dependency DAG:**
   - *Wave 0 (Foundation, if needed):* CI speedup, parity ledger/ratchet, DB schema/backfill migrations, or shared contracts.
   - *Wave 1 (Parallel Independent):* Independent subsystems that execute concurrently.
   - *Wave 2+ (Dependent / Integration / Evals):* Work depending on Wave 1 contracts, UI wiring, eval datasets, or downstream fleet rollouts.
3. **Deduplicate & file on GitHub:**
   - Check `gh issue list --state open --limit 50` first to avoid duplicates.
   - Create the **Parent Epic Issue** (baseline metrics, Wave DAG table, parity invariants, exit criteria, child issue checklist) and **Child Issues** (owned files, concrete acceptance criteria, verification commands, `Part of #<epic>`). See [references/templates.md](references/templates.md).
4. **Initialize the live Epic State Matrix** (and keep a checkpoint copy in scratch/state if the epic spans many hours so compactions never lose state):

| Wave | Issue | Thread | Model | PR | HEAD SHA | Council | CI | Merge SHA | Backlog | Settled |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |

---

## Phase 3: Wave Execution & Child Thread Dispatch

1. **Check host resources & specialized caps** before launching each wave (following `babysit` Green/Amber/Red tiers):
   - *Green* (`>= 20 GiB` free RAM, load `< 0.75 * nproc`): launch full wave (typically 4-6 worktrees).
   - *Amber* (`10-20 GiB` free RAM or load `0.75-1.0 * nproc`): cap heavy build/test worktrees at 2-4.
   - *Red* (`< 10 GiB` free RAM or load `> nproc`): hold new launches until active slots complete.
   - *Specialized hardware caps:* Enforce user/hardware caps strictly (e.g. **max 2 Android emulators** in parallel, or GPU VRAM limits).
2. **Launch isolated worktree threads:** For each ready issue in the current wave, launch a top-level worktree thread (`t3_thread_launch` with `workspaceStrategy` from `origin/<default>`, `startFromOrigin: true`, grouped in the Epic's `t3_thread_group`) or `delegate_task(isolation="worktree")` when subagent delegation fits better.
3. **Embed the Mandatory Child Thread Contract** (from [references/templates.md](references/templates.md)) in every prompt:
   - Issue scope, owned files, parity invariants, and verification commands.
   - Exact model/effort routing, council seats, banned providers, and round cap.
   - Whether `oneshot` is optional or required.
   - Breakthrough/follow-up issue authorization (link any new issue to `#<epic>`).
   - Handoff rule: open PR with full verification evidence + `## Backlog` section; let the coordinator serialize same-repo merges (or merge directly only for single-PR independent repos when authorized).

---

## Phase 4: Continuous Babysitting, Council & Wave Progression

Invoke and follow **`babysit`** for the operational loop until all waves land:

1. **3-5 minute watchdog cadence:** Arm `schedule(DurationSeconds=180..300, TimerCondition="any", ...)` on Antigravity (or `watch_pull_request` + reactive wakeups on other hosts). Never wait blindly > 10 minutes.
2. **Liveness & unsticking:** Check host RAM/load, thread `status`/`itemCount`, and PR checks on every tick. Immediately cancel/recover boot stalls (> 3 min), silent stalls (> 10 min), hung/rate-limited reviewers, zero-CI watcher traps, and stale-SHA self-hosted runner queues.
3. **Council review & fix loop:** Ensure every PR passes its configured council within the round cap (deferring non-blocking nits to `## Backlog`).
4. **Dynamic scope & breakthroughs:** When a child thread or scout uncovers a critical defect or major architectural breakthrough (e.g. hardware-accelerated encoding, missing provenance schema, live eval failure mode), file/confirm the linked child issue in the Epic and slot it into the next wave.
5. **Serialized dependency-ordered merges:** Merge one PR at a time per repo using `--squash --match-head-commit <sha>` once same-HEAD CI is green and council passes. Immediately after each merge:
   - File `## Backlog` items as tracking issues (deduplicated).
   - Rebase remaining open PRs in that repo onto fresh `origin/<default>`.
   - Promote newly unblocked Wave N+1 issues as host capacity allows.
   - Settle completed, merged child threads (`t3_thread_organize(action="settle")`).
   - On late post-merge reviewer pings, never re-merge; triage valid findings into follow-up issues.

---

## Phase 5: Package Release & Downstream Fleet Rollout (When Applicable)

When the Epic updates a shared library/SDK consumed by other repos:

1. Merge all upstream Epic PRs and verify downstream compatibility.
2. Cut the SemVer release PR (`0.x` patch vs minor range rules), push the annotated tag `vX.Y.Z`, watch `release.yml` to `success`, and verify `npm view <pkg>@X.Y.Z version` returns `X.Y.Z`.
3. Coordinate with any concurrent upgrade orchestrator so repos are not modified in conflict.
4. Launch resource-gated parallel downstream upgrade threads across all target consumer repos (replacing hand-coded workarounds with the new framework primitives where applicable), then babysit them through CI, merge, deploy, and settle.

---

## Phase 6: Live Deployment & Real-World Acceptance Gate

Merging worktree PRs does NOT update main checkouts or live services. When deployment or live verification is part of the Epic:

1. **Sync & deploy main checkout** (skip restarts if user specified no-restart):
   - Check `git status --short` and branch first (never clobber uncommitted edits).
   - Pull default branch (`git pull --ff-only`), apply DB migrations/backfills, rebuild, and restart/deploy authorized services.
   - Verify every service is `active` and returns HTTP 200 on its local/Tailscale/public endpoints.
2. **Execute the Epic's Real-World Acceptance Gate:**
   - *Evals:* Run the real live benchmark CLI against the deployed server; if any dataset/scorer is below target (e.g. < 85%), perform forensic failure analysis, open a follow-up fix PR in the Epic, merge, redeploy, and re-run until every target passes.
   - *Media / UI / Perf:* Verify real artifacts (`ffprobe` on rendered videos, Lighthouse 100 + DevTools flame graphs, Playwright/Maestro screenshots & recordings).
   - Never fake, weaken, or mock acceptance criteria.

---

## Phase 7: Epic Closeout, Settling & Executive Summary

Before stopping:

1. **Final completeness audit:** Re-scan all threads in the group (`t3_thread_list`) and all open PRs (`gh pr list --state open`) across every touched repo. Confirm zero stray PRs or unmerged child threads remain.
2. **Close GitHub issues & parent Epic:** Post a concise closing comment on the Epic issue summarizing merged PRs, quantitative deltas, live verification results, and follow-up backlog links, then close the Epic (and any remaining completed child issues).
3. **Cleanup & settle:** Unwatch all PRs, cancel any active watchdog timers or background tasks, and settle every completed child thread (`t3_thread_organize(action="settle")`). Settle the coordinator thread itself only if the user asked for it.
4. **Deliver the Executive Summary** (template in [references/templates.md](references/templates.md)):
   - Merged PRs table (Issue, PR, Merge SHA, Focus, CI & Council, Backlog Filed, Settled Thread `link` verbatim).
   - **Before vs After Quantitative Deltas** (LOC, tests/coverage, CI time, eval scores, live artifacts).
   - Key breakthroughs discovered, live deploy health checks, and any non-blocking owner notes (e.g. env vars to set, stray files, or LM Studio state left behind).
