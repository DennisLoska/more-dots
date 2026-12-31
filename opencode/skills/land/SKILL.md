---
name: land
description: Use when a branch is done and needs push, PR, merge decision, backlog tickets for deferred council findings, or the "next feature" handoff - says "land it", "file a PR", "next feature", "ship branch", or oneshot Phases 5 and 7.
---

# Land

## Step 0: Harness Bootstrap

If `# Kaiba - Cybernetic SDLC Harness` (`HARNESS.md`) or the active provider profile (`PROVIDERS.md`) is not already loaded in this session, read `../_harness/HARNESS.md` and `../_harness/PROVIDERS.md` (or `../../HARNESS.md` and `../../PROVIDERS.md`) relative to this skill's directory before acting.

**Context-scoped effort ceiling:** Non-council work, including driver sessions, defaults, advisory/design work, task-reviewer, fixing and testing, must never request or inherit effort above `high`. Only runtime council reviewer-a/b/c seats and fresh captain rulings may use profile-configured `xhigh`; council is the only skill permitting above high, with maximum `xhigh`. `max`, `ultra`, `ultrathink`, `ultracode`, and equivalent higher levels are forbidden everywhere. Verify provider capabilities before dispatch; use explicit provider-native options from `PROVIDERS.md`. Models without `xhigh` support use explicit `high` in council. Unknown/unsafe defaults require an explicit safe option or an unreachable rung; non-council defaults must be verified at most `high`. Shared reviewer contracts do not grant task reviews the council exception. Invoking a skill never changes the driver session or its ceiling.

Finish a development branch: PR body that leads with the problem, then the merge decision, the backlog tickets for deferred council findings, and the handoff back to default.

**Standalone usability:** works standalone on any feature branch or PR across all supported hosts and providers without requiring `oneshot-state.md` or full `oneshot` state (use current-session verification/review evidence and PR `## Backlog` bullets directly when `oneshot-state.md` is absent, and omit pipeline-only `## Risk tier` / `## Budget` boilerplate when no pipeline state exists).

**Model routing:** no model calls of its own; it coordinates. Subagents come from the implementation roles (active provider profile, AGENTS.md Dispatch Adapter) when needed for fixes.

## Part 1 - File the PR (oneshot Phase 5)

1. Confirm clean tree, push feature branch: `git push -u origin <branch>`
2. Inspect whether the branch already has an open PR before creating one. Use `gh pr view` normally, then `gh pr create --title <short> --body-file /tmp/pr-body.md` only when none exists. If GraphQL rate limits block `gh pr create`, `gh pr view` or `gh pr checks`, use the REST recovery procedure below; always check for an existing PR before retrying creation.
3. PR body rules:
   - `## Summary` - 1-2 sentences. The problem it solves first, not an inventory of files touched
   - `## Changes` - bullets grouped by area, `path` in backticks
   - `## Test plan` - `[x]`/`[ ]` checklist, exact commands run and their results
   - `## Risk tier` - report the requested tier, effective tier and escalation events from the lossless state artifact. Refresh after every effective-tier change; standalone or legacy full-rigor work reports T3. Include the requested/effective distinction even when unchanged.
   - `## Budget` - report exhausted pools, demotions, backup rungs and degraded or intentionally capped seats from current state.
   - `## Backlog` - present when the state artifact holds `backlog:` lines (findings the council captain deferred, or valid auto-deferred yellows from T2 task review and T1/T2 council): one bullet per entry, `<finding line> (<reason>)`; council keeps it current between rounds. Listed in the PR body for review visibility and filed as tracking issues immediately upon merge (Part 4)
   - No emdash anywhere. Use `gh pr edit <number> --body-file <file>` for PR body edits; for branch cleanup on merge, use `gh pr merge` and clean up local branches afterward
   - Local-only spec/plan (gitignored)? Reference them by path as local files
4. Save PR URL, announce it.

### T3 Code PR identity and REST recovery

In T3 Code, immediately after a PR is created, taken over or pushed, make the next tool call `link_pull_request` with the full PR URL; use `link_pull_requests` for multiple PRs and include every stack layer. Resolve a known-existing PR (resume, takeover, wakeup, or an existing open PR found before push) and its URL before the step 1 push so linking follows the push immediately. A fresh branch with no existing PR pushes first, then runs the check/create flow below. Links persist across pushes, but linking remains required after the work described here. Report a linking failure; do not silently substitute a title, branch name or bare PR number.

For GitHub GraphQL rate limits, use `gh api repos/{owner}/{repo}/pulls` through REST. Resolve `owner` and `repo` from the repository remote, `head_owner` from the pushed head repository, and `branch` from the head branch. Before creation, define `base` as the intended target branch: the user-chosen target, or the repository default resolved with `git symbolic-ref refs/remotes/origin/HEAD` (strip `refs/remotes/origin/`); if that symbolic ref is unset, fall back to `gh api repos/{owner}/{repo} --jq .default_branch`. For an existing PR, resolve `branch` and `base` from the actual PR branches. Use `gh api --method GET 'repos/{owner}/{repo}/pulls' -f state=open -f "head=$head_owner:$branch" -f "base=$base"` to check for an existing PR before retrying creation. Confirm the returned head repository, branch and `base.ref` match the intended PR before reusing its `html_url` and number; do not create a duplicate after an ambiguous CLI error.

If no matching PR exists, use `gh api --method POST 'repos/{owner}/{repo}/pulls' -f "title=$pr_title" -f "head=$head_owner:$branch" -f "base=$base" -F body=@/tmp/pr-body.md`. On a 422 from POST, re-query with `gh api --method GET 'repos/{owner}/{repo}/pulls' -f state=all -f "head=$head_owner:$branch" -f "base=$base"`, confirm the returned head repository, branch and `base.ref`, and report the existing PR, including a previously merged or closed one, instead of retrying creation. If none matches, report the 422 and stop creation recovery. The `pr_title` variable holds the intended PR title; the body remains in the previously written file. Recover PR details with `gh api --method GET "repos/{owner}/{repo}/pulls/$pr_number"`; use `html_url` for linking and `head.sha` for remote-head verification. If a PR body update hits the same GraphQL limit, use `gh api --method PATCH "repos/{owner}/{repo}/pulls/$pr_number" -F body=@/tmp/pr-body.md`. The `pr_number` variable is the number returned by the matching GET or successful POST.

For GraphQL-limited checks, inspect `gh api repos/{owner}/{repo}/commits/{sha}/check-runs` (`{owner}` and `{repo}` are `gh api` placeholders; `{sha}` is not a `gh` placeholder and must be substituted with the resolved remote head SHA, e.g. `commits/$sha/check-runs`) through REST with `--paginate --slurp` (aggregate all pages and reconcile the flattened check-run count against `total_count`), with `sha` set to the current remote PR head. Also inspect paginated combined commit statuses and review/comment endpoints when needed; check-runs alone do not prove every required check or review is satisfied. A REST transport fallback never relaxes the same-head merge, review or verification gates.

## Part 2 - Finish options (oneshot Phase 7, Gate 3)

**T3 Code watcher ownership:** Only the parent thread owning the PR calls `watch_pull_request`; delegate_task children never call `watch_pull_request`. If an authorized merge is waiting on checks or reviews, inspect checks and comments first, finish any needed branch update and push, immediately call `link_pull_request` with the full PR URL, then maintain one watcher per PR with `watch_pull_request` and end the turn for T3 Code's wakeup. Do not use a manual CLI polling loop in T3 Code. Revalidate the current remote head and existing merge evidence on wakeup.

For any watched PR, call `unwatch_pull_request` before handback, stopping, or asking the user a question, and before the next-feature handoff. The async turn ending solely to await a requested watcher wakeup keeps the watcher active; it is not a completed handback. Outside T3 Code, retain the existing CLI check and merge flow.

Every actual finish or stop must pass through `verify`'s final cleanup gate before reporting completion, stopping, or performing a workspace transition. Reconcile owned resources and delegated receipts while the current worktree is available, and include the `Runtime cleanup:` line in the report. If cleanup is blocked, preserve existing resumable state, report the specific resource and failure, and do not finalize the handoff. An authorized asynchronous wait retains active monitoring and children and only requires verification-exit cleanup for already-finished verification steps.

When `auto-approve: true` is present (read from the spec header, or from the dispatch prompt when oneshot passes it), skip the menu: default to Keep PR open, report the URL after verified cleanup, and continue to the handoff without waiting. `auto-approve` follows the same cleanup gate as the selected option.

Otherwise present exactly these, get user choice:

1. **Merge PR** - Apply the merge evidence rules below, then merge, immediately file `## Backlog` entries as tracking tickets (Part 4), and run the final cleanup gate before the Part 3 handoff.
2. **Keep PR open** - run the final cleanup gate before reporting completion and the URL (backlog entries stay in the PR body's `## Backlog` until merged; a merge performed outside `land` does not file them automatically, so Part 4 must be run manually after an external merge; or, if the repository's `AGENTS.md` requires creating tracking issues earlier on PR open / Keep PR open, run Part 4 now, since Part 4 annotates filed PR-body bullets (`[filed: <ticket url or id>]`) alongside `backlog filed:` in state so a later merge skips already-filed items even after state cleanup; list them in the report).
3. **Keep branch** - run the final cleanup gate before reporting completion and the branch name.
4. **Discard** - run the final cleanup gate before reporting stop and before any explicitly authorized destructive worktree removal; report state and stop; destructive removal only on explicit user instruction afterward.

## Part 3 - Next-feature handoff

Before this handoff in T3 Code, call `unwatch_pull_request` for each PR monitored by this parent thread.

After `unwatch_pull_request` where applicable, run `verify`'s final cleanup gate before switching branches, detaching HEAD, or removing a worktree. Reconcile any earlier cleanup receipt idempotently while project-native teardown hooks and worktree ownership context remain available. Do not transition the workspace if cleanup is blocked. Before removing a linked worktree when explicitly retained runtime handle records exist, relocate those retained records to `$(git rev-parse --git-common-dir)/info/runtime-resources/<run-id>/` or end retention and stop/release the retained resources first; otherwise block worktree removal so retained resources never lose their ownership records. Include the `Runtime cleanup:` line in the handoff summary.

Same menu as the standalone flow, reusable any time a PR is merged:

1. **Standard checkout (not a linked worktree, or default branch not checked out elsewhere):**
   - Checkout default branch: `git checkout master` (or repo default if different)
   - Pull: `git pull --ff-only`
   - Prune merged local branches only if user asked: `git branch -d <branch>` per branch, never a wildcard, never `git branch -D` without explicit user instruction.
   - Report: "Ready for next task on `<default branch>` at `<short-sha>`"
2. **Linked git worktree (where `<default branch>` is already checked out in the main repository root):**
   - Do not run `git checkout <default>` inside the linked worktree if git reports `<default>` is already used by another worktree. Instead, fast-forward the default branch ref via `git fetch origin <default>:<default>` (or `git fetch origin <default>`).
   - If the session is inside a temporary worktree the user asked to clean up, first verify no explicitly retained runtime handle records exist in that worktree's git directory (relocate them to `$(git rev-parse --git-common-dir)/info/runtime-resources/<run-id>/` or end retention and stop/release the retained resources first; otherwise block worktree removal), then move the session back to the main checkout and remove the worktree (use the host's worktree tool when available, or `git worktree remove` from the main checkout), then prune the merged local branch if requested (`git branch -d <branch>`). Otherwise, detach HEAD at `origin/<default>` (`git checkout --detach origin/<default>`) so the merged feature branch is free and the worktree stays at the latest default commit.
   - Report: "Ready for next task on `<default branch>` at `<short-sha>`"

## Part 4 - Backlog tickets (after merge)

Run immediately after a successful merge in option 1 (before the handoff), or on PR open / option 2 when the repository's `AGENTS.md` requires earlier issue creation (recording `backlog filed:` in state and annotating PR-body bullets with `[filed: <ticket url or id>]` ensures resume/merge safety); a merge performed outside `land` does not run this step automatically and must run Part 4 manually. Never leave deferred items solely in a merged PR body when a tracker is active. Collect every `backlog:` line, including captain deferrals and auto-deferred yellows from the tier-aware task-review and council contracts, in `$(git rev-parse --git-dir)/info/oneshot-state.md` and, standalone or when state is absent, every bullet under `## Backlog` in the PR body (deduplicated). Skip entries already recorded as `backlog filed:` in state and skip PR-body `## Backlog` bullets already annotated with a filed ticket URL or ID (`[filed: ...]`), so re-running Part 4 on a later merge (even after `oneshot-state.md` has been removed or in another worktree) does not create duplicate tickets.

1. **Read the tracker:** `backlog_tracker: <value>` (falling back to `issue_tracker: <value>`) from the `## Project management` section of the active provider profile (`PROVIDERS.md`); missing section or value -> `github`. Also check the repository's `AGENTS.md` (if present) for repo-level backlog rules (required labels such as `bug`/`enhancement`/`documentation`, body fields like concrete `file:line` references and `Deferred from PR #<n>`, duplicate consolidation, retired trackers, or closing superseded issues) and honor them when filing.
2. **Resolve `auto`:** a GitHub remote with `gh` authenticated (`gh auth status`) and issues enabled (`gh repo view --json hasIssuesEnabled --jq .hasIssuesEnabled` returning `true`) -> `github`; else Linear MCP tools present -> `linear`; else Jira MCP tools present -> `jira`; else `none`.
3. **File one ticket per entry:**
   - `github`:
     - Check existing open GitHub issues first (e.g., `gh issue list --state open --limit 100 --json number,title,url,labels` or targeted `--search`) to avoid duplicates: if an existing open issue already tracks the finding, consolidate/reference it (optionally commenting with `Deferred from PR #<n>` and new `file:line` details) and record `backlog filed: <existing issue url> <finding line> (consolidated)` without creating a duplicate.
     - Never route model-written text (findings carry backticks, `$()`, quotes, even a bare `EOF` line) through a heredoc or any shell literal. Two steps per entry, in order. (1) Resolve labels and write the files first. Inspect available repo labels once with `gh label list --limit 200 --json name` to select `backlog` plus any extra labels requested by repo `AGENTS.md` (e.g. `bug`, `enhancement`, `documentation`) that actually exist in the repo. Run ONE shell call, `d=$(git rev-parse --absolute-git-dir)/info && mkdir -p "$d" && printf '%s\n' "$d"`, and use the printed absolute directory. Then, with the file-write tool (Write/Edit), not the shell, write the title to `<dir>/backlog-title.txt`, the body (concrete `file:line` references, clear problem/scope statement, the recorded captain or tier-policy deferral reason, and link back to the originating PR with `Deferred from PR #<n>` and PR URL) to `<dir>/backlog-body.txt`, and the resolved existing labels (one label per line, e.g. `backlog` plus any matching repo-required labels; write an empty `<dir>/backlog-labels.txt` when none of the desired labels exist in the repo, and omit `<dir>/backlog-labels.txt` only when intending the default `--label backlog` fallback) to `<dir>/backlog-labels.txt` using those absolute paths, overwriting them for each entry (`info/` is local-only, never committed). Confirm the title and body writes succeeded before step (2). (2) Then run the snippet below as ONE shell call; it derives the same paths with `--absolute-git-dir`, reads `<dir>/backlog-labels.txt` (when present; an empty file passes no `--label` flags, falling back to `(--label backlog)` only when `<dir>/backlog-labels.txt` does not exist), and only reads the files (`"$(cat ...)"` output and `read -r` lines are not re-expanded). Retry without `--label` only when the error mentions a label. Exit 0 plus the printed ticket URL means filed (step 4); non-zero means filing failure (step 5), including missing or empty title/body files, any other gh error, or a failed retry:
     ```bash
     rc=0
     d=$(git rev-parse --absolute-git-dir)/info; title_file=$d/backlog-title.txt; body=$d/backlog-body.txt; labels_file=$d/backlog-labels.txt
     [ -s "$title_file" ] && [ -s "$body" ] || { echo 'backlog files missing or empty' >&2; exit 1; }
     label_args=()
     if [ -f "$labels_file" ]; then
       while IFS= read -r lbl || [ -n "$lbl" ]; do
         [ -n "$lbl" ] && label_args+=(--label "$lbl")
       done < "$labels_file"
     else
       label_args=(--label backlog)
     fi
     if out=$(gh issue create --title "$(cat "$title_file")" --body-file "$body" "${label_args[@]}" 2>&1); then
       printf '%s\n' "$out"
     else
       case $out in
         *label*)  # missing label: retry without --label
           if out=$(gh issue create --title "$(cat "$title_file")" --body-file "$body" 2>&1); then
             printf '%s\n' "$out"
           else
             printf '%s\n' "$out" >&2; rc=1
           fi ;;
         *) printf '%s\n' "$out" >&2; rc=1 ;;  # other failure: report it
       esac
     fi
     rm -f "$body" "$title_file" "$labels_file"; exit "$rc"
     ```
   - `linear` / `jira`: create one issue per deferred finding through the connected Linear or Jira MCP tools (honor repo `AGENTS.md` if it explicitly retires Linear or Jira). Infer the team/project from context (repo, recent issues, memory) or ask the user once per run; under auto-approve, an unresolvable team/project counts as a filing failure. Title `<short>`, description = finding line, the recorded captain or tier-policy deferral reason, PR link.
   - `none`: file nothing.
4. **Record:** append `backlog filed: <ticket url or id> <finding line>` (with `(consolidated)` when linked to an existing issue) per entry to the state artifact and list the links in the final report. When Part 4 runs before merge (PR open / option 2), also update each filed bullet in the PR body's `## Backlog` section with its filed ticket URL or ID (e.g. appending `[filed: <ticket url or id>]`) via `gh pr edit <number> --body-file <file>` (use the Part 1 REST PATCH fallback if GraphQL rate-limited).
5. **Fallback:** with `none`, or on any filing failure, keep the PR body's `## Backlog` list as the record and report the unfiled entries (and the error) in the final report. Filing failures never undo or block the merge.

## Rules

- Read the effective last `council_verdict` in `$(git rev-parse --git-dir)/info/oneshot-state.md` immediately before merge. Accept `council_verdict: PASS` with mode in `nominal|degraded|captain|single`, or `council_verdict: SKIPPED` with `mode=unavailable` and all configured attempted/skipped members and reasons recorded. Require `head=<sha>` matching local `git rev-parse HEAD` and remote PR head via `gh pr merge --squash --match-head-commit <sha>`. Verify the profile review allowlist, same-head available reviewer votes/rulings, zero unresolved accepted findings and green actual checks (no no-tests exception for single/unavailable). For mode=single, require the final real `reviewer_vote: PASS reviewer=<provider/model> head=<sha>` matching the verdict reviewer and captain. A skipped review never means PASS. Actual review FAIL, unresolved review failures, stale/missing evidence and unrecognized verdict/mode combinations refuse merge. Standalone uses the same evidence in the current session or state; run council if absent (except under the verified non-critical `tiny` council exemption below). Only effective `T3` with `mode=nominal` retains the narrow HARNESS.md no-tests exception. Authorship and provider counts are not gates.
- **Verified non-critical `tiny` council exemption:** A PR with `intake_track: tiny` (or an Epic child explicitly classified `sizing=tiny`) is exempt from requiring a `council_verdict` and running `council` ONLY when ALL of the following hold on the exact merged `HEAD` (`git rev-parse HEAD`):
  - state records `intake_track: tiny` (or an Epic child explicitly classified `sizing=tiny`);
  - the branch diff stays within `<=2` files with no new architectural surface;
  - a same-HEAD diff audit (`risk_tier_audit:` with `head=<sha>` and `result=ok`) confirms no `T3` critical risk surface is touched;
  - same-HEAD actual green verification (`tests_status: green`, no `no-tests` waiver) holds, and when CI exists, same-HEAD remote CI is green (or qualified `ci_verdict: BLOCKED_EXTERNAL head=<sha>` with independently passed local equivalents);
  - local and remote PR HEAD match (`gh pr merge --squash --match-head-commit <sha>`), and zero unresolved review findings or prior FAIL verdicts exist (any existing FAIL verdict or unresolved finding still blocks merge).
  If any requirement is unmet, the exemption does not apply and standard council review evidence is required before merge.
- Validate configured council primaries (`reviewer-a`, `reviewer-b`, and optional `reviewer-c`) against same-round, same-tier, same-HEAD `council_member:` receipts: two healthy seats use `nominal` with two configured seats and `degraded` with three configured seats (requiring 2/2 PASS in either case); three healthy configured seats need >= 2/3 PASS with every dissenting FAIL resolved via captain `defer`/`reject`; captain override requires at least two healthy reviewers. Require attempt/skip receipts only for configured members (including `reason=tier-limit-T1` policy skips), and never count an unconfigured seat as unavailable.
- Read the effective `risk_tier` immediately before merge; standalone and legacy state retain T3 (standalone skills within an active oneshot run honor its persisted tier). T1/T2 require green actual verification and never use a no-tests waiver. Only effective `T3` with `mode=nominal` retains the narrow HARNESS.md no-tests exception.
- In T1 single mode, distinguish intentional unselected configured members recorded with `reason=tier-limit-T1` from unavailable attempted configured members. A real final same-head PASS from the selected reviewer is still required. Tier-limited skips are not reviewer votes and cannot manufacture SKIPPED/unavailable or erase existing FAIL evidence.
- Validate the `council_receipt_context: round=<n> tier=<T1|T2|T3> head=<sha>` immediately preceding the effective last `council_verdict:` and every paired `council_member:`, `reviewer_vote:` and captain ruling receipt used to support it (including per-finding rulings, `Captain verdict:` and `captain overruled:`). Require each context to match the final verdict's round, effective `risk_tier` and reviewed HEAD; a matching SHA alone is insufficient. Do not combine different rounds' receipts or use lower-tier receipts to satisfy an escalated tier, even on unchanged HEAD. Preserve prior unresolved FAILs and accepted findings as blocking history. If the effective tier escalated, require fresh review evidence under the escalated tier and cumulative round budget; a lower-tier FAIL followed by a fix is insufficient. Require current HEAD's review verdict, green actual verification and fresh CI evidence before merge. Refuse stale, missing or insufficient review evidence.
- Legacy compatibility: apply council's legacy `T3` receipt rule only to valid pre-upgrade receipts in an artifact that originally lacked both tier keys and `council_receipt_context:` records (or its preserved pre-adoption prefix delimited by `council_receipt_legacy: tier=T3` after tier initialization). Accept those receipts under the pre-upgrade same-HEAD review requirements at their original round when the effective tier is T3, including a valid final round-3 verdict; the missing new context alone does not block merge. Any later receipt requires its own matching context. Never apply this exception to a state with `T1`/`T2` history, lower-tier evidence after escalation, or stale, invalid or unresolved legacy evidence. All other merge gates still apply.
- Never merge on red tests or open review findings
- When CI exists, require current same-head remote green checks or the fully evidenced `ci_verdict: BLOCKED_EXTERNAL head=<sha>` defined by `make-ci-green`: authoritative pre-execution billing/runner outage evidence, independently passed equivalent local verification for every blocked job, all executed checks green, no unknown/incomplete statuses, zero unresolved findings, and current council evidence. No no-tests waiver for this path. Label remote CI BLOCKED_EXTERNAL, never PASS; record exact log evidence and local equivalents in state and the PR body; revalidate immediately before the normal expected-head merge. There is no required-check or branch-protection override. No admin/force merge, disabling workflows, fake statuses, or relaxations of branch protection; if the host refuses the normal merge, report the host-enforced blocker.
- Never create-PR-if-none when tests are red: verify first
- Never commit to master directly; master advances only via PR merge
- Merge decisions respect the AGENTS.md PR format rules verbatim
- Discard requires explicit user instruction in the current turn
- Every `gh` command in this skill must be a real subcommand; verify with `gh <cmd> --help` before using a new one.
- Require `verify`'s final cleanup gate before every completed or stopped handoff; an authorized asynchronous wait is not a completed handoff. Preserve ownership and cleanup evidence when teardown is blocked. Cleanup never authorizes destructive git branch or worktree deletion on its own.
