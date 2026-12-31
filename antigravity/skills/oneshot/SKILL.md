---
name: oneshot
description: Use when user says "oneshot", "use oneshot", "use the oneshot harness", or requests end-to-end autonomous implementation of a feature, bugfix, or ticket. Runs the entire SDLC pipeline autonomously. NOT for single-step tasks, questions, or tasks needing human judgment per step.
---

# Oneshot Pipeline

**Operational terminal boundary:** For `scout`, `tester`, `patch`, `implementer` and `implementer-deep`, explicit last-resort is terminal: ineligibility or routing failure stops the original role with `budget stop: <role>`, without terminal same-model alternates, sibling hand-off, wildcard or explicit backups. Primary/fallback retain same-model alternates; transient retries once. Task failures retain fix/debug caps, never budget failures. Roles without explicit last-resort retain legacy sibling/backup routing; review/design/planner are unchanged. Every alternate, backup and hand-off instruction below is subject to this boundary.

**Context-scoped effort ceiling:** Non-council work, including driver sessions, defaults, advisory/design work, task-reviewer, fixing and testing, must never request or inherit effort above `high`. Only runtime council reviewer-a/b/c seats and fresh captain rulings may use profile-configured `xhigh`; council is the only skill permitting above high, with maximum `xhigh`. `max`, `ultra`, `ultrathink`, `ultracode`, and equivalent higher levels are forbidden everywhere. Verify provider capabilities before dispatch; use explicit provider-native options from `PROVIDERS.md`. Models without `xhigh` support use explicit `high` in council. Unknown/unsafe defaults require an explicit safe option or an unreachable rung; non-council defaults must be verified at most `high`. Shared reviewer contracts do not grant task reviews the council exception. Invoking a skill never changes the driver session or its ceiling.

Autonomous end-to-end SDLC: task -> spec -> plan -> implementation -> verification -> PR -> CI watch -> council consensus (with review captain) -> land (plus backlog tickets).

**Core principle:** Full autonomy once started. No pauses between phases. User consulted only at design approval (Gate 1), plan approval (Gate 2), and the final branch decision (Gate 3).

**Auto-approve bypass:** If the initial task description explicitly asks for it ("auto-approve", "skip all approvals", "no approval gates", "full autonomy no questions"), skip all 3 gates. Shape writes `auto-approve: true` plus the quoted trigger phrase on the same header line of the spec BEFORE committing it; oneshot verifies that header line is present and never edits the spec after shape commits it. User instruction at start overrides default gates. Later turns never override it.

**Auto-approve propagation:** when `auto-approve: true` is recorded, the flag travels into the shape and plan dispatch prompts, and those skills must suppress their own approval waits.

**Announce at start:** "Oneshot pipeline starting for: [task description]"

**Visibility:** The whole pipeline runs in the main session. Announce every phase transition. Stream every subagent result back into main as it returns.

**Context hygiene:** Main orchestrates. Main never writes implementation code inline. Per-task and per-round work is dispatched to fresh subagents through the AGENTS.md Dispatch Adapter, except that accepted council findings may continue the authoring implementation thread when eligible under council Fixer continuity. Per-task review fixes, CI fixes, reviewers and captain rulings always use fresh dispatches. Never delegate a whole phase or the whole pipeline to one subagent.

**Model routing:** Skills never hardcode models. Role rows, optional `## Quota pools`, and optional `## Backup ladder` live in the active provider profile (`PROVIDERS.md`); the `HARNESS.md` (`AGENTS.md`) Routing Rules (quota pools & ledger `<dest>/state/quota-ledger.tsv`, failure classes, soft cap & reserve, same-model alternate, balanced seat fallback, single-provider review, context-scoped effort ceiling, backup ladder walk, and budget stop & resume) and Dispatch Adapter govern how a role becomes a running subagent. On a usage-limit or 429-style provider error (`exhausted`, written to the quota ledger), an `unreachable` rung, a failed `transient` retry, or a soft-cap reserved pool, stop at the operational terminal boundary; otherwise re-dispatch the same role on the next eligible rung (same-model alternate first, then its ladder, sibling implementation hand-off, and `## Backup ladder`), announce it (`backup: <role> -> <provider>/<model>` on backup rungs), or stop with `budget stop: <role>` when no eligible non-review rung remains; unavailable review roles record attempted/skipped members and proceed with green verification. Routing-file note: the installed copy of the harness rules is `HARNESS.md`; `<dest>/AGENTS.md` is the user's own file and is never overwritten.

**Closed review eligibility:** Apply the active profile's review allowlist to task reviews, council seats, captain rulings, backups, and single-provider recovery. Never introduce an excluded model to fill a seat. Self-review is allowed. Unavailable reviewers are skipped after configured fallback attempts; available results and green verification remain required.

## Step 0: Routing Bootstrap

<HARD-GATE>
Before entering Phase 1 or spawning ANY subagent, complete all three bootstrap checks:
1. **Load `HARNESS.md` and `PROVIDERS.md` into context:** Verify that `# Kaiba - Cybernetic SDLC Harness` (`HARNESS.md`) AND the active provider profile routing table (`PROVIDERS.md`) are BOTH already loaded verbatim in this session. If either is missing, read `../_harness/HARNESS.md` and `../_harness/PROVIDERS.md` (or `../../HARNESS.md` and `../../PROVIDERS.md`) relative to this skill's directory NOW before taking any other action (quota ledger read/updated via shell at `../../state/quota-ledger.tsv`).
2. **Select the `HARNESS.md` Dispatch Adapter path (including lazy MCP servers):** Inspect both eager tools and any lazy-loaded MCP server schemas in your environment before choosing a subagent tool. Run the one-time session capability check required by `HARNESS.md` `## Dispatch Adapter` Path 1 when cross-provider orchestration tools are present (reading their lazy MCP schema files first when needed), and NEVER fall back to native same-session subagent tools while Path 1 orchestration tools are available. Hold the active Dispatch Adapter path and resolved primary rungs in session memory until Phase 1 step 1 activates the feature branch or worktree.
3. **Forbid same-model inheritance:** Every subagent (`scout`, `tester`, `implementer`, `implementer-deep`, `patch`, `task-reviewer`, `designer`, `planner`, `design`, `reviewer-a`, `reviewer-b`, `reviewer-c`, captain ruling) MUST resolve its exact `<provider>/<model> (<effort>)` rung from `PROVIDERS.md` per `HARNESS.md` `## Dispatch Adapter`: seat dispatches (`scout`, `tester`, `implementer`, `implementer-deep`, `patch`, `reviewer-*`) carry `Role contract:` + `Rung:` (or `Rung:` only on autoloaded pinned seats), while `task-reviewer`, `designer`, `planner` and `design` carry `Rung:` only (no `Role contract:`, as they have no agent file). Spawning native `inherit`/same-model subagents across roles when `PROVIDERS.md` routes those roles to distinct providers or models is a hard protocol violation.
</HARD-GATE>

## Phase 0: INTAKE SIZING & ROUTING

Before entering Phase 1, autonomously classify the request into one of three tracks:

- **`tiny`:** 1-2 files, isolated config tweak, icon/asset copy, typo/copy fix, or trivial rename with no new architectural surface. Fast-track out of full `oneshot` (skipping the full `shape` spec doc, `plan` doc, multi-wave dispatch, and multi-round council ceremony) into a lightweight direct path on a feature branch: delegated edit (`patch` for 1-2 file mechanical/config/copy/rename edits needing no test run, or `tester` TDD red + `implementer` when behavior/tests apply) -> `verify` (deterministic checks and runtime cleanup) -> push/PR/CI (when configured) -> merge/land.
- **`single-pr`:** cohesive feature, bugfix, or refactor landing in one PR -> run the standard single-PR `oneshot` Phases 1 -> 7 with Risk Tiers (`T1`/`T2`/`T3`).
- **`epic`:** multi-surface or large task spanning >1 independent subsystem, a cross-app/cross-package migration, or multi-PR scope -> enter `## Epic Mode`.

**Critical-surface guard & monotonic upgrade:** Any task touching a `T3` critical risk surface (authentication/authorization/permissions, secrets/credentials, payments/billing, irreversible migrations, or public release/high-impact boundaries) cannot fast-track as `tiny`; route it to `single-pr` at `T3` (or `epic` when multi-PR). Respect explicit higher-rigor user overrides and never downgrade critical surfaces to `tiny`. Intake routing is monotonic: if a `tiny` task grows beyond 2 files, reveals unexpected complexity, or crosses a critical surface mid-flight, upgrade immediately to `single-pr` (and escalate effective `risk_tier` to `T3` if a critical surface is touched).

Announce the selected track at start (`Intake sizing: <tiny|single-pr|epic> - <reason>`). For `single-pr`, Phase 1 step 1 initializes `oneshot-state.md` and records `intake_track:` and `intake_reason:`. Because `tiny` and `epic` bypass Phase 1 step 1 and Phase 7 step 4, both tracks MUST explicitly run the same state lifecycle:
- **State bootstrap (`tiny` / `epic`):** After activating the feature branch/worktree for `tiny` (or initializing coordinator state for `epic`), run `mkdir -p "$(git rev-parse --git-dir)/info"` and initialize `$(git rev-parse --git-dir)/info/oneshot-state.md` with ALL canonical bootstrap keys: `run_id:`, `dispatch_adapter`, `primary_rungs`, `intake_track: <tiny|epic>`, `intake_reason: <reason>`, `risk_tier_requested`, `risk_tier` (explicitly resolved per `## Risk Tiers`, never left missing), and the intake `risk_tier_audit:` receipt. Pass `Runtime handle path:` (using the persisted `run_id:`) in any resource-producing `verify`/`tester`/fixer brief. Before `land` on `tiny`, also record a same-HEAD diff `risk_tier_audit:` receipt with `head=<sha>` and `result=ok` so the verified non-critical `tiny` council exemption in `land` and `HARNESS.md` (`AGENTS.md`) is satisfied.
- **Completion cleanup (`tiny` / `epic`):** Upon verified final cleanup at completion (matching Phase 7 step 4), remove `oneshot-state.md` and the reconciled `$(git rev-parse --git-dir)/info/runtime-resources/<run-id>/` directory (preserving any blocked or explicitly retained handle records, and keeping state if cleanup is blocked or while awaiting Gate 3 confirmation or an authorized async wait).

## Pipeline Overview

```dot
digraph oneshot {
    rankdir=TB;
    node [shape=box, style=rounded];

    phase0 [label="0 INTAKE SIZING\ntiny | single-pr | epic"];
    tiny [label="TINY FAST-TRACK\nfeature branch -> patch/implementer\n-> verify -> PR/CI -> land"];
    epic [label="EPIC MODE\ncoordinator -> worktree child threads\n-> serialized merges -> final verify"];
    shape [label="1 SHAPE\nshape skill"];
    plan [label="2 PLAN\nplan skill"];
    dispatch [label="3 DISPATCH\ndispatch skill + tdd"];
    verify [label="4 VERIFY\nverify skill"];
    pr [label="5 LAND attempt\nland skill: push + file PR"];
    ci [label="6.5 MAKE-CI-GREEN"];
    council [label="6 COUNCIL\nRisk-tier seating and rounds"];
    ruling [label="6 CAPTAIN RULING\naccept | defer | reject"];
    finish [label="7 FINISH\nland skill gate 3\n+ backlog tickets"];
    stop [label="STOP: user"];
    debug [label="debug skill"];

    phase0 -> tiny [label="tiny (non-critical)"];
    phase0 -> shape [label="single-pr"];
    phase0 -> epic [label="epic"];
    shape -> plan -> dispatch -> verify -> pr -> ci -> council;
    council -> finish [label="tier-appropriate PASS"];
    council -> ruling [label="tier-blocking findings or FAIL"];
    ruling -> finish [label="nominal | degraded | captain PASS + green"];
    ruling -> council [label="eligible review FAIL -> escalate if needed -> fix -> re-review"];
    ruling -> stop [label="unavailable required ruling or round 3 FAIL"];
    council -> debug [label="verification-only FAIL before round 3"];
    dispatch -> debug [label="task broken"];
}
```

Phase 0 routes requests to the `tiny` fast-track, standard `single-pr` Phases 1 -> 7, or `## Epic Mode`. For `single-pr`, run phases sequentially 1 -> 7 in the main session. No skipping. Validate the prior phase artifact exists before entering the next phase. When a step says to invoke a skill via the `skill` tool and the current host has no `skill` tool, read `../<skill>/SKILL.md` relative to this skill's directory instead.

---

## Epic Mode

When Phase 0 classifies a task as `epic`, the main `oneshot` thread becomes the coordinator. The full procedure lives in the `kaiba` skill, not here.

1. **Size and record:** Announce the track and complete the Phase 0 state bootstrap for `epic`. A child thread that runs `oneshot` for an epic issue never enters Epic Mode: when its issue outgrows 2 PRs, it hands a proposed split back to its coordinator.
2. **Delegate:** Look for `../kaiba/SKILL.md` relative to this skill's directory. When it exists, read it and follow it to the end, starting with its `## Coordinator Contract`. Hand over the user's request and constraints verbatim, `risk_tier_requested`, `risk_tier`, `auto-approve` (when active), any explicit merge, release or deploy authorization, `[confidential]`, and existing tickets. Keep the same `oneshot-state.md` and `run_id:`. Do not run Phases 1-7 or the fallback below for the epic itself.
3. **Transport:** In T3 Code, child threads are top-level worktree threads from `t3_thread_launch` with `workspaceStrategy`. They remain distinct from `delegate_task` (`childThreadId` rules still forbid calling `create_threads`, `t3_thread_launch`, or `t3_thread_interrupt` on a `delegate_task` `childThreadId`).

### Standalone fallback

Only when `kaiba` is not installed. Announce `kaiba not installed: using the built-in fallback`, then:

1. **Decompose** into bounded child workstreams with non-overlapping files and explicit dependency order, and file or reuse tickets per `## Issue Tracker Strategy`. Persist `epic_ticket:` and one `epic_child:` record per workstream, with its `thread=<id>` once launched.
2. **Approval gate:** without `auto-approve: true`, present the workstreams, dependency order, sizing (`tiny`/`scoped`/`oneshot`) and tickets, and wait for explicit user approval before launching any child thread.
3. **Launch** one isolated worktree child thread per ready ticket, max 2 PRs per child, the second only after the first has merged. Do not force full `oneshot` onto every child: `tiny` uses `patch` -> `verify` -> PR; `scoped` uses direct implementation with TDD -> `verify` -> PR + CI -> Council; `oneshot` is for complex or `T3` work, and `T3` is never sized down.
4. **Propagate gates:** after approval (or under `auto-approve: true`), authorize child Gate 1/2 in every child prompt, and write the literal trigger line `auto-approve: true` into every approved `sizing=oneshot` child prompt, in interactive epics too (and into `tiny` and `scoped` prompts, since those children may size up). Also pass the effective `risk_tier` and any `[confidential]` flag. The trigger covers the child's own gates only and never authorizes a merge or deployment, nor a release: child Gate 3 stays locked to Keep PR open. Children never merge directly to the default branch and hand back the PR URL, head SHA, verification/council evidence, and blockers.
5. **Merge only with explicit user merge authorization** (Gate 3 confirmation, or an instruction in the initial request). `auto-approve: true` alone keeps all child PRs open. When authorized, the coordinator merges one PR at a time in dependency order on same-HEAD evidence (green CI when configured, required council verdict or verified `sizing=tiny` exemption), runs `land` Part 4 backlog filing after each merge, rebases only the PR whose turn is next, and only when it conflicts, is `BEHIND`, or depends on what landed (a moved HEAD needs fresh verification, green CI and then a fresh review), and runs final integrated verification on the merged default branch. Release, deployment, rollout and install steps each need their own explicit user authorization.
6. **PR lifecycle:** where available, call `link_pull_request` / `link_pull_requests` with full URLs for child PRs you take over or push, and `unwatch_pull_request` before handback, stopping, or asking Gate 3.
7. **Finish:** update the parent epic ticket, and close it only once every child PR has merged. Then run the Phase 0 completion cleanup for `epic`. Preserve `oneshot-state.md` while awaiting Gate 3 confirmation.

---

## Issue Tracker Strategy

Epic Mode and `kaiba` use a lightweight, provider-agnostic strategy pattern configured by `issue_tracker:` (falling back to `backlog_tracker:`, default `github`) under `## Project management` in `PROVIDERS.md` (bound via `install.sh --pm <auto|github|linear|jira|none>`). Honor repository `AGENTS.md` issue rules when present. Strictly no custom MCP server, API client, or SDK connector code is introduced.

- **`github` (GitHub Issues):** Use the GitHub CLI (`gh issue list`, `gh issue create`, `gh issue edit`, `gh issue close`) to deduplicate, create, link, and close epic and child issues.
- **`linear` (Linear):** Use the harness-exposed Linear MCP server (or Linear CLI if available) to create, link, and update epic/project issues and child tickets.
- **`jira` (Jira / Atlassian):** Use the harness-exposed Jira/Atlassian MCP server (or Jira CLI if available) to create, link, and transition epic and child issues.
- **`auto`:** Select the first available strategy in order: `github` (authenticated `gh` with repo issues enabled) -> `linear` (Linear MCP/CLI) -> `jira` (Jira/Atlassian MCP/CLI) -> `none`.
- **`none`:** Skip external issue creation and track epic progress and child links locally in `oneshot-state.md` and PR bodies.
- **Other trackers:** Any other configured tracker uses its provider CLI or MCP server exposed by the harness, falling back to local tracking if unavailable.

---

## Risk Tiers

Risk Tiers adjust ceremony, not safety gates. Every tier runs the full pipeline with feature-branch discipline, delegated implementation, TDD for behavior changes, profile routing, effort ceilings, deterministic verification, same-HEAD merge evidence and runtime cleanup.

### Selection

| Tier | Aliases | Intended work |
| --- | --- | --- |
| `T1` (fast) | fast, tier 1, tier 1 risk level | Internal dashboards, personal tools, config/CI rollouts, UI polish, test harnesses |
| `T2` (standard, default) | standard, tier 2, tier 2 risk level | Ordinary features, integrations, moderate refactoring |
| `T3` (critical) | critical, tier 3, tier 3 risk level | Auth, secrets, financial execution, irreversible migrations, public releases, high-risk architecture |

For a new run, default to `T2` when no tier is specified. Normalize explicit tier selections case-insensitively. Interpret tier words only when they qualify the `oneshot` execution mode: `oneshot T1`, `oneshot fast`, `use oneshot with tier 1 risk level`, `oneshot standard`, `oneshot tier 3 / critical`. Feature phrases such as `fast checkout` and `standard export format` never select or override a tier. For conflicting mode selections, choose the higher tier and record the resolution.

Persist the requested and effective tiers before Phase 1 chooses draft delegation. Standalone skills honor the persisted `risk_tier` inside an active run; otherwise retain legacy `T3` behavior. Resolve legacy active state without tier keys to `T3`, not the new-run default. On resume never downgrade; an explicit higher tier may raise the effective tier.

### Automatic escalation

Classify the actual intended behavior or diff, not filename alone. A comment-only edit to an auth module does not change an auth boundary. If uncertain whether a critical boundary changes, escalate conservatively to `T3`.

| Surface | Escalation |
| --- | --- |
| Authentication, authorization, permission enforcement, security/trust boundaries | `T1`/`T2` -> `T3` |
| Secrets, credentials, key management, rotation, secret access control | `T1`/`T2` -> `T3` |
| Payments, billing logic, financial mutations, trading execution | `T1`/`T2` -> `T3` |
| Irreversible, destructive or breaking database/schema migrations | `T1`/`T2` -> `T3` |
| Public releases, high-impact architectural boundary changes | `T1`/`T2` -> `T3` |
| High-risk-adjacent non-boundary work, such as read-only billing display or non-secret auth config plumbing | `T1` -> `T2` |

Audit at these checkpoints:

1. Phase 1 intake, before choosing draft delegation.
2. Phase 2 plan completion, inspecting planned files and interfaces.
3. Phase 3 mid-dispatch when discovered implementation scope crosses a risk surface.
4. Pre-Phase 4 / Pre-Phase 5 / Pre-Phase 6, inspecting the branch diff against its base. Reuse a valid diff-audit receipt on unchanged HEAD; re-audit changed HEAD after implementation, CI or council fixes.

Append a `risk_tier_audit:` receipt at each required checkpoint. For escalation, append `risk_tier_escalation:`, update `risk_tier:`, and announce escalation immediately. Escalation is monotonic and needs no extra approval. Remaining work adopts the higher tier. Preserve completed artifacts, author history, standing findings, review rounds and all budget receipts. Re-open the spec or plan only if escalation invalidates its assumptions. If escalation occurs during dispatch, apply the higher tier's review rules to affected tasks before proceeding.

### Phase matrix

| Phase | `T1` fast | `T2` standard | `T3` critical |
| --- | --- | --- | --- |
| 1. Shape | Concise driver spec; no designer dispatch | Inline for cohesive single-feature changes; delegate for multi-module/interface/architecture changes | Full shape; profile-driven designer when configured |
| 2. Plan | Concise driver plan; no planner dispatch | Inline for cohesive single-feature changes; delegate for multi-module/interface/architecture changes | Full plan; profile-driven planner when configured |
| 3. Dispatch | Tester red and implementer green (promote `patch` for 1-2 file mechanical edits); skip task reviews | Tester red and implementer green (promote `patch` for 1-2 file mechanical edits); 1 merged Spec + Quality pass at wave/milestone checkpoints (every 2-4 cohesive tasks or vertical-slice/UI/stateful/contract boundaries); red-only blocking; yellow auto-deferral; max 1 fix + fresh re-check; no final task review | Tester red and implementer green (promote `patch` for 1-2 file mechanical edits); separate sequential Stage 1 and Stage 2 at wave/milestone checkpoints; final task review |
| 4. Verify | Full deterministic verification and cleanup | Same | Same |
| 5. Land (PR) | Push, PR, Risk tier and Budget sections, verification evidence | Same | Same |
| 6.5. CI | Existing make-ci-green and same-HEAD freshness/cleanup | Same | Same |
| 6. Council | One healthy configured reviewer; `reason=tier-limit-T1` for unselected configured seats; red-only blocking; max 1 round while T1 | All available configured seats (nominal with 2 configured when both healthy, degraded with 3 configured when one is lost); red-only blocking; max 1 round while T2 | All available configured seats (nominal with 2 or 3 healthy configured seats, degraded with 2 of 3 configured); red and yellow findings; unanimous PASS with zero reds skips the captain ruling and auto-defers yellows; blocking-defect `accept` bar; max 3 rounds total (absolute max 5 only under explicit exceptional circumstances) |
| 7. Finish | Same-HEAD council verdict, green actual verification, backlog filing and cleanup | Same | Same; existing narrow T3 nominal no-tests exception |

Inline draft means driver-authored spec or plan text only, never driver implementation. T2 required draft delegation uses the configured ladder and normal budget-stop rules; exhaustion does not permit driver substitution.

For T1 task reviews record an explicit policy skip per task. For T2 use `dispatch/merged-reviewer-prompt.md`; validate severity against code, upgrade confirmed correctness/security/data-loss bugs to red, and auto-defer valid yellows. A persistent red after the single fix and fresh re-check cannot pass; route to debug or stop with evidence.

For T1/T2 council, verify severity before verdict. Valid yellow-only PASS results auto-defer to backlog and skip captain ruling. Reds or an actual FAIL vote require a fresh captain ruling: exclude auto-deferred yellows from the captain ruling findings list; evaluate blocking reds and FAIL causes only. An accepted red or an unresolved real FAIL at the end of round 1 requires escalation to T3 before fixes or another review. Preserve the FAIL and review receipts, and run round 2 under T3 with all configured available seats. Round and dispatch counts remain cumulative; maximum 3 rounds and 15 real council dispatches per PR. Never treat escalation as approval to merge without fresh same-HEAD evidence.

For T3 council, apply the same driver severity verification. When every active seat voted PASS, zero reds survive and no previously accepted unresolved finding was re-raised, skip the captain ruling and auto-defer valid yellows as `backlog: <finding line> (auto-deferred: T3 unanimous PASS)`. Otherwise the fresh captain ruling covers the merged red/yellow list and accepts only blocking in-scope defects (bug, regression, broken guardrail, or spec/plan violation with a concrete failure); valid non-blocking yellows are deferred. In every tier a reviewer FAIL requires a red finding. Every council seat brief carries `Round scope: full | delta` as defined by `council`: `delta` only for round 2+ after the entire prior branch scope already received full T3 review, `full` otherwise, including the first post-escalation T3 round.

---

## Phase 1: SHAPE

**Skill:** `shape`
**Output:** `docs/specs/YYYY-MM-DD-<topic>-design.md` (spec)

1. Ensure the working directory (main checkout or git worktree) is on a feature branch (e.g. `feat/<topic>`). If the tree sits on the default branch (`master`/`main`), either switch to a new `feat/<topic>` branch or create and move into a feature worktree (use the host's worktree tool when available, or a linked git worktree). When already inside a dedicated feature worktree/branch, reuse its branch. Once the feature branch or worktree is active, run `mkdir -p "$(git rev-parse --git-dir)/info"`, generate a unique `run_id:`, and record it alongside the active Dispatch Adapter path and resolved primary rungs in `$(git rev-parse --git-dir)/info/oneshot-state.md`. This is the FIRST step, before the shape skill runs: shape writes and commits the spec, so the feature branch must be active before it runs. All pipeline commits after this point happen on a feature branch. Resolve and persist `risk_tier_requested` and `risk_tier` under Risk Tiers, then perform the Phase 1 intake audit before choosing draft delegation.
2. Invoke the `shape` skill exactly once via the `skill` tool (or read `../shape/SKILL.md`). Follow its Socratic design checklist: purpose, constraints, success criteria, 2-3 approaches with trade-offs, user-approved design. Any codebase search touching >1 file or 50+ lines dispatches `scout` through the `HARNESS.md` Dispatch Adapter (`HARNESS.md` Context Hygiene). Shape invokes `domain-modeling` when the design introduces or renames domain concepts, and `codebase-design` when it changes a module interface. The driver executing shape owns the spec writes/commit on that branch; shape alone delegates its design draft to optional `designer` when required by effective `risk_tier`, otherwise uses a concise driver-authored spec (legacy driver drafting if absent). Oneshot does not separately dispatch a designer. Draft workers return read-only text/decisions, never gates, artifacts, execution or children.
3. The spec commit is owned by shape (step 2). Oneshot only verifies the spec artifact exists at `docs/specs/YYYY-MM-DD-<topic>-design.md` and proceeds. Do not run `git add` or `git commit` here.
4. Gate 1: user approves the design (skip under bypass; verify the `auto-approve: true` header line shape wrote before committing, do not edit the spec here). One owner for plan handoff: shape returns control to the controller at the end of Phase 1, and the controller will invoke plan exactly once in Phase 2. Shape never invokes plan when running under oneshot, and plan is invoked only by the controller.

---

## Phase 2: PLAN

**Skill:** `plan`
**Output:** `docs/plans/YYYY-MM-DD-<feature>.md` (implementation plan)

1. At the end of Phase 1, shape returns control to the controller, and oneshot will invoke plan exactly once in Phase 2 (shape never invokes plan when running under oneshot, and plan is invoked only by the controller). Invoke the `plan` skill via the `skill` tool (or read `../plan/SKILL.md`). Plan alone delegates the implementation-plan draft to optional `planner` when required by effective `risk_tier`, otherwise uses a concise driver-authored plan (legacy driver drafting if absent). Oneshot does not separately dispatch a planner. The driver reads/applies the returned draft and decomposes the spec into bite-size tasks with exact file paths, commands, and commit points. No placeholders.
2. Save to `docs/plans/YYYY-MM-DD-<feature>.md`. Shape owns the spec commit, oneshot owns the plan commit. Commit the plan with this explicit form:
```
if ! git check-ignore -q docs/plans/YYYY-MM-DD-<feature>.md; then
  git add docs/plans/YYYY-MM-DD-<feature>.md
  git commit -m "docs: plan for [topic]"
fi
```
If the path IS ignored, record the local path and never use `git add -f`.
3. Gate 2: user approves the plan (skip under bypass).
4. Audit Phase 2 plan completion against planned files and interfaces; update effective `risk_tier` before Phase 3. Revisit assumptions only if invalidated. Execution mode is subagent-driven only. Do not offer inline execution.

---

**T3 Code review dispatch:** Every task-review stage, council seat and captain ruling uses `delegate_task` with `role: "review"`, `mode: "async"` by default (except single blocking dispatches such as `designer`, `planner`, `implementer-deep`, or captain ruling, and the first dispatch to an unproven provider this session, which probe startup liveness with `mode: "wait"` and `timeoutMs: 45000`), `target: { providerInstanceId, model, options }` resolved from its permitted profile rung, a fresh `clientRequestId`, a self-contained `task` and `isolation: "shared"` for the stable review checkout. Never pass `modelSelection`, top-level `provider`, or `cwd`. Save the returned `taskId` with the reviewed HEAD, scope, seat/stage, rung and request ID; every re-check, replacement and round gets a new request ID and fresh dispatch.

**Delegate lifecycle:** Retain `childThreadId` as storage/reference only; never use `create_threads`, `t3_thread_launch`, or `t3_thread_interrupt` on it, and use `t3_thread_send` on it only for council Fixer continuity. Follow `next` and end the turn when awaiting a reactive completion wakeup. Never poll `task_status` before a completion wakeup. Timeout or missing output is neither approval nor child termination: call `task_cancel` with the saved `taskId` for replaced, timed-out or aborted runs before starting a replacement. A missing task ID requires recovery using the original request ID and authoritative tool schema, never a blind duplicate.

**Startup liveness & sibling-wakeup straggler fallback:** No phase (`shape`/`plan` drafts, `dispatch`, `council`) may wait indefinitely on a `starting`/wedged child. Immediately apply the `AGENTS.md` startup-liveness probe (`mode: "wait"`, `timeoutMs: 45000` on single blocking dispatches or unproven providers: if `waitTimedOut: true` and `status == "starting"`, `task_cancel` by `taskId`, mark rung `unreachable`, announce, and demote to the next eligible ladder rung when one exists) and sibling-wakeup straggler demotion (one `t3_thread_read` `view: "activity"`, `limit: 5` on pending `childThreadId`: if stuck in `status: "starting"` / `startedAt: null` `>45s` past `requestedAt`, `task_cancel` by `taskId`, mark rung `unreachable`, announce, and demote to the next eligible ladder rung when one exists). When no eligible next rung remains: stop with `budget stop: <role>` at an operational terminal `last-resort` (or exhausted operational role), stop without an inline draft for exhausted `designer`/`planner`, apply `Seat lost` / captain handoff / `SKIPPED/unavailable` for council seats, or retain `FAIL` and stop for an unavailable required captain ruling.

**Shared review scope:** No scoped-file edits while shared-checkout reviewers run. Driver and delegates wait for every active reviewer of that scope to finish or be cancelled before any fixer edits. Council seats may review the same frozen scope in parallel; task-review stages remain sequential. Overlapping parallel editing requires `isolation: "worktree"` and a fresh review of the integrated result.

## Phase 3: DISPATCH

**Skills:** `dispatch` + `tdd`
**Error routing:** `debug`

1. Invoke `dispatch` and `tdd` via the `skill` tool (or read `../dispatch/SKILL.md` and `../tdd/SKILL.md`).
2. Work on the active feature branch (in the current checkout or dedicated worktree from Phase 1). Clean `git status` first; create the feature branch or worktree here only if Phase 1 was skipped (e.g. resume into Phase 3).
3. For each cohesive plan task (group related small edits into cohesive tasks rather than micro-task sprawl): actively route 1-2 file mechanical, CSS, copy, config, or rename edits needing no test run to `patch` instead of `implementer`. For tasks with behaviour to test, dispatch `tester` first through the `HARNESS.md` Dispatch Adapter with the red-step brief from `dispatch/tester-prompt.md` (writes failing tests in the working tree, runs them to confirm the failure reason, never writes production code, never commits). Then dispatch `implementer` (or `implementer-deep` for tasks flagged complex) through the `HARNESS.md` Dispatch Adapter with the task brief from `dispatch/implementer-prompt.md` and the `tester`'s report: `implementer` starts from the `tester`-written red tests, writes the minimal implementation to turn them green, refactors, runs the suite, and commits tests + implementation together (unless Parallel mode: stage only, main commits serially). Mechanical tasks with no new behaviour to test that exceed `patch` scope skip `tester` and dispatch `implementer` directly. Audit mid-dispatch when scope crosses a risk surface and apply the effective `risk_tier` via dispatch's Review Stages: `T1` records an explicit policy skip per task; `T2` uses 1 merged Spec + Quality pass (`dispatch/merged-reviewer-prompt.md`) at wave/milestone checkpoints (every 2-4 cohesive tasks or vertical-slice/UI/stateful/contract boundaries), red-only blocking, auto-defer valid yellows, max 1 fix + fresh re-check and no final task review. Under `T3`, at wave/milestone checkpoints, run both `task-reviewer` stages through the `HARNESS.md` Dispatch Adapter - Stage 1 spec compliance (`dispatch/spec-reviewer-prompt.md`), then Stage 2 code quality (`dispatch/quality-reviewer-prompt.md`), without author-model or family exclusions - and after all tasks complete, run the final `task-reviewer` review before exiting Phase 3. When a GLOSSARY.md exists, the task brief carries the name of any glossary term the task must honor. Seat models and effort levels come from the active provider profile (routed by the `HARNESS.md` Dispatch Adapter); fallback rungs live in the profile's role ladders. In `T3`, Stage 1 and Stage 2 are separate, sequential dispatches; never combine their prompts. Await Stage 1 completion and resolve its findings, or record its configured unavailability, before dispatching Stage 2.
4. Independent tasks run in parallel as separate fresh `implementer` subagent instances (parallel fan-out, including the same-model cache-warm stagger, lives inside `dispatch`).
5. Stream task results to the user as they return (task name, pass/fail, key outputs).
6. Task failure routes to `debug`: root cause first, then re-dispatch (escalating to `implementer-deep` when a bug resists standard fixes). Unfixable after the debug loop: escalate to user with failure context.
7. Record the author model and family per task: after each task commit, append the commit sha, task, and the implementing rung's `<provider>/<model>` and `family` (plus the `tester` rung's `<provider>/<model>` and `family` when `tester`-written tests are committed in that commit; `provider`, `model`, and `family` columns of the active provider profile) to the author commit log in `$(git rev-parse --git-dir)/info/oneshot-state.md`, and update `author_models:` and `author_families:` in that state artifact. In parallel mode the driver commits staged child work serially; record the child's rung `<provider>/<model>` and family, not the driver's. Driver commits of spec, plan, or docs-only state record nothing (AGENTS.md Council Contract).

Fix-loop caps: general task failures allow at most 3 implementer fix attempts per task, then route to `debug`. The `T2` merged review retains its stricter 1 fix + fresh re-check cap; persistent red routes to debug or stops with evidence, never PASS. Debug gets at most 2 rotations; past that, STOP and escalate to the user with context. Escalation after exhausting caps is an explicit allowed stop point - the no-pause rule never overrides budget exhaustion.

---

## Phase 4: VERIFY

**Skill:** `verify`

1. Perform the pre-Phase 4 risk audit on current HEAD and read effective `risk_tier`. Invoke `verify` via the `skill` tool. All tiers run full verification and cleanup gates.
2. Dispatch `tester` as a script runner through the AGENTS.md Dispatch Adapter to run the test suite, lint, typecheck, build, and project scripts (if no suite exists, run what the project docs define and note it), passing `Runtime handle path:` (using the persisted `run_id:` from `oneshot-state.md`) in the `tester` script-runner brief, and act on its compressed pass/fail report (failing test/check names and first-error excerpts, never full raw logs in the main session).
3. Complete `verify`'s verification exit gate on both pass and fail: require delegated cleanup evidence and reconcile driver-owned verification resources before leaving Phase 4. Unresolved cleanup blocks progression.
4. Cross-check implementation against the spec checklist.
5. Fix failures or route to `debug`. Never proceed on failures.

---

## Phase 5: LAND - push and file the PR

**Skill:** `land`

1. Perform the pre-Phase 5 risk audit on current HEAD and read effective `risk_tier`. Invoke `land` via the `skill` tool.
2. For a known-existing PR (resume, takeover, or wakeup), resolve its existing PR URL before pushing so it is ready for the immediate link call in step 3. Push the feature branch, create the PR if needed: body leads with the problem, not the change inventory (`## Summary`, `## Changes`, `## Test plan`, `## Risk tier`, `## Budget`; include `## Backlog` in Phase 5 whenever `oneshot-state.md` already contains `backlog:` lines, including Phase 3 T2 auto-deferred yellows). Phase 6 keeps `## Backlog` current for review visibility when the captain defers findings or tier policy auto-defers them, and Phase 7 files tracking issues immediately on merge. The `## Budget` block reports pools hit, demotions, backup rungs used, and any degraded seats (updated again in Phase 7 if CI or council rounds trigger further budget events). The `## Risk tier` block reports requested tier, effective tier and escalation events; refresh whenever `risk_tier` changes. Use no emdash in PR text. Reference local spec/plan paths when they are gitignored.
3. Save the full PR URL as `pr_url` using the lossless state policy. In T3 Code, immediately after the PR is created, taken over or pushed, make the next tool call `link_pull_request` with the full PR URL, or `link_pull_requests` for multiple PRs. Resolve an existing PR URL before pushing. If `gh pr create`, `gh pr view` or `gh pr checks` hits GraphQL rate limits, follow land's REST fallback using `gh api repos/{owner}/{repo}/pulls`; check for an existing PR before retrying creation. Reuse `html_url`, and preserve all existing same-head evidence.

---

## Phase 6.5: MAKE-CI-GREEN

**Skill:** `make-ci-green`

1. Invoke `make-ci-green` via the `skill` tool (skip if the repo has no CI/review bots; say "no CI to babysit" and move on).
2. Watch checks and bot reviews. Failing check logs and local reruns are inspected via `tester` (script runner, compressed failure report). Real finding -> fresh fixer subagent (`implementer`, or `implementer-deep` for hard clusters) -> rerun CI (record the fixer rung's `<provider>/<model>` and family per commit in the author commit log and update `author_models:` and `author_families:` in the state artifact, as in Phase 3). Pass `Runtime handle path:` (using the persisted `run_id:` from `oneshot-state.md`) in resource-producing `tester` and fixer briefs. No new information -> no rerun. No blind loops, no flake chasing. CI/bot fixes changing HEAD invalidate the prior diff-audit receipt: re-audit before council.

   Complete `verify`'s verification exit gate for every finished local CI verification run before yielding to `watch_pull_request` or advancing to council. Keep active PR monitoring and running children intact during authorized asynchronous waits. A completed verification step still requires scoped cleanup evidence; unresolved cleanup blocks progression.

3. In T3 Code, the parent thread inspects checks and comments first, finishes any needed branch update and push, immediately calls `link_pull_request` with the full PR URL, then, only when checks or reviews remain pending, uses `watch_pull_request` with one watcher per PR and ends the turn for a reactive wakeup. If the initial inspection already shows green checks on the final HEAD with no unresolved findings, proceed directly to step 4 without watching. delegate_task children never call `watch_pull_request`; they report PR URL, head SHA, check/review state and blockers to the parent. Existing watchers persist across pushes; avoid duplicates. Never run a manual 30-second polling loop in T3 Code. The wakeup path re-enters step 3/4 before any green handoff: re-read current checks/comments and remote HEAD before acting. For GraphQL-limited checks use `gh api repos/{owner}/{repo}/commits/{sha}/check-runs` (`{owner}` and `{repo}` are `gh api` placeholders; `{sha}` is not a `gh` placeholder and must be substituted with the resolved remote head SHA, e.g. `commits/$sha/check-runs`), using `--paginate --slurp` to aggregate all pages and reconcile the flattened check-run count against `total_count`, plus paginated commit-status/review evidence as needed. Outside T3 Code, retain make-ci-green's bounded CLI polling flow.
4. For any watched PR, call `unwatch_pull_request` before handback, stopping, or asking the user a question, including the completed handoff to council. A turn ending solely to await the requested watcher wakeup keeps monitoring active. Preserve phase, head and fix counters across wakeups; do not mark CI green until actual checks on the final HEAD are green.
5. If `make-ci-green` proves `BLOCKED_EXTERNAL` (pre-execution billing/spending-limit or documented runner-service outage), require every blocked CI job's same-head local equivalent to pass, all executed checks green and no unknown/incomplete statuses or unresolved findings. Record the distinct CI receipt and exact evidence in state and PR, unwatch, and continue to council. Do not pay for hosted CI, fake green, or waive actual verification.

While awaiting the reactive wakeup, end the turn after cleanup of finished verification resources; the final cleanup gate applies only when the run actually completes or stops.

---

## Phase 6: COUNCIL (consensus with review captain, max 3 rounds)

**Skills:** `council`
**Gate to Phase 7:** Council PASS under the available-seat criteria, or explicit SKIPPED/unavailable with all configured attempts/skips recorded and green actual checks. Actual review FAIL and unresolved accepted findings block. Availability alone never blocks. Self-review is allowed; author metadata is audit-only.

1. Perform the pre-Phase 6 risk audit on current HEAD and read effective `risk_tier`. Invoke `council` via the `skill` tool.
2. Seat the council per council availability routing: in `T1` try configured seats A -> B -> C until one healthy configured reviewer is seated; record remaining unselected configured seats with `reason=tier-limit-T1`. In `T2`/`T3` try all configured seats/fallbacks; an unconfigured `reviewer-c` produces no attempt or skip record. In every tier, keep active models distinct, record attempted/skipped configured members and reasons with HEAD, and select the first healthy configured captain (A, B, C). One available reviewer may PASS with its real final vote regardless of provider count. Zero available reviewers records review skipped, never PASS, and requires green actual verification before proceeding.
3. In every tier verify severity against code, upgrade confirmed correctness/security/data-loss bugs to red, and reject unsupported findings with evidence. Findings merge into one numbered list (`F<n> [<seats>]: path:line: emoji severity: problem. fix.`). In `T1`/`T2`, auto-defer valid yellows (same backlog record and PR visibility as captain deferrals), exclude auto-deferred yellows from the captain ruling findings list and retain them in the backlog and review receipts. The ruling evaluates blocking reds and FAIL causes only; an auto-deferred yellow cannot be accepted by that ruling or trigger another round. In `T3`, when every active seat voted PASS, zero reds survive and no previously accepted unresolved finding was re-raised, auto-defer valid yellows as `backlog: <finding line> (auto-deferred: T3 unanimous PASS)`; otherwise the merged red/yellow list goes to the captain ruling. Every seat brief carries `Round scope: full | delta` per council's Request phase.
4. Captain ruling: in every tier, after the severity check, when any seat voted FAIL, any red survives, or a previously accepted unresolved finding was re-raised, dispatch a fresh captain ruling on the captain's rung (merged findings, diff, spec, plan, `Round scope: full | delta`, plus `<reviewed-head>..HEAD` and prior accepted findings when `delta`) -> one `<finding-id>: accept | defer | reject: <reason>` line per finding plus `Captain verdict: PASS | FAIL`; otherwise (every active seat voted PASS, zero reds) skip the ruling at cost 0. `accept` is reserved for blocking in-scope defects with a concrete failure; valid non-blocking findings are `defer`red. The driver verifies every accepted red against code, and overrides to `accept` any deferred or rejected red it confirms as an in-scope correctness, security, or data-loss bug introduced by this diff (`captain overruled: <finding-id>`). Each `defer` writes `backlog: <finding line> (<reason>)` to the state artifact and the PR body's `## Backlog` section for review visibility (filed as tracking issues immediately on merge by `land`). Apply council's backlog supersession rule when a post-escalation T3 ruling accepts a previously auto-deferred yellow: fix it and reconcile both active backlog lists before ticket filing, preserving review history. The same rule covers a `T3 unanimous PASS` auto-deferral accepted by a later ruling. Apply the T3 Code review envelope and saved-task lifecycle above; the ruling is a fresh dispatch, never a message to a previous child thread.
5. Round loop (max 3 rounds, no user pause except the explicit stops below):
   - For every FAIL (including any unresolved `accept`, red or yellow, even when seat votes pass), record the canonical single verdict when selected, otherwise `council_verdict: FAIL round=<n> mode=<nominal|degraded> head=<sha>` (where `<sha>` is `git rev-parse HEAD`). Apply the following FAIL paths in order; round 3 always uses the terminal FAIL stop below.
   - If a required captain ruling is unavailable with unresolved findings or an unresolved real reviewer FAIL, preserve the FAIL verdict and unresolved findings/votes and STOP. Never classify this as verification-only or availability SKIPPED, and do not enter the fixer/re-review path.
   - In `T1`/`T2` round 1, an accepted red or unresolved real reviewer FAIL requires recording FAIL and escalating effective `risk_tier` to `T3` before fixing or re-review. Preserve findings, receipts and cumulative counters; run round 2 under `T3` with all configured available seats, full verification, and Phase 6.5 CI freshness on final HEAD. Never reset rounds or dispatches; max 3 rounds and 15 real council dispatches per PR.
   - For a verification-only FAIL (red-tests or missing-tests, zero unresolved findings/FAIL votes), record FAIL and the verification blocker; return to `verify`/`debug` without escalating or consuming another review round. Resume the same-HEAD verdict only with green actual checks at the current tier, never escalate merely to unlock the T3 nominal no-tests exception; if repairs change HEAD, follow council's changed-HEAD audit, escalation and fresh-round rule within the remaining budget.
   - For a review FAIL eligible for a further round, route accepted findings only through council Fixer continuity (continue the authoring implementation thread via `t3_thread_send` when eligible, else dispatch fresh implementation-seat fixer subagents: `implementer`, or `implementer-deep` for hard clusters; one per cluster, max 2 files each; see `AGENTS.md` Review contracts; for both routes record each fixer commit's rung `<provider>/<model>` and family and update `author_models:` and `author_families:`). If none are accepted, do not invent edits. Run verification, push any fix commits, refresh CI evidence, then re-review next round with all active seats and a fresh ruling when required, labelling every seat brief `Round scope: full | delta` per `council`.
   - Single mode records `council_verdict: PASS|FAIL round=<n> mode=single reviewer=<provider/model> head=<sha>` with same-head captain and final real vote; PASS requires green actual checks, no no-tests exception. A ruling never changes single to captain. Zero reviewers records `council_verdict: SKIPPED round=<n> mode=unavailable head=<sha>` with configured attempt/skip reasons and green actual verification; availability cannot erase a FAIL or unresolved accepted findings.
   - A unanimous PASS with zero surviving reds (ruling skipped) or a `Captain verdict: PASS`, each with green actual checks, ends the review loop: record the PASS verdict below and never dispatch a fixer or another round for deferred or auto-deferred yellows. Single mode still requires the sole reviewer's real final PASS.
   - Normal modes only: PASS + green (after the CI freshness gate on final HEAD) -> record `council_verdict: PASS round=<n> mode=<nominal|degraded> head=<sha>` when the seat votes carry it under council's configured-seat verdict conditions (two healthy seats use `nominal` with 2 configured seats and `degraded` with 3 configured seats; three healthy configured seats use `nominal` with >= 2/3 PASS and resolution of every dissenting blocking FAIL; a nominal majority alone is insufficient), or `council_verdict: PASS round=<n> mode=captain head=<sha>` when only the captain verdict does (where `<sha>` is `git rev-parse HEAD`), break, proceed to Phase 7.
   - CI freshness gate: if any council fix round pushed commits after the last green or qualified `BLOCKED_EXTERNAL` `make-ci-green` receipt, re-enter Phase 6.5 on the final HEAD before Phase 7. A stale receipt never satisfies the gate. Every blocked local equivalent must be rerun on the final HEAD.
   - If that 6.5 re-entry pushes further CI-repair commits, re-audit HEAD and escalate to `T3` before any additional round if still `T1`/`T2`. The first post-escalation round must review the full branch diff against its base, including the original lower-tier scope. Only if the run was already at `T3` and the entire prior branch scope already received full T3 review may the next round be a delta council round on the changed files; otherwise review the full branch diff. Count the round against the 3-round budget and update `council_verdict` for the new `HEAD` `<sha>`. If CI repairs land after round 3 with no rounds left, STOP and report to the user - require fresh council availability evidence and green verification before land.
   - Round 3 FAIL (no nominal, degraded, captain, or single PASS) -> record the canonical single verdict when selected, otherwise `council_verdict: FAIL round=3 mode=<nominal|degraded> head=<sha>`, STOP, and report to the user with round count, findings, rulings, backlog entries, and test output. Only under explicit exceptional circumstances (confirmed critical unresolved correctness, security, or data-loss bug) may council extend up to an absolute maximum of 5 rounds (round 5 FAIL always stops). There is no escalation seat. Do not proceed.
6. Confirm available review results, zero unresolved accepted findings and green verification on the final HEAD. If a captain/ruling becomes unavailable while actual findings remain unresolved, record FAIL; never turn it into availability SKIPPED.
7. No test suite: see `AGENTS.md` Review contracts for the `no-tests` gate rule (effective `T3` and `mode=nominal` only; `mode=degraded`, `mode=captain` and `mode=single` require green tests; `T1`/`T2` and unavailable require green actual checks). Label a `no-tests` PASS `provisional: no-tests` in the verdict, and have the reviewer flag `no tests` as yellow. Record any `no-tests decision: proceed` in the state artifact; for a standalone council run the state artifact is `$(git rev-parse --git-dir)/info/oneshot-state.md` in the target repo or worktree, created if missing (`mkdir -p "$(git rev-parse --git-dir)/info"`).

**Rules:** Reviewer never edits during review; dispatch fresh reviewers every round and route fixes by council Fixer continuity (author thread, else fresh fixer), allowing the same model. Rounds 1-2 never pause for user input; stream results in passing. Verify every finding against real code before acting; fixers touch accepted findings only.

---

## Phase 7: FINISH

**Skill:** `land` (Gate 3)

For configured CI, land requires same-head green remote checks or a qualified `BLOCKED_EXTERNAL` receipt under `make-ci-green` plus equivalent actual green local verification. Use the normal expected-head merge only; never override the host's required checks or branch protection. Report a host refusal as a blocker instead of paying or forcing a merge.

**T3 Code finish lifecycle:** If finishing creates, takes over or pushes to a PR, immediately call `link_pull_request` with the full PR URL, or `link_pull_requests` for multiple PRs. On GraphQL rate limits use land's REST PR/check recovery, checking for an existing PR before retrying creation. If an authorized merge still waits on checks or reviews, inspect current evidence, complete any branch update/push and linking, then call parent-owned `watch_pull_request` and end the turn. Revalidate merge evidence and remote HEAD on wakeup. For any watched PR, call `unwatch_pull_request` before handback, stopping, or asking the user a question; only a turn ending to await the requested watcher wakeup retains it. Do not remove state when merely awaiting a watcher wakeup; remove the state artifact only when the run is completed.

Apply `verify`'s final cleanup gate to every finish choice before reporting completion or a stop. Reconcile driver-owned resources and delegated cleanup receipts while the worktree and project-native teardown hooks are still available, before any branch switch, HEAD detachment, or worktree removal. An authorized merge awaiting checks or reviews is an asynchronous wait, not completion. Preserve monitoring and active children while waiting; clean up finished verification resources without finalizing the run.

1. Read effective `risk_tier` immediately before merge evidence: only `T3` and `mode=nominal` allow the narrow no-tests exception; `T1`/`T2` require green actual verification. Read the effective last `council_verdict` in `$(git rev-parse --git-dir)/info/oneshot-state.md` immediately before merge. Accept `council_verdict: PASS` with mode in `nominal|degraded|captain|single`, or `council_verdict: SKIPPED` with `mode=unavailable` and all configured attempted/skipped members and reasons recorded (an unconfigured `reviewer-c` produces no attempt or skip record; two healthy seats use `nominal` with 2 configured seats and `degraded` with 3 configured seats). Require `head=<sha>` matching local `git rev-parse HEAD` and remote PR head via `gh pr merge --squash --match-head-commit <sha>`. Verify the profile review allowlist, same-head available reviewer votes/rulings, zero unresolved accepted findings and green actual checks (no no-tests exception for single/unavailable). Validate the final `council_verdict:` and its paired `council_member:`, `reviewer_vote:`, and captain ruling receipts against their immediately preceding `council_receipt_context: round=<n> tier=<T1|T2|T3> head=<sha>` lines: round, effective tier and HEAD must all match, even for same-HEAD escalations or multiple rounds at the same HEAD. Allow legacy unscoped `T3` receipts only for valid pre-upgrade receipts from a state artifact that originally lacked both tier keys and `council_receipt_context:` records (or its preserved pre-adoption prefix delimited by `council_receipt_legacy: tier=T3` after tier initialization). Evaluate that prefix under the pre-upgrade same-HEAD review requirements at its original round when the effective tier is T3, including a valid final round-3 verdict; absence of new context alone does not block merge. All later receipts require their own matching context. Never apply this exception to state with `T1`/`T2` history or stale, invalid or unresolved legacy evidence. Never reuse lower-tier receipts after escalation. For mode=single, require the final real `reviewer_vote: PASS reviewer=<provider/model> head=<sha>` matching the verdict reviewer and captain. A skipped review never means PASS. Actual review FAIL, unresolved review failures, stale/missing evidence and unrecognized verdict/mode combinations refuse merge. Standalone uses the same evidence in the current session or state; run council if absent. Authorship and provider counts are not gates.
2. Refresh the PR body's `## Risk tier` and `## Budget` blocks. Include `Risk tier: <effective> (<name>)` (requested tier and escalation reasons when escalated), Council verdict, verification SHA, `Runtime cleanup:`, and a **Budget** summary block in the final report (pools hit, demotions, backup rungs used, and any degraded seats; `AGENTS.md` Routing Rules, budget stop & resume). Landed options: merge PR and clean up, keep PR open, keep branch, discard. Present options (skip under bypass: default keep PR open).
3. `land` executes the user choice. It reuses the standard flow: create-PR-if-none, merge open PR, checkout default, pull (the "next feature" handoff). Immediately after a merge, `land` files one backlog ticket per `backlog:` line in the state artifact (or PR `## Backlog` entry) according to `backlog_tracker` (`## Project management` in `PROVIDERS.md`, default `github` / GitHub Issues, checking open issues for duplicates and honoring repo `AGENTS.md` backlog rules); with `none`, no merge, or a filing failure, the PR body's `## Backlog` list stays and the final report lists the entries.
4. Require verified final cleanup evidence before recording completion memory or removing state. Reuse the same-run final cleanup receipt from `land` when no further runtime resources have been acquired; otherwise reconcile the new resources before completion. Include the `Runtime cleanup:` line in the final report. If cleanup is blocked, emit `Runtime cleanup: BLOCKED -` with the specific resource and verification failure, preserve resumable state, and do not record completion or finalize the workspace handoff. On a completed run with verified cleanup, record it with the memory tool: mode "add", content "oneshot completed: [task] on [branch]", then remove both the state artifact (`oneshot-state.md`) and the current run's reconciled handle directory (`$(git rev-parse --git-dir)/info/runtime-resources/<run-id>/`, preserving any blocked or explicitly retained handle records); when removing a linked worktree with explicitly retained handle records, relocate those retained records to `$(git rev-parse --git-common-dir)/info/runtime-resources/<run-id>/` or end retention first before worktree removal. Do not remove state when merely awaiting a watcher wakeup or stopping an incomplete run.

---

## State Artifact

**Lossless state updates:** Preserve all canonical keys in `$(git rev-parse --git-dir)/info/oneshot-state.md`: `dispatch_adapter`, `primary_rungs`, `run_id`, `phase`, `risk_tier_requested`, `risk_tier`, `risk_tier_escalation:`, `risk_tier_audit:`, `branch`, `pr_url`, `author_models`, `author_families`, `author_commits`, `tests_status`, `council_round`, `council_verdict`, `captain`, `backlog`, `soft_cap_counts`, `runtime_resource:`, `runtime_cleanup:`, `intake_track`, `intake_reason`, `epic_ticket`, and `epic_child:`. Preserve existing values unless the current event explicitly updates them, and preserve unknown keys, standing findings, `earliest_resume`, member attempts/skips, votes, rulings, backlog filing receipts and task lifecycle records. Use append for event history or read-merge-write for a keyed update, retaining unrelated content and the effective-last-verdict convention. Never overwrite the state artifact with a truncated summary. A council-only run creates missing state but merges with existing pipeline state; it never replaces routing or author history.

**Intake & Epic records:** Persist `intake_track: <tiny|single-pr|epic>` and `intake_reason: <reason>` once state is initialized; in `## Epic Mode`, also persist `epic_ticket: <ref|none>` and `epic_child: <id> ticket=<ref|local> thread=<id|none> sizing=<tiny|scoped|oneshot> status=<pending|running|pr-open|merged|blocked> pr=<url|none>` records. Because `tiny` and `epic` bypass Phase 1 step 1 and Phase 7 step 4, both tracks MUST run `mkdir -p "$(git rev-parse --git-dir)/info"` and initialize ALL canonical bootstrap keys (`run_id:`, `dispatch_adapter`, `primary_rungs`, `intake_track:`, `intake_reason:`, `risk_tier_requested`, `risk_tier`, and the intake `risk_tier_audit:` receipt; plus a same-HEAD diff `risk_tier_audit:` `result=ok` receipt before `land` on `tiny`), and upon verified final cleanup at completion (matching Phase 7 step 4) remove `oneshot-state.md` and the reconciled `$(git rev-parse --git-dir)/info/runtime-resources/<run-id>/` directory (preserving any blocked or explicitly retained handle records, and keeping state if cleanup is blocked or while awaiting Gate 3 confirmation or an authorized async wait).

**Risk Tier records:** Persist these exact state formats:
- `risk_tier_requested: <T1|T2|T3>`
- `risk_tier: <T1|T2|T3>`
- `risk_tier_escalation: from=<T1|T2> to=<T2|T3> phase=<n> reason="<reason>" head=<sha>`
- `risk_tier_audit: phase=<n> head=<sha> result=<ok|escalated> [reason="<reason>"]`
- `task_review: skipped reason=risk-tier-T1 task=<task-id> head=<sha>`

The requested tier is immutable; escalation and audit history is append-only. Never re-apply the `T2` default on resume; never downgrade. Legacy active state without tier keys resolves to legacy `T3`. Before initializing the tier keys on adoption of this policy at resume, if the pre-upgrade `oneshot-state.md` lacks both tier keys and `council_receipt_context:` records, preserve the provenance of its historical receipt prefix by appending `council_receipt_legacy: tier=T3` after the existing records. This delimiter covers only receipts already present before adoption, not any later appended records. Then initialize the missing keys as `risk_tier_requested: T3` and `risk_tier: T3`, preserving every other state key and the delimited prefix. All new receipts require context, even in an adopted legacy run. Explicit higher-tier selections may raise the effective tier with an escalation receipt. Preserve all existing keys, findings, review rounds, dispatch counts and other counters.

If the effective tier rises after review has completed, retain the closed round and obtain any additional review evidence required by the higher tier before merge, within the remaining cumulative round and dispatch budgets. If those budgets cannot accommodate the required review, stop with evidence of the escalation, prior review and budget exhaustion rather than reuse insufficient lower-tier review evidence.

**Runtime resource records:** Record ownership and intended scoped teardown before acquiring resources using `runtime_resource:` entries. Include the current run/session/worktree identity, resource class, acquisition identity or handle when available, and the scoped release and status-check mechanism; update the record when acquisition completes. Preserve `runtime_cleanup:` entries for verified release, explicit user retention, or blocked teardown, including the resource identity and evidence. Delegated seats append per-task `runtime_resource:` records outside the working tree at `$(git rev-parse --git-dir)/info/runtime-resources/<run-id>/<task-id>.log` (or a driver-supplied durable absolute path outside the working tree; for isolated worktree dispatches with `isolation: "worktree"`, the driver MUST supply its own durable absolute handle path `<driver-git-dir>/info/runtime-resources/<run-id>/<task-id>.log` in the brief so handles remain in the driver's git dir; never inside the working tree and never committed or `git add -f`'d), and the driver reconciles those files and delegated cleanup receipts into `oneshot-state.md`. Use the persisted `run_id:` from `oneshot-state.md` as `<run-id>`, and pass `Runtime handle path:` (using that `run_id:`) in every resource-producing brief (including Phase 3 tasks, Phase 4 and Phase 6.5 script-runner briefs, and `isolation: "worktree"` dispatches). On resume, positively re-establish ownership and current identity before teardown; never trust a stale PID or release a reassigned resource. Preserve unresolved records and failure evidence until reconciled.

Single mode records `council_verdict: PASS|FAIL round=<n> mode=single reviewer=<provider/model> head=<sha>`, same-head captain and final real `reviewer_vote: PASS|FAIL reviewer=<provider/model> head=<sha>` plus green actual checks. Zero reviewers records `council_verdict: SKIPPED round=<n> mode=unavailable head=<sha>`. Record `council_member: <seat> <provider/model> status=<reviewed|skipped> reason=<reason> head=<sha>` for all configured attempts/skips; provider counts and author history are audit-only. Follow council's receipt context rule: preserve every member, vote, captain ruling and verdict line with its immediately preceding `council_receipt_context: round=<n> tier=<T1|T2|T3> head=<sha>` line. Evaluate final review evidence against the current round, effective tier and HEAD, retaining older FAILs and findings as blocking history until resolved. Preserve legacy pre-upgrade `T3` receipt compatibility only for valid historical evidence from state that originally lacked both tier keys and `council_receipt_context:` records, retaining the prefix delimited by `council_receipt_legacy: tier=T3` after adoption. Evaluate only that prefix under the pre-upgrade same-HEAD requirements at its original round, including a valid final round-3 verdict, when the effective tier is T3. Never apply this exception to new receipts, to state with `T1`/`T2` history, or to stale, invalid or unresolved legacy evidence; never reuse lower-tier receipts after escalation.

Once the feature branch or worktree is active (Phase 1 step 1, Phase 0 `tiny`/`epic` state initialization, or Phase 3 step 2 when resuming directly into Phase 3), and at every phase transition or budget event thereafter, run `mkdir -p "$(git rev-parse --git-dir)/info"` (so both standard checkouts where `.git` is a directory and linked git worktrees where `.git` is a file work cleanly) and record or update `$(git rev-parse --git-dir)/info/oneshot-state.md` (using the lossless append or read-merge-write policy above): active Dispatch Adapter path, resolved primary rungs, `run_id:`, phase, branch, PR URL, `author_models:` (deduplicated authoring `model` IDs), `author_families:` (deduplicated authoring `family` IDs), author commit log (`<sha> <task> <provider>/<model> <family>`), tests status, council round count, `council_verdict: PASS|FAIL round=<n> mode=<nominal|degraded|captain> head=<sha>` (where `<n>` is `1..3`, `head=<sha>` must match `git rev-parse HEAD`, and consumers evaluate the effective last `council_verdict` line), `captain: <seat> <provider>/<model>`, `captain overruled: <finding-id>` lines, `backlog: <finding line> (<reason>)` lines (one per deferred finding, filed immediately by `land` on merge per `backlog_tracker`, default `github`), `single-provider review: <provider>` (while active), standing findings (one line each), `soft_cap_counts` (per-pool dispatch counts in this pipeline run, every pool; drives soft caps and balanced seat fallback), and `earliest_resume` (earliest reset timestamp across exhausted pools when stopped on `budget stop: <role>`). On interrupt or after a budget stop, resume from the state artifact plus `<dest>/state/quota-ledger.tsv`, the spec, and the plan; the state file is the truth for round counters, `council_verdict`, `captain:`, `backlog:`, `author_models:`, `author_families:`, `soft_cap_counts`, `earliest_resume`, and standing findings - never re-open a closed round or re-spend a burnt budget. `$(git rev-parse --git-dir)/info/oneshot-state.md` and its companion `$(git rev-parse --git-dir)/info/runtime-resources/<run-id>/` handle directory are the only per-run state locations: they are machine-local and worktree-local, never committed, never `git add -f`'d, and removed only after successful final cleanup and run completion at the end of Phase 7 (or upon verified `tiny`/`epic` completion matching Phase 7 step 4; preserving blocked or explicitly retained handle records).

## Error Handling

Every actual stop or abort returning control to the user (round-3 FAIL, unfixable debug stop, budget stop, user interrupt, or unrecoverable error) must execute `verify`'s final cleanup gate. Delegated seats must persist resource handles as they acquire them so cancellation does not lose resource identities, writing per-task records outside the working tree at `$(git rev-parse --git-dir)/info/runtime-resources/<run-id>/<task-id>.log` (or a driver-supplied durable absolute path passed in the brief, outside the working tree; for `isolation: "worktree"` dispatches, the driver MUST pass its own durable absolute handle path `<driver-git-dir>/info/runtime-resources/<run-id>/<task-id>.log` in the brief so `task_cancel` reconciliation always reads the driver-accessible records). Cancel active resource-producing delegated children first via `task_cancel` where appropriate, respecting task ownership and the host's cancellation mechanism; read and reconcile those persisted files and verify remaining resources independently, treating missing post-cancellation cleanup or handle evidence as a cleanup blocker (`Runtime cleanup: BLOCKED -`). Preserve resumable state and emit the `Runtime cleanup:` line. If cleanup cannot be verified, report the separate cleanup blocker without broadening teardown or marking the run complete. Authorized asynchronous wakeup waits are not stops.

| Symptom | Route | Action |
| --- | --- | --- |
| Task fails during execution | debug | Root cause, fix, retry |
| Unfixable bug | User | Report phase + error + context |
| Council FAIL (rounds 1-2) | council loop | Fix -> re-review automatically |
| Council FAIL (round 3, no nominal, degraded, captain, or single PASS) | User | Stop, present findings, rulings, backlog + test output |
| Captain defers a finding | Backlog | `backlog:` line in state + PR `## Backlog` (review visibility); `land` files the tracking issue immediately on merge (default `github`, deduped and honoring repo `AGENTS.md` backlog rules) |
| Spec incomplete | Phase 1 | Fix gaps, re-approve |
| Plan has gaps | Phase 2 | Add missing tasks |
| Non-review model / pool exhausted or soft-capped | Active provider profile ladder + `## Backup ladder` (`AGENTS.md` Routing Rules) | Record pool in `quota-ledger.tsv` on exhaustion; stop at operational terminal boundary, otherwise demote or walk backup ladder (`backup: <role> -> <provider>/<model>`), announce, continue; if no rung left, report `budget stop: <role>` with `earliest_resume` |
| User interrupts | Resume | Restart from state artifact + spec + plan |

## Red Flags - Never

- Skip a phase; proceed without loading the phase skills
- Proceed past Gate 1/2 without approval (unless bypass at start)
- Merge without verification; continue past failures
- Pause, ask, or present options mid-loop after a FAIL round (1-2 in council, all rounds in task loop)
- Delegate the whole pipeline or a whole phase to one subagent
- Run silently: no transition announcements, no streamed results
- Hardcode a model ID; route by role through the active provider profile and AGENTS.md routing rules
- Treat reviewer availability as PASS or erase actual review failures with SKIPPED
- `git add -f` a gitignored path
- Exceed caps: 3 council rounds, 15 reviewer dispatches; continuing after a round-3 FAIL
- Let the captain defer or reject a confirmed in-scope correctness, security, or data-loss red
- Request or inherit reasoning above `high` for any model/provider/role
- Claim finish or handoff with unverified required runtime cleanup
- Blanket-kill host processes or terminate resources without confirmed run ownership

## Key Principles

- **Gated autonomy:** 3 gates only, everything between runs without stopping
- **Artifact-based resume:** state artifact + spec + plan on disk are the truth for resume
- **Context-clean:** implementation only via fresh per-task subagents, except eligible author-thread continuations for accepted council findings under council Fixer continuity
- **Visible:** every phase change and subagent result announced in main
- **TDD always:** failing test before production code, per task
- **Consensus over single gatekeeper:** council on distinct models, a captain who rules but cannot waive real bugs, honest degradation
- **Model-agnostic skills:** routing rules live only in AGENTS.md and the model table only in the provider profile
