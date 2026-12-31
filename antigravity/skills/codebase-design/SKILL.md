---
name: codebase-design
description: Use when designing a module interface, building deep modules, finding deepening opportunities, deciding where a seam goes, making code testable, or needing architecture vocabulary.
---

# Codebase Design

## Step 0: Harness Bootstrap

If `# Kaiba - Cybernetic SDLC Harness` (`HARNESS.md`) or the active provider profile (`PROVIDERS.md`) is not already loaded in this session, read `../_harness/HARNESS.md` and `../_harness/PROVIDERS.md` (or `../../HARNESS.md` and `../../PROVIDERS.md`) relative to this skill's directory before acting.

**Context-scoped effort ceiling:** Non-council work, including driver sessions, defaults, advisory/design work, task-reviewer, fixing and testing, must never request or inherit effort above `high`. Only runtime council reviewer-a/b/c seats and fresh captain rulings may use profile-configured `xhigh`; council is the only skill permitting above high, with maximum `xhigh`. `max`, `ultra`, `ultrathink`, `ultracode`, and equivalent higher levels are forbidden everywhere. Verify provider capabilities before dispatch; use explicit provider-native options from `PROVIDERS.md`. Models without `xhigh` support use explicit `high` in council. Unknown/unsafe defaults require an explicit safe option or an unreachable rung; non-council defaults must be verified at most `high`. Shared reviewer contracts do not grant task reviews the council exception. Invoking a skill never changes the driver session or its ceiling.

## Profile-driven draft handoff

**Worker recursion guard:** If already executing a `designer` or `planner` draft brief, perform only the scoped read-only draft directly and return draft text + decisions. No repository edits, commits, execution, child delegation or recursive skill invocation; skip this skill's driver gates and downstream handoffs.

Before substantive Module/Interface/Seam design drafting, the driver reads `../dispatch/SKILL.md` **Draft Delegation Adapter** and executes its procedure for `designer` from the active `PROVIDERS.md`. The Draft Delegation Adapter first resolves the effective `risk_tier`: `T1` uses a concise driver-authored draft, `T2` delegates when the complexity threshold is met, and `T3` uses full profile-driven delegation. When the adapter says delegation is required and the role exists, it is mandatory, not an advisory recommendation or a session switch. A tier-directed driver draft or an absent role uses the legacy driver path; unavailable required configured rungs do not. When delegating, ask the worker for interfaces, caller examples, invariants, hidden complexity, dependency strategy, alternatives and trade-offs using the glossary below. Supply the relevant context and constraints; do not delegate conversation or the workflow.

The driver reads/applies the returned draft against canonical docs and owns conversation, approvals, artifact edits/commits, self-review and phase advancement. Under shape, domain/module guidance can be included in the same designer brief; do not dispatch a second worker for the same draft. A new substantive design question may use a separate scoped draft. In design-it-twice, the alternatives are the design draft dispatches, not an extra duplicate draft.


Design **deep modules**: much behavior behind a small interface, placed at a clean seam, testable through that interface. Aim: leverage for callers, locality for maintainers, testability for everyone.

**Standalone usability:** works standalone across all supported hosts and providers without requiring `oneshot-state.md` or a full `oneshot` run.

## Glossary

Use these terms exactly when discussing module interfaces in this skill. No substitutes: never "component", "service", "API", or "boundary" for Module, Interface, or Seam. Other skills may use ordinary words.

- **Module:** anything with an interface and an implementation. Scale-agnostic: function, class, package, or tier-spanning slice.
- **Interface:** everything a caller must know: signature plus invariants, ordering constraints, error modes, config, performance. More than the type surface.
- **Implementation:** what is inside the module. Distinct from Adapter: a small adapter can wrap a large implementation (Postgres repo) and vice versa (in-memory fake).
- **Depth:** leverage at the interface. Behavior per unit of interface learned. **Deep** is much behavior behind a small interface; **shallow** is an interface nearly as complex as its body.
- **Seam:** where you can alter behavior without editing in place; the location of a module's interface. Placing the seam is its own decision.
- **Adapter:** the concrete thing satisfying an interface at a seam. Names a role, not substance.
- **Leverage:** what callers get from depth. One implementation pays back across N call sites and M tests.
- **Locality:** what maintainers get from depth. Change, bugs, and verification concentrate in one place. Fix once, fixed everywhere.

## Deep versus shallow

Deep: small interface, large hidden body.

```
+-------------------+
|  Small Interface  |  <- few methods, simple params
+-------------------+
|                   |
| Deep Impl         |  <- complexity hidden inside
|                   |
+-------------------+
```

Shallow (avoid): large interface, thin pass-through body.

```
+-----------------------------------+
|  Large Interface  |  <- many methods, complex params
+-----------------------------------+
|  Thin Impl        |  <- just passes through
+-----------------------------------+
```

Ask: fewer methods? Simpler params? More complexity hidden inside?

## Principles

- **Depth is an interface property.** Internals may be small, mockable, swappable parts; they stay out of the interface. Internal seams are private; the external seam is the interface.
- **The deletion test.** Delete the module in your head. Complexity vanishes: pass-through, cut it. Complexity reappears across N callers: it earns its keep.
- **The interface is the test surface.** Callers and tests cross the same seam. Testing past the interface means the shape is wrong.
- **One adapter is a hypothetical seam; two make it real.** No variation across the seam, no seam.

## Design for testability

1. **Accept dependencies, never create them.** Inject the gateway; do not `new` it inside.
2. **Return results, avoid side effects.** Return the Discount; do not mutate the cart.
3. **Keep a small surface.** Fewer methods, fewer tests. Fewer params, simpler setup.

## Going deeper

- Dependencies and seam discipline: [DEEPENING.md](./DEEPENING.md).
- Alternative interfaces via parallel drafts: [DESIGN-IT-TWICE.md](./DESIGN-IT-TWICE.md).

Adapted from mattpocock/skills (MIT).
