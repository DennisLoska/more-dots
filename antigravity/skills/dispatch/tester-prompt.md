# Tester Subagent Prompt Template (Red Step)

**Context-scoped effort ceiling:** Non-council work, including driver sessions, defaults, advisory/design work, task-reviewer, fixing and testing, must never request or inherit effort above `high`. Only runtime council reviewer-a/b/c seats and fresh captain rulings may use profile-configured `xhigh`; council is the only skill permitting above high, with maximum `xhigh`. `max`, `ultra`, `ultrathink`, `ultracode`, and equivalent higher levels are forbidden everywhere. Verify provider capabilities before dispatch; use explicit provider-native options from `PROVIDERS.md`. Models without `xhigh` support use explicit `high` in council. Unknown/unsafe defaults require an explicit safe option or an unreachable rung; non-council defaults must be verified at most `high`. Shared reviewer contracts do not grant task reviews the council exception. Invoking a skill never changes the driver session or its ceiling.

Use this template when dispatching the `tester` seat agent to write failing tests (the TDD red step) for a plan task that introduces or changes behaviour. Mechanical tasks with no new behaviour to test skip `tester` and dispatch `implementer` directly.

```
dispatch through the AGENTS.md Dispatch Adapter: role `tester` (seat model and effort level per the active provider profile; `<contract-path>` per AGENTS.md Dispatch Adapter; on a usage-limit/429 error or unreachable rung re-dispatch `tester` on the next rung per the AGENTS.md Routing Rules)
  description: "Write red tests for Task N: [task name]"
  prompt: |
    Role contract: read <contract-path>; follow its body; its permissions block is your policy and you enforce it yourself.
    Rung: <provider>/<model> (<effort>), privacy: <ok|trains>.

    You are writing the failing tests (TDD red step) for Task N: [task name]

    ## Mode
    Mode: red-step

    ## Task Description

    [FULL TEXT of task from plan - paste it here, don't make subagent read file]

    ## Context

    [Scene-setting: where this fits, dependencies, architectural context]

    Domain vocabulary: <glossary terms this task must honor, or "none">
    Runtime handle path: <driver-supplied durable absolute path, e.g. <driver-git-dir>/info/runtime-resources/<run-id>/<task-id>.log (required for worktree isolation; otherwise default to $(git rev-parse --git-dir)/info/runtime-resources/<run-id>/<task-id>.log)>

    ## Your Job

    1. Run `git branch --show-current` and STOP with `wrong-branch.` if the branch is `main` or `master`. This branch check is the branch protection; do not rely on shell deny patterns.
    2. Write the failing test(s) specified in the task brief that prove the target behaviour.
    3. Run the targeted test file/command for this task (rather than an unrelated broad suite) and confirm the tests fail for the expected reason (missing feature or unfixed bug, not syntax errors, broken imports, or typos). Fix any test-authoring mistakes until the failure is the right red failure.
    4. NEVER write or edit production code.
    5. NEVER stage or commit. Leave the failing test files in the working tree for `implementer` to turn green and commit alongside the implementation.
    6. Report back using the `tester` receipt format:
       - **Status:** DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED
       - **Mode:** red-step
       - **Task:** Task N: [task name]
       - **Files:** test file paths written
       - **Command:** exact test command run
       - **Result:** concise failure excerpt proving the tests fail for the right reason
       - **Runtime cleanup:** verified cleanup evidence, explicitly retained resources, or BLOCKED with remaining owned handles ("none active" if no runtime resources remain)
       - **Notes:** any concerns or "none"

    Runtime resources: persist any acquired `runtime_resource:` handle records outside the working tree at the driver-supplied `Runtime handle path` when provided (required under `isolation: "worktree"`; otherwise under `$(git rev-parse --git-dir)/info/runtime-resources/`, e.g., `<run-id>/<task-id>.log`; never inside the working tree or committed) and clean up verification/test-only resources before returning.

    Work from: [directory] (current checkout or worktree on the feature branch)
```
