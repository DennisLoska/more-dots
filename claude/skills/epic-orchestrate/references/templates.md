# Epic Orchestrate Reference: Prompt & Report Templates

Reusable templates for `epic-orchestrate`. Keep all text free of emdashes (U+2014).

---

## 1. Parallel Discovery Scout Prompt Template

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

## 2. Lead Architect Epic Synthesis Prompt Template

```markdown
You are the Lead Architect for Epic "<Epic Title>" in `<repo-path>`.
Below are the discovery reports from <K> parallel scouts plus the baseline metrics.

### Your Task
Synthesize these findings into a crisp, executable GitHub Epic plan:
1. **Wave Dependency DAG:** Group child issues into Wave 0 (Foundation/CI/Schema), Wave 1 (Parallel Independent), and Wave 2+ (Dependent/Integration/Evals/Rollout).
2. **Strict File Ownership:** Ensure parallel issues in the same wave touch non-overlapping files wherever possible.
3. **Child Issue Specs:** For each issue provide: Title, Wave, Dependencies, Owned Paths, Concrete Scope, Parity Invariants, and Verification Commands.
4. **Breakthroughs to Prioritize:** Call out the top high-leverage improvements and where they land.
5. **Risks & Rollback Notes:** Flag any DB migrations, env vars, or cross-repo compatibility constraints.

Stay pragmatic: eliminate slop and unnecessary complexity without breaking existing behavior.
```

---

## 3. GitHub Parent Epic Issue Body Template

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

---

## 4. Child Worktree Thread Prompt Contract

Embed this contract into every `t3_thread_launch` / `delegate_task(isolation="worktree")` prompt:

```markdown
## Assignment
Implement GitHub Issue #<num> (Part of Epic #<epic>) in an isolated worktree branched from `origin/<default>`.

### Scope & Owned Paths
- <Bullet list of exact deliverables and owned files/directories>
- Do NOT modify files owned by sibling Wave <W> issues unless strictly required (if so, note it clearly).

### Parity Invariants
- <Explicit list of behaviors/APIs/UI surfaces that must remain intact>

### Execution & Model Rules (MANDATORY)
- **Models & Effort:** <exact user routing, e.g. Opus 5.6 high/xhigh for impl/planning; Helium high for scouting/tests/patches; banned models: Astra/Haiku>.
- **Harness:** <`oneshot` optional per issue complexity | `oneshot` required | direct TDD>.
- **Council Review:** <e.g. 2-seat council (Opus 5.6 xhigh + Neon xhigh), max 3 rounds (5 only for critical correctness/security/data-loss)>. Never wait > 10 min on a stalled/rate-limited reviewer.
- **Breakthroughs & Follow-ups:** <If you uncover a critical bug or high-leverage breakthrough outside this issue's scope, open a new GitHub issue linked to Epic #<epic> | Defer non-blocking items to `## Backlog` in the PR body>.
- **Verification:** Run `<exact local checks / tests / visual or E2E commands>` and include concrete receipts in the PR body.
- **PR & Merge Boundary:** Open the PR linking `Closes #<num>` and `Part of #<epic>`, ensure same-HEAD CI is green and council passes, and <hand back PR URL + HEAD SHA to coordinator for serialized merge | merge via `--squash --match-head-commit <sha>` once green>.
- **Formatting:** Zero emdash (U+2014) anywhere.
```

---

## 5. Final Executive Summary Template

```markdown
## Executive Summary: <Epic Title> (#<epic>)

Completed end-to-end across `<repo(s)>`: audited by <K> scouts, curated and implemented across <N> worktree threads, council-reviewed, merged cleanly to `<default>`, deployed, and verified live.

### 1. Merged PRs, Backlog & Settled Threads
| Issue | PR | Merge SHA | Focus | CI & Council | Backlog Filed | Worker Thread |
| --- | --- | --- | --- | --- | --- | --- |
| #<num> | #<pr> | `<sha>` | <Summary> | <CI status>, Council PASS | #<b1> / none | <verbatim T3 thread link> (settled) |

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
- **Live Acceptance Evidence:** <Eval run totals, `ffprobe` table, Lighthouse/E2E links>

### 4. Owner Notes & Cleanup
- Zero open PRs or active background tasks/watchdogs remain; Epic #<epic> closed and all child threads settled.
- **Non-blocking notes:** <Env vars, local artifacts, or host model state for user awareness>
```
