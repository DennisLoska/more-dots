---
name: kaiba
description: Use when the user says "kaiba", "use Kaiba", "orchestrate an epic", "run an epic", "create an epic and swarm it", "curate an epic and work on it end-to-end", or "epic-orchestrate" (its former name), or launches a multi-workstream overhaul, refactor, redesign, or cross-repo initiative, or when oneshot Phase 0 sizes a request as epic. Coordinates a multi-PR epic end-to-end across parallel worktree threads - charter and baselines, discovery scouts, wave DAG, gated execution, council review, serialized merges, release, deploy, acceptance, and closeout with an executive summary.
---

# Kaiba

## Step 0: Harness Bootstrap

If `# Kaiba - Cybernetic SDLC Harness` (`HARNESS.md`) or the active provider profile (`PROVIDERS.md`) is not already loaded in this session, read `../_harness/HARNESS.md` and `../_harness/PROVIDERS.md` (or `../../HARNESS.md` and `../../PROVIDERS.md`) relative to this skill's directory before acting.

Coordinator playbook for planning, swarming, verifying, merging, deploying and closing a multi-PR epic. This file is the canonical home of the epic procedure. `oneshot` sizes a request and hands it over; `babysit` supplies the watchdog and host gating; `council`, `make-ci-green`, `land` and `verify` keep their own gates, which nothing here weakens.

**Standalone usability:** works when invoked directly, without a `oneshot` run. When `babysit` is not installed, apply the TTLs and boundaries of this file with the host's own timer. When `oneshot` is not installed, children use the individual harness roles, and tickets follow `issue_tracker:` in `PROVIDERS.md` (default `github` through `gh`).

**Model routing:** route by role only (`driver`, `scout`, `tester`, `patch`, `implementer`, `implementer-deep`, `designer`, `planner`, `reviewer-a`, `reviewer-b`, `reviewer-c`) through the active `PROVIDERS.md`. Never name a model in this skill, an issue or a template. A user's own model rule is copied verbatim into child prompts. Work outside council never goes above `high` effort; only council seats and rulings may use a configured `xhigh`.

## Core Laws

1. **Condition-based termination.** Do not hand back until every issue, PR, deploy and acceptance gate in the charter is verified, or a hard blocker or exhausted cap is reported with its evidence. Ending a turn to wait for events is not handing back.
2. **Coordinate, do not implement.** Implementation lives in isolated worktree child threads.
3. **Measure first.** Record baselines and a revert tag before Wave 0.
4. **Children own their method.** A child thread decides how to do its issue. The coordinator decides what, in which order, and when it merges.
5. **Max 2 PRs per child thread.** One PR is normal. The second opens only after the first has merged, because the epic record holds one PR and one council result per issue. A third is a new issue with a new child.
6. **No permission tokens.** Never issue, request, pass or check one. What a thread may do follows from the user's authorization in the charter, the capability preflight, and single-owner leases.
7. **Gates decide, prose does not.** Run the gate at every boundary below and act on its exit code. The two exceptions in Phase 4 are the only ones.
8. **Propagate user constraints verbatim** into every child prompt: model rules, round caps, scope rules, restart boundaries.
9. **Real acceptance.** Run evals, media checks and health checks against the deployed build. Never mock or weaken them.
10. **Zero emdash (U+2014)** in issues, PRs, commits, prompts and reports.

## `epic-gate`

`epic-gate` records the epic and enforces its boundaries. It writes the epic files that Kaiba mission control displays. Resolve it once, in this order: `command -v epic-gate`, then `../../bin/epic-gate` relative to this skill's directory. It is usually not on `PATH`, so use the absolute path in every call and pass it to every child.

Every command prints one JSON object. Act on the exit code:

| Exit | Meaning | Action |
| --- | --- | --- |
| 0 | Pass | Continue |
| 1 | Gate failed | Read `checks` and `errors`, fix the cause, run it again |
| 2 | Bad usage or schema | Correct the command or the document |
| 3 | Lease held or capacity full | Wait for the next tick; never take the lease by force |
| 5 | HEAD SHA mismatch | Verify and review the new HEAD first |
| 6 | External dependency unavailable | Retry on the next tick, then open a hazard |

**A failing gate is never a missing gate.** Use the plain-shell fallback only when the executable cannot be found. State which mode is active once, at the start.

**No GitHub parent issue** means no epic ID, since that needs the issue's number. When `epic-gate` is installed, still use its leases, `pre-council` and `pre-merge` without `--epic`, with an owner that is unique on the host, so that other sessions see the same merge lock. Only events, hazards, handoffs, workspaces, summary and closeout use the fallback.

**Plain-shell fallback:** keep the same boundaries and checks, using the commands in [references/templates.md](references/templates.md) section 7. Track progress in `oneshot-state.md` and the parent ticket. Never write `state.json`, `events.jsonl`, `hazards.jsonl` or a lease by hand: only `epic-gate` writes those files.

### Identifiers

- Epic ID: `<owner>-<repo>-<number>` of the parent issue, lowercase, such as `example-app-42`.
- Issue key: `<number>` in the parent repo, `<owner>-<repo>-<number>` in any other. `--issue`, `child:<issue-key>` and `issue:<issue-key>` use the same key.

### Boundary map

| Boundary | Call |
| --- | --- |
| Epic opens | `epic-gate event emit --kind epic.started` with every required `epic` field |
| Phase changes | `epic-gate event emit --kind epic.phase`, ending the old phase node and starting the new one |
| Scout, architect, wave, council, CI, release, deploy, acceptance | `epic-gate event emit` with the `.started` and `.finished` kind |
| Child starts, progresses, stalls, ends | `epic-gate event emit` with `child.launched`, `child.checkpoint`, `child.stalled`, `child.finished` |
| Risk appears or clears | `epic-gate hazard emit`, and again with `--resolve` |
| Child workspace opens or closes | `epic-gate tmp init`, `epic-gate tmp cleanup` |
| Shared resource used | `epic-gate lease acquire`, `epic-gate lease release` |
| Child asks for council | `epic-gate pre-council` |
| Child hands back | `epic-gate handoff write` |
| Coordinator merges | `epic-gate lease acquire repo-release`, then `epic-gate pre-merge` |
| Epic ends | `epic-gate lease reap`, `epic-gate summary publish`, `epic-gate closeout` |

`gate.*`, `lease.*`, `hazard.*`, `handoff.written`, `summary.published` and `epic.closed` are emitted by the commands themselves. Never emit them with `event emit`. Full command lines are in [references/templates.md](references/templates.md) section 7.

## Coordinator Contract

These five steps bind every epic, whether it comes from `oneshot` or was started directly. The phases below say how to carry them out.

1. **Initialize coordinator state, map, and decompose:** First run `mkdir -p "$(git rev-parse --git-dir)/info"` and initialize `$(git rev-parse --git-dir)/info/oneshot-state.md` with ALL canonical bootstrap keys: `run_id:`, `dispatch_adapter`, `primary_rungs`, `intake_track: epic`, `intake_reason: <reason>`, `risk_tier_requested`, `risk_tier` (explicitly resolved, default `T2`, never left missing), and the intake `risk_tier_audit:` receipt. When `oneshot` already wrote them, keep its values. Then map the affected codebase (dispatching `scout` whenever searching >1 file or 50+ lines) and decompose the request into bounded, mergeable child workstreams with explicit dependency order (independent parallel waves vs dependent follow-ups) and non-overlapping file/subsystem boundaries.
2. **Autonomous epic and child tickets & coordinator epic-plan approval gate:** Autonomously decide whether to create a parent epic ticket and child tickets using `## Issue Tracker Strategy` in `oneshot`. Create external tickets when the resolved tracker is not `none` and >=2 independent PRs/workstreams benefit from tracking; deduplicate against existing open issues first, reuse and link existing user-supplied tickets rather than duplicating, and honor repository `AGENTS.md` issue rules. When the resolved tracker is `none`, skip external ticket creation and track locally. Persist `epic_ticket: <ref|none>` and one `epic_child:` record per workstream in `oneshot-state.md`.
   - **Coordinator epic-plan approval gate (before Step 3):** In default (non-`auto-approve`) runs, present the decomposed child workstreams, dependency order, per-child sizing (`tiny`/`scoped`/`oneshot`), and planned/created parent epic and child tickets for explicit user approval before launching any Step 3 child thread (skip this approval wait under `auto-approve: true`).
3. **Isolated worktree child threads:** Launch one isolated worktree child thread per ready child ticket (respecting dependency order) and persist its `thread=<id>` in the matching `epic_child:` record:
   - With thread tools: launch top-level isolated worktree child threads via `t3_thread_launch` with `workspaceStrategy` (independent work from `remote/<default>` with `startFromOrigin: true`, or the local default branch when no remote exists; dependent work from its required local base; never shell-create worktrees or include checkout setup commands in child prompts). A child thread is a top-level thread, never a delegated subagent: `t3_thread_launch` and `t3_thread_interrupt` are never called on a subagent's `childThreadId`.
   - Without them: use the host's equivalent isolated worktree thread/session launcher (or isolated git worktree sessions).
   - **Coordinator-owned merging (mandatory):** Every child launch prompt (whether `tiny`, `scoped`, or `oneshot`) MUST mandate coordinator-owned merging: child threads leave their PR open in ready-to-merge state (verified, green CI when configured, and council-reviewed where required) and NEVER merge directly to the default branch.
   - **Gate & `auto-approve` propagation:** Once the user approves the coordinator epic plan at the end of Step 2 (or under `auto-approve: true`), propagate non-interactive child Gate 1/2 authorization into every child thread prompt. Every approved `sizing=oneshot` child prompt MUST carry the literal trigger line `auto-approve: true`, in interactive epics too: `shape`, `plan` and `land` check that literal, and without it the child stalls on a prompt nobody answers. Write the same line into approved `tiny` and `scoped` prompts, because those children may size up. Also pass the effective `risk_tier` and any `[confidential]` flag. The trigger covers the child's own gates only and never authorizes a merge or deployment, nor a release: keep child Gate 3 locked to Keep PR open and require each child to hand back the PR URL, head SHA, verification/council evidence, and any blockers to the coordinator.
4. **Child sizing and autonomy:** Do not force full `oneshot` onto every child ticket. Record a starting size for each child ticket before launch (every child leaves its PR open for coordinator-owned merging):
   - **`tiny` / mechanical child** (1-2 files, non-critical): direct `patch` / direct implement -> `verify` -> PR (kept open).
   - **`scoped` / small child** (well-defined single-module change with clear acceptance criteria): lightweight direct implement (with TDD for behavior changes) -> `verify` -> PR + CI -> Council review, skipping redundant per-child `shape`/`plan` (PR kept open).
   - **`oneshot` / meaty, complex or high-risk (`T3`) child:** assign full `oneshot` for complex, meaty, or high-risk (`T3`) work (at the appropriate risk tier) inside that child's isolated worktree thread, with child gate propagation active and Gate 3 forced to Keep PR open.
   - **The child decides.** After reading the issue and the code, the child chooses between full `oneshot` and individual `HARNESS.md` roles (`scout`, `tester`, `patch`, `implementer`, `implementer-deep`, `reviewer-a`, `reviewer-b`, `reviewer-c`). It may always size up. It may size down only outside `T3` critical surfaces. It reports the change in a checkpoint, and the coordinator updates `sizing=`.
   - **Fixed for every size:** TDD for behavior changes, `verify`, the council its size and tier require, evidence on the exact HEAD, and the cap of 2 PRs. A child never opens an epic of its own: when an issue needs more than 2 PRs, it hands back a proposed split.
5. **Track, gate merges, and finish:** Track child progress in `oneshot-state.md` (`epic_child: <id> ticket=<ref|local> thread=<id|none> sizing=<tiny|scoped|oneshot> status=<pending|running|pr-open|merged|blocked> pr=<url|none>`). Enforce the PR lifecycle for coordinator-managed, taken-over, rebased, or pushed child PRs where the host offers these tools: call `link_pull_request` / `link_pull_requests` with full PR URLs whenever taking over or pushing child PRs, and call `unwatch_pull_request` for any coordinator-watched child PRs before handback, stopping, or asking Gate 3. Cancel the watchdog at the same points. Gate coordinator serialized merges to the default branch and any post-merge deployment/rollout/install steps on explicit user merge authorization (Gate 3 confirmation from the user, or an explicit user instruction in the initial request authorizing autonomous merge/deploy). Merge, release and deploy are separate authorizations: permission to merge never covers a release PR, a version tag, a publish or a deployment:
   - **`auto-approve: true` without explicit merge/deploy authorization:** Keep all ready child PRs open (just like standard `oneshot` Phase 7 / `land` Part 2), report their PR URLs, dependency merge order, and verification/council evidence, call `unwatch_pull_request` for any coordinator-watched child PRs, run `verify`'s final runtime cleanup gate, and remove `oneshot-state.md` and the reconciled `$(git rev-parse --git-dir)/info/runtime-resources/<run-id>/` directory (preserving any blocked or explicitly retained handle records, and keeping state if cleanup is blocked) as a completed run rather than merging or deploying automatically.
   - **Interactive (non-`auto-approve`) run awaiting Gate 3 confirmation:** Call `unwatch_pull_request` for any coordinator-watched child PRs, present the ready child PRs, dependency merge order, verification/council evidence, and Gate 3 merge options to the user, and wait for user merge instruction. **Preserve `oneshot-state.md`** and run handle records (do NOT delete state while awaiting Gate 3 confirmation). Only remove `oneshot-state.md` and the reconciled `$(git rev-parse --git-dir)/info/runtime-resources/<run-id>/` directory after verified final cleanup once the user either chooses Keep PRs open or completes the authorized merge flow.
   - **When merge IS authorized:** Execute serialized dependency-ordered merges one PR at a time (unblocking dependent waves as prerequisites land), verifying for each child PR: same-HEAD evidence, green CI when configured, and its required Council verdict or verified non-critical `sizing=tiny` exemption; before merging the next, rebase or update only the child PR whose turn it is, and only when it conflicts, is `BEHIND`, or depends on what landed (re-linking via `link_pull_request` / `link_pull_requests` after taking over or pushing updated child PRs). Immediately after each child PR merges, run `land` Part 4 backlog filing for any `## Backlog` entries in that child PR body via `backlog_tracker` (honoring deduplication against open issues and repo `AGENTS.md` backlog rules) so deferred council findings from `scoped` and `oneshot` child PRs are never left stranded unfiled in merged PR bodies. Once the full wave has landed on the default branch, fetch/pull default, run final integrated verification (tests, build, and checks on the merged default branch), execute any authorized release/deployment/rollout/install step, update and close the parent epic ticket (if created), call `unwatch_pull_request` for any coordinator-watched child PRs, run `verify`'s final runtime cleanup gate, remove `oneshot-state.md` and the reconciled `$(git rev-parse --git-dir)/info/runtime-resources/<run-id>/` directory (preserving any blocked or explicitly retained handle records, and keeping state if cleanup is blocked), and report the epic summary.

## Turn and Watchdog Discipline

**Each tick:** read `state.json` and `hazards.jsonl` in `<git-common-dir>/info/epics/<epic-id>/`, compare them with the last `seq` you reported, then check thread liveness, PR checks and host telemetry.

- **Report only deltas.** A tick in which nothing changed produces no message and no event.
- **Files are the record.** After a compaction or restart, rebuild the picture from `state.json`, `hazards.jsonl`, `handoffs/` and `oneshot-state.md`, never from memory. For each hazard the last line with its `hazard_id` wins.
- **End the turn cleanly at every wave boundary.** Events from children queue while a coordinator turn runs and are delivered only when it ends. After launching a wave, after merging one, and whenever only waiting remains: arm the watchdog, then end the turn. Never hold a turn open with `sleep` or a polling loop.
- **One coordinator.** Only the coordinator merges, releases, deploys and changes the wave plan.

### Child lifetime TTLs

| Limit | Trigger | Action |
| --- | --- | --- |
| Boot warning, 45s | The thread has not started | Note it and look again on the next tick. Do not relaunch yet |
| Boot stall, 3m | Still not started | Recover: stop that run, relaunch the issue once, record the new thread |
| Zero progress, 10m | No new activity, commit, or running check | Emit `child.stalled`, inspect, then steer, cancel the stuck delegate, or relaunch from the last pushed commit |
| Soft checkpoint | Before a child opens its 2nd PR | When handing back the first PR, the child emits `child.checkpoint` with the reason and remaining scope. After the first PR has merged it continues, unless the coordinator objected. If merging is not authorized, there is no second PR: the rest is handed back as a new issue |
| Hard cap | A 3rd PR would be needed | `handoff write` rejects it. File the rest as a new issue |

- A long build, test run or CI job that is still producing output is progress.
- A second boot stall of the same issue opens a hazard instead of a third launch.
- Before a relaunch, confirm that the old run has stopped, so that two threads never share an issue.
- Subagents that a child delegates to follow the Dispatch Adapter's own liveness rule in `HARNESS.md`.

## Phase 0: Charter and Preflight

1. **Lock the charter** from the request: goal and measurable exit criteria, parity invariants, council round cap (default 3), whether children may add issues to the epic or must defer them, and exactly what the user authorized: merge, release, deploy, restarts.
2. **Capability preflight.** Prove each capability the charter needs before any thread depends on it:
   - `gh auth status` and `gh repo view <owner>/<repo> --json viewerPermission` for every repo.
   - `git push --dry-run origin HEAD:refs/heads/epic-preflight-<slug>`, which creates nothing.
   - The project's deploy command in its dry-run or status mode, when deployment is authorized.
   - Runtimes, databases and devices that verification needs, and `epic-gate lease list`.

   A missing capability is a blocker to report now or a scope cut to record in the charter. It is never something a child discovers in Wave 2.

   **Kaiba liveness.** Kaiba mission control, the web app that shows epics live, is optional, so this check never blocks the epic. Run it once:

   ```bash
   curl -sf --max-time 2 "http://127.0.0.1:${KAIBA_PORT:-3030}/api/health" >/dev/null 2>&1
   ```

   - **Running:** give the user the live URL, `http://127.0.0.1:${KAIBA_PORT:-3030}` with the port filled in, so they can watch the epic.
   - **Not running, interactive:** ask the user whether to start it now or to continue headless. Start it only after a yes: `systemctl --user start kaiba.service` when that user unit is installed, otherwise `bun run start` (after `bun install && bun run build`) or `scripts/deploy-local.sh` from `kaiba/` in a checkout of the harness repository. Without Tailscale, that script needs `KAIBA_TAILNET_HOST= KAIBA_TAILNET_IP=` in front of it. Then check again.
   - **Not running, `auto-approve: true`:** start it only when the user authorized local service starts. Otherwise note once that Kaiba mission control is offline and continue.

   Headless loses nothing while `epic-gate` is installed: it still records the full history on disk, and mission control can replay it later.
3. **Check for siblings.** Scan active threads and `gh pr list --state open` on every target repo for work that overlaps.
4. **Safety tag and baselines.** On a large change, and when pushing is authorized, push an annotated `pre-<epic-slug>-<date>` tag on the default branch. Record exact starting numbers: LOC, test count and runtime, CI time, eval scores.
5. **Open the epic.** When the resolved tracker is `github`, find or file the parent issue first, because its number is part of the epic ID. With any other tracker, file nothing on GitHub and follow the rule for no GitHub parent issue above. Then emit `epic.started`, and `epic.phase` as each phase begins.

## Phase 1: Discovery

Dispatch 4-6 read-only `scout` seats in parallel over separate domains, using the prompt in [references/templates.md](references/templates.md) section 1. Typical slices: core and shared code, user interface, security and tenancy, tests and CI, scripts and dependencies, domain engine or consumers. Drop slices that do not apply.

Each scout returns `path:line` findings ranked by severity, measured numbers, proposed non-overlapping slices, and parity risks. Record each with `scout.started` and `scout.finished`.

## Phase 2: Blueprint

Give the reports to the `planner` role (section 2 of the templates; the driver drafts when no `planner` is configured) and produce:

1. **Non-overlapping workstreams** with explicit owned paths. Two issues in one wave never own the same file.
2. **A wave DAG:** Wave 0 for foundations such as contracts, schema and CI; Wave 1 for independent work; Wave 2 and later for dependents, integration and rollout.
3. **Issues:** deduplicate against open issues, complete the parent body and file the children (sections 3 and 4 of the templates).
4. **Nodes and edges:** emit `architect.finished` with one `issue` node per child (`type`, `label`, `status: pending`, `wave`, `repo`, `url`, `owned_paths`) and the `depends_on` edges. An edge points from the prerequisite to the issue that needs it: `issue:43->issue:44` means that 44 waits for 43.

Then pass the approval gate of Coordinator Contract Step 2.

## Phase 3: Wave Execution

1. **Gate on the host.** Apply `babysit`'s Green, Amber and Red tiers before every launch. Run `epic-gate lease list` to see what other epics hold.
2. **Emit `wave.started`,** launch each ready issue with the prompt contract of [references/templates.md](references/templates.md) section 4, and emit `child.launched` with its thread URL.
3. **End the turn.**

Each child, in its own worktree:

1. Opens its workspace with `epic-gate tmp init` and exports the printed path as `TMPDIR`. A refusal stops it.
2. Takes a lease before using a shared resource, and releases it right after. Classes: `emulators`, `heavy-tmp-db`, `gpu-lmstudio`, `repo-release` and `repo-migration`. The last two need `--scope <owner>/<repo>`. Acquiring again as the same holder renews the lease, which expires after 30 minutes by default.
3. Verifies, commits, and opens the PR with a `## Verification evidence` section and a `## Backlog` section. Emits `pr.opened` with the complete `pr` object, then gets CI green. Council comes after CI, because a CI fix moves HEAD and voids a review.
4. Runs `epic-gate pre-council` on the exact pushed SHA before any reviewer is dispatched.
5. Emits `council.started` with `"verdict":null`, which clears the verdict of an earlier round, then `council.finished` with verdict and seats. Without that null, an old PASS would stand next to the new SHA.
6. Stops its processes, releases its leases, and writes its handoff with `epic-gate handoff write`.
7. Only then runs `epic-gate tmp cleanup` for its issue, because the handoff input may live there, and emits `child.finished`.

**A moved HEAD voids the evidence.** For any push after the PR is open, including a rebase, the child repeats the whole sequence in this order: `tmp init` if the workspace is gone, verify, push, emit the new `pr.head_sha` in a `child.checkpoint`, CI green, `pre-council`, a fresh council round, a new handoff, `tmp cleanup`.

**A second PR** starts the sequence again on a fresh branch from the updated default branch. The child announces it with `child.checkpoint` when it hands back the first. Its `pr.opened` carries null for `council`, `ci` and `merge_sha`, which clears the evidence of the first PR, and its handoff lists both PRs.

## Phase 4: Watch, Merge, Advance

Follow `babysit` for the loop. When every gate for a PR is met and merging is authorized:

1. Read the child's handoff. Status `blocked` or `interrupted` is work for the coordinator, not a reason to wait.
2. Acquire `repo-release` for that repo as `coordinator`. Exit 3 means that another merge or release is running.
3. Run `epic-gate pre-merge` on the exact head SHA. Pass `--allow-zero-ci` only for a repo without an applicable workflow; the gate verifies that claim.
4. Merge with `--squash --match-head-commit <sha>` and emit `pr.merged` with the merge SHA. When the child announced a second PR in a checkpoint, set the node to `running` instead of `merged`, so that closeout cannot pass before that PR lands.
5. Release `repo-release`, on failure too.
6. File the backlog.
7. Before the next merge in that repo, rebase the PR whose turn it is only when it conflicts, is `BEHIND`, or depends on what just landed. Leave the others alone: every rebase costs a fresh council round, and the round cap still applies. When the cap is used up, stop on that PR and report it.

**Exception 1, no council PASS by rule:** a verified `sizing=tiny` child, or a review recorded as `SKIPPED` with `mode=unavailable`, cannot pass the council check of `pre-merge --epic`. For these alone, acquire, gate and release without `--epic`, with an owner that is unique on the host (`<epic-id>-coordinator`), check the `HARNESS.md` conditions for that exemption yourself, and emit a `note` that names the exemption and SHA. Never use this path for a FAIL or a missing review.

**Exception 2, CI blocked from outside:** when CI is the only failing check of `pre-merge` and `make-ci-green` has proven `BLOCKED_EXTERNAL` on this SHA with its local equivalents, keep the lease, merge with the head lock, and emit a `note` with the gate result and the evidence.

When a wave has landed: emit `wave.finished`, run the integrated checks on the merged default branch, settle finished threads, launch the next wave, and end the turn.

**Scope changes:** when the charter allows it, a critical defect becomes a new linked issue with its own node in a later wave. Everything else goes to the backlog.

## Phase 5: Release and Rollout (when authorized)

Only when the user explicitly authorized a release. Otherwise stop before the release PR and the tag, and list the release as open work.

1. Merge and verify all upstream PRs. Acquire `repo-release`, emit `release.started`, and acquire again on every tick to renew: an expired lease can be reaped in the middle of a release.
2. Merge the release PR, push the annotated tag, and watch the release workflow until it succeeds.
3. Confirm that the registry serves the new version, emit `release.finished`, and release `repo-release`, on failure too. Only then launch downstream upgrades.
4. Run downstream upgrades as another gated wave, one child per repo.

## Phase 6: Deploy and Acceptance (when authorized)

1. A merge does not update a main checkout or a running service. Check `git status --short` and the branch first and never overwrite uncommitted work. Then pull with `--ff-only`, migrate under a `repo-migration` lease, build, and restart only what the user authorized.
2. Verify that each service is active and answers on its endpoint. Emit `deploy.finished` only with that evidence.
3. Run the charter's acceptance gate against the live build. On a miss: analyze the failure, fix it through a new child PR, redeploy and run it again. Emit `acceptance.finished` with the real counts.

## Phase 7: Closeout

**When PRs stay open** because merging was not authorized, none of the steps below apply. Finish through Coordinator Contract Step 5 instead: cancel the watchdog, release the epic's leases, run `epic-gate tmp cleanup --epic <epic-id>`, comment the open PRs and their merge order on the parent ticket, and leave the ticket open, the issue nodes `waiting` and the epic `active`. Closeout runs after the PRs have been merged.

1. **Audit:** no unmerged child, no stray open PR in any touched repo, and a handoff for every issue that was not skipped.
2. **Release everything:** the epic's leases, then `epic-gate lease reap` and `epic-gate tmp cleanup --epic <epic-id>`. Report whatever cleanup kept, and why.
3. **Settle the record:** resolve critical hazards with evidence and give every node, phase nodes included, a terminal status.
4. **Showcase:** build the visual executive summary of [references/templates.md](references/templates.md) section 6, check it with `html_preview`, and save it as a light and a dark image for the summary's assets.
5. **Publish** `executive-summary.json` (section 5) with `epic-gate summary publish`. Use only verified numbers. A section without data is an empty array.
6. **Close** with `epic-gate closeout --epic <epic-id>`. Fix what it names. Never close the parent ticket over a failing closeout.
7. **Finish:** comment on and close the parent ticket, unwatch PRs, cancel the watchdog, settle child threads, remove run state per Coordinator Contract Step 5, then deliver the text summary and display the showcase with `html_render`.

## References

- [references/templates.md](references/templates.md): scout, architect, issue and child prompts, executive summary, visual showcase, and `epic-gate` commands with their plain-shell fallbacks.
