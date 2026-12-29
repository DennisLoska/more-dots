# Quad provider profile

All six shipped profiles and every `--providers` combination share the same model policy. Profile/provider selection records the connection preference, not an exclusive provider allowlist. Cross-provider roles remain portable: unavailable rungs are marked unreachable; design/planning stops when its exact ladder is unavailable, and review never substitutes an excluded model. A standalone host may therefore stop at an unreachable terminal operational rung while unavailable review members are skipped. Refresh migrates existing shipped installs to this policy; custom profile files retain their own ladders and legacy emergency routing when no explicit operational last-resort exists.

## Role distribution

- **Driver:** Antigravity `gemini-4-neon` at `thought_level=medium`, falling back to Codex `gpt-6.3-astra` at `reasoningEffort=medium`, then Claude Code Opus 5.6 (`claude-opus-5-6`) at `effort=medium` as last resort. Invoking a skill does not switch the driver.
- **Design and planning drafts:** `designer` (`shape`, `domain-modeling`, `codebase-design`) and `planner` (`plan`) delegate read-only drafts to Claude Code Opus 5.6 (`claude-opus-5-6`) at `effort=high`, falling back to Codex GPT 6.3 Astra (`gpt-6.3-astra`) at `reasoningEffort=high`, then Antigravity Gemini 4 Neon (`gemini-4-neon`) at `thought_level=high`. The driver owns conversation, approvals, canonical artifacts and phase advancement.
- **Discovery, testing, patching:** Antigravity Gemini Helium (`gemini-helium`, `thought_level=low` for `scout`, `thought_level=medium` for `tester` and `patch`), falling back to Claude Code Haiku 5.5 (`claude-haiku-5-5`, `effort=low` for `scout`, `effort=medium` for `tester` and `patch`), then terminal Codex GPT 6 Luna (`gpt-6-luna`, `reasoningEffort=low` for `scout`, `reasoningEffort=medium` for `tester` and `patch`).
- **Implementation:** Antigravity Gemini 4 Neon primary at `thought_level=high` (falling back to Claude Code Sonnet 5.6 (`claude-sonnet-5-6`) at `effort=high`, then terminal Codex GPT 6.3 Astra at `reasoningEffort=high`), and Claude Code Opus 5.6 deep (`implementer-deep`) primary at `effort=high` (falling back to Codex GPT 6.3 Astra at `reasoningEffort=high`, then terminal Antigravity Gemini 4 Neon at `thought_level=high`).
- **Wave / milestone task review:** Antigravity Gemini 4 Neon (`gemini-4-neon`) at `thought_level=medium`, then Claude Code Sonnet 5.6 (`claude-sonnet-5-6`) at `effort=medium`, then Codex GPT 6.3 Astra (`gpt-6.3-astra`) at `reasoningEffort=medium`; self-review is allowed.
- **Council:** Two configured council seats: Opus 5.6 is preferred captain (`reviewer-a`) at `effort=xhigh`, and Gemini 4 Neon is Seat B (`reviewer-b`) at `thought_level=xhigh`; no `reviewer-c` seat is configured. Both seats share Codex GPT 6.3 Astra at `reasoningEffort=xhigh` as fallback, and Astra can occupy only one active seat at a time (Astra-only availability runs in `mode=single`). Council fallbacks, backups and captain rulings use only these models and efforts. Simultaneously active models stay distinct; self-review is allowed and unavailable members are skipped.
- **Compaction:** Antigravity Gemini Helium (`gemini-helium`) at `thought_level=low`, falling back to Claude Code Haiku 5.5 (`claude-haiku-5-5`) at `effort=low`, then Codex GPT 6 Luna (`gpt-6-luna`) at `reasoningEffort=low`.

## Budget facts and provider load split

Antigravity carries only Gemini routes on the shared `antigravity-gemini` (`gemini-*`) quota pool, using `thought_level`: Gemini 4 Neon for driver primary (`medium`), `task-reviewer` primary (`medium`), primary implementation (`high`), `implementer-deep`/`designer`/`planner` last-resort (`high`), and council Seat B (`reviewer-b`, `xhigh`), plus Gemini Helium (`gemini-helium`) for operational primary (`scout` `low`, `tester`/`patch` `medium`) and compaction primary (`low`). Claude Code (`claudeAgent`) carries Opus 5.6 (`claude-opus-5-6`), Sonnet 5.6 (`claude-sonnet-5-6`), and Haiku 5.5 (`claude-haiku-5-5`) on the shared `claude-code` (`*`) quota pool: Opus 5.6 for deep implementation primary (`high`), `designer`/`planner` primary (`high`), driver last-resort (`medium`), and preferred review captain (`reviewer-a`, `xhigh`), Sonnet 5.6 for standard implementation fallback (`high`) and `task-reviewer` fallback (`medium`), and Haiku 5.5 for operational fallbacks (`scout` `low`, `tester`/`patch` `medium`) and compaction fallback (`low`). Codex carries GPT 6.3 Astra for `driver` fallback (`medium`), `designer`/`planner`/`implementer-deep` fallbacks (`high`), `implementer` last-resort (`high`), `task-reviewer` last-resort (`medium`), and shared council fallback (`reviewer-a`/`reviewer-b`, `xhigh`), plus GPT 6 Luna (`gpt-6-luna`) for operational last-resort (`scout` `low`, `tester`/`patch` `medium`) and compaction last-resort (`low`), on `codex`. Shipped profiles carry no `opencode` rungs or `opencode-go` quota pool; custom `--profile-file` profiles can still configure OpenCode models when needed. Non-council effort is at most `high`; only council seats and captain rulings permit `xhigh`. Defaults require context-scoped runtime verification; max/ultra/ultrathink/ultracode are forbidden everywhere.

| role | rung | provider | model | effort | family | privacy |
| --- | --- | --- | --- | --- | --- | --- |
| driver | primary | antigravity | gemini-4-neon | thought_level=medium | google | ok |
| driver | fallback | codex | gpt-6.3-astra | reasoningEffort=medium | openai | ok |
| driver | last-resort | claudeAgent | claude-opus-5-6 | effort=medium | anthropic | ok |
| designer | primary | claudeAgent | claude-opus-5-6 | effort=high | anthropic | ok |
| designer | fallback | codex | gpt-6.3-astra | reasoningEffort=high | openai | ok |
| designer | last-resort | antigravity | gemini-4-neon | thought_level=high | google | ok |
| planner | primary | claudeAgent | claude-opus-5-6 | effort=high | anthropic | ok |
| planner | fallback | codex | gpt-6.3-astra | reasoningEffort=high | openai | ok |
| planner | last-resort | antigravity | gemini-4-neon | thought_level=high | google | ok |
| scout | primary | antigravity | gemini-helium | thought_level=low | google | ok |
| scout | fallback | claudeAgent | claude-haiku-5-5 | effort=low | anthropic | ok |
| scout | last-resort | codex | gpt-6-luna | reasoningEffort=low | openai | ok |
| implementer | primary | antigravity | gemini-4-neon | thought_level=high | google | ok |
| implementer | fallback | claudeAgent | claude-sonnet-5-6 | effort=high | anthropic | ok |
| implementer | last-resort | codex | gpt-6.3-astra | reasoningEffort=high | openai | ok |
| implementer-deep | primary | claudeAgent | claude-opus-5-6 | effort=high | anthropic | ok |
| implementer-deep | fallback | codex | gpt-6.3-astra | reasoningEffort=high | openai | ok |
| implementer-deep | last-resort | antigravity | gemini-4-neon | thought_level=high | google | ok |
| tester | primary | antigravity | gemini-helium | thought_level=medium | google | ok |
| tester | fallback | claudeAgent | claude-haiku-5-5 | effort=medium | anthropic | ok |
| tester | last-resort | codex | gpt-6-luna | reasoningEffort=medium | openai | ok |
| patch | primary | antigravity | gemini-helium | thought_level=medium | google | ok |
| patch | fallback | claudeAgent | claude-haiku-5-5 | effort=medium | anthropic | ok |
| patch | last-resort | codex | gpt-6-luna | reasoningEffort=medium | openai | ok |
| task-reviewer | primary | antigravity | gemini-4-neon | thought_level=medium | google | ok |
| task-reviewer | fallback | claudeAgent | claude-sonnet-5-6 | effort=medium | anthropic | ok |
| task-reviewer | last-resort | codex | gpt-6.3-astra | reasoningEffort=medium | openai | ok |
| reviewer-a | primary | claudeAgent | claude-opus-5-6 | effort=xhigh | anthropic | ok |
| reviewer-a | fallback | codex | gpt-6.3-astra | reasoningEffort=xhigh | openai | ok |
| reviewer-b | primary | antigravity | gemini-4-neon | thought_level=xhigh | google | ok |
| reviewer-b | fallback | codex | gpt-6.3-astra | reasoningEffort=xhigh | openai | ok |
| compaction | primary | antigravity | gemini-helium | thought_level=low | google | ok |
| compaction | fallback | claudeAgent | claude-haiku-5-5 | effort=low | anthropic | ok |
| compaction | last-resort | codex | gpt-6-luna | reasoningEffort=low | openai | ok |

## Quota pools

| pool | provider | models | window | soft-cap | reserve |
| --- | --- | --- | --- | --- | --- |
| claude-code | claudeAgent | * | 5h | - | - |
| antigravity-gemini | antigravity | gemini-* | 5h | - | - |
| codex | codex | * | 5h | - | - |

## Backup ladder

Only review backup rows ship; operational last-resort rungs are terminal. Resolve quota, privacy, effort and distinct active models before selecting any row. `reviewer-a` walks its ladder, then its rows here, in ascending `order` (captain ladder precedence); `gpt-6.3-astra` is shared across `reviewer-a` and `reviewer-b` and can occupy only one active council seat at a time.

| order | roles | provider | model | effort | family | privacy |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | task-reviewer | antigravity | gemini-4-neon | thought_level=medium | google | ok |
| 2 | task-reviewer | claudeAgent | claude-sonnet-5-6 | effort=medium | anthropic | ok |
| 3 | task-reviewer | codex | gpt-6.3-astra | reasoningEffort=medium | openai | ok |
| 4 | reviewer-a | claudeAgent | claude-opus-5-6 | effort=xhigh | anthropic | ok |
| 5 | reviewer-a,reviewer-b | codex | gpt-6.3-astra | reasoningEffort=xhigh | openai | ok |
| 6 | reviewer-b | antigravity | gemini-4-neon | thought_level=xhigh | google | ok |

## Single-provider review

Council tries configured seats and fallbacks, skipping unavailable/exhausted members without widening the allowlist. One available reviewer may PASS regardless of provider count, inside or outside oneshot, with a real same-head final vote, zero unresolved accepted findings and green actual checks. Self-review is allowed; authorship is audit-only. Zero reviewers records `council_verdict: SKIPPED round=<n> mode=unavailable head=<sha>` with all configured attempt/skip reasons, never PASS. Land may proceed with matching HEAD and green actual verification; no no-tests waiver for single/unavailable. Actual review FAIL and unresolved accepted findings still block. Each review-capable provider has one recovery model here, so single-provider or Astra-only availability runs in `mode=single` and never opens two seats on the same model.

| provider | model | effort | family | privacy |
| --- | --- | --- | --- | --- |
| claudeAgent | claude-opus-5-6 | effort=xhigh | anthropic | ok |
| codex | gpt-6.3-astra | reasoningEffort=xhigh | openai | ok |
| antigravity | gemini-4-neon | thought_level=xhigh | google | ok |

## Supported driver setups

The `driver` row stays advisory; the installer validates it when present, never requires it, and never renders it. Two setups are supported:

1. **Standalone host (without T3 Code):** OpenCode, Codex, Antigravity (Gemini session), or Claude Code runs same-provider rungs natively via Dispatch Adapter Path 2/Path 3 (respecting terminal operational rungs; single-provider users can also bind `--profile opencode-go|codex|antigravity|claude`). On standalone Antigravity, `implementer-deep` is reachable via Gemini 4 Neon last-resort; on standalone Codex, `task-reviewer` is reachable via GPT 6.3 Astra last-resort. Under every shipped profile on OpenCode, all seats have no `opencode` ladder rung and install unpinned (delegate-only, never using Path 2), while custom `--profile-file` profiles can still pin OpenCode models.
2. **Any T3 Code provider session:** `./install.sh --target all` populates standalone roots and any T3 Antigravity instances (`skills/_harness/`), dispatching across all connected providers via `delegate_task` with child-enforced permissions.

## Privacy

The `ok` marks for Claude Code (`claudeAgent`), Antigravity (`antigravity`), and Codex (`codex`) assume the account has model-training opt-out enabled. Confirm that account setting before dispatch.

## Project management

backlog_tracker: github
issue_tracker: github
