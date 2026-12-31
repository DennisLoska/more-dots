---
name: council
description: Use when a change, branch, PR, or diff needs review before merge - says "council", "review this", or oneshot Phase 6. Available configured reviewers on distinct active models review in parallel, a review captain rules on every finding (accept, defer to backlog, reject), and fix rounds loop until consensus. Also carries receiving-side rigor for feedback.
---

# Council

**Context-scoped effort ceiling:** Non-council work, including driver sessions, defaults, advisory/design work, task-reviewer, fixing and testing, must never request or inherit effort above `high`. Only runtime council reviewer-a/b/c seats and fresh captain rulings may use profile-configured `xhigh`; council is the only skill permitting above high, with maximum `xhigh`. `max`, `ultra`, `ultrathink`, `ultracode`, and equivalent higher levels are forbidden everywhere. Verify provider capabilities before dispatch; use explicit provider-native options from `PROVIDERS.md`. Models without `xhigh` support use explicit `high` in council. Unknown/unsafe defaults require an explicit safe option or an unreachable rung; non-council defaults must be verified at most `high`. Shared reviewer contracts do not grant task reviews the council exception. Invoking a skill never changes the driver session or its ceiling.

Review by the available members of the configured council (`reviewer-a`, `reviewer-b`, and optional `reviewer-c`), a captain ruling on their findings, then disciplined application of what was accepted. A configured seat has a validated primary in the active `PROVIDERS.md`; an unconfigured seat (`reviewer-c` omitted) has no dispatch, skip record, availability penalty or budget cost.

**Standalone usability:** works directly on any diff, branch, PR, or file set across all supported hosts and providers without requiring `oneshot-state.md`, spec/plan files, or a full `oneshot` run (write `oneshot-state.md` in a git repo when handing off to `land`, never fail if absent).

**Why:** One reviewer = one blind spot. Distinct models = distinct failure patterns. Agreement matters more than any single opinion, and a captain keeps valid-but-out-of-scope findings from blocking a change: they become backlog tickets instead of fix rounds.

**Model routing:** Reviewer seats `reviewer-a` (review captain), `reviewer-b`, and `reviewer-c` come from the active provider profile (`PROVIDERS.md`), routed by the `HARNESS.md` (`AGENTS.md`) Routing Rules (quota pools & ledger, failure classes, soft cap & reserve, same-model alternate, captain ladder precedence, balanced seat fallback, seat distinctness, single-provider review, context-scoped effort ceiling, backup ladder walk, and budget stop & resume) and Dispatch Adapter (if `HARNESS.md` and `PROVIDERS.md` are not already in context, read `../_harness/HARNESS.md` and `../_harness/PROVIDERS.md` or `../../HARNESS.md` and `../../PROVIDERS.md` relative to this skill's directory; quota ledger read/updated via shell at `../../state/quota-ledger.tsv`). Never hardcode IDs. On usage-limit/429 (`exhausted`), an `unreachable` rung, a failed `transient` retry, or a soft-cap skip: re-seat per Fallback mechanics below and announce the demotion.

**Closed review eligibility:** Council seats and captain rulings use only the active profile's reviewer-a/b/c ladders, council backups, and single-provider rows. Task reviews use their separate task-reviewer ladders/backups at at most high; never use those rows to fill a council seat. Never introduce an excluded model to fill a seat. Self-review is allowed. Authorship never filters candidates or transfers captaincy. Unavailable members are skipped; remaining members proceed.

**Availability:** Try all configured seats and permitted fallbacks, subject to the Risk Tiers seating policy in Request phase. Record `council_member: <seat> <provider/model> status=<reviewed|skipped> reason=<reason> head=<sha>` for attempted/skipped members. One available reviewer may PASS regardless of provider count, inside or outside oneshot. The sole reviewer is captain; rulings are fresh on that same captain. Obtain its final real `reviewer_vote: PASS|FAIL reviewer=<provider/model> head=<sha>` after rulings, never infer a vote. Require zero unresolved accepted findings and green actual checks (no no-tests exception).

Canonical single verdict: `council_verdict: PASS|FAIL round=<n> mode=single reviewer=<provider/model> head=<sha>`. Zero available reviewers means review skipped: `council_verdict: SKIPPED round=<n> mode=unavailable head=<sha>`, never PASS. Record every configured attempt/skip with reasons. A skipped review with green actual checks and matching local/remote HEAD permits land to merge; no no-tests exception. Availability cannot erase a prior FAIL or unresolved accepted findings. Provider counts and provider audits are not gates.

## Step 0: Routing Bootstrap

<HARD-GATE>
Before dispatching ANY council reviewer, captain ruling, or fixer subagent, verify all three bootstrap checks:
1. **Load `HARNESS.md` and `PROVIDERS.md` into context:** Check whether `# Kaiba - Cybernetic SDLC Harness` (`HARNESS.md`) AND the active provider profile routing table (`PROVIDERS.md`) are BOTH already loaded verbatim in this session. If either is missing, read `../_harness/HARNESS.md` and `../_harness/PROVIDERS.md` (or `../../HARNESS.md` and `../../PROVIDERS.md`) relative to this skill's directory NOW before taking any other action.
2. **Select the `HARNESS.md` Dispatch Adapter path (including lazy MCP servers):** Inspect both eager tools and any lazy-loaded MCP server schemas in your environment before choosing a subagent tool. Run the one-time session capability check required by `HARNESS.md` `## Dispatch Adapter` Path 1 when cross-provider orchestration tools are present (reading their lazy MCP schema files first when needed), and NEVER fall back to native same-session subagent tools while Path 1 orchestration tools are available.
3. **Resolve configured seats:** Every seat and captain ruling resolves an explicit rung from `PROVIDERS.md`, with `Role contract:` + `Rung:` where required. Simultaneously active seats use pairwise-distinct models. Self-review is allowed. Apply quota, reachability, privacy and effort checks; skip unavailable members without an availability stop.
</HARD-GATE>

## Request phase

1. **Scope:** diff of the branch (git diff against target), or PR, or given files. Read spec + plan when present.
2. **Seating:** Resolve the effective `risk_tier` from active oneshot state using the canonical Risk Tiers policy in `../oneshot/SKILL.md`. Inside an active run (including standalone council invocation), require a valid diff-audit `risk_tier_audit:` receipt for the current HEAD before seating; an intake or plan audit alone is insufficient. If missing, invalid or stale, audit the branch diff against its base, append the canonical Phase 6 audit receipt, and apply and record any required escalation before seating reviewers under the resulting effective tier. Outside active oneshot, use legacy T3 behavior. Only configured seats (those with a validated primary in `PROVIDERS.md`: `reviewer-a`, `reviewer-b`, and optional `reviewer-c`) participate; an unconfigured seat has no dispatch, skip record, availability penalty or budget cost. For T1 try configured seats A -> B -> C and their configured ladders until one healthy configured reviewer is seated. Record every remaining unselected configured seat as `council_member: <seat> <provider/model> status=skipped reason=tier-limit-T1 head=<sha>`; this is an intentional policy cap, not provider unavailability or a budget event. T2/T3 try all available configured seats under the existing availability routing, keeping simultaneously active models distinct: one shared fallback model can occupy only one active seat, so if all distinct primaries are unavailable and only that shared fallback is reachable, the first eligible configured seat in `A -> B -> C` order claims it and the council runs in `mode=single`. When only one provider is reachable, its `## Single-provider review` rows remain recovery candidates. Never edit the profile or widen the allowlist. Record all attempted/skipped configured members with reasons and HEAD; choose mode from the remaining active seats relative to configured seats. If a T1 selected reviewer becomes unavailable during dispatch, finish its configured fallback handling before trying the next configured seat. Record actual attempt failures separately from intentional policy skips. If zero reviewers can be seated, retain `council_verdict: SKIPPED round=<n> mode=unavailable head=<sha>` with the current round number and actual attempt/skip reasons; never use `reason=tier-limit-T1` to justify zero available reviewers.
3. **Captain:** `reviewer-a` holds the captaincy. If Seat A has no eligible rung, captaincy passes to the first healthy configured seat in order `reviewer-b`, `reviewer-c` (when configured). Write `captain: <seat> <provider>/<model>` with `head=<sha>` to the state artifact (update it whenever captaincy or the captain's rung changes).
4. **Dispatch all selected active configured seats in parallel** through the AGENTS.md Dispatch Adapter, one fresh subagent each for the selected configured seats (`reviewer-a`, `reviewer-b`, and optional `reviewer-c`), with explicitly resolved configured rungs. Same scope, same instruction block (the captain reviews exactly like the other seats; its ruling comes later as a separate dispatch). Every dispatch names a rung from the active provider profile, so no seat ever inherits the main session model. In single mode the selected sole reviewer is the captain, when only one reviewer is available.

**T3 Code review dispatch:** Every task-review stage, council seat and captain ruling uses `delegate_task` with `role: "review"`, `mode: "async"` by default (except single blocking dispatches such as `designer`, `planner`, `implementer-deep`, or captain ruling, and the first dispatch to an unproven provider this session, which probe startup liveness with `mode: "wait"` and `timeoutMs: 45000`), `target: { providerInstanceId, model, options }` resolved from its permitted profile rung, a fresh `clientRequestId`, a self-contained `task` and `isolation: "shared"` for the stable review checkout. Never pass `modelSelection`, top-level `provider`, or `cwd`. Save the returned `taskId` with the reviewed HEAD, scope, seat/stage, rung and request ID; every re-check, replacement and round gets a new request ID and fresh dispatch.

**Delegate lifecycle:** Retain `childThreadId` as storage/reference only; never use `create_threads`, `t3_thread_launch`, or `t3_thread_interrupt` on it, and use `t3_thread_send` on it only for Fixer continuity below. Follow `next` and end the turn when awaiting a reactive completion wakeup. Never poll `task_status` before a completion wakeup. Timeout or missing output is neither approval nor child termination: call `task_cancel` with the saved `taskId` for replaced, timed-out or aborted runs before starting a replacement. A missing task ID requires recovery using the original request ID and authoritative tool schema, never a blind duplicate.

**Parallel seat startup liveness & sibling-wakeup straggler fallback:** Never go back to sleep waiting for a wedged `starting` seat. When dispatching seats in parallel, if a seat targets an unproven provider this session (or for any captain ruling), probe startup liveness with `mode: "wait"` and `timeoutMs: 45000`: if `waitTimedOut: true` and `status == "starting"` (never left `starting`), immediately call `task_cancel` by `taskId`, mark that rung `unreachable` for the session, announce `seat <seat> stuck in starting (>45s), demoted to <next>`, and immediately dispatch its next eligible fallback rung per Fallback mechanics (or if no eligible rung remains: apply `Seat lost` / captain handoff / `SKIPPED/unavailable` for a council seat, or retain `FAIL` and unresolved findings and stop for a required captain ruling); if `status == "running"`, finish dispatching any remaining selected seats for the round and end the turn for async wakeup only after all selected seats are dispatched. On any sibling or CI wakeup while any other seat remains pending, run one `t3_thread_read` (`view: "activity"`, `limit: 5`) on each pending seat's `childThreadId`; if stuck in `status: "starting"` (`startedAt: null`, `>45s` past `requestedAt`), immediately `task_cancel` its `taskId`, mark that rung `unreachable` for the session, announce `seat <seat> stuck in starting (>45s), demoted to <next>`, and immediately dispatch its next eligible fallback rung per Fallback mechanics (maintaining active-model distinctness, or applying `Seat lost` / captain handoff / `SKIPPED/unavailable` if no eligible rung remains), ending the turn for async wakeup only after all selected seats for the round are dispatched and any wedged `starting` siblings are cancelled and demoted.

**Fixer continuity:** Send an accepted council finding cluster to the implementation thread that authored the cluster's files (its saved `childThreadId`) instead of a fresh fixer when all hold: the author run has finished, its latest task is terminal and no work is pending; its role and rung are still eligible under Routing Rules (pool not exhausted, effort ceiling unchanged); it is in the same checkout and branch at the reviewed HEAD (a different worktree is ineligible); the cluster stays within files that thread authored; and the host can continue threads. Bundle that author's accepted clusters in ONE continuation message within the max 2 files scope, using fresh fixers for overflow; never send a second continuation while one is pending. T3 Code: `t3_thread_send` with `mode: "queue"` (never `freshContext`); it returns a new `taskId` that you save and track like a dispatch (request ID, HEAD, cluster, rung). Standalone hosts: their native continue tool (`SendMessage` to the saved agent) when they have one, else a fresh fixer. The message is self-contained: accepted findings with rulings, reviewed branch and HEAD, and the fixer rules (accepted findings only, max 2 files, run tests before done). Require the fixer to first verify `git branch --show-current` and `git rev-parse HEAD` match the reviewed branch and HEAD, stopping without edits on mismatch. Give explicit commit/integration instructions for this fix (commit or stage-only for driver serial commit), superseding any prior `Parallel:` instruction. In every other case dispatch a fresh fixer. Reason: the author already holds the code in context, and a fresh fixer re-explores the repo and writes the same context to the prompt cache again. Reviewers and captain rulings are never continued; they stay fresh every round.

**Shared review scope:** No scoped-file edits while shared-checkout reviewers run. Driver and delegates wait for every active reviewer of that scope to finish or be cancelled before any fixer edits. Council seats may review the same frozen scope in parallel; task-review stages remain sequential. Overlapping parallel editing requires `isolation: "worktree"` and a fresh review of the integrated result.
5. **Reviewer instruction block:**

```
Adversarial reviewer. Assume the change is broken. Hunt for: spec compliance
gaps, edge cases, error handling, security, performance, test holes, regressions,
diff-vs-plan drift. Verify by reading code, not by trusting the task description.
Evaluate reasonable trade-offs between feature completeness and added complexity;
do not demand gold-plating or speculative abstractions. When wave/milestone
task-reviewer checkpoints already passed, focus on cross-cutting integration,
security, and regressions.
If GLOSSARY.md exists, flag terminology drift and any new term the glossary does not define.
Output:
  Verdict: PASS | FAIL
  One line per finding: path:line: emoji severity: problem. fix.
    red = bug, yellow = risk, blue = nit (nits only if requested)
    FAIL requires at least one red; a yellow-only review returns PASS
  Tests status: green | red | no-tests
No praise. No "looks good". No scope creep.
```

Add this severity calibration to every seat brief in every tier (`T1`, `T2`, `T3`): FAIL only for red blocking findings. Any in-scope functional bug, regression, broken guardrail, security/data-loss defect, or spec/plan violation introduced by this diff is red, never yellow. A valid non-blocking risk is yellow, and a yellow-only review returns PASS. Never vote FAIL with zero red findings. If you cannot state a concrete failing scenario from reading the code, label the finding yellow. Report the findings regardless of verdict. The driver's receiving-side severity checks still apply to every tier.

**Round scope:** every seat brief carries exactly one line `Round scope: full | delta`, chosen by the driver:

- `full`: round 1, and the first post-escalation T3 round (the prior branch scope has not yet received full T3 review). Seats review the full branch diff against its base. A post-escalation full brief also lists the prior accepted findings and the already-backlogged yellows as known; re-raise a known item only as a blocking red.
- `delta`: round 2+ only when the run was already at T3 and the entire prior branch scope already received full T3 review. The brief supplies the prior accepted findings, the fix range `<reviewed-head>..HEAD`, and the branch diff as context. Seats verify every prior accepted fix (an unfixed accepted finding is raised as red) and review the fix commits for regressions. Unchanged round-1 code is reported only as a genuine red showstopper with a concrete failing scenario, never as a speculative yellow.

6. **Evidence:** Record `reviewer_vote: PASS|FAIL reviewer=<provider/model> head=<sha>` for every available seat. Bind every vote, captain ruling and actual verification receipt (commands, exit/status) to `git rev-parse HEAD`. Bind member, vote, captain ruling and verdict receipts to the current round and effective tier as specified in the State artifact lines below. Author metadata is audit-only. Record availability attempts and skips; never replace an actual review FAIL with availability SKIPPED.
7. **Mid-round provider retry vs round N+1 re-review:** if a seat's rung is exhausted, unreachable, soft-cap reserved, or fails a transient retry mid-round, re-seat that SAME role per Fallback mechanics and rerun only that seat to complete the current round. In T1, if that role cannot be re-seated, continue the seating policy in step 2. Whenever fixers produce new commits, round N+1 re-dispatches all active configured seats (all configured seats when healthy, both surviving seats in 3-seat degraded mode, or the sole reviewer in mode=single) against the new HEAD, resolving availability under the current effective tier, not the prior round's mode. Re-dispatching only one seat across rounds is forbidden outside mode=single.
8. **Confidentiality gate:** if the review brief or referenced diff carries a confidential flag, the AGENTS.md Routing Rules privacy gate applies to every seat and the captain ruling (`privacy: trains` rungs auto-skip); demote to the next privacy-safe rung and announce.

## Fallback mechanics

Every configured seat has a contract file (`agents/<seat>.md`) and a validated primary rung in the active provider profile. Before walking a seat's ladder, check `<dest>/state/quota-ledger.tsv`, `soft_cap_counts` (per-pool dispatch counts this run, every pool) in the state artifact (`AGENTS.md` Routing Rules). When a seat's rung is exhausted, unreachable, fails a transient retry, holds a model already active on another seat:

1. **Same-model alternate:** a `## Backup ladder` row matching the seat with the identical `model` on another eligible pool.
2. **Captain ladder precedence (`reviewer-a` only):** otherwise `reviewer-a` walks its own remaining ladder rungs in strict ladder order (`primary -> fallback -> last-resort`), then its matching `## Backup ladder` rows in ascending `order`, and takes the first eligible candidate. `soft_cap_counts` never reorders `reviewer-a`, so captaincy follows the profile's preferred fallback ladder before load-balanced alternatives, even when that fallback pool already carries `designer`, `planner` or `implementer-deep` dispatches. The same order resolves the captain-ruling rung when the captain's rung becomes ineligible between review and ruling. Every candidate still passes pool/ledger, soft-cap reserve, privacy, effort, and seat-distinctness checks.
3. **Balanced seat fallback (`reviewer-b`, `reviewer-c`):** otherwise, from the seat's remaining eligible ladder rungs and matching `## Backup ladder` rows, take the rung whose quota pool has the fewest dispatches this run (`soft_cap_counts`); ties break by ladder order, then backup `order`. Every candidate passes pool/ledger, soft-cap, privacy, effort, and seat-distinctness checks.
4. **Single-provider review** (Request phase step 2) overrides both when only one provider is left. Any `## Single-provider review` model whose council role and `## Backup ladder` rows assign it exclusively to `reviewer-a` (or that the active profile prose scopes to captain-seat recovery only) is captain-seat recovery only: it re-seats `reviewer-a` when its primary rung is ineligible, keeps the council in `mode=single`, and never seats `reviewer-b` or `reviewer-c` concurrently.

```
re-dispatch: AGENTS.md Dispatch Adapter, role <seat>, rung <chosen rung>
announce: "seat <seat> demoted to <provider>/<model>" (or "backup: <seat> -> <provider>/<model>")
```

- **Seat distinctness:** a demotion may cross families to balance load, but never lands on a model active on another seat; one shared fallback model can occupy only one active seat (if only that shared fallback is reachable, the first eligible configured seat in `A -> B -> C` order claims it and the council runs in `mode=single`).
- **Seat lost:** record exhausted/unreachable configured members and continue with remaining reviewers: two healthy seats are nominal with 2 configured or degraded with 3 configured, one uses single, zero records SKIPPED/unavailable only after the configured seating and fallback attempts are exhausted and no unresolved review FAIL remains. An unconfigured seat has no dispatch, skip record, availability penalty or budget cost. In T1, exhaust the selected seat's fallback handling before trying the next configured seat. A Seat A with no eligible rung after captain ladder precedence is lost and hands captaincy to the next healthy configured seat (`A -> B -> C`). Never budget-stop solely for reviewer availability.
- **Budget guard:** max 15 real reviewer dispatches per PR (9 seat, 3 captain rulings, 3 demotions). Budget skips and skipped rulings cost 0. A demoted seat keeps its new rung for the day.

## Merge phase

- Collect all seat verdicts, then merge findings into one list, severity sorted red -> yellow -> blue. Dedupe identical findings, keep the sharpest wording, and keep the attribution of every seat that raised it.
- Number them `F1..Fn` (stable within the round): `F<n> [<seats>]: path:line: emoji severity: problem. fix.`

In every tier (`T1`, `T2`, `T3`), verify finding severity against actual code before deciding whether a ruling is needed: upgrade any mislabeled yellow that is an in-scope correctness, security or data-loss bug introduced by this diff to red. Reject unsupported findings with an evidence-backed reason. Then auto-defer valid remaining yellows by tier:

- T1/T2, in every round outcome: `backlog: <finding line> (auto-deferred: T<1|2> red-only review)`. Exclude auto-deferred yellows from the blocking ruling list.
- T3, only when every active seat voted PASS, zero reds survive, and no previously accepted unresolved finding was re-raised: `backlog: <finding line> (auto-deferred: T3 unanimous PASS)`. In every other T3 round the merged red/yellow list goes to the captain ruling.

Use the actual effective tier in the recorded reason, deduplicate entries, and synchronize the PR body's `## Backlog` section. Never auto-defer a previously accepted unresolved finding.

## Captain ruling

**When:** after all selected seat verdicts arrive and the driver's severity verification, in every tier:

- **Ruling required:** an actual FAIL vote from any active seat, a surviving red, or a re-raised previously accepted unresolved finding. Dispatch a fresh captain ruling. T1/T2 rule blocking reds and FAIL causes only, excluding already auto-deferred yellows. T3 rules the merged red/yellow list under the blocking `accept` bar below.
- **Ruling skipped (costs 0):** when every active seat voted PASS with zero reds surviving and no re-raised accepted finding, skip the captain ruling, auto-defer the valid yellows per Merge phase, and conclude the round PASS once actual checks are green. A unanimous-PASS round never bounces into a fixer round on yellow findings.

A required unavailable ruling retains FAIL and unresolved findings; reviewer availability cannot dismiss them. An unexplained FAIL is not a clean result merely because its supplied findings were yellow. The driver must treat an unexplained FAIL as unresolved, not as a vacuous PASS on an empty ruling list.

**Dispatch:** a fresh subagent on the captain's rung (the captain seat's current rung; `Role contract:` = the `reviewer-a` contract, ruling mode), with `Round scope: full | delta` (and, when `delta`, the fix commit range `<reviewed-head>..HEAD` plus prior accepted findings), the merged list, the diff, the spec, and the plan. Ruling brief: This is a new `role: "review"` dispatch with `mode: "wait"` and `timeoutMs: 45000` for startup liveness, a new `clientRequestId`, and saved `taskId` (if `waitTimedOut: true` and `status == "starting"`, immediately call `task_cancel` by `taskId`, mark that rung `unreachable` for the session, announce demotion, and fall back to the next eligible captain/ruling rung per Fallback mechanics, or retain `FAIL` and unresolved findings and stop if no eligible ruling rung remains; if `status == "running"`, end the turn for async wakeup); apply the review lifecycle and shared-scope freeze above.

```
Review captain ruling. Rule on every merged finding below (ids F1..Fn, seat
attribution), checking each against the diff, spec, and plan. Read code to decide.
For each finding output exactly one line:
  <finding-id>: accept | defer | reject: <one-line reason>
    accept = blocking in-scope bug, regression, broken guardrail, or spec/plan
             violation introduced by this diff; state the concrete failure. A
             yellow qualifies only when it is a mislabeled blocking defect.
             Must be fixed before PASS.
    defer  = valid but non-blocking: the default for valid yellows, risk or
             hardening ideas, unrelated, overengineering, or out of scope;
             becomes a backlog ticket
    reject = wrong; cite path:line evidence
Never defer or reject a red that is an in-scope correctness, security, or
data-loss bug introduced by this diff.
Accept only what must block this merge. Evaluate reasonable trade-offs between
feature completeness and added complexity; defer or reject gold-plating,
speculative hardening, and scope creep. In a "Round scope: delta" round,
unchanged round-1 code is accept only as a red showstopper with a concrete
failing scenario.
Final line: Captain verdict: PASS | FAIL
  PASS only when every finding is deferred or rejected (nothing accepted).
  Captain verdict: PASS with green checks ends the review loop under the
  applicable multi-seat verdict modes (in mode=single, the sole reviewer's real
  final PASS is still required); do not hold FAIL for optional improvements.
No new findings. No praise.
```

**Limits on the captain (driver-enforced):**
- A red finding that the driver confirms against real code as an in-scope correctness, security, or data-loss bug introduced by this diff can never be deferred or rejected. The driver overrides such a ruling to `accept`, writes `captain overruled: <finding-id>` to the state artifact, and treats the captain verdict as FAIL.
- Green tests are always required; the captain can never waive a red test run.
- Every `accept`ed finding, red or yellow, is fixed before PASS in every mode; valid findings that need not block this PR are `defer`red to the backlog instead. Fixers address only `accept`ed findings. Findings whose effective ruling is deferred or rejected are never fixed in this PR. If a previously auto-deferred yellow is raised again and ruled `accept` in a post-escalation T3 round, that ruling supersedes the prior auto-deferral: fix the finding and reconcile it out of the active `backlog:` lines and PR `## Backlog` section before ticket filing (match the underlying finding, not the round-local ID). Preserve the historical review and ruling receipts, but never file a fixed finding as an open backlog ticket. The same supersession applies to a `T3 unanimous PASS` auto-deferral that a later round's ruling accepts. `Captain verdict: PASS` with green actual checks ends the review loop under the applicable multi-seat verdict modes (in `mode=single`, the sole reviewer's real final PASS is still required).

**Backlog:** for every `defer`, write `backlog: <finding line> (<reason>)` to the state artifact (dedupe across rounds), and add the same entry to a `## Backlog` section in the PR body for review visibility (create the section if missing; edit the body with `gh pr edit <number> --body-file <file>` per the `land` PR rules). Immediately after merge, `land` files one tracking ticket per entry according to `backlog_tracker` (default `github` / GitHub Issues, checking open issues for duplicates and honoring repo `AGENTS.md` backlog rules).

Captain `defer` rulings, T1/T2 auto-deferred yellows and T3 unanimous-PASS auto-deferred yellows share the same canonical backlog receipt and PR-body synchronization; all valid entries are deduplicated across rounds.

## Verdict phase

Decide in this order, after applying driver overrules and receiving-side rigor:

| mode | PASS condition |
| --- | --- |
| `nominal` | All configured seats healthy: 2/2 PASS with 2 configured or >= 2/3 PASS with 3 configured, zero unresolved accepted findings, no unresolved blocking seat FAIL (every finding behind any dissenting FAIL vote must be resolved via captain `defer`/`reject`, with no unexplained FAIL), green tests (or the `T3`-only `no-tests` exception) |
| `degraded` | 2/2 PASS after losing one of three configured seats, zero unresolved accepted findings, green tests |
| `single` | 1 available configured reviewer final PASS, zero unresolved accepted findings, green actual checks; no no-tests exception |
| `captain` | captain verdict PASS overriding FAIL votes: every finding is deferred or rejected, zero unresolved accepted findings, green tests (no `no-tests` exception) |

- Captain mode is available in any round with at least 2 healthy seats (2 of 2, 2 of 3, or 3 of 3).
- Accepted findings always block: any unresolved `accept` (red or yellow) makes the round FAIL, even when the seat votes pass; fix it and re-review.
- An unresolved blocking seat FAIL makes the round FAIL even with a nominal PASS majority; apply the FAIL paths below (including escalation if still T1/T2 and the required ruling is available).
- Zero reviewers records SKIPPED/unavailable, subject to the availability evidence and verification contract above. Actual review FAIL and unresolved accepted findings still block.

T1/T2 require green actual checks in every mode, including `mode=nominal`. A clean or yellow-only PASS can satisfy round 1 without a captain ruling after valid yellow auto-deferrals. In T3, a unanimous PASS with zero surviving reds likewise ends the round without a captain ruling after valid yellow auto-deferrals (`auto-deferred: T3 unanimous PASS`). T1 uses `mode=single` for its selected reviewer and must retain that reviewer's real final PASS. T2 uses nominal, degraded, single or captain mode according to the existing verdict rules. Zero reviewers records SKIPPED/unavailable, never PASS; zero reviewers cannot erase an existing unresolved FAIL.

When a captain rejects or defers all reds, T2 may use the existing captain verdict mode if its conditions are met. In single mode, a captain ruling cannot replace the sole reviewer's actual final vote. If that vote is FAIL, the round remains FAIL.

## Receiving phase (rigor)

- For every accepted red: find the exact code it refers to and confirm the claim yourself before dispatching fixes. A wrong finding gets marked `rejected: <one-line why>` and is reported, not silently dropped.
- For every deferred or rejected red: check it against the captain limits above before accepting the ruling.
- Reject count is information: 3+ rejections in one round means a seat is misreading the codebase. Say so in the round report.

## Round loop (max 3 review rounds total)

Round 1 = the initial selected-seat review from the Request phase; rounds 2-3 = fix accepted findings, if any, then re-review. Default cap is **3 rounds**: round 3 must resolve to PASS or stop to the user; count rounds out loud. Only under **explicit exceptional circumstances** (a confirmed critical unresolved correctness, security, or data-loss bug, documented with explicit justification) may council extend beyond round 3 to an **absolute maximum of 5 rounds** (round 5 FAIL always stops with no further rounds).

T1/T2 use max 1 round while their effective tier remains T1/T2. A round-1 PASS ends review. If a required captain ruling is unavailable with unresolved findings or an unresolved real reviewer FAIL, record FAIL and stop before escalation or any fixer/re-review. Otherwise, for an accepted red or unresolved real FAIL, record the canonical round-1 FAIL before dispatching any fixer, escalate `risk_tier` to T3 and append:

`risk_tier_escalation: from=T<1|2> to=T3 phase=6 reason="Accepted council red requires fresh review after fix" head=<sha>`

Use the actual old tier and reviewed HEAD in the receipt. When escalation results solely from an unresolved real FAIL without an accepted red, use the truthful reason `"Unresolved council FAIL requires fresh critical review"` instead.

Announce the escalation immediately and refresh the PR's `## Risk tier` section. Preserve accepted findings, real FAIL votes, requested tier, existing review receipts, and counters. Fix accepted findings through the existing Fixer continuity mechanism. If there is no accepted finding to fix, do not invent an edit to obtain a fresh review.

Run deterministic verify checks on the final integrated HEAD. Re-enter Phase 6.5 where required so CI evidence is fresh. Run round 2 under T3 with all available configured seats, even if round 1 was T1 single mode. Use fresh dispatches, with cumulative counts against max 3 rounds and 15 real reviewer dispatches. Apply the full T3 ruling rules in rounds 2-3. No reset of the round or budget counter is permitted.

If CI repairs or later edits change the reviewed HEAD after round 1 (or any later round), re-audit the new diff and obtain fresh same-HEAD council evidence within the remaining round budget. If no round remains, stop. If the effective tier is still T1/T2, escalate to T3 before dispatching an additional council round, including on re-entry to the Request phase. Record the audit and escalation under the canonical Risk Tiers policy, announce the escalation, refresh the PR's `## Risk tier` section, and preserve cumulative round and dispatch counters (max 3 rounds, 15 real reviewer dispatches). The first post-escalation round reviews the full branch diff against its base. For a CI-repair round, delta-only review is permitted only if the run was already at T3 and the entire prior branch scope had already received full T3 review. Label every round's seat briefs with `Round scope: full | delta` per the Request phase: that same condition makes a fix round 2+ a `delta` round, and every other round is `full`. The existing round-3 FAIL stop is unchanged.

```
round N: parallel seat review -> merge -> captain ruling (unless skipped) -> verdict
  PASS -> write canonical mode=single verdict when selected (never mode=captain), otherwise normal council_verdict; done
  SKIPPED/unavailable -> record all configured attempts/skips; require green actual verification and no unresolved review failures; done
  FAIL, N < 3:
    if required ruling unavailable with unresolved findings or unresolved real reviewer FAIL: record FAIL and unresolved findings/votes, stop before any fixer/re-review (never classify as verification-only or availability SKIPPED)
    else if still T1/T2 and (accepted red or unresolved real reviewer FAIL): record FAIL, escalate to T3 before fixing or re-reviewing
    else if verification-only FAIL (red-tests or missing-tests, zero unresolved findings/FAIL votes): record FAIL and the verification blocker, return to verify/debug; do not escalate or dispatch another review round for verification-only FAIL; resume the same-HEAD verdict only with green actual checks at the current tier, never promote merely to unlock the T3 nominal no-tests exception; if repairs change HEAD, follow the changed-HEAD rule above
    send each accepted-finding cluster to its author thread per Fixer continuity, else dispatch a fresh fixer from the implementation seats (`implementer`, or `implementer-deep` for hard clusters; one per accepted-finding cluster, max 2 files each; see `AGENTS.md` Review contracts); allow `patch` only for a 1-2 file edit with no test run
    fixers address accepted findings only and run tests before declaring done
    re-run verify skill checks (tests, lint, typecheck, build)
    refresh CI evidence (Phase 6.5) where required; audit changed HEAD
    round N+1 review = all active fresh reviewer seats (re-seat configured seats under the effective tier; sole reviewer only if still mode=single) + a fresh captain ruling when required; every seat brief carries Round scope: full | delta
    streamed, no user pause
  FAIL, N = 3:
    write council_verdict: FAIL round=3 mode=<nominal|degraded> head=<sha> (or the canonical mode=single line above)
    STOP: report rounds, final findings with rulings, backlog entries, test output
```

- By default a round-3 FAIL always stops to the user; only explicit exceptional circumstances (critical unresolved correctness, security, or data-loss bug) may extend up to an absolute maximum of 5 rounds (round 5 FAIL always stops). There is no extra escalation seat.
- Reviewer never edits during review. Dispatch fresh reviewers each round; fixers follow Fixer continuity. The same model may serve either role.

## No test suite

The canonical `no-tests` exception is restricted to effective `T3` and `mode=nominal`. T1/T2 and all degraded, captain, single and unavailable modes require green actual verification.

In the permitted T3 nominal case, follow HARNESS.md's existing gate: label the result `provisional: no-tests`, require the reviewer to flag the missing suite (`no tests: yellow`), require green build/lint, and record `no-tests decision: proceed`. A `no-tests` result is never actual green tests. Never invent a test suite in council; test creation belongs to tdd.

## Output format

```
Round N: [seat verdicts (all configured healthy, 2 active + lost seat in 3-seat degraded mode, 1 in mode=single, or 0 in mode=unavailable)] captain <seat> -> merged findings (r red, y yellow, b blue) -> ruling (a accept, d defer, j reject, o overruled | skipped)
Verdict: PASS | FAIL | SKIPPED (mode=<nominal|degraded|captain|single|unavailable>)
Backlog: <n> deferred
```

**Lossless state updates:** Preserve all canonical keys in `$(git rev-parse --git-dir)/info/oneshot-state.md`: `dispatch_adapter`, `primary_rungs`, `phase`, `branch`, `pr_url`, `author_models`, `author_families`, `author_commits`, `tests_status`, `council_round`, `council_verdict`, `captain`, `backlog`, `soft_cap_counts`, `risk_tier_requested`, `risk_tier`, `risk_tier_escalation:`, and `risk_tier_audit:`. Preserve existing values unless the current event explicitly updates them, and preserve unknown keys, standing findings, `earliest_resume`, member attempts/skips, votes, rulings, backlog filing receipts and task lifecycle records. Use append for event history or read-merge-write for a keyed update, retaining unrelated content and the effective-last-verdict convention. Never overwrite the state artifact with a truncated summary. A council-only run creates missing state but merges with existing pipeline state; it never replaces routing or author history. Preserve requested tier, monotonic effective tier, append-only escalation events and audit receipts through every round, ruling, fallback, fixer and standalone state merge. Do not reopen completed rounds or erase lower-tier FAIL evidence during escalation.

State artifact lines (`$(git rev-parse --git-dir)/info/oneshot-state.md`, creating `$(git rev-parse --git-dir)/info` if missing; standalone council runs in a git repo write them too):

- **Receipt context:** Immediately precede every `council_member:`, `reviewer_vote:`, captain ruling (each `<finding-id>: accept | defer | reject: <reason>` line, `Captain verdict:`, and `captain overruled:` record), and `council_verdict:` record with `council_receipt_context: round=<n> tier=<T1|T2|T3> head=<sha>` using the actual current round, effective tier and reviewed HEAD (including policy skips and unavailable verdicts). Keep the canonical receipt lines unchanged; append and preserve each context/receipt pair together. Finding IDs are round-local: a historical ruling with the same ID is not a ruling on the current round's finding. Record the lower-tier verdict and its context before changing `risk_tier`. For current-round evidence, require matching round, tier and HEAD, not just the same SHA: do not reuse or relabel earlier-round or lower-tier receipts after escalation, even at identical HEAD. Preserve earlier unresolved FAILs and accepted findings as blocking history.
- **Legacy T3 receipts:** On adoption of a pre-upgrade `oneshot-state.md` that lacks both tier keys and `council_receipt_context:` records, treat its otherwise valid pre-upgrade same-HEAD receipts (including rulings) as legacy `T3` evidence under the pre-upgrade review requirements. Before initializing the tier keys, preserve the provenance of that historical receipt prefix by appending `council_receipt_legacy: tier=T3` after the existing records; this delimiter covers only receipts already present before adoption, not any later appended records. Preserve the legacy prefix and delimiter on state updates. A valid legacy final verdict remains usable at its original round and HEAD; absence of the new context alone does not require another review or strand a completed round 3. Do not apply this exception to new receipts, to state with a history of `T1`/`T2`, or to stale, invalid or unresolved legacy evidence. All new receipts require context, even in an adopted legacy run.
- `council_verdict: PASS|FAIL round=<n> mode=<nominal|degraded|captain> head=<sha>` (`<n>` is `1..3` by default, or `4..5` only under explicit exceptional circumstances; `<sha>` is `git rev-parse HEAD`; consumers read the effective last line). On PASS append/update it, then output a one-line summary. On FAIL write it, output the merged finding list with rulings, and continue the round loop or stop.
- For zero reviewers use `council_verdict: SKIPPED round=<n> mode=unavailable head=<sha>` and member attempts/skips above. Never use this to replace an unresolved FAIL.
- For mode=single use the canonical additional verdict and member/vote lines above, bound to the reviewed HEAD.
- `captain: <seat> <provider>/<model>`
- `captain overruled: <finding-id>`
- `backlog: <finding line> (<reason>)`
- `single-provider review: <provider>` (while the mode is active)
