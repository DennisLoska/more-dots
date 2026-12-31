# Kaiba Reference: Prompts, Reports and Commands

Reusable templates for `kaiba`. Name roles, never models: the active `PROVIDERS.md` maps a role to a model. Keep all text free of emdashes (U+2014).

---

## 1. Discovery Scout Prompt

Role: `scout`.

```markdown
You are Discovery Scout <N> (<Domain Name>) for Epic "<Epic Title>" in `<repo-path>`.
Read-only audit only. Do NOT modify files, create branches, or open issues.

### Scope
Inspect: <exact directories / subsystems / files / workflows>

### What to Return
1. **Baseline Measurements:** Exact file counts, LOC (`wc -l`), test counts, or timings for your slice.
2. **Findings Ranked by Severity (Critical / High / Medium / Low):** Exact `path:line` citations, concrete root cause, and impact.
3. **Non-Overlapping Workstream Slices:** Proposed bounded PR slices with explicit file ownership and dependencies.
4. **Breakthrough Opportunities:** Any high-leverage architectural simplifications, performance wins, or dead subsystems that unlock major LOC/speed/quality gains without breaking parity.
5. **Parity Risks & Invariants:** Behavior, APIs, migrations, or downstream contracts that MUST NOT break.

Keep the report dense, concrete, and evidence-backed.
```

---

## 2. Lead Architect Synthesis Prompt

Role: `planner`.

```markdown
You are the Lead Architect for Epic "<Epic Title>" in `<repo-path>`.
Below are the discovery reports from <K> parallel scouts plus the baseline metrics.

### Your Task
Synthesize these findings into a crisp, executable epic plan:
1. **Wave Dependency DAG:** Group child issues into Wave 0 (Foundation/CI/Schema), Wave 1 (Parallel Independent), and Wave 2+ (Dependent/Integration/Evals/Rollout).
2. **Strict File Ownership:** Parallel issues in the same wave own non-overlapping files.
3. **Child Issue Specs:** For each issue provide: Title, Wave, Dependencies, Owned Paths, Concrete Scope, Parity Invariants, Verification Commands, and a starting size (`tiny`, `scoped`, or `oneshot`). Each issue fits in one PR, two at most.
4. **Breakthroughs to Prioritize:** Call out the top high-leverage improvements and where they land.
5. **Risks & Rollback Notes:** Flag any DB migrations, env vars, or cross-repo compatibility constraints.

Stay pragmatic: eliminate unnecessary complexity without breaking existing behavior.
```

---

## 3. Parent Epic Issue Body

```markdown
## Goal
<Concise statement of the Epic outcome and measurable exit criteria>

## Safety Snapshot & Baseline
- **Revert tag:** `pre-<epic-slug>-YYYY-MM-DD` at `<sha>`
- **Baseline metrics:** <prod LOC | test LOC | CI duration | eval pass rate | etc.>

## Wave Plan & Child Issues
| Wave | Issue | Scope | Depends On | Status |
| --- | --- | --- | --- | --- |
| Wave 0 | #<n> | <Foundation / CI / Schema> | - | [ ] |
| Wave 1 | #<n> | <Independent workstream A> | Wave 0 | [ ] |
| Wave 2 | #<n> | <Dependent / Integration / Evals> | #<dep> | [ ] |

## Parity Invariants (Must Not Break)
- <Invariant 1>
- <Invariant 2>

## Exit Criteria
- [ ] All child issues implemented, council-reviewed, CI-green, and merged in dependency order
- [ ] Real-world verification passed (<eval target / live deploy / media / UI evidence>)
- [ ] Deferred follow-ups filed as backlog issues
- [ ] Executive summary with before/after deltas posted
```

A child issue body carries: `Part of #<epic>`, wave and dependencies, owned paths, concrete scope, parity invariants, and exact verification commands.

---

## 4. Child Worktree Thread Prompt Contract

Embed this contract into every child thread prompt. Remove lines that do not apply; never remove the Boundaries.

```markdown
## Assignment
Implement GitHub Issue #<num> (Part of Epic #<epic>) in an isolated worktree branched from `origin/<default>`.
Epic ID: `<epic-id>`. Issue key: `<issue-key>`. Your actor name: `child:<issue-key>`.
`epic-gate` executable: `<absolute path, or "not installed">`. Use this path wherever `epic-gate` is written below.
Command reference: `<absolute path of this templates file>`, section 7.
<Keep the next line in every approved child prompt, in interactive epics too: any child may size up to oneshot.>
auto-approve: true

### Scope & Owned Paths
- <Exact deliverables and owned files/directories>
- Do NOT modify files owned by sibling Wave <W> issues. If one must change, stop and report it as a blocker.

### Parity Invariants
- <Behaviors, APIs and UI surfaces that must remain intact>

### How You Work
- **Your choice of method:** starting size `<tiny | scoped | oneshot>`, effective risk tier `<T1 | T2 | T3>`. After reading the issue and the code, decide yourself whether to run full `oneshot` or individual `HARNESS.md` roles (`scout`, `tester`, `patch`, `implementer`, `implementer-deep`, `reviewer-a`, `reviewer-b`, `reviewer-c`). Size up whenever needed. Never size down on a T3 critical surface. Report a change in a checkpoint.
- **Models:** route by role through `PROVIDERS.md`. User constraints, verbatim: <constraints or "none">.
- **Gates:** Gate 1 and Gate 2 are approved by the epic plan. Gate 3 is locked to Keep PR open. `auto-approve: true` never authorizes a merge, release or deployment.
- **Confidential:** <keep when active: `[confidential]`, skip every rung marked `privacy: trains`>.
- **Council:** <required seats>, max <3> rounds. Never wait more than 10 minutes on a stalled or rate-limited reviewer. Defer non-blocking findings to `## Backlog`.
- **Discoveries:** <open a new issue linked to #<epic> | defer to `## Backlog`>.

### Boundaries (MANDATORY)
- **Max 2 PRs.** One is normal. Open a second only after the coordinator has merged the first, from the updated default branch. Announce it when you hand back the first: emit `child.checkpoint` with the reason and the remaining scope. Never open a third: hand back a proposed split.
- **Never merge, release or deploy.** The coordinator owns that.
- **No permission tokens.** Do not ask for or wait for one. If a capability is missing, report it as a blocker.
- **Workspace:** run `epic-gate tmp init` first and export the path as `TMPDIR`. Take a lease before using a shared emulator, database or GPU, and release it right after.
- **Order:** verify, commit and push, open the PR, CI green, `epic-gate pre-council` on the pushed SHA, council, handoff.
- **Events to emit** (examples in section 7 of the command reference). The merge gate and closeout read them:
  - `child.checkpoint` at each milestone. Ten minutes without activity count as a stall.
  - `pr.opened` with `pr` = `number`, `url`, `head_sha` and `state: open`.
  - `council.started` with `round`, `cap`, `head_sha`, `seats` and `"verdict":null`, then `council.finished` with `verdict` and votes.
  - `child.finished`, last of all.
- **After the PR is open, every push repeats the sequence,** rebases included: `epic-gate tmp init` if the workspace is gone, verify, push, emit the new `pr.head_sha` in a `child.checkpoint`, CI green, `epic-gate pre-council` on the pushed SHA, a fresh council round, a new handoff, `epic-gate tmp cleanup`. Rebase only when the coordinator asks for it.
- **Without `epic-gate`:** use the plain-shell checks <paste the relevant fallbacks from section 7>.

### Verification & Handoff
- Run <exact commands> on the pushed HEAD and list command, exit code and result in the PR's `## Verification evidence` section.
- The PR body links `Closes #<num>` and `Part of #<epic>` and has a `## Backlog` section.
- In this order: stop your processes and release your leases, `epic-gate handoff write`, `epic-gate tmp cleanup`, `child.finished`.
- End with: PR URL, head SHA, council verdict, test summary, blockers.
- Zero emdash (U+2014) anywhere.
```

### Handoff document

Input of `epic-gate handoff write`. `status` is `ready`, `blocked` or `interrupted`. `prs` holds at most 2 entries. `thread_url`, `council` and `ci.url` may be null.

```json
{
  "v": 1,
  "epic_id": "example-app-42",
  "issue": "43",
  "repo": "example/app",
  "status": "ready",
  "thread_url": null,
  "prs": [
    {
      "number": 51,
      "url": "https://github.com/example/app/pull/51",
      "head_sha": "7726b0e1e645f66dafdb24b1290915cff551945f",
      "verification": [
        { "cmd": "npm test", "exit_code": 0, "summary": "All tests pass" }
      ],
      "council": {
        "round": 1,
        "verdict": "PASS",
        "head_sha": "7726b0e1e645f66dafdb24b1290915cff551945f"
      },
      "ci": { "state": "passed", "url": null },
      "backlog": ["Drop the old store after two releases"]
    }
  ],
  "blockers": [],
  "resources_released": true,
  "notes": "The migration runs once, on the first start.",
  "ts": "2026-01-05T10:51:00.110Z"
}
```

---

## 5. Executive Summary

### Text for the ticket and the final reply

```markdown
## Executive Summary: <Epic Title> (#<epic>)

Completed end-to-end across `<repo(s)>`: audited by <K> scouts, implemented across <N> worktree threads, council-reviewed, merged to `<default>`, <deployed, and verified live>.

### 1. Merged PRs, Backlog & Settled Threads
| Issue | PR | Merge SHA | Focus | CI & Council | Backlog Filed | Worker Thread |
| --- | --- | --- | --- | --- | --- | --- |
| #<num> | #<pr> | `<sha>` | <Summary> | <CI status>, Council <verdict> | #<b1> / none | <verbatim thread link> (settled) |

### 2. Before vs After Quantitative Deltas
| Metric | Before (`pre-<slug>`) | After (`<head-sha>`) | Delta |
| --- | --- | --- | --- |
| Source LOC | <n> | <n> | <-X%> |
| Test LOC (Coverage) | <n> (<cov>%) | <n> (<cov>%) | <-X%> (parity) |
| CI Wall Time | <n>s | <n>s | <-X%> |
| Live Acceptance Gate | <baseline> | <result> | <PASS> |

### 3. Breakthroughs & Live Verification
- **Breakthroughs:** <Key empirical wins discovered during the epic>
- **Deploy & Health:** <Synced branch, migrations applied, services active, HTTP 200 checks>
- **Live Acceptance Evidence:** <Eval run totals, media checks, E2E links>

### 4. Owner Notes & Cleanup
- <Open PRs, background tasks and leases that remain, or "none">
- **Non-blocking notes:** <Env vars, local artifacts, or host state for user awareness>
```

### `executive-summary.json`

Input of `epic-gate summary publish`. It feeds the summary page of Kaiba mission control. Use only values you verified: a section without data is an empty array, and an unknown nullable value is `null`, never zero.

- `status`: `shipped`, `partial` or `aborted`. `kpis[].tone`: `neutral`, `good`, `warn` or `bad`. `deltas[].better`: `lower`, `higher` or `neutral`. `health[].status`: `ok`, `down` or `unknown`. `showcase[].theme`: `light`, `dark` or `any`. `merged_prs[].ci`: `pending`, `passed`, `failed` or `none`.
- Asset names are lowercase and end in `.png`, `.jpg`, `.webp` or `.svg`. Every `showcase[].asset` is listed in `assets`. Fill `sha256` and `bytes` from the real file (`sha256sum`, `wc -c`).

```json
{
  "v": 1,
  "epic_id": "example-app-42",
  "title": "Offline mode for the example app",
  "status": "shipped",
  "provenance": "live",
  "pitch": "Notes now open, change and sync without a connection.",
  "repos": ["example/app"],
  "safety_tag": "pre-offline-mode-2026-01-05",
  "final_sha": "d594c2cc0a53025004791399d80e20852af4c988",
  "closed_at": null,
  "kpis": [{ "label": "PRs merged", "value": 4, "unit": null, "tone": "good" }],
  "deltas": [{ "metric": "CI time", "before": 412, "after": 187, "unit": "s", "better": "lower" }],
  "merged_prs": [
    {
      "issue": "43",
      "repo": "example/app",
      "number": 51,
      "url": "https://github.com/example/app/pull/51",
      "title": "Add a transactional note store",
      "merge_sha": "79f16e2d7469c46f6d964ae75bb61a9bd299fdfb",
      "council_rounds": 1,
      "ci": "passed",
      "backlog": []
    }
  ],
  "breakthroughs": [{ "title": "One store", "body": "Two storage adapters became one." }],
  "health": [{ "service": "app", "url": null, "status": "ok", "checked_at": null }],
  "showcase": [
    { "asset": "summary-light.png", "caption": "Epic at a glance", "alt": "Epic summary", "theme": "light" }
  ],
  "assets": [
    {
      "name": "summary-light.png",
      "sha256": "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
      "mime": "image/png",
      "bytes": 1024,
      "width": 1280,
      "height": 1600
    }
  ],
  "owner_notes": []
}
```

---

## 6. Visual Executive Summary & Orchestration Graph (`html_render` Spec)

In Phase 7, build a single cohesive, executive-grade HTML/SVG showcase. Always check it with `html_preview` first for zero overlap, zero clipping, zero console errors, and exact `contentHeight`, then display it inline via `html_render`. Export it in light and dark as assets of the executive summary.

### Required Sections (Top to Bottom)
1. **Hero Card:** Status badge (`EPIC #<n> SHIPPED TO <DEFAULT>`), release version + commit SHA, crisp 2-line pitch selling the real user/engineering impact, and a subtle domain-appropriate SVG accent.
2. **Headline KPI Strip (4 cards):** `PRs Merged`, `Tests Passing` (with suite count / 0 warnings), `Net LOC Delta` (before -> after), and `Live / E2E Acceptance Gate` (exact pass count).
3. **Charts Row (2 side-by-side panels):**
   - **Before vs After Impact:** Horizontal grouped bar chart comparing exact baseline vs final metrics (e.g. cold-start cost, dead code, test LOC, total LOC, CI time) with explicit `%` deltas.
   - **Verification & Scale:** Horizontal bar chart showing exact test, eval, dataset, and E2E journey counts (label `Log-scaled counts` if magnitudes span > 10x).
4. **Epic Orchestration Workflow & Agent History Panel:**
   - **Agent Telemetry Strip:** Worktree threads spawned, total council rounds, council seats, backlog issues filed, and linked issues closed.
   - **End-to-End Orchestration SVG DAG (`overflow-x: auto` wrapper, `min-width: 660px`):**
     - Columns for `Phase 0-1` (Safety Tag -> Scout Swarm -> Architect DAG + Council Gate box), `Wave 0-1`, `Wave 2` (parallel lanes), `Wave 3` (integration/staging gates), and `Wave 4` (Build/Deploy/Live Verification -> Epic Closed).
     - Each node shows Issue/PR number, short title, council round count (highlighting 3-round deep catches or staging holds), and final merge SHA.
     - Color-coded legend explaining foundation, core/release, deep council catches/staging gates, and infra/compliance lanes.
5. **Feature Highlight Pillars (4 cards):** Concise domain pillars summarizing shipped capabilities.
6. **Live Ship & Health Footer:** Checkmarked live delivery items (deployed targets, health checks, 0 open PRs) and `EPIC #<n> CLOSED`.

Take every number from `state.json`, the handoffs and `executive-summary.json`. Leave out a card whose value was not measured.

### Layout & Theme Guardrails
- Leave `html`, `body`, and `.wrap` transparent (no outer page background, border, or side padding); style inner panels with theme CSS variables (`--card`, `--secondary`, `--border`, `--foreground`, `--muted-foreground`, `--primary`, `--success`, `--chart-1`..`--chart-5`, `--radius`, `--font-sans`, `--font-mono`).
- Never set `vh` or `height: 100%` on `html`/`body`, and never cap bar-list containers with fixed pixel heights that can clip rows. Give `.track` explicit `min-height` and `flex-shrink: 0` so bars always render cleanly at every viewport width.
- Zero emdashes (U+2014) anywhere in copy, labels, or SVG text.
- After the `html_preview` image passes inspection, call `html_render` with the exact `contentHeight` and do not restate the rendered card in prose.
- Where the host has no `html_render`, export a standalone PNG with a headless browser and link it.

---

## 7. `epic-gate` Commands and Plain-Shell Fallbacks

Set these once. The fallbacks apply only when `epic-gate` cannot be found. An epic without a GitHub parent issue has no epic ID: it uses the lease, `pre-council` and `pre-merge` commands without `--epic` and `--issue`, with a host-unique owner, and the fallbacks for the rest.

```bash
epic=example-app-42        # <owner>-<repo>-<number> of the parent issue, lowercase
key=43                     # issue key
repo=example/app
pr=51
default=main
sha="$(git rev-parse HEAD)"
```

`epic-gate` stands for the resolved absolute path. In a script, define `epic-gate() { "$gate" "$@"; }`.

### Events

`epic.started` sets every required `epic` field. The first patch that names a node sets its `type`, `label` and `status`. Null deletes a key. A `pr` always has `number`, `url`, `head_sha` and `state`, so `pr.opened` must come before `pr.merged`. The numbers and SHAs in the patches are examples.

```bash
epic-gate event emit --epic "$epic" --kind epic.started --actor coordinator --node phase:charter \
  --summary "Epic opened" --patch '{"epic":{"title":"Offline mode","repo":"example/app","issue":42,"url":"https://github.com/example/app/issues/42","status":"active","phase":"charter","risk_tier":"T2","default_branch":"main","provenance":"live"},"nodes":{"phase:charter":{"type":"phase","label":"Charter","status":"running"}}}'

epic-gate event emit --epic "$epic" --kind epic.phase --actor coordinator --node phase:discovery \
  --summary "Discovery started" --patch '{"epic":{"phase":"discovery"},"nodes":{"phase:charter":{"status":"passed"},"phase:discovery":{"type":"phase","label":"Discovery","status":"running"}}}'

epic-gate event emit --epic "$epic" --kind architect.started --actor architect --node architect:lead \
  --summary "Blueprint started" --patch '{"epic":{"phase":"blueprint"},"nodes":{"phase:discovery":{"status":"passed"},"architect:lead":{"type":"architect","label":"Lead architect","status":"running"}}}'

epic-gate event emit --epic "$epic" --kind architect.finished --actor architect --node architect:lead \
  --summary "Blueprint: 2 issues in 2 waves" --patch '{"nodes":{"architect:lead":{"status":"passed"},"issue:43":{"type":"issue","label":"Add a note store","status":"pending","wave":1,"repo":"example/app","url":"https://github.com/example/app/issues/43","owned_paths":["src/store/**"]},"issue:44":{"type":"issue","label":"Queue edits","status":"pending","wave":2,"repo":"example/app","url":"https://github.com/example/app/issues/44","owned_paths":["src/sync/**"]}},"edges":{"issue:43->issue:44":{"kind":"depends_on"}}}'

epic-gate event emit --epic "$epic" --kind epic.phase --actor coordinator --node phase:execution \
  --summary "Execution started" --patch '{"epic":{"phase":"execution"},"nodes":{"phase:execution":{"type":"phase","label":"Execution","status":"running"}}}'

epic-gate event emit --epic "$epic" --kind wave.started --actor coordinator --node phase:execution \
  --summary "Wave 1 started" --data '{"wave":1}'

epic-gate event emit --epic "$epic" --kind child.launched --actor coordinator --target "child:$key" \
  --node "issue:$key" --status running --summary "Thread launched for $key"

epic-gate event emit --epic "$epic" --kind child.stalled --actor coordinator --target "child:$key" \
  --node "issue:$key" --severity warn --summary "No progress for 10 minutes" --data '{"minutes":10}'

epic-gate event emit --epic "$epic" --kind pr.opened --actor "child:$key" --target coordinator \
  --node "issue:$key" --status waiting --summary "PR #51 opened" --data '{"number":51}' \
  --patch '{"nodes":{"issue:43":{"pr":{"number":51,"url":"https://github.com/example/app/pull/51","head_sha":"7726b0e1e645f66dafdb24b1290915cff551945f","state":"open"}}}}'

epic-gate event emit --epic "$epic" --kind council.started --actor council --target "child:$key" \
  --node "issue:$key" --summary "Round 1 started" --data '{"round":1}' \
  --patch '{"nodes":{"issue:43":{"council":{"round":1,"cap":3,"verdict":null,"head_sha":"7726b0e1e645f66dafdb24b1290915cff551945f","seats":[{"seat":"reviewer-a","model":"example/captain-1"}]}}}}'

epic-gate event emit --epic "$epic" --kind council.finished --actor council --target "child:$key" \
  --node "issue:$key" --summary "Round 1 PASS" --data '{"round":1}' \
  --patch '{"nodes":{"issue:43":{"council":{"round":1,"cap":3,"verdict":"PASS","head_sha":"7726b0e1e645f66dafdb24b1290915cff551945f","seats":[{"seat":"reviewer-a","model":"example/captain-1","vote":"PASS"}]}}}}'

epic-gate event emit --epic "$epic" --kind pr.merged --actor github --target coordinator \
  --node "issue:$key" --summary "PR #51 merged" --data '{"number":51}' \
  --patch '{"nodes":{"issue:43":{"status":"merged","pr":{"state":"merged","merge_sha":"79f16e2d7469c46f6d964ae75bb61a9bd299fdfb"}}}}'

epic-gate event emit --epic "$epic" --kind child.finished --actor "child:$key" --target coordinator \
  --node "issue:$key" --summary "Handed back #51"
```

A child emits `child.finished` when it hands back, which is usually before `pr.merged`.

A second PR of the same child, opened after the first has merged, clears what the first one left behind:

```bash
epic-gate event emit --epic "$epic" --kind pr.opened --actor "child:$key" --target coordinator \
  --node "issue:$key" --status waiting --summary "PR #55 opened" --data '{"number":55}' \
  --patch '{"nodes":{"issue:43":{"council":null,"ci":null,"pr":{"number":55,"url":"https://github.com/example/app/pull/55","head_sha":"bb734ac2baaca3561f32944e2e067f0d7aabc120","merge_sha":null,"state":"open"}}}}'
```

**Fallback:** update the matching `epic_child:` record in `oneshot-state.md` and the checklist of the parent ticket.

### Hazards

```bash
epic-gate hazard emit --epic "$epic" --category tmp-disk --severity critical \
  --summary "Temp disk is 91% full" --node "issue:$key" --actor host --mitigation "Hold new launches"
epic-gate hazard emit --epic "$epic" --resolve "$hazard_id" --summary "Temp disk back to 48%"
```

**Fallback:** append a `hazard:` line to `oneshot-state.md` and repeat it in the next delta report until it is resolved.

### Workspace

```bash
path="$(epic-gate tmp init --epic "$epic" --issue "$key" | jq -er .data.path)" && export TMPDIR="$path"
# After the handoff, with no process left inside:
cd "$(git rev-parse --show-toplevel)" && unset TMPDIR
epic-gate tmp cleanup --epic "$epic" --issue "$key" --dry-run
epic-gate tmp cleanup --epic "$epic" --issue "$key"
```

**Fallback:** create one private directory and remove only that directory, after confirming that none of your processes still use it.

```bash
path="$(mktemp -d "${TMPDIR:-/tmp}/epic-$key.XXXXXX")" && export TMPDIR="$path"
```

### Before council

```bash
epic-gate pre-council --repo-dir "$PWD" --head "$sha" --epic "$epic" --issue "$key"
```

**Fallback:**

```bash
pre_council() {
  local dash added
  dash="$(printf '\342\200\224')"
  [ -z "$(git status --porcelain)" ] || { echo "dirty tree" >&2; return 1; }
  [ "$(git rev-parse HEAD)" = "$sha" ] || { echo "HEAD moved" >&2; return 5; }
  [ "$(git branch --show-current)" != "$default" ] || { echo "on the default branch" >&2; return 1; }
  added="$(git diff "origin/$default...HEAD")" || return 6
  # No pipe: with pipefail, an early exit of grep -q would turn a match into a pass.
  if LC_ALL=C grep -q "^+.*$dash" <<<"$added"; then
    echo "emdash in added lines" >&2
    return 1
  fi
}
pre_council
```

### Handoff

```bash
epic-gate handoff write --epic "$epic" --issue "$key" --input "$TMPDIR/handoff.json"
```

**Fallback:** post the same JSON as the final message of the child thread. The coordinator rejects more than 2 PRs:

```bash
jq -e '(.prs | length) <= 2 and .resources_released == true' "$TMPDIR/handoff.json"
```

### Merge

The lease holder is `--owner` and `--epic` together, so all three commands use the same pair.

```bash
epic-gate lease acquire repo-release --scope "$repo" --owner coordinator --epic "$epic"
epic-gate pre-merge --repo "$repo" --pr "$pr" --head "$sha" --owner coordinator --epic "$epic" --issue "$key"
gh pr merge "$pr" --repo "$repo" --squash --match-head-commit "$sha"
epic-gate lease release repo-release --scope "$repo" --owner coordinator --epic "$epic"
```

Run each command only when the one before it exits with 0. Once the lease is held, always release it.

**Fallback:** the checks and local merge lock in `babysit`'s [commands reference](../../babysit/references/commands-and-templates.md) section 6. Without `babysit`, confirm by hand that the remote head equals `$sha`, every check is green, the PR is mergeable, and no other thread is merging in that repo.

### Shared resources

```bash
epic-gate lease list
epic-gate lease acquire heavy-tmp-db --owner "child:$key" --epic "$epic" --ttl-min 30
epic-gate lease release heavy-tmp-db --owner "child:$key" --epic "$epic"
epic-gate lease reap --dry-run
```

**Fallback:** the coordinator hands out heavy resources itself, one child at a time per resource, and records the holder in `oneshot-state.md`.

### Closeout

```bash
epic-gate lease reap
epic-gate tmp cleanup --epic "$epic"
epic-gate summary publish --epic "$epic" --input "$summary_dir/executive-summary.json" --assets-dir "$summary_dir/assets"
epic-gate closeout --epic "$epic"
```

Keep `$summary_dir` outside the directories that `tmp cleanup` removes.

**Fallback:** post the text summary on the parent ticket. Close it only after `gh pr list --state open` shows no PR of the epic in any touched repo and every child has a handoff.
