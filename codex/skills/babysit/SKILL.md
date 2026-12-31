---
name: babysit
description: Use when the user says "babysit", "babysit PRs", "orchestrate these PRs", "watch until merged", "get everything merged and deployed", "check system resources", "don't get blocked by timeouts", or "don't stop until done", or when the kaiba skill watches a wave. Babysits PRs, CI pipelines and parallel agent threads until every exit condition is met (green CI, review caps, serialized merges, releases, deployments, settled threads), with live host-resource gating and anti-stall watchdogs.
---

# Babysit

## Step 0: Harness Bootstrap

If `# Kaiba - Cybernetic SDLC Harness` (`HARNESS.md`) or the active provider profile (`PROVIDERS.md`) is not already loaded in this session, read `../_harness/HARNESS.md` and `../_harness/PROVIDERS.md` (or `../../HARNESS.md` and `../../PROVIDERS.md`) relative to this skill's directory before acting.

Operational playbook for taking one or many PRs, threads, releases and deployments to verified completion without stalls, hung reviewers, exhausted hosts, or premature handbacks. It never weakens the gates of `make-ci-green`, `council`, `land` or `verify`.

**Standalone usability:** works on any PR or set of threads, with nothing but `git` and `gh`. It needs no epic, no `oneshot-state.md`, and none of `kaiba`, `oneshot` or `epic-gate`. Every `epic-gate` call below has a plain-shell fallback in [references/commands-and-templates.md](references/commands-and-templates.md).

**Model routing:** route by role only (`tester` for logs and local checks, `implementer` or `implementer-deep` for fixes, `reviewer-a`, `reviewer-b`, `reviewer-c` for council) through the active `PROVIDERS.md`. Never name a model. Work outside council never goes above `high` effort.

## Core Laws

1. **Condition-based termination.** Do not hand back or settle until every target in the Exit Condition Matrix is verified. The only early stop is a hard blocker or an exhausted cap, reported with the failing evidence and the remaining targets. Ending a turn to wait for events is not handing back.
2. **Honor merge authorization explicitly.** When the user said that PRs must get merged once CI is green ("get it merged", "merge when green", "full auto", "babysit through merge"), merge every PR that passes all gates and never default to keeping it open. Without that, or on "don't merge yet", stop at ready-to-merge and hand back. Permission to merge never covers a release or a deployment: each needs its own.
3. **Actual same-HEAD green CI.** Every applicable check on the exact remote HEAD SHA passes before a merge, or `make-ci-green`'s strict `BLOCKED_EXTERNAL` local-equivalent gate is met. Never force-merge, bypass branch protection, disable workflows, or use `[skip ci]`.
4. **Never wait blindly for more than 10 minutes.** A 3-5 minute watchdog detects hung reviewers, dropped delegates, rate limits, conflicts and PRs without CI.
5. **Propagate user constraints verbatim** into every child prompt: model rules, council round caps (default max 3; absolute max 5 only for critical correctness, security or data-loss bugs), and restart boundaries.
6. **No permission tokens.** Authorization is what the user said. Exclusive work is guarded by a lease or lock with one owner.
7. **Zero emdash (U+2014)** in PR bodies, comments, commit messages and reports.

## Modes

- **Standalone (default):** no epic. Without `--epic`, `epic-gate` still checks merges and leases but emits no events. When it is not installed, use the shell fallbacks.
- **Epic (`--epic <epic-id>`, or called by `kaiba`):** pass `--epic` to every call, read the epic's `state.json` and `hazards.jsonl` on each tick, and leave wave planning to the coordinator.

Resolve `epic-gate` once with `command -v epic-gate`, then `../../bin/epic-gate` relative to this skill's directory, use the absolute path, and pass it to child threads. A gate that fails is a result, not a missing tool: fall back only when the executable cannot be found. Exit codes: 0 pass, 1 gate failed, 2 bad usage or schema, 3 lease held or capacity full, 5 HEAD mismatch, 6 external dependency unavailable.

---

## Phase 1: Inventory & Exit Condition Matrix

Before launching or waiting, establish the matrix and keep it current until every cell is done:

| Target (Repo / Thread / PR) | Dependency Order | Checks / CI | Review / Council | Merge | Backlog Filed | Release / Deploy | Settled |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `<repo>#<pr>` / `<thread>` | Wave 1 / after `<dep>` | pending | pending (cap 3) | required / no | pending | deploy / skip | pending |

1. **Discover existing work first:** scan active threads (`t3_thread_list` where available) and `gh pr list --state open` on every target repo.
2. **Group and link** where the host supports it: one shared group (`t3_thread_group`), and `link_pull_request` or `link_pull_requests` with the full URL for every PR created, taken over, or pushed.
3. **Lock scope boundaries** for each target: council and its round cap, merge on green, package release (only if authorized) before downstream upgrades, main-checkout sync and restart (or explicit **no-restart**), and what gets settled at the end.

---

## Phase 2: Host & CI Runner Gating

Never launch a large wave blindly, and never throttle a host that has headroom. Probe before each launch and on every tick, with the commands in section 1 of the reference.

### Host resource tiers

The worst reading decides the tier.

| Tier | RAM available | 1-min load | `/tmp` and `TMPDIR` disk used | Action |
| --- | --- | --- | --- | --- |
| **Green** | `>= 20 GiB`, swap stable | `< 0.75 * nproc` | `< 75%` | Launch the full wave (typically 6-8 independent threads) and release queued threads |
| **Amber** | `10-20 GiB` | `0.75-1.0 * nproc` | `75-79%` | Cap heavy threads (builds, full suites, browser E2E) at 3-4 and promote queued threads one for one |
| **Red** | `< 10 GiB`, or swap growing fast | `> 1.0 * nproc` | `>= 80%` | Pause launches, let heavy tasks finish, look for leaked browsers, build daemons and stale temp directories |

- **Postgres (`pg_isready`):** `accepting` is healthy. `rejecting` or `no response` holds only work that needs the database, and is reported. Not installed or not probed is `unknown`: say so, and never count it as healthy or as down.
- **GPU:** when GPU workloads share the host, check their memory too and never starve an active one.
- **Unavailable readings are unknown, never zero.**
- **Disk pressure:** remove only what this run created. In an epic use `epic-gate tmp cleanup`, which refuses directories that are foreign or in use.

### Shared-resource leases

Before starting work on a scarce resource, take its lease, and release it right after:

`epic-gate lease acquire <class> [--scope <owner>/<repo>] --owner <owner> [--epic <epic-id>]`

- Classes and capacity: `emulators` 2, `heavy-tmp-db` 2, `gpu-lmstudio` 1, `repo-release` 1 per repo, `repo-migration` 1 per repo.
- Without an epic, the owner must be unique on the host, such as the thread ID.
- Exit 3 means wait for the next tick. Reap expired leases with `epic-gate lease reap`; never delete a lease by hand.
- Without `epic-gate`, count the running heavy tasks and use the local merge lock of the reference.

### Self-hosted CI runner queue

When several PRs share a self-hosted runner: list active runs, cancel only runs **superseded** by a newer SHA, and never cancel a required check on the current HEAD. When unrelated workflows flood the queue, propose path scoping first and cancel only what is verified redundant or authorized.

---

## Phase 3: Watchdog Loop

Run a **3-5 minute cadence** until the matrix is complete.

### Mechanism by host capability

- **Host timer available:** arm it for 180-300 seconds alongside `watch_pull_request` (`until="merged"`, or `until="checks"` when not merging), so that an event or the timer wakes you.
- **PR watcher and thread events, no timer:** use `watch_pull_request` and the completion notifications of launched threads. No tight status polling.
- **Plain CLI:** a bounded 3-5 minute check cycle over `gh pr view`, `gh pr checks` and `gh run list`, re-armed until done.

With event wakeups, end the turn after arming the watchdog: queued child events are delivered only between turns. Never use shell `sleep` to wait for a PR there.

### Every tick

1. **Host telemetry:** RAM, load, `/tmp`, and `pg_isready` when a database is in use. Promote on Green, throttle on Red.
2. **Epic record (epic mode):** what changed in `state.json` and `hazards.jsonl` since the last reported `seq`.
3. **Liveness of child threads** (delegated subagents and council seats follow the Dispatch Adapter in `HARNESS.md` instead, which cancels one that has not started after 45s):
   - **Boot warning (45s without a start):** note it and check again on the next tick.
   - **Boot stall (3m without a start):** it never booted or was dropped. Stop it with the host's tool and relaunch once.
   - **Zero progress (10m without activity, commit, or running check):** inspect now. For a hung or rate-limited reviewer seat, cancel it and finish on healthy seats per the council availability rules. For a silent completion or failure, collect the PR URL, HEAD SHA or error and move on.
   - A long build or test run that still produces output is progress.
4. **Zero-CI trap:** before watching a PR, verify that the repo has a workflow that applies to it. If none does, unwatch, rely on verified local checks on the exact HEAD, and proceed.
5. **PR health, for every open PR:** remote HEAD, `mergeable`, `mergeStateStatus`, check runs, review comments. On GraphQL rate limits, use the REST fallback of the reference.
   - **Conflict or `BEHIND`:** act only on the PR whose turn it is to merge, or on the only open PR of its repo. Queued PRs of the same repo wait for their turn, because each rebase costs a review round. The owning thread rebases onto fresh `origin/<default>`, verifies, pushes, gets CI green, and only then gets a fresh review.
   - **Failing check (follows `make-ci-green`):** read the log first.
     - Proven billing, quota or runner outage before the job started: `BLOCKED_EXTERNAL`, never a blind rerun.
     - Confirmed transient flake: one PR comment with run ID and log excerpt, then rerun only the failed jobs **once**. On a second flake of that check, fix the cause or escalate.
     - Real failure: dispatch a targeted fix, verify locally, push, watch the new HEAD. Cap: 3 fix rounds per PR.
6. **Report only deltas.** Say what changed and what you did about it. A tick without a change produces no message. Then re-arm.

---

## Phase 4: Merge, Release, Deploy, Settle

### 1. Serialized, dependency-ordered merges

For PRs in the **same repository**, merge **one at a time**: CI and infrastructure fixes, then shared foundations, then independent features, then dependents and releases.

Immediately before each merge, on the **exact remote HEAD SHA**:

1. Acquire the merge lock: `epic-gate lease acquire repo-release --scope <owner>/<repo> --owner <owner>`, with `--epic` in epic mode. Holder means owner and epic together, so acquire, gate and release with the same pair. One lock covers both merging and releasing.
2. Run `epic-gate pre-merge --repo <owner>/<repo> --pr <n> --head <sha> --owner <owner>`, with `--epic` and `--issue` in epic mode, and `--allow-zero-ci` only when no workflow applies. It checks the remote HEAD, all checks, mergeability, the evidence section and the lease.
3. Confirm the review yourself: council passed within its cap, met a documented exemption in `HARNESS.md`, or was explicitly waived by the user. Without `--epic` the gate marks this check `skip`. In epic mode, a PR that `HARNESS.md` exempts from a council PASS (verified `sizing=tiny`, or a review `SKIPPED` as unavailable) cannot pass the gate's council check: acquire, gate and release without `--epic`, with an owner unique on the host such as `<epic-id>-coordinator`, and record a `note` event.
4. A proven `BLOCKED_EXTERNAL` cannot pass the gate's CI check. Then apply `make-ci-green`'s conditions, run the remaining checks by hand, and report that the gate did not pass and why.
5. Merge with the head-SHA lock: `pull_request_merge` where listed, else `gh pr merge <n> --squash --match-head-commit <sha>`.
6. Release the lock, on failure too.

Without `epic-gate`, use section 6 of the reference for the same checks and a local lock.

After each merge: file the PR's `## Backlog` entries per `backlog_tracker` in `PROVIDERS.md` (default `github`; `none` leaves them in the PR), deduplicated, `unwatch_pull_request`, and rebase only a PR that is now `BEHIND` or in conflict, when its turn comes. A moved HEAD needs fresh verification, green CI and then a fresh review.

### 2. Package release (when authorized)

Only when the user explicitly authorized a release. Otherwise stop before the release PR and the tag. Hold the merge lock from the release PR until step 3 is done, renew the lease on every tick, and release it on failure too.

1. Merge all target PRs, then the release PR. Respect `0.x` SemVer: `^0.10.0` matches `0.10.x`, not `0.11.0`.
2. Push the annotated tag and watch the release workflow until it succeeds.
3. Confirm that the registry serves the version **before** launching downstream upgrades.

### 3. Deployment and restarts (when authorized)

A merge from a worktree does **not** update the main checkout or a running service. Skip this step when the user said not to restart.

1. Check `git status --short` and the branch in the main checkout. Never overwrite uncommitted edits or discard an unmerged branch.
2. Pull the default branch with `--ff-only`, install, build, and run the project's deploy step.
3. Verify that the service is active and answers on its expected endpoint.

### 4. Final audit and cleanup

1. Re-scan all threads and all open PRs in every target repo for strays.
2. Verify every cell of the matrix.
3. Release your leases or locks, unwatch every PR, cancel the watchdog, and run `verify`'s runtime cleanup for what you started.
4. Settle completed child threads. Settle this thread only when the user asked for it.
5. Deliver one summary table: repo and PR, merge SHA, CI and review status, backlog issues, deploy health, thread links.

---

## Anti-Patterns

- **Hung-reviewer deadlock:** waiting more than 10 minutes on a dropped or rate-limited seat.
- **Zero-CI or conflict sleepwalk:** watching a PR that has no workflow or cannot merge.
- **Premature handback:** stopping at "PR opened" when the user asked for merged and deployed.
- **Worktree deploy illusion:** assuming that a merge updated the live service.
- **Registry race:** upgrading consumers before the registry serves the version.
- **Blind concurrency:** exhausting RAM or `/tmp`, or throttling an idle host.
- **Blind reruns:** rerunning red checks without reading the log.
- **Heartbeat spam:** reporting ticks in which nothing changed.
- **Fallback as bypass:** using the shell path because `epic-gate` said no.

## References

- [references/commands-and-templates.md](references/commands-and-templates.md): host probes, GitHub CLI and REST commands, runner queue cleanup, child prompt, deploy checklist, and the merge gate with its plain-shell fallback.
