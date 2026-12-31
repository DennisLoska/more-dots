---
name: make-ci-green
description: Use when a PR should be watched through CI and review bots until green, and real findings fixed - says "make ci green", "watch the checks", "babysit the PR", or oneshot Phase 6.5.
---

# Make CI Green

## Step 0: Harness Bootstrap

If `# Kaiba - Cybernetic SDLC Harness` (`HARNESS.md`) or the active provider profile (`PROVIDERS.md`) is not already loaded in this session, read `../_harness/HARNESS.md` and `../_harness/PROVIDERS.md` (or `../../HARNESS.md` and `../../PROVIDERS.md`) relative to this skill's directory before acting.

**Context-scoped effort ceiling:** Non-council work, including driver sessions, defaults, advisory/design work, task-reviewer, fixing and testing, must never request or inherit effort above `high`. Only runtime council reviewer-a/b/c seats and fresh captain rulings may use profile-configured `xhigh`; council is the only skill permitting above high, with maximum `xhigh`. `max`, `ultra`, `ultrathink`, `ultracode`, and equivalent higher levels are forbidden everywhere. Verify provider capabilities before dispatch; use explicit provider-native options from `PROVIDERS.md`. Models without `xhigh` support use explicit `high` in council. Unknown/unsafe defaults require an explicit safe option or an unreachable rung; non-council defaults must be verified at most `high`. Shared reviewer contracts do not grant task reviews the council exception. Invoking a skill never changes the driver session or its ceiling.

Watch a PR through CI checks and bot reviews. Fix real findings. Kill flakes with evidence, not reruns.

**Standalone usability:** works standalone on any PR URL or number across all supported hosts and providers without requiring `oneshot-state.md` or a `oneshot` controller (report directly to the user on green, `BLOCKED_EXTERNAL`, or stop).

**Model routing:** `tester` (script runner) reads CI logs and reruns checks locally to return a compressed pass/fail report; fixer subagents come from the implementation seats (`implementer`, or `implementer-deep` for hard clusters) in the active provider profile (`PROVIDERS.md`), dispatched through the AGENTS.md Dispatch Adapter (same-model alternate and backup ladder on exhausted rungs; every rung at or below `high` effort). This skill never calls a model directly.

## Shared finding and flake handling

These rules apply to both T3 Code reactive monitoring and the non-T3 CLI loop, with counters preserved across wakeups and polls:

- Before flake classification, route proven pre-start billing, spending-limit, included-minutes exhaustion and documented runner-service outage blocks to the External CI availability gate as `BLOCKED_EXTERNAL`, not flakes. Never rerun a confirmed billing block. A proven runner-service outage goes directly to that gate without a flake rerun; this rule takes precedence on both monitoring paths.
- Classify other failing or blocked items: check bot review findings against the code; dispatch `tester` to read failing CI logs and reproduce locally, returning failing check/test names and a first-error excerpt. Treat confirmed infrastructure failures (network timeouts, rate limits, runner failure) as flakes only with log evidence and only when the external gate does not apply.
- For real findings, dispatch a fresh implementation-seat fixer (`implementer`, or `implementer-deep` for hard clusters), limited to 2 files, and require tests before completion. Dispatch `tester` to verify tests/lint/typecheck/build locally. Push one conventional commit per finding cluster; CI reruns automatically on push.
- For a flake, document the run and log line in one PR comment, then rerun that single failed check with `gh run rerun <run-id> --failed` once. If a second flake fails in the same check, escalate to the user; never make a third blind rerun. Preserve the per-check rerun count across wakeups and polls.
- For a false bot finding, comment once with the claim, code evidence and requested clarification. Treat controversial findings as real and note the doubt in the comment.

Counter `fix_rounds`: initialized at 0, incremented once per fix commit on either monitoring path. Stop at 3 with the STOP behavior in Exit.

## External CI availability gate (no paid CI dependency)

Do not require payment to GitHub or other hosted CI services just to complete an otherwise verified change. Distinguish CI execution from verification:

- `ci_verdict: PASS head=<sha>`: actual remote checks are green on the exact final HEAD.
- `ci_verdict: BLOCKED_EXTERNAL head=<sha>`: authoritative check/run details prove a billing, spending limit, included-minutes exhaustion, or explicitly documented runner-service outage prevented execution before the job started. A failed or partially executed test/build/security/review job is NOT eligible. A generic timeout, cancelled job, missing logs, unknown status, API listing failure, or suspected flake is NOT evidence.

First derive an explicit expected job and matrix inventory from the full workflow definitions, reusable workflows, triggers and conditions for the PR event and final HEAD, plus required external checks from authoritative host configuration. Include downstream jobs blocked by dependencies and jobs that never emitted a check run. Reconcile this inventory against remote evidence and local verification receipts, not only the provider's returned check count. Every expected entry must have evidence of executed-green, proven pre-start external prevention, or legitimate non-applicability under its trigger/condition. An absent check is never presumed successful or externally blocked. Unresolved inventory discrepancies, undetermined dynamic matrix expansion, unexplained missing jobs and unknown required checks block.

For BLOCKED_EXTERNAL, dispatch `tester` to inspect the full workflow and run an equivalent of every blocked job in that inventory, including all matrix variants, with the same runtime/configuration and required steps in a clean checkout of the exact final HEAD. Record the inventory and reconciliation, exact commands, versions, exit codes, test counts, and run/job URLs with the external failure excerpt in `oneshot-state.md` and the PR test plan. All jobs that did execute must be green, all bot findings resolved, and there must be no unknown or incomplete checks. If a mandatory security, integration, approval, platform-specific, or other check cannot be faithfully reproduced, stop rather than substitute a weaker test; no no-tests waiver.

When all this evidence is present, return `CI BLOCKED_EXTERNAL at <sha>; local equivalents verified` and hand off to council/land. Keep the real remote status visible and never mark remote CI green. This is a local-verification substitute for a proven external execution blocker, not a waiver of verification or review. Re-evaluate on every changed HEAD. Do not spend money, blindly rerun a confirmed billing block, disable workflows, post fake check statuses, or change required checks. There is no required-check or branch-protection override. If the host refuses a normal expected-head merge, report that host-enforced blocker; use an approved free isolated self-hosted or independent CI arrangement if available instead of forcing a merge.

## T3 Code reactive monitoring

Use this path in T3 Code. Apply Shared finding and flake handling, including classification, fixer routing, the single evidence-backed flake rerun and the 3-round fixer cap. Inspect existing checks and comments first, including reviews and unresolved bot findings; do useful diagnosis before registering a watcher. Failing logs and local reproduction still go through tester, and confirmed findings still go through fresh implementation-seat fixers.

Only the parent thread owning the PR calls `watch_pull_request`; delegate_task children never call `watch_pull_request`. Children return the full PR URL, head SHA, check/review state and remaining blockers to their parent.

Finish any needed branch update and push before waiting. Immediately after a PR is created, taken over or pushed, call `link_pull_request` with the full PR URL as the next tool call; use `link_pull_requests` for multiple PRs. Resolve an existing PR URL before the push. Then use `watch_pull_request`, maintain one watcher per PR, and end the turn to await T3 Code's reactive wakeup. An existing watcher remains valid across pushes; do not create a duplicate.

Never run a manual 30-second `gh pr checks` polling loop in T3 Code. On wakeup, inspect the new checks/comments and current remote HEAD, classify new information, fix confirmed findings within the existing caps, and watch again only when work still waits on checks or reviews. Preserve fix counters and the monitored head across wakeups. Green evidence must match the final head. Once BLOCKED_EXTERNAL is established and same-head local equivalents pass, do not wait on that external execution blocker; unwatch and hand off.

When `gh pr checks` or `gh pr view` hits GraphQL rate limits, use `gh api repos/{owner}/{repo}/commits/{sha}/check-runs` (`{owner}` and `{repo}` are `gh api` placeholders; `{sha}` is not a `gh` placeholder and must be substituted with the resolved remote head SHA, e.g. `commits/$sha/check-runs`) for checks and REST PR, review and comment endpoints for the remaining evidence. Resolve the current remote PR head before querying check runs; use `--paginate --slurp` to aggregate all pages and reconcile the flattened check-run count against `total_count`, and inspect combined commit statuses when required. Do not infer green from an empty or incomplete check-runs response.

For any watched PR, call `unwatch_pull_request` before handback, stopping, or asking the user a question, and when monitoring completes or is cancelled. Ending a turn solely to await the requested reactive wakeup keeps the watcher active; completed handoff to council does not.

Outside T3 Code, use the bounded CLI loop below.

## Non-T3 CLI loop

Apply Shared finding and flake handling, including classification, fixer routing, the single evidence-backed flake rerun and the 3-round fixer cap.

```
while checks not green and no qualifying BLOCKED_EXTERNAL receipt (bounded poll: run `gh pr checks <id>` in a loop with a 30-second wait, at most 10 minutes total; on timeout return `CI stalled at <sha>` and hand back to the controller):
  read state: gh pr checks <id>, gh pr view <id> --json reviews,labels
  apply Shared finding and flake handling to each failing/blocked item
  no new information since last poll -> re-poll at most 3 times with a short wait between attempts; after 3 polls with no change, return `CI stalled at <sha>` and hand back to the controller instead of waiting indefinitely.
```

## Prevents

- Blind rerun loops (no rerun without pointing at what changed)
- Chasing flakes with silence (evidence comment required)
- Faking green (skip: no disable-checks, no WIP labels, no [skip ci] commits)
- Fixer scope creep (2 files max; fixers come from the implementation seats (`implementer`, or `implementer-deep` for hard clusters); allow `patch` only for a finding that needs a 1-2 file edit with no test run)
- Silent reds (announce the state on each reactive wakeup or non-T3 CLI poll)

## Exit

Green + no unresolved bot findings -> return `CI green at <sha>`, hand back to council flow. A fully evidenced BLOCKED_EXTERNAL receipt with equivalent same-head local verification -> return the distinct external-block status above and hand back to council flow. `fix_rounds` reaches 3 with actual checks still red -> STOP, report last failing log line, findings, what was tried.

In T3 Code, when a watcher is active, call `unwatch_pull_request` before returning green to council or reporting a stop. Retain the watcher only when ending the turn to await its requested wakeup.
