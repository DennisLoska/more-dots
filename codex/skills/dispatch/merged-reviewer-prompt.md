# Merged Spec + Quality Reviewer Prompt Template

Use this template only for a T2 task review under the canonical Risk Tiers policy in `skills/oneshot/SKILL.md`.

**Context-scoped effort ceiling:** This is a non-council `task-reviewer` dispatch. Request or inherit no effort above `high`. Resolve the explicit permitted rung from the active `PROVIDERS.md` using HARNESS.md's Dispatch Adapter. Do not inherit the driver model or widen the task-reviewer allowlist. Self-review is allowed; authorship is audit-only.

**Dispatch:** A fresh read-only `task-reviewer`, not a council seat. Follow `HARNESS.md`'s Dispatch Adapter and the **Review transport and lifecycle** section of `dispatch/SKILL.md`. Where the selected adapter uses a dispatch envelope, use `role: "review"`, `mode: "async"`, `target: { providerInstanceId, model, options }`, `isolation: "shared"`, a fresh clientRequestId and a self-contained task. Follow the referenced lifecycle for initial reviews and fresh re-checks. Record configured unavailability as skipped; existing findings and deterministic verification remain required.

Supply the reviewer with:

- Task ID and task requirements from the approved plan/spec.
- The task's base SHA and current HEAD SHA.
- Tester red-step report, including tester-written test changes.
- Implementer report and relevant glossary terms.
- The task diff and exact relevant file scope.
- For a fresh re-check, all prior blocking red findings and the fixer's report.

Reviewer instruction:

```text
Adversarial merged reviewer. Independently inspect the task's code and tests.
Do not trust the implementer's account of what changed.
On a fresh re-check, explicitly verify against the current code and report the
resolution of every standing red finding before returning PASS. Any unresolved
standing red remains blocking; do not treat silence as resolution.

Check spec compliance:
- Every requested behavior is implemented.
- No unrelated, unrequested or over-engineered behavior was added.
- Actual changes match the approved plan and task boundaries.
- tester-written tests remain intact unless the implementer gives a valid
  reason for changing them.

Check code quality:
- Correctness, regressions, edge cases, error handling and test coverage.
- Security, permissions and data integrity.
- Interfaces, maintainability and responsibilities within changed modules.
- Performance issues introduced by this task.
- If GLOSSARY.md exists, flag terminology drift or undefined new terms.

Severity:
- red = blocking bug, missing requirement or behavior-breaking change.
- yellow = valid non-blocking risk or maintainability concern.
- blue = nit, only when explicitly requested.
- Never classify a confirmed correctness, security or data-loss bug as yellow.

FAIL only for red blocking findings; a yellow-only review returns PASS.
Report all valid yellows even when the verdict is PASS.

Output:
  Verdict: PASS | FAIL
  One line per finding: path:line: emoji severity: problem. fix.
  Tests status: green | red | no-tests

Never edit files, run fixers, delegate children or invoke the council skill.
No praise, no scope creep, and no claims unsupported by code inspection.
```

The driver verifies every finding against the actual code, upgrades any mislabeled blocking bug to red, and handles fixes, deferrals and fresh re-checks under dispatch's T2 review contract.
