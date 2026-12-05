---
id: meta-0012
status: accepted
date: 2026-12-05
approved_by: user (2026-12-05, in chat)
references:
  - meta-0010-pilot-findings.md
  - meta-0011-tools-travel-with-the-project.md
---

# meta-0012 Design patterns: named, justified, and visible in the diagrams

Meta ADR (workflow change, exempt from the project ADR hardcap — see
`WORKFLOW_CHANGES.md`). **Accepted** — approved by the user on 2026-12-05
before any change to `workflow.yaml`, `gates/` or `templates/` was made.

## Context and Problem Statement

The `design` phase (`gates/design.sh`, `templates/iteration.template.md`)
asks in `## Approach` for "which pattern(s) … why this way and not the
obvious alternative", in one prose paragraph. Nothing checks that the
question was answered, and the diagrams the user approves do not show which
pattern a class plays a part in. Three failure modes follow, none of which a
reviewer can see on the rendered page:

1. **A pattern without a need** — an interface with one implementation, a
   factory that only calls a constructor, added "in case".
2. **A pattern without a reason** — the design names Strategy but not what
   varies, so the user cannot judge whether a plain function would do.
3. **A pattern nobody sees** — the class diagram shows boxes and arrows; which
   of them is the Strategy and which the Context is left to the reader.

The owner asked (2026-12-05) that the design phase use a design-pattern skill
and that the diagrams say which pattern is used and why.

A search of the Anthropic skills repo, skills.sh and GitHub found no skill
that fits as-is. The language-neutral candidate (`design-patterns` in
Fisherk2/codice-opencode, MIT) is about 350 KB, roughly 90 000 tokens, mostly
TypeScript before/after examples of patterns the model already knows; a design
that consults it and two pattern files costs 10 000–15 000 tokens, every
iteration, in a fresh context. The rest are tied to one language (Go, Python,
Rust, Kotlin) or no longer exist.

## Decision Drivers

- The design states which pattern, where, why — and which simpler option was
  rejected. A missing answer fails the gate; a weak one is for the review.
- The rendered diagrams show the pattern, on the card the user approves.
- Low token cost per design tick: the loop designs once per iteration, each
  time in a fresh context.
- Language-neutral; one source in this repo, under the same parity checks as
  the renderer; no third-party text to track.
- Works in a scaffolded project without any skill installed (meta-0011).

## Considered Options

1. **No change** — `## Approach` keeps its prose question.
2. **Adopt the Fisherk2 skill** — vendor it with attribution. Broad catalogue,
   but large, TypeScript-centred, unaware of the harness's format, and a
   one-person upstream.
3. **Guidance only** — a paragraph in `AGENTS.md` and the template, no skill,
   no gate check.
4. **Own lean skill + `## Patterns` section + diagram notation, gate-checked.**

## Decision Outcome

Chosen: **option 4**.

### The skill

`skills/design-patterns/SKILL.md` — one file, at most 10 KB (about 2 500
tokens), checked by `tools/check-repo.sh`. It carries:

- **When to use one at all**: a pattern answers a variation or a coupling
  that exists *now*, in this iteration's stories — not one that might.
- **A fixed order of questions** — what varies? is it creation, wrapping,
  structure, or communication? would a function, a parameter or a
  conditional do? — leading to a candidate or to "none".
- **A compact catalogue**: one line per pattern (intent, use when, not when,
  the simpler alternative, the roles to mark in a class diagram). GoF plus the
  few enterprise patterns that come up in data access (Repository, Unit of
  Work, Service Layer, DTO). No code examples.
- **The notation** below, and how to fill `## Patterns`.

`install-skills.sh` installs it with the other two. Like the renderer, a
scaffolded project carries a copy, `harness/deps/design-patterns.md`, kept
identical to the skill by `check-repo.sh`; `AGENTS.md` and the design gate's
hint point there.

### `## Patterns` in every iteration design

```markdown
## Patterns

| Pattern | Where | Why (what varies, what it decouples) | Simpler option rejected |
|---|---|---|---|
| Strategy | `Exporter` with `CsvExport`, `JsonExport` | output format varies per call (US-004, US-005) | `if format == …` — a third format is planned in ITER-03 |
```

or `none — <one sentence why>`. The gate fails while the section is missing
or empty, as for `## Interfaces` and `## NFR impact` (meta-0010).

### In the diagrams

- Every pattern listed in `## Patterns` is named in at least one diagram of
  the design, on a `%% pattern: <Name> — <why, one line>` line. The
  renderer shows these lines on the diagram's card, under the caption, like
  `%% sources:` today. The gate fails when a listed pattern appears on no
  `%% pattern:` line.
- In class diagrams, the participating classes carry their role as a
  stereotype — `<<Strategy>>`, `<<ConcreteStrategy>>`, `<<Context>>` — so the
  diagram itself shows who plays which part. This is a convention taught by
  the skill; the gate does not parse class diagrams.

The `model` phase may use the same `%% pattern:` lines on architecture-level
diagrams; it is not required there.

### Consequences

- Good: the reason for every pattern is written down and visible on the
  page the user approves; "none" is a valid, explicit answer.
- Good: about a fifth of the tokens of the third-party skill per design.
- Good: one more file under the existing parity check, no new mechanism.
- Bad: one more required section in every design; existing approved
  iteration designs are not re-checked (the gate checks a design only until
  it passes), but a project's *current* unapproved design needs the section
  after the upgrade.
- Bad: the catalogue is ours to maintain; it stays short on purpose.
- Neutral: the gate checks that patterns are named and placed, not that the
  choice is good — that remains the user's review.

## Implementation (after approval)

- `skills/design-patterns/SKILL.md` (new), copy `harness/deps/design-patterns.md`.
- `templates/iteration.template.md`: `## Patterns` section; `## Approach`
  no longer asks for patterns.
- `gates/design.sh`: section non-empty; every listed pattern on a
  `%% pattern:` line.
- `skills/mermaid-render/render.sh` (+ `harness/deps/render.sh`): show
  `%% pattern:` lines on the card.
- `tools/check-repo.sh` (parity, size cap), `tools/install-skills.sh` (banner),
  `harness/init.sh` (copies `deps/design-patterns.md`), `tools/sync-skill.sh`.
- `AGENTS.md`, glue, `harness/README.md`, `skills/harness-init/SKILL.md`.
- `workflow.yaml` version 12, changelog row.
- Self-tests: missing/empty `## Patterns`, `none` passes, a listed pattern on
  no `%% pattern:` line fails, the renderer shows the line.
