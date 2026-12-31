# Kaiba - Cybernetic SDLC Harness

`PROVIDERS.md` selects dispatch models/options; this file owns contracts.

## Context Hygiene and Subagent Routing

- Searches >1 file or 50+ lines use `scout` (read-only, `path:line` tables), never inline loops. Without `Grep`/`Glob`, use `rg`/`fd`; bound output (`rg -n --max-count`), quiet/failure-only reporters, no huge `cat` dumps.
- TDD red/CI use `tester` (uncommitted failing tests, never prod code; compressed excerpts). Main orchestrates; never writes code inline. `dispatch` sends fresh agents per task (`tester`, then `implementer`/`implementer-deep`); group cohesive edits. Children work directly; no subagents unless asked.
- Route 1-2 file mechanical/CSS/copy/config/rename edits needing no tests to `patch`; council/CI test-running fixers use `implementer`/`implementer-deep`.
- Runtime cleanup: follow `verify`'s Runtime & Process Cleanup contract at verification exit and every finish/stop (`oneshot`/`land`); release only run-owned resources, never unrelated services.
- Standalone: `oneshot` runs end-to-end; every skill/seat works standalone across T3 Code, Claude Code, Codex, Antigravity, OpenCode without `oneshot-state.md`.

## Risk Tiers

- Canonical: `skills/oneshot/SKILL.md`. New runs default to `T2`; standalone skills honor active-run `risk_tier`; outside runs or in legacy state use `T3`. Persist tier; monotonic.
- `T1`: inline drafts, skip task review, one council seat. `T2`: complexity-based drafts, merged wave task review, available council seats. Both: red-only, max 1 council round; accepted council red or unresolved FAIL escalates to `T3` before fix/re-review. `T3`: full rigor.
- Auto-escalate critical surfaces; preserve findings and cumulative counters. Tiers never relax TDD, routing, effort, verification, same-HEAD merge or cleanup gates. Only `T3` nominal retains the narrow `no-tests` exception.

## Provider Profiles

- **Location:** `PROVIDERS.md` beside `HARNESS.md` in `<dest>` via `install.sh --profile`, `--profile-file`, or `--providers`. Skills read active `PROVIDERS.md`.
- **Roles:** required primaries (8): `scout`, `tester`, `implementer`, `implementer-deep`, `patch`, `reviewer-a` (captain), `reviewer-b` (`agents/*.md`), ad-hoc `task-reviewer`. Optional `reviewer-c`/`designer`/`planner` need primary iff listed. Captain ruling is ad-hoc; alternatives use `design`. Advisory (optional, unrendered): `driver`, `compaction`.
- **Columns:** `role|rung|provider|model|effort|family|privacy`. `rung`: `primary|fallback|last-resort`. `provider`: T3 id (standalone: own). `model`: `^[A-Za-z0-9][A-Za-z0-9._/-]*$`. `effort`: `<id>=<val>` <= `high`, or `-` for verified default <= `high` (council reviewer-a/b/c <= `xhigh`; `-` only in `effort` on dispatched rows, plus `provider`/`model`/`family` on advisory, never `rung`/`privacy`). `family`: `^[a-z0-9][a-z0-9-]*$` (one across providers). `privacy`: `ok|trains`.
- **Optional sections** (default pool `<provider>/<model>`, no reserve):
  - `## Quota pools`: `pool|provider|models|window|soft-cap|reserve`. `pool` (`^[a-z0-9][a-z0-9-]*$`, unique); `models` (`^[A-Za-z0-9*][A-Za-z0-9._/*-]*$`) globs `model`; `window` (`^[1-9][0-9]*(h|d|w|mo)$`); `soft-cap` (`-`/pos int) caps before `reserve` (`-`/roles).
  - `## Backup ladder`: `order|roles|provider|model|effort|family|privacy`; unique pos `order`; `roles` `*` or dispatched roles.
  - `## Single-provider review`: `provider|model|effort|family|privacy`: council-only distinct models/provider, verified effort <= `xhigh`; never widen allowlist.
- **Validation:** Outside fences, optional headings pick tables (skip `## Project management`); other `## ` pick roles. Invalid profiles fail pre-write (exit 1): missing primary, dup primary council model, bad rows (7/6/7/5 cells). Above-high reports `effort above high` except `xhigh` on reviewer-a/b/c, council-only backups (no wildcard/mixed), and single-provider rows; reject higher everywhere; verify `-` at runtime. Retired roles warn/ignored. `--prune` keeps `<dest>/state/`. `--profile`/`--profile-file`/`--providers` conflict (exit 2). Refresh reuses `# profile`, `# profile-file <abs path>`, `# providers <list>`, `# pm <value>`; missing file exits 2 (`install.sh: profile file not found: <path>`); pre-profile keeps `opencode-go`.
- **Project management:** `install.sh --pm <auto|github|linear|jira|none>` (default `github`, invalid exits 2; no flag/`# pm` prompts TTY once) writes `backlog_tracker: <value>` and `issue_tracker: <value>` under `## Project management` in `PROVIDERS.md`.

## Dispatch Adapter

Before each path: council seats/rulings <= `xhigh`; all else <= `high` (driver, native pins, advisory, inherited settings). Unsafe defaults need safe explicit options or unreachable rung.

Walk each role's rungs in ladder order (`primary -> fallback -> last-resort`; operational terminal boundary applies). Paths 1/3 seat `<contract-path>`: `antigravity`: literally `` `<skills-dir>/_harness/agents/<seat>.md` (`<skills-dir>` = grandparent of `oneshot/SKILL.md`, parent of `oneshot/` in `<skills>`; never the driver's path) ``; other providers: driver-substituted `<harness-dir>/agents/<seat>.md` (`<harness-dir>` holds `HARNESS.md`). Paths 1/3 seat briefs start with `Role contract: read <contract-path>; follow its body; its permissions block is your policy and you enforce it yourself. Rung: <provider>/<model> (<effort>), privacy: <ok|trains>.` (`task-reviewer`, `designer`, `planner`, `design` carry `Rung:` only; missing `Rung:` = unknown privacy; captain ruling uses `reviewer-a`'s contract on captain's rung). First matching path:

1. **T3 Code orchestration tools available.** Discover eager, deferred/tool-search, ACP and `<mcp_servers>` tools; lazy schemas: `<appDataDir>/brain/<conversation-id>/mcp/t3-code/{orchestrator_capabilities,delegate_task}.json` (read once; `call_mcp_tool`). While `delegate_task` is present, NEVER use Path 2/3 native tools. Call `orchestrator_capabilities` once before dispatch; missing/disabled providers or invalid options hit Path 4; try `omittedModels` catalog IDs (Path 4 only if rejected). Envelope: `role`, `target: { providerInstanceId, model, options }`, `task` (self-contained brief), fresh `clientRequestId` per dispatch/round, `mode: "async"` default; `mode: "wait"` for immediate short result, first of a same-model fan-out (`timeoutMs: 20000`, rest async for prompt cache), or startup-liveness (`timeoutMs: 45000`) on single blocking dispatches (`designer`/`planner`/`implementer-deep`/captain ruling) or first dispatch to an unproven provider; `isolation: "shared"` default, `isolation: "worktree"` for overlapping parallel edits. If `waitTimedOut: true` and `status == "starting"`, immediately `task_cancel` by `taskId`, mark rung `unreachable` for session, announce and demote (if `running`, end turn for wakeup). On any parallel/sibling wakeup, do one `t3_thread_read` (`view: "activity"`, `limit: 5`) on pending `childThreadId`; if stuck in `status: "starting"` (`startedAt: null`, `>45s` past `requestedAt`), `task_cancel` its `taskId`, mark `unreachable` for session, announce and demote. Resolve target/options from `PROVIDERS.md`; `-` means `{}` only after verifying safe default, else explicit safe options or unreachable (matching-driver `serviceTier=default` ok). Never pass `modelSelection`, top-level `provider`, or `cwd`. Roles: `research`=scout, `test`=tester, `implementation`=implementer*/patch, `review`=reviewer-*/captain/task-reviewer, `design`=designer/planner/alternatives. Save `taskId`; `childThreadId` is storage/read only. Never use `create_threads`, `t3_thread_launch`, or `t3_thread_interrupt` on `childThreadId`; `t3_thread_send` only for council Fixer continuity. Follow `next`; end turn for async wakeup, never poll `task_status` before wakeup. Timeout/missing reply is not approval or termination: `task_cancel` by `taskId` for replaced/timed-out/aborted runs before replacement. No scoped-file edits while shared-checkout reviewers run.
2. **Standalone OpenCode native pin (no T3 tools).** Without `t3-code` on OpenCode, if rung matches seat's first `opencode` pin (`agents/<seat>.md`, `+#<value>` for `variant`): dispatch via `subagent`/`task` without model override, keeping `Rung:`. Unpinned seats skip Path 2.
3. **Standalone same-provider native dispatch (no T3 tools, `provider` matches host).** Announce `Rung:` (+`Role contract:` if not auto-loaded): `opencode`: `subagent`/`task` explicit `model` (`#<value>` for `variant`; `type general` for ad-hoc); `codex`: `spawn_agent`+`wait` explicit `model` + `reasoning_effort` (`reasoningEffort=<value>`); `claudeAgent`: `Agent` (`run_in_background: false`, seat or general-purpose for ad-hoc) explicit `model`; `antigravity`: `invoke_subagent` `self` for seats/`task-reviewer` with self-enforced `<contract-path>`/read-only policy (`research` lacks shell for `git diff`/`log`/`show`; shell-free `design` only), `Model: inherit` iff `<model>`==session model, or `Model: flash` only for flash-tier `google` rung on `google` session (others hit Path 4 `unreachable`, keeping `Rung:`/pools exact).
4. **None applies.** `unreachable`: stop at operational terminal; else announce `seat <seat>: <provider>/<model> unreachable on this host, demoted to <next>`.

`designer`/`planner`: read-only drafts (text+decisions); no edits, commits, execution or delegation; never invoke the skill. Driver invokes shape/plan once; owns conversation, approvals, canonical docs/commits and phases. Apply Risk Tiers first; absent roles use legacy driver drafting. Required delegation uses profile rungs and explicitly named backups only (not `*`), never driver/implementation fallback; exhaustion stops. Apply quota/privacy/effort rules. Drafts are not code authorship.

`task-reviewer` and **design alternatives** have no agent file. Alternatives use `designer` rungs if present, else `implementer-deep` then `implementer` across distinct families (fewer reachable -> `degraded design: N families`); never dispatch an implementation seat. Children self-enforce policy; never inherit driver model or unsafe effort.

## Routing Rules

- **Operational terminal boundary:** `scout`/`tester`/`patch`/`implementer`/`implementer-deep`: explicit last-resort is terminal; ineligibility/routing failure stops the original role (`budget stop: <role>`) without terminal alternates, sibling hand-off, wildcard or explicit backups. Primary/fallback keep same-model alternates. Retry transient once; task failures keep fix/debug caps, never budget events. Without explicit last-resort retain legacy sibling/backup routing. Review/designer/planner unchanged.
- **Ladder:** resolve each rung's pool (first matching `## Quota pools` row, else `<provider>/<model>`), check ledger and `soft_cap_counts`; skip pools exhausted (`now < retry_after`) or soft-capped for other roles. On `exhausted`, `unreachable` or failed transient retry, announce and advance; stop at operational terminal boundary.
- **Same-model alternate:** except at operational terminal rung, before advancing past an ineligible rung, use a `## Backup ladder` row matching the role with identical `model` on another eligible pool (`backup: <role> -> <provider>/<model>`).
- **Balanced seat fallback:** with no eligible primary or same-model alternate, `reviewer-a` walks its ladder in order, then backups by `order`; other seats select a remaining rung or matching backup in the least-dispatched pool this run (`soft_cap_counts`), ties by ladder order then `order`, under eligibility checks.
- **Quota ledger (`<dest>/state/quota-ledger.tsv`):** machine-local, uncommitted (`pool  provider  exhausted_at  retry_after  source_role  note`). Read per walk, prune `retry_after <= now`. On `exhausted`, record rung `pool` with `retry_after` from error (`Retry-After`, "resets at ...") or `exhausted_at + window` (default `5h`). Success clears row and increments `soft_cap_counts` in `oneshot-state.md`. Lock via `mkdir <dest>/state/quota-ledger.lock` (break > 60s, remove on exit): read-merge-write `<dest>/state/.quota-ledger.$$.tmp`, `mv -f`, keep later `retry_after`.
- **Failure classes:**
  - `exhausted` (HTTP 429, "weekly usage limit", "usage limit reached", "plan limit", "quota", "rate limit reached"): records ONLY that rung's resolved pool (an Antigravity 429 records only `antigravity-gemini`, an Opus 429 only `claude-code`); record every pool of that provider (same `retry_after`) only for account/organization-wide spend or billing cap across all models. Demote.
  - `unreachable` (unlisted in `orchestrator_capabilities`, disabled provider, `delegate_task` rejection, no adapter path, startup hang `status: "starting"` `>45s` / `startedAt: null`): skip for session, announce, no ledger row.
  - `transient` (HTTP 5xx, timeout, stream cut): retry once, then skip rung (no ledger row).
  - `task failure` (bad output, failing tests): not a budget event; fix/debug caps apply.
  - Budget/eligibility skips cost no council rounds, budget guard or fix attempts.
- **Soft cap & reserve:** once a pool's `soft_cap_counts` reaches its `soft-cap`, only `reserve` roles may use it this run.
- **Seat distinctness (council):** pairwise-distinct active models; demotion may cross families, never onto an active model.

- **Council availability (all runs):** Apply Risk Tiers seating, try configured seats/fallbacks, keep active models distinct. Self-review is allowed; authorship never affects eligibility or captaincy. Record `council_member: <seat> <provider/model> status=<reviewed|skipped> reason=<reason> head=<sha>` and `captain: <seat> <provider>/<model> head=<sha>` (first healthy A->B->C). One reviewer can PASS with real final `reviewer_vote: PASS reviewer=<provider/model> head=<sha>`, zero unresolved accepted findings, green actual checks (regardless of provider count, inside/outside oneshot). Sole reviewer is captain; rulings are fresh.
- Zero reviewers records `council_verdict: SKIPPED round=<n> mode=unavailable head=<sha>`, never PASS, with configured attempts/skips and reasons; skipped review + green actual checks + matching local/remote HEAD permits merge. No no-tests waiver for single/unavailable. Existing FAIL votes and unresolved accepted findings block until resolved by captain; availability cannot erase them.
- Single verdict: `council_verdict: PASS|FAIL round=<n> mode=single reviewer=<provider/model> head=<sha>`. Provider counts/audits are not gates. `## Single-provider review` rows are recovery candidates when one provider is reachable under quota/privacy/effort/distinct checks.

- **Context-scoped effort ceiling:** Only runtime council seats/rulings may use profile-configured `xhigh`; council alone permits above high (max xhigh). Driver, defaults, advisory/design, task-reviewer, fixing, testing stay <= `high`, even with shared contracts. `max`, `ultra`, `ultrathink`, `ultracode` and equivalents are forbidden everywhere. Verify capabilities; models without `xhigh` use explicit `high`. Unsafe defaults need safe options or unreachable rung; skills never switch driver.
- **Task review:** configured `task-reviewer` ladders/backups at wave/milestone checkpoints (every 2-4 cohesive tasks or vertical-slice/UI/stateful/contract boundaries) without authorship filters; skip unavailable reviews, proceed with green verification.
- **Privacy gate:** `privacy: trains` rungs auto-skip on confidential tasks/diffs; compaction/summary never route to `trains`.
- **Council budget guard:** max 15 real reviewer dispatches/PR (9 seat, 3 rulings, 3 demotions); skips/skipped rulings cost 0; demoted seats keep rung for the day.
- **Backup ladder walk:** outside operational terminal boundary, once rungs/alternates are ineligible: (a) implementation seats try sibling hand-off (`implementer-deep <-> implementer`, never back to exhausted seat); (b) walk `## Backup ladder` matching `*`/role (ascending `order`; council by balanced fallback) under eligibility rules (`backup: <role> -> <provider>/<model>`); (c) exhausted review roles skip with recorded attempts/reasons; others budget-stop, never use driver model.
- **Budget stop & resume:** when a required non-review role has no eligible rung, stop and report:
  ```text
  budget stop: <role>
    exhausted: <pool> (until <HH:MM or ISO timestamp>), ...
    earliest resume: <timestamp>  -> rerun `oneshot` to resume from state
  ```
  Record `earliest_resume` and `soft_cap_counts` in `oneshot-state.md`; on resume re-read ledger without reopening closed rounds. Include a **Budget** block in PR body and final report.
- **Degraded council:** 2 healthy = nominal (2 configured), degraded (3 configured); 1 = single; 0 = SKIPPED/unavailable. Availability never budget-stops.
- **Rounds:** max 3 council rounds default (round 3 resolves to PASS or stops); `T1`/`T2` use round 1 unless escalated to `T3`. Only explicit exceptional circumstances (critical unresolved correctness/security/data-loss bug) may extend to max 5 rounds.
- **Action-name aliases:** agent files carry `bash`/`task` and `shell`/`subagent` to enforce denies.

### Permission rules

- Agent `permissions:` are last-match-wins; shell/git denies are best-effort, not a sandbox.
- Read-only seats deny `bash`/`shell`, allowing narrow reads: `scout` `git log`/`rg`/`fd`; `reviewer-a/b/c` `git diff`/`log`/`show`/`rg`/`fd` (no secrets).
- `implementer*`/`tester` allow `bash`/`shell`, then deny destructive (`rm -r*`, `git clean`, `git push`, `pkill`, `killall`) and secret readers (`cat`/`head`/`tail`/`less`/`strings`/`xxd`/`sed`/`awk`/`base64`/`od`/`paste`/`printenv`/`env`).
- `patch` denies `bash`/`shell` (edits only). All seats deny `.env`, `.env.*`, `.zshrc`, `.zsh_history`, `.ssh/*` (bare/nested) after broad read allow.
- No seat commits/pushes on `main`/`master`: `implementer*`/`tester` check `git branch --show-current` at Step 0 and refuse (`tester` never commits); test/commit/push fixers use `implementer*`.

### Review contracts

- Land reads the effective last `council_verdict` in `$(git rev-parse --git-dir)/info/oneshot-state.md`: accept `council_verdict: PASS` (`mode=nominal`, `mode=degraded`, `mode=captain`, `mode=single`) or `council_verdict: SKIPPED` (`mode=unavailable` with attempts/skips). Require `head=<sha>` matching local/remote HEAD (`--match-head-commit <sha>`), same-head reviews, zero unresolved accepted findings, green checks (only `T3` nominal allows no-tests). FAIL/stale/unknown/unresolved block. Standalone uses same evidence.
- Verified non-critical `tiny` exemption: `intake_track: tiny` (or `sizing=tiny` Epic child) may merge without `council_verdict` only on exact HEAD with <=2 files, no new architectural surface, same-HEAD `risk_tier_audit:` `result=ok` (no critical surface), green actual checks/CI (no `no-tests`), matching HEAD, and zero unresolved FAIL/findings.
- `no-tests` is `provisional: no-tests`, never green tests except `T3` nominal with no suite, green build/lint, and state `no-tests decision: proceed`. CI `BLOCKED_EXTERNAL`: see `make-ci-green` and `land`.
- Test-running fixers: `implementer` (`implementer-deep` for hard clusters), never `patch`.

## Council Contract

**Profile review allowlist:** Council: reviewer-a/b/c ladders, council backups, single-provider rows; task reviews: task-reviewer ladders/backups. Never cross or widen either set for unavailable seats. Authorship audit-only; self-review allowed.

- When `GLOSSARY.md` exists, task briefs carry required terms; spec review flags new undefined terms.
- Configured seats have validated primaries (`A`, `B`, optional `C`); unconfigured seats cost nothing, emit no records. Dispatch fresh selected seats on distinct models in parallel; round N+1 re-dispatches all active configured seats together (single-seat re-dispatch across rounds is forbidden outside mode=single). `T1` picks one healthy configured seat `A -> B -> C`, recording `reason=tier-limit-T1` only for unselected configured seats. Findings: `path:line: emoji severity: problem. fix.` (red bug, yellow risk, blue nit if requested); FAIL requires a red. No praise/scope creep.
- **Review captain:** `reviewer-a`, else first healthy of `reviewer-b`, `reviewer-c`; record `captain: <seat> <provider>/<model>`. Captain reviews like any seat; in every tier, after the driver's severity check, if any seat voted FAIL or any red exists (else skip; valid yellows auto-defer), driver dispatches a **captain ruling** (fresh subagent, captain's rung) with merged deduplicated findings (ids, seats), diff, spec, plan; output:
  ```text
  <finding-id>: accept | defer | reject: <one-line reason>
  Captain verdict: PASS | FAIL
  ```
- `accept` (blocking in-scope defect): fix before PASS in all modes. `defer`: valid, non-blocking (unrelated, gold-plating/overengineering, out of scope; backlog). `reject`: wrong (`path:line` evidence). Weigh feature completeness vs complexity; when waves passed `task-reviewer`, focus council on integration, security, and regressions. PASS iff every finding is deferred/rejected.
- **Captain limits:** any red driver confirms in code as an in-scope correctness, security, or data-loss bug from this diff is never deferred/rejected; driver overrides to `accept` (`captain overruled: <finding-id>`). Verify accepted reds before fixing; fix only accepted findings; require green tests.
- **Backlog:** each `defer` or auto-deferral adds `backlog: <finding line> (<reason>)` to `oneshot-state.md` and PR `## Backlog`; on merge `land` files tickets per `backlog_tracker` (default `github`): `github` (`gh issue create`, deduping open issues, honoring repo `AGENTS.md`), `linear`/`jira` (MCP), `auto` (GitHub/`gh` -> Linear MCP -> Jira MCP -> `none`), `none`/failure (PR list only).
- **Verdict modes** (`council_verdict: PASS|FAIL round=<n> mode=<nominal|degraded|captain> head=<sha>`, `<n>` in `1..3`, or `4..5` only under explicit exceptional circumstances):

  | mode | PASS condition |
  | --- | --- |
  | `nominal` | All configured seats healthy: 2/2 PASS with 2 configured or >= 2/3 PASS with 3 configured, zero unresolved accepted findings, no unresolved dissenting FAIL (captain `defer`/`reject`; no unexplained FAIL), green tests (or `T3`-only `no-tests`) |
  | `degraded` | 2/2 PASS after losing one of three configured seats, zero unresolved accepted findings, green tests |
  | `single` | 1 available configured reviewer final PASS, zero unresolved accepted findings, green actual checks; no `no-tests` |
  | `captain` | captain verdict PASS overriding FAIL votes (all FAIL findings deferred/rejected), zero unresolved accepted findings, green tests (no `no-tests`) |

  Captain mode works in any round with >= 2 healthy seats; single keeps its final reviewer vote after rulings. `unavailable` records SKIPPED with zero reviewers and green actual verification, never PASS.
- **Author metadata:** `author_families`/`author_models` list rungs (`implementer*`, `tester`, `patch`, CI/council fixers) producing branch commits recorded in state. Audit only.
- Reviewers never fix; fresh each round. Fixers follow council Fixer continuity. The same model may author and review. Verify findings in code.

## Unit Naming Map

|Trigger|Unit|
|---|---|
|oneshot|pipeline controller|
|shape, plan|spec and plan|
|domain-modeling, codebase-design|glossary/ADR and module design|
|dispatch|delegated execution|
|tdd, debug|TDD and root cause|
|verify|evidence gate|
|council|consensus review|
|land|branch, PR, backlog|
|make-ci-green|CI loop|
|implementer, implementer-deep, tester, scout, patch|worker seats|
|reviewer-a (captain), reviewer-b, reviewer-c|council seats|

## Fallback Mechanics

Explicit rungs only; never inherit driver. Follow Routing Rules: terminal stop, else announce and re-dispatch SAME role; budget-stop required roles, skip unavailable reviewers.
