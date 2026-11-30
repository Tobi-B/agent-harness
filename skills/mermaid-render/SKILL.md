---
name: mermaid-render
description: |
  Render Mermaid diagrams (.mmd files, or ```mermaid blocks inside Markdown)
  into something a human can review. Default: publish as an Artifact (native
  Mermaid rendering, shareable URL, works in every client including
  remote-control views). Fallback: render.sh for a committed file or when
  something checks for a local file on disk (e.g. the harness-init design
  gate). Use when the user wants to *look at* diagrams before approving them:
  design reviews, C4 / UML / sequence / state diagrams, architecture
  walkthroughs, or the `design` phase of a dev harness. Also use when asked to
  "render", "visualize", "preview", or "show" Mermaid diagrams, or to turn
  .mmd files into something viewable.
---

# Mermaid Render

Two ways to turn Mermaid sources into something reviewable — pick by what
happens to the output next.

## The look

One look, whichever way the page is made. The Artifact path and `render.sh`
produce the same page; `render.sh` is the reference implementation, and
`render.sh --print-look css` / `--print-look js` print its exact CSS and Mermaid
configuration, so a page written by hand copies them instead of approximating
them. Blueprint schematic: a technical review tool, not a marketing page.

### Page

A single column, `max-width: 1180px`, centred, 1rem side gutters.

1. **Topbar** — sticky, `--surface` with a bottom border. Left: the source file
   (monospace, muted, ellipsised). Right: one jump link per diagram (the active
   one highlighted in the accent on `--surface-alt`) and a **Theme** toggle that
   remembers its choice.
2. **Hero** — an eyebrow (monospace, uppercase, accent: phase and iteration,
   e.g. `Design review · ITER-03`), the title (monospace 700, 1.9rem — the
   subject, never "Diagram Review"), an optional **status pill** (`DRAFT`), and an
   optional **metadata grid** (`Stories`, `ADRs`, …). Only real values — an
   empty pill or an invented field is worse than none.
3. **One card per diagram** (`.diagram-card`: `--surface`, 1px `--border`, 10px
   radius, soft shadow). Inside: the **label** (the heading above the fence in a
   `.md`, else the file name, monospace 600), the **caption** (one sentence on
   what the diagram shows — `%% caption: …` in the `.mmd`; write it, don't skip
   it), the **sources** line (`%% sources: …`, small, monospace, muted), then the
   diagram on a `--bg` panel with its own border (`.diagram-scroll`,
   horizontally scrollable, centred).
4. **Footer** — the source files and the render time, so the page traces back
   to disk.

### Tokens

```css
:root {
  --bg: #f4f6f8;  --surface: #ffffff;  --surface-alt: #e9edf1;  --border: #d7dee5;
  --text: #17222c;  --text-muted: #57697a;
  --accent: #0f6e8c;  --accent-strong: #0b5470;  --node: #e3f0f5;
  --status-bg: #fdf1dc;  --status-text: #8a5a12;  --status-border: #edd9ab;
}
/* dark: --bg #0d1216  --surface #141b21  --surface-alt #1a232a  --border #29343d
   --text #e6edf1  --text-muted #93a3b0  --accent #4fb8dd  --accent-strong #7fd0ea
   --node #17303a  --status-bg #2c2410  --status-text #e0b45c  --status-border #493c1c */
```

Dark applies with `prefers-color-scheme: dark` unless the page was set to light,
and with `data-theme="dark"`. Both themes are always defined.

- **Faces:** headings, labels and identifiers in `"JetBrains Mono", ui-monospace,
  monospace`; body in `"Public Sans", system-ui, sans-serif`. Named faces first,
  system faces behind them, and **nothing is fetched** — no web-font `@import`,
  so the page looks the same offline and from `file://`.
- **Scale:** body 15px / 1.6; hero title 1.9rem; card label 1.05rem; small
  monospace lines .74–.8rem; eyebrow and pill .72–.75rem, uppercase, letter-spaced.
- `body` has an explicit `background: var(--bg)` — never transparent.
- The accent is for links, the active jump link and the eyebrow; the status pill
  has its own `--status-*` colours so state never borrows the accent.

### The diagrams

Mermaid runs with `theme: "base"` and **every colour comes from the tokens**, so
a card and the diagram inside it cannot disagree:

| Mermaid | Token |
|---|---|
| node fill (`primaryColor`, `mainBkg`, `actorBkg`, `stateBkg`) | `--node` |
| node and actor border, activation border | `--accent` |
| all text (`primaryTextColor`, `textColor`, `actorTextColor`, `signalTextColor`, `stateLabelColor`, `nodeTextColor`, `classText`) | `--text` |
| lines, arrows, transitions (`lineColor`, `signalColor`, `transitionColor`) | `--text-muted` |
| clusters, boxes, composite states (`secondaryColor`, `clusterBkg`, `labelBoxBkgColor`) | `--surface-alt` |
| cluster and box borders | `--border` |
| edge-label background | `--surface` |
| notes (`noteBkgColor`, `noteTextColor`, `noteBorderColor`) | `--status-bg` / `--status-text` / `--status-border` |

Font: the body face, size 14px; flowchart curve `basis`. **Quote the font with
single quotes only** — Mermaid copies it into `style="…"` attributes, and a
double quote cuts the attribute short: labels then lose their text.
`securityLevel: "strict"`, `startOnLoad: false`.

C4 syntax (`C4Context`, …) keeps Mermaid's own fixed blue palette and ignores
these tokens. For the harness's C4-style overviews use `flowchart` with
subgraphs, as the templates do.

## Default: publish as an Artifact

Use this whenever a human just wants to *look at* the diagram(s) now. It's the
default because it needs no vendored library (Artifacts render `<pre
class="mermaid">` natively), produces a real shareable/updatable URL instead
of a file attachment, and — unlike `SendUserFile` — actually renders in
clients that only show attachments as filenames (e.g. remote-control views).

**Steps:**

1. Read the input(s): `*.mmd` / `*.mermaid` (one diagram, whole file) or
   `*.md` (every ` ```mermaid ` fence becomes one diagram, in source order —
   grab the heading above each fence as its card label if one exists).
2. This template already satisfies the `artifact-design` calibration for a
   diagram-review page (a polished memo, not a landing page) — skip
   re-deriving it. Reload `artifact-design` only if the diagrams are heading
   into something editorial (a landing page, a pitch) instead of a straight
   review page.
3. Write one HTML file in "The look" above: its CSS from
   `bash <this skill's directory>/render.sh --print-look css`, its structure as
   listed. Each diagram goes in its own `<pre class="mermaid">` block
   containing the **HTML-escaped** raw source — escape `&`, `<`, `>` yourself;
   you're writing literal HTML directly, there's no script doing it for you
   this time. The Artifact runtime draws the diagrams with its own palette; to
   get the exact colours, load Mermaid pinned (`cdn.jsdelivr.net/npm/mermaid@11.16.0/dist/mermaid.min.js`)
   and configure it with `render.sh --print-look js`, which expects `root`
   (the `<html>` element) and `dark` (a boolean) to exist.
4. Call `Artifact` with a specific title (`"<Feature> UML"`, not `"Diagram
   Review"`), a one-line `description`, and one short generic `icon` word such
   as `diagram` or `chart` (`favicon` is deprecated). Keep the icon stable
   across re-renders of the same review, and omit it on a redeploy so the
   artifact keeps the one it has.
5. Hand the user the URL directly in your reply. Don't also send the file via
   `SendUserFile` — the artifact URL is the deliverable, a duplicate file
   attachment is noise.

Before publishing anything to a hosted artifact, apply the same judgment as
any other artifact: skip it (or ask first) if the diagram content is
confidential enough that even a private, unlisted URL is unwanted — a local
`render.sh` file never leaves the machine.

## Alternative: `render.sh` (needs a real file on disk)

Reach for the script instead of an Artifact when the output must be a file
with a genuine mtime — most notably the `harness-init` skill's `design` gate
(`gates/design.sh`) checks `[ -f docs/iterations/<iter>.html ]` and that it
isn't older than its `.md` source; a hosted Artifact URL can't satisfy a
filesystem check like that. Also use it for a page meant to live in the repo
long-term, or one that must render fully offline from `file://`.

No Artifact tool in this agent (OpenCode, for example)? Then this script is
the way to render, for every purpose.

`render.sh` sits in this skill's directory — the base directory you were given
when the skill loaded: `~/.claude/skills/mermaid-render` for Claude Code,
`~/.config/opencode/skills/mermaid-render` for OpenCode (`tools/install-skills.sh
--target claude|opencode|all` puts it there).

```bash
bash <this skill's directory>/render.sh -o OUT.html [--title TITLE] [--eyebrow TEXT] [--status TEXT] \
  [--meta KEY=VALUE]... [--shared-lib|--cdn] [--open] FILE...
```

| Flag | Meaning |
|---|---|
| `-o`, `--out` | Output HTML path (required). Parent dirs are created. |
| `--title` | Page heading. Default: `Diagram Review` — give a real one. |
| `--eyebrow` | The context line above the title, e.g. `Design review · ITER-03`. |
| `--status` | The status pill, e.g. `Draft`. Only with a real value. |
| `--meta K=V` | One cell of the metadata grid, e.g. `--meta "Stories=US-003"`. Repeatable. |
| `--shared-lib` | Write `mermaid.min.js` next to the output and link it. |
| `--cdn` | Link the pinned CDN copy instead of embedding. |
| `--open` | Open the page in the default browser afterwards, and print its `file://` URL either way. |
| `--print-look css\|js` | Print the page's CSS or Mermaid configuration and exit. |

Inputs: `*.mmd`/`*.mermaid` (one diagram per file) and `*.md` (every fenced
block; the heading above it is the card's label). Put
`%% caption: one sentence on what it shows` and `%% sources: US-003, ADR-0001`
inside a diagram and they appear on its card.

**Choosing a library mode:** default (self-contained, ~3.5 MB, works
offline/under strict CSP) for one-off reviews; `--shared-lib` when many pages
share one directory (e.g. `docs/iterations/`); `--cdn` only on a network you
control, since it renders nothing offline.

```bash
bash <this skill's directory>/render.sh -o docs/uml/review.html --title "C4 Review" docs/uml/*.mmd
```

**Show the user the page — a path in the terminal is not "shown".** Render with
`--open`: it opens the page in their default browser (Git Bash, macOS, Linux and
WSL each have their own launcher; the script tries them in turn) and prints the
`file://` URL either way. If it cannot open one it says so; give the user that
URL. Where the agent can send files (`SendUserFile` in Claude Code), send it
too. Re-render with `--open` after every edit the user has to look at.

**Notes:** never switch to `mermaid.esm.min.mjs` (a 29 KB loader that pulls
relative chunks at view time and silently shows raw text if any is blocked —
the vendored UMD build is self-contained). If the vendored library is
missing, the script fetches it once into `vendor/` and caches it, falling
back to `--cdn` with a warning if that fails. A parse failure on one diagram
renders an inline error instead of breaking the rest of the page.
