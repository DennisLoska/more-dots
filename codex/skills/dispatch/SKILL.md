---
name: dispatch
description: Use when executing an implementation plan with independent tasks in the current session, dispatching implementation or review subagents per task, fanning out parallel agents on independent problems, or oneshot Phase 3
---

# Dispatch

**Operational terminal boundary:** For `scout`, `tester`, `patch`, `implementer` and `implementer-deep`, explicit last-resort is terminal: ineligibility or routing failure stops the original role with `budget stop: <role>`, without terminal same-model alternates, sibling hand-off, wildcard or explicit backups. Primary/fallback retain same-model alternates; transient retries once. Task failures retain fix/debug caps, never budget failures. Roles without explicit last-resort retain legacy sibling/backup routing; review/design/planner are unchanged. Every alternate, backup and hand-off instruction below is subject to this boundary.

**Context-scoped effort ceiling:** Non-council work, including driver sessions, defaults, advisory/design work, task-reviewer, fixing and testing, must never request or inherit effort above `high`. Only runtime council reviewer-a/b/c seats and fresh captain rulings may use profile-configured `xhigh`; council is the only skill permitting above high, with maximum `xhigh`. `max`, `ultra`, `ultrathink`, `ultracode`, and equivalent higher levels are forbidden everywhere. Verify provider capabilities before dispatch; use explicit provider-native options from `PROVIDERS.md`. Models without `xhigh` support use explicit `high` in council. Unknown/unsafe defaults require an explicit safe option or an unreachable rung; non-council defaults must be verified at most `high`. Shared reviewer contracts do not grant task reviews the council exception. Invoking a skill never changes the driver session or its ceiling.

Execute a plan by dispatching a fresh subagent per task, with wave/milestone task review selected by the effective risk tier (full two-stage review in T3).

**Standalone usability:** works standalone against any plan file across all supported hosts and providers without requiring `oneshot-state.md` or full `oneshot` pipeline state.

**Why subagents:** delegate tasks to agents with isolated context. By precisely crafting their instructions and context, they stay focused and succeed at their task. They never inherit this session's context or history: construct exactly what they need. This also preserves the main session's context for coordination work.

**Core principle:** fresh subagent per task + tier-appropriate review = high quality, fast iteration.

**Continuous execution:** do not pause to check in with the user between tasks. Execute all tasks from the plan without stopping. The only reasons to stop: BLOCKED status that cannot be resolved, ambiguity that genuinely prevents progress, or all tasks complete. "Should I continue?" prompts and progress summaries waste the user's time. They asked for the plan to run, so run it.

**Oneshot is the hub:** this skill is Phase 3 of the oneshot pipeline. Never delegate a whole plan or the whole pipeline to one subagent. Executing a plan always happens here; the main session orchestrates, subagents execute.

## Step 0: Routing Bootstrap

<HARD-GATE>
Before dispatching ANY subagent (`tester`, `implementer`, `implementer-deep`, `patch`, `task-reviewer`, `designer` or `planner`), verify all four bootstrap checks:
1. **Load `HARNESS.md` and `PROVIDERS.md` into context:** Check whether `# Kaiba - Cybernetic SDLC Harness` (`HARNESS.md`) AND the active provider profile routing table (`PROVIDERS.md`) are BOTH already loaded verbatim in this session. If either is missing, read `../_harness/HARNESS.md` and `../_harness/PROVIDERS.md` (or `../../HARNESS.md` and `../../PROVIDERS.md`) relative to this skill's directory NOW before taking any other action.
2. **Select the `HARNESS.md` Dispatch Adapter path (including lazy MCP servers):** Inspect both eager tools and any lazy-loaded MCP server schemas in your environment before choosing a subagent tool. Run the one-time session capability check required by `HARNESS.md` `## Dispatch Adapter` Path 1 when cross-provider orchestration tools are present (reading their lazy MCP schema files first when needed), and NEVER fall back to native same-session subagent tools while Path 1 orchestration tools are available. For Path 1, validate the `delegate_task` envelope before calling: `target: { providerInstanceId, model, options }`, explicit role, fresh `clientRequestId`, async default and selected isolation; never pass `modelSelection`, top-level `provider`, or `cwd`.
3. **Forbid same-model inheritance:** Every dispatch MUST resolve its exact `<provider>/<model> (<effort>)` rung from `PROVIDERS.md` (checking `../../state/quota-ledger.tsv`) and start with the header defined in `HARNESS.md` `## Dispatch Adapter`: seat dispatches (`scout`, `tester`, `implementer`, `implementer-deep`, `patch`, `reviewer-*`) carry `Role contract:` + `Rung:` (or `Rung:` only on autoloaded pinned seats), while `task-reviewer`, `designer`, `planner` and `design` carry `Rung:` only (no `Role contract:`, as they have no agent file). Spawning native `inherit`/same-model subagents when `PROVIDERS.md` routes roles across distinct providers or model families is forbidden.
4. **Forbid driver inline execution:** The main driver session orchestrates and NEVER writes implementation or production code inline. All implementation edits, test changes, and fixes MUST be performed through fresh subagents (`tester`, `implementer`, `implementer-deep`, or `patch`) routed via `HARNESS.md` Dispatch Adapter, except that accepted council findings may continue the authoring implementation thread when eligible under council Fixer continuity. Per-task review fixes and CI fixes still require fresh subagents. Writing code directly inline in the main orchestrator session is a hard protocol violation.
</HARD-GATE>

## Draft Delegation Adapter (shape/design/plan only)

This adapter is callable by the owning skill without invoking Phase 3 or executing a plan. Logical roles `designer` and `planner` are optional ad-hoc roles, not native agent files. A worker already executing either draft brief performs the scoped draft directly and returns; it MUST NOT re-dispatch, invoke the owning skill recursively, edit repository files, commit, execute a plan, or delegate children. This worker guard overrides artifact-writing and handoff instructions in any supplied skill text.

### Risk-tier gate

Read the effective `risk_tier` using the canonical oneshot Risk Tiers policy before walking the role ladder. This gate applies to calls from shape, plan, codebase-design and domain-modeling.

- `T1`: return to the owning driver's concise draft path without dispatching designer or planner.
- `T2`: delegate when the change spans multiple independent modules, alters module interfaces/seams, or requires architectural decisions. Use the concise driver draft path for cohesive single-feature work that meets none of those criteria, even when it touches multiple files or modules.
- `T3`: use the full existing profile-driven draft procedure. Standalone runs outside an active oneshot run and pre-upgrade runs retain this behavior.

When the tier calls for delegation, an absent optional role retains the legacy driver drafting path. A present role must be dispatched through its configured ladder and explicitly named backups; there is no silent driver fallback on exhaustion. A tier-policy skip is not an unavailable rung or a budget event.

The tier changes whether delegation is required, not the allowed role/model routes, permissions, effort, worker recursion guard, or who owns canonical docs and approvals. Do not repeat a draft for the same design scope when another owning skill has provided it. An explicit design-alternatives request retains its applicable design-it-twice contract.

Driver procedure for each requested draft:

1. After the Risk-tier gate selects delegation, load canonical `HARNESS.md` and `PROVIDERS.md` using Step 0 paths above. Look up the requested logical role. Absent role: return to the owning skill's legacy driver drafting path. Present role: drafting MUST be delegated; never silently substitute driver or implementation roles.
2. Walk that role's primary/fallback/last-resort with the Dispatch Adapter and Routing Rules: check quota ledger and run counts, privacy, capabilities, explicit safe effort at most `high`; record success/failure and demote as prescribed. Same-model alternates and backups must explicitly name this role; `*` generic backups and implementation sibling hand-offs are ineligible. If none is eligible, stop with the role's budget/unreachable report; do not draft inline.
3. **Scout first.** Before the first draft dispatch of a scope, dispatch `scout` (`role: "research"`, its own profile rungs) for a compressed `path:line` map of the code, docs and tests the draft touches, and put that map in the brief. The brief bounds exploration: start from the map; Read only files the map names, using offset/limit windows around the cited lines rather than whole files; no repo-wide searches or exploratory shell commands; when the map is not enough, return the specific gap as an open question instead of exploring (the driver answers it with another `scout`). Reason: design and planning rungs are the most expensive models, and every file they read is written to the prompt cache at their price and then re-read on every later turn.
4. T3 Code: call `orchestrator_capabilities` once before the first dispatch, then `delegate_task` with `role: "design"` (role: design), `target: { providerInstanceId, model, options }` (`target.providerInstanceId`, `target.model`, `target.options`) resolved from the selected profile rung, `isolation: "shared"`, a self-contained `task` brief and fresh `clientRequestId`. Use `mode: "async"` by default so long drafts do not hit the 3-minute MCP call deadline; use `mode: "wait"` when this turn requires an immediate short result, or as a startup-liveness probe (`timeoutMs: 45000`) on single blocking dispatches (`designer`, `planner`, `implementer-deep`) or the first dispatch to an unproven provider this session. Never pass `modelSelection`, top-level `provider`, or `cwd`. Apply the delegate lifecycle and startup-liveness rules below. Native Path 3 (OpenCode general task, Claude general-purpose, Codex `spawn_agent`) retains explicit profile model/options and the existing host reachability and safe-default checks; these ad-hoc roles have no native seat pin or agent file.
5. Start the brief with `Rung: <provider>/<model> (<effort>), privacy: <ok|trains>.` only; no `Role contract:` or invented agent path. Include `Logical role: designer|planner; scoped read-only draft worker`, the worker guard above, approved requirements, relevant file excerpts/paths, glossary terms, constraints and the owning skill's draft requirements. Request draft text, assumptions, alternatives/decisions, risks and open questions. Never delegate the whole workflow or pipeline.
6. Receive the draft through the delegate lifecycle below; follow `next` and end the turn when awaiting an async completion wakeup. Driver reads it against canonical docs and requirements, resolves open questions with the user, applies the draft to canonical artifacts, self-reviews and owns approvals, commits and phase advancement. Draft-only work does not enter code `author_models`/`author_families`; actual code authors still do. Author metadata is audit-only.

**T3 Code delegate lifecycle:** Save every returned `taskId` with its role, rung, scope and fresh `clientRequestId`; use a new request ID for every dispatch, replacement and review round. Retain `childThreadId` as storage/reference only. Never use `create_threads`, `t3_thread_launch`, or `t3_thread_interrupt` on `childThreadId`; use `t3_thread_send` on it only for council Fixer continuity (fixes to code that thread authored). Follow the returned `next`; end the turn when waiting for reactive completion. Never poll `task_status` before a completion wakeup. A timeout or missing reply neither approves work nor terminates the child: call `task_cancel` with the saved `taskId` for replaced, timed-out or aborted runs before starting a replacement. If the task ID was not returned, retain the original `clientRequestId` for recovery through the authoritative tool schema; do not blindly launch a duplicate.

**Startup liveness & sibling-wakeup straggler fallback:** Never sleep forever on a wedged `starting` child; always cancel and walk the ladder. For single blocking dispatches (`designer`, `planner`, `implementer-deep`) or the first dispatch to an unproven provider this session, probe startup liveness with `mode: "wait"` and `timeoutMs: 45000`: if `waitTimedOut: true` and `status == "starting"` (never left `starting`), immediately call `task_cancel` by `taskId`, mark that rung `unreachable` for the session, announce demotion, and immediately dispatch the next eligible ladder rung when one exists (if `status == "running"`, end the turn for async wakeup). For parallel task dispatches, on any sibling wakeup run one `t3_thread_read` (`view: "activity"`, `limit: 5`) on each still-pending child's `childThreadId`; if stuck in `status: "starting"` (`startedAt: null`, `>45s` past `requestedAt`), immediately `task_cancel` its `taskId`, mark that rung `unreachable` for the session, announce demotion, and immediately dispatch the next eligible ladder rung when one exists. If no eligible next rung remains: stop with `budget stop: <role>` at an operational terminal `last-resort` (or exhausted operational role), stop without an inline draft for exhausted `designer`/`planner`, skip unavailable `task-reviewer` after configured fallbacks with recorded reasons, apply `Seat lost` / captain handoff / `SKIPPED/unavailable` for council seats, or retain `FAIL` and stop for an unavailable required captain ruling.

**Shared review scope:** No scoped-file edits while shared-checkout reviewers run. The driver and all delegates must keep the reviewed files unchanged until every reviewer of that scope completes or is cancelled. Resolve cancellation before dispatching fixers; use `isolation: "worktree"` for overlapping parallel edits.

## When to Use

```dot
digraph when_to_use {
    "Have implementation plan?" [shape=diamond];
    "Have implementation plan?" -> "dispatch" [label="yes"];
    "Have implementation plan?" -> "shape first" [label="no"];
}
```

**Autonomous Subagent Isolation:**
In the cybernetic harness, the driver orchestrates and NEVER writes implementation code inline. All implementation occurs via isolated subagents:
- Fresh subagent per task, zero context pollution
- Tier-appropriate review after each task: policy skip in T1, merged in T2, spec compliance then code quality in T3
- Strict author-family tracking recorded per task commit
- Subagents can ask questions before and during work

## Working Branch & Worktrees

Work on a feature branch from a clean tree - either in the current checkout or inside a dedicated git worktree (created with the host's worktree tool when available, or `git worktree`). If the working tree is on `master` or `main`, create a feature branch or worktree before dispatching. Never develop on `master` or `main` without explicit user consent; `master`/`main` advances only via PR merge (the `land` skill handles that).

## The Process

This diagram illustrates the full T3 two-stage task-review path. T1 bypasses task reviews; T2 uses the merged review path defined under Review Stages. Tester and implementer steps are unchanged.

```dot
digraph process {
    rankdir=TB;

    subgraph cluster_per_task {
        label="Per Task";
        "Task has behaviour to test?" [shape=diamond];
        "Dispatch tester through the AGENTS.md Dispatch Adapter (red step, brief: tester-prompt.md)" [shape=box];
        "Dispatch implementer through the AGENTS.md Dispatch Adapter (brief: implementer-prompt.md + tester report)" [shape=box];
        "Implementer asks questions?" [shape=diamond];
        "Answer questions, provide context" [shape=box];
        "Implementer implements, runs suite, commits tests + impl (or stages in parallel mode), self-reviews" [shape=box];
        "Dispatch task-reviewer (spec) through the AGENTS.md Dispatch Adapter (spec-reviewer-prompt.md)" [shape=box];
        "Spec reviewer confirms code matches spec?" [shape=diamond];
        "Dispatch fresh fixer subagent for spec gaps" [shape=box];
        "Dispatch task-reviewer (quality) through the AGENTS.md Dispatch Adapter (quality-reviewer-prompt.md)" [shape=box];
        "Quality reviewer approves?" [shape=diamond];
        "Dispatch fresh fixer subagent for quality issues" [shape=box];
        "Mark task complete in the todo list" [shape=box];
    }

    "Read plan once, extract all tasks with full text, create todo list" [shape=box];
    "More tasks remain?" [shape=diamond];
    "Dispatch task-reviewer (final) through the AGENTS.md Dispatch Adapter" [shape=box];
    "Return to the controller with the final review verdict" [shape=box];
    "Oneshot: controller moves to verify (Phase 4), then land (Phase 5)" [shape=box style=filled fillcolor=lightgreen];
    "Standalone: run the verify skill yourself, then land" [shape=box];

    "Read plan once, extract all tasks with full text, create todo list" -> "Task has behaviour to test?";
    "Task has behaviour to test?" -> "Dispatch tester through the AGENTS.md Dispatch Adapter (red step, brief: tester-prompt.md)" [label="yes"];
    "Task has behaviour to test?" -> "Dispatch implementer through the AGENTS.md Dispatch Adapter (brief: implementer-prompt.md + tester report)" [label="no - mechanical"];
    "Dispatch tester through the AGENTS.md Dispatch Adapter (red step, brief: tester-prompt.md)" -> "Dispatch implementer through the AGENTS.md Dispatch Adapter (brief: implementer-prompt.md + tester report)";
    "Dispatch implementer through the AGENTS.md Dispatch Adapter (brief: implementer-prompt.md + tester report)" -> "Implementer asks questions?";
    "Implementer asks questions?" -> "Answer questions, provide context" [label="yes"];
    "Answer questions, provide context" -> "Dispatch implementer through the AGENTS.md Dispatch Adapter (brief: implementer-prompt.md + tester report)";
    "Implementer asks questions?" -> "Implementer implements, runs suite, commits tests + impl (or stages in parallel mode), self-reviews" [label="no"];
    "Implementer implements, runs suite, commits tests + impl (or stages in parallel mode), self-reviews" -> "Dispatch task-reviewer (spec) through the AGENTS.md Dispatch Adapter (spec-reviewer-prompt.md)";
    "Dispatch task-reviewer (spec) through the AGENTS.md Dispatch Adapter (spec-reviewer-prompt.md)" -> "Spec reviewer confirms code matches spec?";
    "Spec reviewer confirms code matches spec?" -> "Dispatch fresh fixer subagent for spec gaps" [label="no"];
    "Dispatch fresh fixer subagent for spec gaps" -> "Dispatch task-reviewer (spec) through the AGENTS.md Dispatch Adapter (spec-reviewer-prompt.md)" [label="re-review"];
    "Spec reviewer confirms code matches spec?" -> "Dispatch task-reviewer (quality) through the AGENTS.md Dispatch Adapter (quality-reviewer-prompt.md)" [label="yes"];
    "Dispatch task-reviewer (quality) through the AGENTS.md Dispatch Adapter (quality-reviewer-prompt.md)" -> "Quality reviewer approves?";
    "Quality reviewer approves?" -> "Dispatch fresh fixer subagent for quality issues" [label="no"];
    "Dispatch fresh fixer subagent for quality issues" -> "Dispatch task-reviewer (quality) through the AGENTS.md Dispatch Adapter (quality-reviewer-prompt.md)" [label="re-review"];
    "Quality reviewer approves?" -> "Mark task complete in the todo list" [label="yes"];
    "Mark task complete in the todo list" -> "More tasks remain?";
    "More tasks remain?" -> "Task has behaviour to test?" [label="yes"];
    "More tasks remain?" -> "Dispatch task-reviewer (final) through the AGENTS.md Dispatch Adapter" [label="no"];
    "Dispatch task-reviewer (final) through the AGENTS.md Dispatch Adapter" -> "Return to the controller with the final review verdict";
    "Return to the controller with the final review verdict" -> "Oneshot: controller moves to verify (Phase 4), then land (Phase 5)" [label="running as Phase 3"];
    "Return to the controller with the final review verdict" -> "Standalone: run the verify skill yourself, then land" [label="no oneshot"];
}
```

Final handoff: return to the controller with the tier-appropriate task-review result, including explicit T1 policy skips or T2 merged-review receipts. Inside oneshot, the controller moves to verify (Phase 4) and then land (Phase 5). Do not call land from inside dispatch when running as Phase 3.

Standalone (no oneshot): after final review PASS or explicitly recorded configured unavailability, with zero unresolved blocking findings, run the verify skill yourself, then land.

**Closed review eligibility:** Apply the active profile's review allowlist to task reviews, council seats, captain rulings, backups, and single-provider recovery. Never introduce an excluded model to fill a seat. Self-review is allowed; authorship never filters eligibility or captaincy. Skip unavailable reviewers after configured fallback attempts; record skips and proceed with green verification.

## Model Routing

Skills never hardcode model IDs. Route every subagent by role through the active provider profile (`PROVIDERS.md`) and the AGENTS.md Routing Rules, dispatching through the AGENTS.md Dispatch Adapter (which selects the host dispatch path per rung; if `HARNESS.md` and `PROVIDERS.md` are not already in context, read `../_harness/HARNESS.md` and `../_harness/PROVIDERS.md` or `../../HARNESS.md` and `../../PROVIDERS.md` relative to this skill's directory; quota ledger read/updated via shell at `../../state/quota-ledger.tsv`). Every dispatch names a rung so nothing inherits the main session model by accident. Every dispatch, ad-hoc ones included (`task-reviewer`, `design`), obeys the AGENTS.md context-scoped effort ceiling: non-council rungs run at or below `high`; only council seats/rulings may use profile-configured `xhigh`.

**Testing and implementation seats** (models and effort levels per the active provider profile; native pin rendered at install):
- `tester` - the red-step test author and script runner (rungs from the active provider profile). For any plan task with behaviour to test, dispatch `tester` first (`tester-prompt.md`) to write the failing tests, run them, confirm they fail for the right reason, and leave them uncommitted in the working tree.
- `implementer` - the default implementation seat (rungs from the active provider profile). Dispatched after `tester` with the `tester`'s report (`implementer-prompt.md`) to make the red tests pass, refactor, run the suite, and commit `tester` tests + implementation together; for mechanical tasks with no new behaviour to test, dispatch `implementer` directly (skip `tester`). Parallel fan-out dispatches several `implementer` instances concurrently.
- `implementer-deep` - the heavy-reasoning seat reserved for complex multi-file architecture tasks and difficult bugs escalated by `debug`.

On a usage-limit/429 error (`exhausted`, recorded in `<dest>/state/quota-ledger.tsv`), an `unreachable` rung, a failed `transient` retry, or a soft-cap reserved pool: stop at the operational terminal boundary; otherwise follow the AGENTS.md Routing Rules (quota pools & ledger, failure classes, soft cap & reserve, same-model alternate, and backup ladder walk) to re-dispatch the same role on the next eligible rung (a `## Backup ladder` row with the identical model on another eligible pool first, then the next rung of its ladder in the active provider profile), announce the demotion, and continue. Only without explicit last-resort, an implementation seat (`implementer`, `implementer-deep`) with no reachable ladder rung hands the task to the other implementation seat (`implementer-deep` <-> `implementer`, never revisiting an exhausted seat) before walking `## Backup ladder` (`backup: <role> -> <provider>/<model>`); when no eligible non-review rung remains after the backup ladder, stop and report `budget stop: <role>` with exhausted pools and `earliest resume` per AGENTS.md Routing Rules (budget stop & resume). After each task commit, the controller records the implementing rung's family (and the `tester` rung's family when `tester`-written tests are committed) for audit attribution (oneshot Phase 3, step 7).

**Stage reviewers dispatch ad-hoc:** merged, spec, quality and final reviewers use configured `task-reviewer` ladders/backups without authorship filters. Fresh context and explicit rung each time. Skip unavailable task reviewers after fallbacks, recording attempts/reasons; green verification and actual findings remain required.

**Seat matrix (route every test/implementation step through a named seat agent; models and effort levels per the active provider profile):**
- Red step for a task with behaviour to test -> `tester` (writes failing tests in the working tree without committing), followed by `implementer` (green + refactor + commit).
- 1-2 file mechanical, CSS, copy, config, or rename edits needing no test run -> actively prefer `patch` instead of spawning a heavy `implementer` run.
- Default cohesive task work (group related small edits into cohesive tasks rather than micro-task sprawl) and parallel fan-out -> `implementer`.
- Multi-file architecture, concurrency, or a bug that resisted one standard attempt -> `implementer-deep`.

Confidential briefs: when a task brief is marked confidential, only the AGENTS.md Routing Rules privacy gate applies (`privacy: trains` rungs in the active provider profile auto-skip); demote straight to the next privacy-safe rung and announce. There is no seat preference for confidential work.

## Handling Implementer Status

Implementer subagents report one of four statuses. Handle each appropriately:

**DONE:** proceed according to the active tier's Review Stages.

**DONE_WITH_CONCERNS:** the implementer completed the work but flagged doubts. Read the concerns before proceeding. If they concern correctness or scope, address them before review. If they are observations (e.g. "this file is getting large"), note them and proceed to review.

**NEEDS_CONTEXT:** the implementer needs information that was not provided. Provide the missing context and re-dispatch.

**BLOCKED:** the implementer cannot complete the task. Assess the blocker:
1. Context problem: provide more context, re-dispatch with the same rung
2. Task needs more reasoning: re-dispatch on a stronger rung of the ladder
3. Task too large: break it into smaller pieces
4. Plan itself is wrong: escalate to the user

**Never** ignore an escalation or force the same rung to retry without changes. If the implementer said it is stuck, something needs to change.

## Review Stages

Resolve the effective `risk_tier` before each task review and final review. If Phase 3 discovers a higher-risk surface, use the escalated tier for affected tasks before completing them. Standalone dispatch without active tier state retains T3 behavior.

All selected task reviews use configured `task-reviewer` rungs at no more than high effort. Self-review is allowed. Never widen the profile allowlist. Existing findings remain blocking where applicable; configured unavailability is recorded as skipped and is not PASS.

### T1: Policy skip

After the tester/implementer task completes, skip per-task Stage 1 and Stage 2 reviews. Record:

`task_review: skipped reason=risk-tier-T1 task=<task-id> head=<sha>`

Also skip the final task review. This is a policy skip, not provider unavailability, and does not waive deterministic verification.

### T2: Merged review (wave / milestone checkpoints)

Run `task-reviewer` at **wave / milestone checkpoints** (every 2-4 cohesive tasks, or at vertical-slice, UI, stateful, or contract boundaries; a single-task or single-wave plan reviews that wave boundary) rather than after every trivial 1-file task. At each checkpoint, dispatch one fresh task-reviewer using `merged-reviewer-prompt.md` against the wave diff (`<wave-base>..HEAD`) to check spec compliance and code quality together.

A clean or yellow-only result may PASS. Verify findings against actual code. Upgrade any yellow that is a real in-scope correctness, security or data-loss bug to red. Reject unsupported findings with evidence. Auto-defer valid yellows using:

`backlog: <finding line> (auto-deferred: T2 task review)`

Confirmed reds block. Resolve them with at most 1 fresh fixer + 1 fresh merged re-check. The re-check reviews the new integrated HEAD using the same merged prompt and a new task/request ID. A persistent red after that loop routes to debug or an explicit failed-task stop; never silently pass or start a second ordinary merged-review fix loop. A missing or unavailable re-check cannot erase a standing red. An unexpected FAIL vote without red findings cannot be silently converted to PASS: an unexplained FAIL is a blocking review result; resolve it with evidence before task completion (or route to debug or an explicit failed-task stop).

Run one merged review per wave/milestone checkpoint and omit the separate final task review. On configured reviewer unavailability, record the skip and retain existing findings and full deterministic verification.

### T3: Full sequential task review (wave / milestone checkpoints)

Batch routine tasks into **wave / milestone checkpoints** (every 2-4 cohesive tasks, or at vertical-slice, UI, stateful, or contract boundaries; a standalone critical security, migration, or contract task is its own checkpoint) rather than spawning two reviewers on every trivial 1-file micro-task. Both review stages dispatch fresh reviewer subagents that follow the council review contract. Use the reviewer instruction block from `skills/council/SKILL.md` verbatim for each single reviewer; never invoke the council skill itself for a task review. Verify findings against actual code before dispatching fixes.

- **Stage 1, spec compliance:** dispatch a fresh task-reviewer using `spec-reviewer-prompt.md`; verify the implementer built what was requested, nothing more, nothing less, and preserved tester-written tests unless the report supplies a valid reason.
- **Stage 2, code quality:** after Stage 1 passes or is explicitly recorded unavailable, dispatch another fresh task-reviewer using `quality-reviewer-prompt.md`; verify the implementation is well-built. Unresolved Stage 1 findings block Stage 2.

In T3 two-stage mode these are separate, sequential dispatches. Never combine Stage 1 and Stage 2 into one prompt or launch them concurrently. After all tasks complete, run the separate final task review.

### Review transport and lifecycle

For every selected review, in T3 Code use `delegate_task` with `role: "review"`, `mode: "async"` by default (except single blocking dispatches such as `designer`, `planner`, `implementer-deep`, or captain ruling, and the first dispatch to an unproven provider this session, which probe startup liveness with `mode: "wait"` and `timeoutMs: 45000`), `target: { providerInstanceId, model, options }`, a fresh `clientRequestId`, a self-contained `task` and `isolation: "shared"`. Apply the saved `taskId`/`task_cancel` lifecycle above to every initial review and re-check.

No scoped-file edits while shared-checkout reviewers run. Reviewers do not edit; driver and implementation delegates also wait until all reviewers of that scope finish or are cancelled. Re-checks and fixes use fresh dispatches, including fresh task IDs and request IDs. The same model may author and review. Record unavailable selected stages as skipped after configured fallbacks; unresolved blocking findings still block.

## Prompt Templates

- `tester-prompt.md` - template: dispatch the `tester` seat agent for the TDD red step (write failing tests only, confirm failure reason, never commit)
- `implementer-prompt.md` - template: dispatch the `implementer` seat agent with the task brief and the `tester`'s red-step report
- `spec-reviewer-prompt.md` - template for dispatching the spec compliance reviewer
- `quality-reviewer-prompt.md` - template for dispatching the code quality reviewer (council format)
- `merged-reviewer-prompt.md` - template for the T2 combined spec compliance and code quality review; red-only blocking

## Example Workflow

T3 example (full sequential task review):

```
[Announce] Running dispatch on this plan.

[Read plan file once: docs/plans/feature-plan.md]
[Extract all 5 tasks with full text and context]
[Create todo list with all tasks]

Task 1: Hook installation script (has behaviour to test)

[Get Task 1 text and context (already extracted)]
[Dispatch `tester` through the AGENTS.md Dispatch Adapter with the brief from `tester-prompt.md`]
Tester:
  - Status: DONE (mode: red-step)
  - Wrote failing tests in test/install-hook.test.ts (uncommitted in working tree)
  - Command: npm test -- test/install-hook.test.ts
  - Result: 5 failing ("installHook is not a function")

[Dispatch `implementer` through the AGENTS.md Dispatch Adapter with the brief from `implementer-prompt.md` (full task text + `tester` red-step report + context)]

Implementer: "Before I begin - should the hook be installed at user or system level?"

You: "User level (~/.config/my-tool/hooks/)"

Implementer: "Got it. Implementing now..."
[Later] Implementer:
  - Started from tester's 5 red tests in test/install-hook.test.ts
  - Implemented install-hook command, 5/5 passing
  - Self-review: found I missed --force flag, added test + implementation
  - Committed tester tests + implementation together (or staged in parallel mode)

[Dispatch `task-reviewer` (spec) through the AGENTS.md Dispatch Adapter]
Spec reviewer: PASS - all requirements met, tester tests intact, nothing extra

[Get git SHAs, dispatch `task-reviewer` (quality) through the AGENTS.md Dispatch Adapter]
Quality reviewer: Strengths: good test coverage, clean. Findings: none. Verdict: PASS.

[Mark Task 1 complete on the feature branch]

Task 2: Recovery modes (has behaviour to test)

[Dispatch `tester` through the AGENTS.md Dispatch Adapter with the brief from `tester-prompt.md`]
Tester:
  - Status: DONE (mode: red-step)
  - Wrote 8 failing tests in test/recovery.test.ts

[Dispatch `implementer` through the AGENTS.md Dispatch Adapter with the brief from `implementer-prompt.md` (full task text + `tester` report + context)]

Implementer: [No questions, proceeds]
Implementer:
  - Added verify/repair modes
  - 8/8 tests passing
  - Self-review: all good
  - Committed tester tests + implementation together (or staged in parallel mode)

[Dispatch `task-reviewer` (spec) through the AGENTS.md Dispatch Adapter]
Spec reviewer: FAIL. Findings:
  - red: missing progress reporting (spec says "report every 100 items")
  - red: extra --json flag added, not requested

[Dispatch fresh fixer subagent for spec findings]
Fresh fixer: Removed --json flag, added progress reporting

[Spec reviewer reviews again]
Spec reviewer: PASS

[Dispatch `task-reviewer` (quality) through the AGENTS.md Dispatch Adapter]
Quality reviewer: Strengths: solid. Findings: yellow: magic number (100)

[Dispatch fresh fixer subagent for quality findings]
Fresh fixer: Extracted PROGRESS_INTERVAL constant

[Quality reviewer reviews again]
Quality reviewer: PASS

[Mark Task 2 complete]

...

[After all tasks]
[Dispatch `task-reviewer` (final) through the AGENTS.md Dispatch Adapter for the entire implementation]
Final reviewer: All requirements met, ready to merge

[Return to the controller with the final review verdict]
[Inside oneshot: controller moves to verify (Phase 4), then land (Phase 5). Standalone: run the verify skill yourself, then land]
```

## Parallel Fan-out

The fresh-context rule applies to parallel work too. When multiple unrelated failures appear (different test files, different subsystems, different bugs), sequential investigation wastes time. Each independent piece can happen concurrently.

**Core rule:** one agent per independent problem domain. Let them work concurrently.

### When to Fan Out

```dot
digraph when_to_fan_out {
    "Multiple failures?" [shape=diamond];
    "Are they independent?" [shape=diamond];
    "Single agent investigates all" [shape=box];
    "One agent per problem domain" [shape=box];
    "Can they work in parallel?" [shape=diamond];
    "Sequential agents" [shape=box];
    "Parallel fan-out" [shape=box];

    "Multiple failures?" -> "Are they independent?" [label="yes check next"];
    "Multiple failures?" -> "Single agent investigates all" [label="no, only one"];
    "Are they independent?" -> "Single agent investigates all" [label="no - related"];
    "Are they independent?" -> "Can they work in parallel?" [label="yes"];
    "Can they work in parallel?" -> "Parallel fan-out" [label="yes"];
    "Can they work in parallel?" -> "Sequential agents" [label="no - shared state"];
}
```

**Use when:**
- 3+ test files failing with different root causes
- Multiple subsystems broken independently
- Each problem can be understood without context from the others
- No shared state between investigations

**Don't use when:**
- Failures are related (fixing one might fix the others)
- Need to understand full system state
- Agents would interfere with each other

### The Pattern

**1. Identify independent domains.** Group failures by what is broken:
- File A tests: tool approval flow
- File B tests: batch completion behavior
- File C tests: abort functionality

Each domain is independent: fixing tool approval does not affect abort tests.

**2. Create focused agent tasks.** Each agent gets:
- Specific scope: one test file or subsystem
- Clear goal: make these tests pass
- Constraints: don't change other code
- Expected output: summary of what was found and fixed

**3. Dispatch in parallel.**

```text
Task: "Fix agent-tool-abort.test.ts failures"
Task: "Fix batch-completion-behavior.test.ts failures"
Task: "Fix tool-approval-race-conditions.test.ts failures"
All three run concurrently as fresh subagents.
Cache-warm stagger: when two or more children in one batch share provider and model, dispatch the first with `mode: "wait"` and `timeoutMs: 20000` (a timeout does not cancel the child; track it like any async dispatch), then dispatch the rest async. They reuse the first child's cached system prompt and tool definitions (about 30k tokens per child) instead of each writing them. Children on different models (council seats) gain nothing and dispatch together.
Parallel mode: when subagents share the same working tree/worktree, pass `Parallel: true` in each brief; implementer seats then leave their work staged instead of committing, and the main session commits each returned seat serially to avoid index contention. `tester` red steps in a shared working tree must run serially per task (or in per-task isolated worktrees) so uncommitted red tests from one task do not pollute another task's test run or staged commit. (If each parallel task runs in its own isolated worktree, `Parallel: false` is safe within that worktree.)
```

**4. Review and integrate.** When agents return:
- Read each summary
- Verify fixes don't conflict
- Run the full test suite (the verify skill checks)
- Integrate all changes

### Agent Prompt Structure

Good fan-out prompts are:
1. Focused - one clear problem domain
2. Self-contained - all context needed to understand the problem
3. Specific about output - what should the agent return?

```markdown
Fix the 3 failing tests in src/agents/agent-tool-abort.test.ts:

1. "should abort tool with partial output capture" - expects 'interrupted at' in message
2. "should handle mixed completed and aborted tools" - fast tool aborted instead of completed
3. "should properly track pendingToolCount" - expects 3 results but gets 0

These are timing/race condition issues. Your task:

1. Read the test file and understand what each test verifies
2. Identify root cause - timing issues or actual bugs?
3. Fix by:
   - Replacing arbitrary timeouts with event-based waiting
   - Fixing bugs in abort implementation if found
   - Adjusting test expectations if testing changed behavior

Do NOT just increase timeouts - find the real issue.

Return: summary of what you found and what you fixed.
```

### Common Mistakes

- Too broad: "Fix all the tests" - agent gets lost. Fix: scope to one file.
- No context: "Fix the race condition" - agent does not know where. Fix: paste the error messages and test names.
- No constraints: agent might refactor everything. Fix: "Do NOT change production code" or "Fix tests only".
- Vague output: "Fix it" - you do not know what changed. Fix: "Return summary of root cause and changes".

### When NOT to Fan Out

- Related failures: fixing one might fix the others, investigate together first
- Full context needed: understanding requires seeing the entire system
- Exploratory debugging: don't know what is broken yet (use the debug skill first)
- Shared state: agents would interfere (editing same files, same resources)

### Fan-out Example from Practice

6 test failures across 3 files after major refactoring:
- agent-tool-abort.test.ts: 3 failures (timing issues)
- batch-completion-behavior.test.ts: 2 failures (tools not executing)
- tool-approval-race-conditions.test.ts: 1 failure (execution count = 0)

Decision: independent domains. Abort logic separate from batch completion, separate from race conditions. 3 agents dispatched in parallel:

- Agent 1: replaced timeouts with event-based waiting
- Agent 2: fixed event structure bug (threadId in wrong place)
- Agent 3: added wait for async tool execution to complete

Integration: all fixes independent, no conflicts, full suite green. 3 problems solved in the time of 1.

### Verification After Fan-out

1. Review each summary, understand what changed
2. Check for conflicts: did agents edit the same code?
3. Run the full suite, verify all fixes work together
4. Spot check: agents can make systematic errors

## Advantages

**Quality gates:**
- Self-review catches issues before handoff
- Tier-appropriate review; T3 uses two stages: spec compliance, then code quality
- Review loops ensure fixes actually work
- Spec compliance prevents over/under-building
- Code quality ensures the implementation is well-built

**Efficiency gains:**
- No file reading overhead: the controller provides full text
- Controller curates exactly the context needed
- Subagent gets complete information upfront
- Questions surface before work begins, not after

**Costs:**
- More subagent invocations (implementer + 0/1/2 reviewers per task by tier, plus any required fixes/re-checks)
- Controller does more prep work (extracting all tasks upfront)
- Review loops add iterations
- Still cheaper than debugging later

## Red Flags - Never

- Start implementation on master/main without explicit user consent
- Skip reviews required by the active risk tier
- Proceed with unresolved blocking issues
- Dispatch multiple implementation subagents in parallel when they can collide (fan-out governs the independent case)
- Push a subagent to read the plan file (provide full text instead)
- Skip scene-setting context (the subagent needs to know where the task fits)
- Ignore subagent questions (answer before letting them proceed)
- Accept "close enough" on spec compliance (spec reviewer found issues = not done)
- Skip required re-checks after fixing blocking findings
- Let implementer self-review replace a tier-required actual review
- In T3, start code quality review before spec review passes or is explicitly recorded unavailable (wrong order)
- Move to the next task while any review has unresolved blocking findings
- Hardcode a model ID (route by role through the active provider profile and AGENTS.md)
- Violate plan task dependency order

**If the subagent asks questions:** answer clearly and completely, provide additional context if needed, don't rush into implementation.

**If the reviewer finds issues:** T2 uses only the merged-review fix cap and deferral rules under Review Stages. In T3, after the reviewer completes or is cancelled, dispatch a fresh fixer for the confirmed findings and then a fresh reviewer re-check with the findings and objections in its brief; repeat until approved. Never skip the re-review. Caps: at most 3 fix attempts per task, then route through the debug skill; at most 2 debug rotations; past that STOP and escalate to the user with the exact failing state. Budget exhaustion stops required non-review work; unavailable reviews are recorded as skipped, with unresolved findings still blocking.

**If the subagent fails the task:** dispatch a fix subagent with specific instructions. Don't fix manually (context pollution). If the failure is a bug to root-cause, route through the debug skill first, then re-dispatch.

## Integration

**Required workflow skills:**
- Invoke the `plan` skill via the skill tool: creates the plan this skill executes
- Read the `council` skill's reviewer instruction block for T3 task reviews; never invoke the council workflow itself for task reviews
- Invoke the `verify` skill via the skill tool: after the tier-appropriate task review outcome with no unresolved blocking findings, run tests/lint/typecheck/build on the final state
- Invoke the `land` skill via the skill tool: completes development after verify

**Subagents follow:**
- Invoke the `tdd` skill via the skill tool: each task implements failing-test-first

**Routing:**
- The active provider profile (`PROVIDERS.md`) holds model ladders per role; AGENTS.md holds the routing rules and Dispatch Adapter; never model IDs in skill text

**Oneshot:** dispatch is the execution phase of the oneshot pipeline. The pipeline hub lives in the oneshot skill; it enters here at Phase 3 with a user-approved plan. Verify and council follow it inside that pipeline, but this skill runs correctly standalone against any plan file.
