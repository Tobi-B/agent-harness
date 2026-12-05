# Workflow Changes (Meta-Loop)

Changes to `workflow.yaml`, `gates/`, `dor_dod.yaml`, or any template under `docs/` must go through this meta-process. They are not normal project work.

## Process

1. Open a discussion describing the change and why the current `workflow.yaml` shape is wrong for the new context.
2. Draft a new ADR under `docs/adrs/` titled `meta-NNNN-<slug>.md` using the standard MADR format (`docs/adrs/README.md`). The `meta-` prefix keeps it out of the project ADR hardcap: `gates/architect.sh` counts only `000*.md`.
3. The ADR's *Context* must reference which existing gate or phase is being changed.
4. The ADR's *Considered Options* must include **no change** as an explicit option.
5. Approval requires the same user who approved the original workflow (or an explicit delegation recorded in the ADR).
6. On approval:
   - bump `version:` in `workflow.yaml`
   - update `harness/README.md` if the file layout changed
   - commit with message `harness: meta ADR-NNNN <slug>`
   - add an entry under the *Changelog* section below

## What does NOT need this process

- Adding a new artifact under `harness/docs/` without changing gates.
- Adding new Gherkin scenarios to an existing `.feature` file.
- Adding a new diagram file under `harness/docs/uml/`.
- Updating `status.yaml` at phase boundaries.

Those are normal project work, governed by their respective phase gates.

## Changelog

| Version | Date | ADR | Summary |
|---|---|---|---|
| 12 | 2026-12-05 | meta-0012 | Design patterns named, justified and visible: iteration designs carry `## Patterns` (pattern, where, why, simpler option rejected — or `none — why`); `design` fails while it is empty or a listed pattern is on no `%% pattern: <Name> — <why>` line in the diagrams. The renderer shows those lines on the diagram's card; class diagrams mark roles as stereotypes. New lean `design-patterns` skill (≤ 10 KB), copied into projects as `harness/deps/design-patterns.md` and kept identical by `tools/check-repo.sh`. |
| 11 | 2026-11-26 | meta-0011 | Tools travel with the project: `harness/deps/setup.sh` fetches yq v4.53.3, jq 1.8.2 and Mermaid 11.16.0 for this platform into `harness/deps/` (git-ignored), each checked against the SHA-256 in `deps/deps.lock`. The gates use only `deps/bin` — a system-wide yq or jq does not count, a missing one is exit 2 naming `setup.sh`; the install-directory probes are gone. The renderer is `harness/deps/render.sh` (a copy of the mermaid-render skill's, kept identical by `tools/check-repo.sh`), the same command for every agent. CI installs through `setup.sh`. |
| 10 | 2026-11-22 | meta-0010 | What the pilot showed: `advance.sh reopen` goes back from `release` to a new iteration, only for the user and only with an answered decision that references `plan.md` (one decision reopens once; recorded as `reopens` in `status.yaml`). Iteration designs carry `## Interfaces` and `## NFR impact`; `design` fails while either is missing or empty ("none" is an answer). Autopilot's wall-clock expiry stops new iterations but never one already claimed. meta-0007 withdrawn. |
| 9 | 2026-11-12 | meta-0009 | Evidence, not checkboxes: `verify` and `release` run the project's test/lint/acceptance commands (shared runner in `_lib.sh`), `release` over every planned story. Commands get `HARNESS_DUE_STORIES` / `HARNESS_DUE_FEATURES` (every iteration up to the current one), so multi-iteration projects pass `implement` without stubbed steps; the Python fallback runs `behave $HARNESS_DUE_FEATURES`. `allow_missing_tools` moves into `project.yaml`; the env hatch is ignored while autopilot carries the phase. The PRD carries `approved_by:`. Tripwire: `autopilot.sh on` records `base_commit`; a change to a decided artifact stops autopilot unless an answered decision references it. New pure `gates/report.sh`. |
| 8 | 2026-11-11 | meta-0008 | Decision-gated autonomy: autopilot modes `build` (new default — carries the transitions of `design`/`implement`/`verify`, approves nothing) and `full` (opt-in, the v6 behaviour); `approved_by: autopilot` counts only in `full`. Decisions inbox `docs/decisions/DEC-NNN-*.md`: an open decision stops autopilot and fails `release`. New pure `gates/next.sh` ("what now?", exit 0 go on / 3 human's move / 4 done). Gates check approvals last and exit 3 when only the human's word is missing. Stall brake `--phase-timeout`. Fixes: one atomic `status.yaml` write per transition, `autopilot.sh status` no longer contradicts `advance.sh`, audit records `transition via`, approved designs are not re-checked for render freshness, `.autopilot.scope` removed. `/harness` is one tick; one fresh subagent per story is a convention. |
| 7 | 2026-09-21 | meta-0006 | Silent-pass holes closed: approval allowlist (`user`/`autopilot`; drafts, placeholders and template comments no longer count); implement gate runs in the project root with commands from project-owned `project.yaml` (Python default kept), TODO scan includes comments, no source / empty command fails; `advance.sh` only advances the current phase; autopilot finishes claimed iterations; SIGPIPE race in `advance.sh plan` fixed; Windows LF via `.gitattributes` + CR-tolerant parsing; bash >= 4 check. |
| 6 | 2026-08-17 | meta-0005 | Auto mode widened: without auto the cycle is human-in-the-loop; with auto the agent runs every phase except `release` (which always waits for a human). Enabled from chat — the agent runs `autopilot.sh on` only on explicit user instruction; terminal requirement dropped. Expiry + iteration budget remain as the emergency brake. |
| 5 | 2026-08-17 | meta-0004 | Trusted approval markers: `gates/signoff.sh` and the sha256 registry removed. An artifact is approved when it carries `approved_by: <who>` (frontmatter, or `# approved_by:` comment in `.feature` files), written by the agent only after the user approved in conversation. Design-render freshness by mtime instead of embedded hash. Autopilot marks iteration designs `approved_by: autopilot`. |
| 0 | initial | — | 5-phase lean workflow, single source of truth in `workflow.yaml`. |
| 1 | | | Executable gates, MADR ADRs, C4 architecture, NFRs first-class, status file, audit trail, idempotency, meta-loop. |
| 2 | 2026-07-18 | meta-0001 | Gates are pure checks; hash-based user sign-off via `gates/signoff.sh`; phase transitions + audit via `gates/advance.sh`; enforced-only gate criteria; strict tool checks; gate self-tests, shellcheck, CI. |
| 4 | 2026-07-29 | meta-0003 | Bounded autopilot: `gates/autopilot.sh on/off/status` lets the user hand the iteration cycle (`design`/`implement`/`verify`) to the agent, capped by wall clock and iteration count. `signoff.sh --auto` records machine approvals as `auto: true`; `advance.sh` skips its prompt only inside that scope. `discover`, `architect`, `model`, `plan`, `release` always need a human. |
| 3 | 2026-07-29 | meta-0002 | Iteration cycle: new `plan`, `design`, `release` phases; `design`/`implement`/`verify` are iteration-scoped and loop until the plan is exhausted. Visual design gate (rendered Mermaid, hash-checked freshness). `harness/init.sh` + `harness-init` skill for scaffolding; directory renamed `harness_v0/` → `harness/`. |
