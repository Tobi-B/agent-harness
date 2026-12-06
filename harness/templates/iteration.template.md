---
id: ITER-NN
status: draft | approved
approved_by:
references:
  - US-001
  - ADR-0001
---

<!-- approved_by stays empty in drafts. The agent fills in 'user' after the
     user approves the rendered design in chat. 'autopilot' counts only in
     auto mode 'full' — in the default mode 'build' a design always needs the
     user. The design gate waits (exit 3) while it is empty. -->

# ITER-NN <Title>

Covers stories: US-001, US-002   <!-- must match docs/plan.md for this iteration -->

## Goal

One sentence: the user-visible value this iteration delivers.

## Approach

Which components change, why this way and not the obvious alternative.
Reference the ADRs that constrain the choice. Patterns go in `## Patterns`.

```mermaid
%% sources: US-001, ADR-0001
%% pattern: <Name> — <why, one line>   (one line per pattern in ## Patterns; delete if none)
sequenceDiagram
  autonumber
  actor User
  participant Component
  User->>Component: action
  Component-->>User: result
```

<!-- Add a class diagram, state diagram, or flowchart if the change warrants it.
     Every ```mermaid block lands on the rendered review page. In class
     diagrams, mark each pattern's participants with their role as a
     stereotype: <<Strategy>>, <<Context>>, <<ConcreteStrategy>>. -->

## Patterns

<!-- The design gate fails while this section is empty (meta-0012). Choose
     with harness/deps/design-patterns.md. One row per pattern; every pattern
     named here must also appear on a '%% pattern: <Name> — <why>' line in one
     of the diagrams above. No pattern needed: write 'none — <why>'. -->

| Pattern | Where | Why (what varies, what it decouples) | Simpler option rejected |
|---|---|---|---|

## Affected Components

| Component | Change | C4 ref |
|---|---|---|
|  |  | `uml/c4-component.mmd` |

## Interfaces

<!-- The design gate fails while this section is empty. Name and sign every
     function or type that crosses a module boundary in this iteration (new or
     changed), so a fresh subagent per story builds to the same boundary
     instead of inventing one. Write 'none' if nothing crosses one. -->

## NFR impact

<!-- The design gate fails while this section is empty. Which of the PRD's
     non-functional requirements can this iteration affect, and how is each one
     measured here (not first at release)? Write 'none' if none. -->

## Test Strategy

- Unit: ...
- Acceptance: scenarios from `tests/features/US-NNN-*.feature`
- What could break elsewhere, and how we would notice.

## Verification

<!-- Filled during the `verify` phase. Report on EVERY story listed above.
     The gate rejects unchecked boxes in this section. -->

- [ ] US-001 — all scenarios pass
- [ ] US-002 — all scenarios pass

## Notes

<!-- Yours, like '## Verification': everything above them is the approved
     design. Record the small, reversible choices you made yourself and what
     the next story's agent needs to know (conventions, files touched). A
     question you may NOT answer alone is not a note — open a decision:
     docs/decisions/DEC-NNN-*.md (templates/decision.template.md). -->

Open questions, follow-ups, deliberate deferrals.
