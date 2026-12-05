#!/usr/bin/env bash
# Render Mermaid diagrams into one reviewable HTML page.
#
# Usage:
#   render.sh -o OUT.html [--title TITLE] [--eyebrow TEXT] [--status TEXT]
#             [--meta KEY=VALUE]... [--shared-lib] [--cdn] [--open] FILE...
#
# FILE may be:
#   *.mmd / *.mermaid  — one diagram per file
#   *.md               — every ```mermaid fenced block becomes a diagram; the
#                        heading above the fence is the card's label
#
# Page (the look is defined in SKILL.md, "The look"):
#   --title        the page heading (default: Diagram Review)
#   --eyebrow      small context line above the title, e.g. "Design review · ITER-03"
#   --status       a status pill, e.g. DRAFT — only with a real value, never invented
#   --meta K=V     a cell of the metadata grid, e.g. --meta "Stories=US-003"; repeatable
#   --open         open the page in the default browser afterwards
#   --print-look css|js   print the page's CSS, or its Mermaid configuration, and exit —
#                  the exact look, for a page built by hand (a hosted Artifact)
# A diagram may carry `%% sources: ...`, `%% caption: one sentence ...` and
# `%% pattern: <Name> — <why>` lines (one per pattern, meta-0012); all are
# shown on its card.
#
# Library modes (default: self-contained):
#   default        inline the vendored mermaid build — works offline, from
#                  file://, and under a strict CSP. Costs ~3.5 MB per page.
#   --shared-lib   write mermaid.min.js next to OUT.html and link it, so many
#                  pages in one directory share one copy. Best when the pages
#                  are committed (e.g. one per iteration).
#   --cdn          link the CDN copy. Smallest file, but renders nothing when
#                  offline or when external hosts are blocked.
#
# NOTE: use the UMD build, never mermaid.esm.min.mjs — the ESM file is a 29 KB
# loader that pulls dozens of relative chunks at view time. If any of them is
# blocked the page silently shows raw text instead of diagrams.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENDOR_LIB="$SCRIPT_DIR/vendor/mermaid.min.js"
CDN_URL="https://cdn.jsdelivr.net/npm/mermaid@11.16.0/dist/mermaid.min.js"

out=""
title="Diagram Review"
eyebrow=""
status=""
metas=()
open_after=0
print_look=""
lib_mode="inline"
files=()

need_value() {
  [ $# -ge 2 ] || { echo "$1 needs a value" >&2; exit 2; }
}

while [ $# -gt 0 ]; do
  case "$1" in
    -o|--out)      need_value "$@"; out="$2"; shift 2 ;;
    --title)       need_value "$@"; title="$2"; shift 2 ;;
    --eyebrow)     need_value "$@"; eyebrow="$2"; shift 2 ;;
    --status)      need_value "$@"; status="$2"; shift 2 ;;
    --meta)        need_value "$@"; metas+=("$2"); shift 2 ;;
    --shared-lib)  lib_mode="shared"; shift ;;
    --cdn)         lib_mode="cdn"; shift ;;
    --open)        open_after=1; shift ;;
    --print-look)  need_value "$@"; print_look="$2"; shift 2 ;;
    -h|--help)     sed -n '2,35p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*)            echo "unknown option: $1" >&2; exit 2 ;;
    *)             files+=("$1"); shift ;;
  esac
done

# --- the look: one definition, used by the page below and printable with
# --print-look, so a hosted Artifact can be built from exactly the same CSS and
# Mermaid configuration (SKILL.md, "The look"). ---
look_css() {
  cat <<'LOOKCSS'
  /* The look: SKILL.md, "The look". Blueprint schematic — a technical review
     tool, not a marketing page. Named faces first, system faces behind them:
     nothing is fetched, so the page renders the same offline. */
  :root {
    --bg: #f4f6f8; --surface: #ffffff; --surface-alt: #e9edf1; --border: #d7dee5;
    --text: #17222c; --text-muted: #57697a;
    --accent: #0f6e8c; --accent-strong: #0b5470; --node: #e3f0f5;
    --status-bg: #fdf1dc; --status-text: #8a5a12; --status-border: #edd9ab;
    --shadow: 0 1px 2px rgba(23, 34, 44, .06), 0 4px 14px rgba(23, 34, 44, .05);
    --mono: "JetBrains Mono", ui-monospace, "SF Mono", "Cascadia Mono", Consolas, monospace;
    --sans: "Public Sans", system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
  }
  @media (prefers-color-scheme: dark) {
    :root:not([data-theme="light"]) {
      --bg: #0d1216; --surface: #141b21; --surface-alt: #1a232a; --border: #29343d;
      --text: #e6edf1; --text-muted: #93a3b0;
      --accent: #4fb8dd; --accent-strong: #7fd0ea; --node: #17303a;
      --status-bg: #2c2410; --status-text: #e0b45c; --status-border: #493c1c;
      --shadow: 0 1px 2px rgba(0, 0, 0, .4), 0 4px 14px rgba(0, 0, 0, .3);
    }
  }
  :root[data-theme="dark"] {
    --bg: #0d1216; --surface: #141b21; --surface-alt: #1a232a; --border: #29343d;
    --text: #e6edf1; --text-muted: #93a3b0;
    --accent: #4fb8dd; --accent-strong: #7fd0ea; --node: #17303a;
    --status-bg: #2c2410; --status-text: #e0b45c; --status-border: #493c1c;
    --shadow: 0 1px 2px rgba(0, 0, 0, .4), 0 4px 14px rgba(0, 0, 0, .3);
  }
  * { box-sizing: border-box; }
  html { scroll-behavior: smooth; scroll-padding-top: 4.5rem; }
  body {
    margin: 0; background: var(--bg); color: var(--text);
    font: 15px/1.6 var(--sans); -webkit-font-smoothing: antialiased;
  }
  a { color: var(--accent); }
  a:hover { color: var(--accent-strong); }
  code { font-family: var(--mono); font-size: .9em; }

  .topbar {
    position: sticky; top: 0; z-index: 10; background: var(--surface);
    border-bottom: 1px solid var(--border);
  }
  .topbar-inner {
    max-width: 1180px; margin: 0 auto; padding: .6rem 1rem;
    display: flex; align-items: center; gap: 1rem;
  }
  .src { font: 600 .8rem var(--mono); color: var(--text-muted); white-space: nowrap;
         overflow: hidden; text-overflow: ellipsis; max-width: 32ch; }
  .nav { display: flex; gap: .25rem; margin-left: auto; overflow-x: auto; }
  .nav a { font: 500 .8rem var(--sans); text-decoration: none; color: var(--text-muted);
           padding: .3rem .65rem; border-radius: 6px; white-space: nowrap;
           max-width: 22ch; overflow: hidden; text-overflow: ellipsis; }
  .nav a:hover, .nav a.active { color: var(--accent); background: var(--surface-alt); }
  .toggle { background: var(--surface-alt); color: var(--text); border: 1px solid var(--border);
            border-radius: 6px; padding: .3rem .7rem; font: 500 .78rem var(--sans); cursor: pointer; }
  .toggle:hover { border-color: var(--accent); }

  .wrap { max-width: 1180px; margin: 0 auto; padding: 2.25rem 1rem 4rem; }
  .hero { margin-bottom: 2rem; }
  .eyebrow { margin: 0 0 .4rem; font: 600 .75rem var(--mono); letter-spacing: .08em;
             text-transform: uppercase; color: var(--accent); }
  .hero h1 { margin: 0; font: 700 1.9rem/1.2 var(--mono); text-wrap: balance; }
  .pill { display: inline-block; margin-top: .85rem; padding: .2rem .65rem; border-radius: 999px;
          font: 600 .72rem var(--mono); letter-spacing: .06em; text-transform: uppercase;
          background: var(--status-bg); color: var(--status-text); border: 1px solid var(--status-border); }
  .meta { display: grid; grid-template-columns: repeat(auto-fit, minmax(170px, 1fr)); gap: .75rem;
          margin: 1.25rem 0 0; }
  .meta div { background: var(--surface); border: 1px solid var(--border); border-radius: 8px;
              padding: .55rem .8rem; }
  .meta dt { font: 600 .68rem var(--mono); letter-spacing: .06em; text-transform: uppercase;
             color: var(--text-muted); }
  .meta dd { margin: .15rem 0 0; font-weight: 500; }

  .diagram-card { background: var(--surface); border: 1px solid var(--border); border-radius: 10px;
                  box-shadow: var(--shadow); padding: 1.25rem 1.4rem 1.4rem; margin: 0 0 1.75rem; }
  .diagram-card h2 { margin: 0; font: 600 1.05rem/1.3 var(--mono); text-wrap: balance; }
  .diagram-card .from { margin: .2rem 0 0; font: 500 .74rem var(--mono); color: var(--text-muted); }
  .diagram-card .caption { margin: .6rem 0 0; color: var(--text); max-width: 78ch; }
  .diagram-card .sources { margin: .5rem 0 0; font: 500 .74rem var(--mono); color: var(--text-muted); }
  .diagram-card .patterns { margin: .55rem 0 0; padding: 0; list-style: none; display: grid; gap: .25rem; }
  .diagram-card .patterns li { color: var(--text); max-width: 78ch; }
  .diagram-card .patterns b { font: 600 .74rem var(--mono); color: var(--accent); margin-right: .45rem; }
  .diagram-scroll { margin-top: 1.1rem; padding: 1rem; overflow-x: auto; background: var(--bg);
                    border: 1px solid var(--border); border-radius: 8px; }
  .mermaid { display: flex; justify-content: center; min-width: min-content; }
  .mermaid svg { max-width: 100%; height: auto; }
  /* Until mermaid replaces it, the source stays hidden — raw code would look
     like a broken render. */
  .mermaid:not([data-rendered]) { display: none; }
  .raw, .err { font: 500 .8rem/1.5 var(--mono); white-space: pre-wrap; margin: 0; }
  .raw { color: var(--text-muted); }
  .err { color: #c0392b; }

  .banner { display: none; background: var(--status-bg); border: 1px solid var(--status-border);
            color: var(--status-text); border-radius: 8px; padding: .9rem 1.1rem; margin: 0 0 1.5rem; }
  footer { border-top: 1px solid var(--border); padding-top: 1rem; color: var(--text-muted);
           font-size: .8rem; }
  footer ul { margin: .4rem 0 0; padding-left: 1.1rem; font-family: var(--mono); }
  @media (max-width: 640px) {
    .src { display: none; } .hero h1 { font-size: 1.45rem; } .wrap { padding-top: 1.5rem; }
  }
  @media print { .topbar { display: none; } .diagram-card { box-shadow: none; break-inside: avoid; } }
LOOKCSS
}

look_js() {
  cat <<'LOOKJS'
    // The diagrams are drawn from the page's own tokens, so a card and the
    // diagram inside it can never disagree about a colour (SKILL.md, "The look").
    function token(name) {
      return getComputedStyle(root).getPropertyValue(name).trim();
    }
    // Single quotes: Mermaid writes the font into style="..." attributes, and a
    // double quote in the family name cuts the attribute short — labels then
    // lose their text or get cut off ("fenc=").
    function diagramFont() {
      return token("--sans").replace(/"/g, "'");
    }
    function config() {
      return {
        startOnLoad: false,
        securityLevel: "strict",
        theme: "base",
        fontFamily: diagramFont(),
        // SVG text, not HTML labels: an HTML label is measured once and then laid
        // out by the host page's CSS, which in a hosted Artifact clipped it
        // ("exists / ar"). SVG text is measured where it is drawn.
        htmlLabels: false,
        flowchart: { curve: "basis", padding: 14, htmlLabels: false },
        sequence: { mirrorActors: false, actorMargin: 60 },
        themeVariables: {
          darkMode: dark,
          fontFamily: diagramFont(),
          fontSize: "14px",
          background: token("--bg"),
          primaryColor: token("--node"),
          primaryBorderColor: token("--accent"),
          primaryTextColor: token("--text"),
          secondaryColor: token("--surface-alt"),
          secondaryBorderColor: token("--border"),
          secondaryTextColor: token("--text"),
          tertiaryColor: token("--surface"),
          tertiaryBorderColor: token("--border"),
          tertiaryTextColor: token("--text"),
          lineColor: token("--text-muted"),
          textColor: token("--text"),
          titleColor: token("--text"),
          mainBkg: token("--node"),
          nodeBorder: token("--accent"),
          clusterBkg: token("--surface-alt"),
          clusterBorder: token("--border"),
          edgeLabelBackground: token("--surface"),
          noteBkgColor: token("--status-bg"),
          noteTextColor: token("--status-text"),
          noteBorderColor: token("--status-border"),
          actorBkg: token("--node"),
          actorBorder: token("--accent"),
          actorTextColor: token("--text"),
          actorLineColor: token("--text-muted"),
          signalColor: token("--text-muted"),
          signalTextColor: token("--text"),
          labelBoxBkgColor: token("--surface-alt"),
          labelBoxBorderColor: token("--border"),
          labelTextColor: token("--text"),
          loopTextColor: token("--text"),
          activationBkgColor: token("--surface-alt"),
          activationBorderColor: token("--accent"),
          sequenceNumberColor: token("--surface"),
          stateBkg: token("--node"),
          stateLabelColor: token("--text"),
          nodeTextColor: token("--text"),
          transitionColor: token("--text-muted"),
          transitionLabelColor: token("--text"),
          specialStateColor: token("--text-muted"),
          compositeBackground: token("--surface-alt"),
          compositeTitleBackground: token("--surface-alt"),
          compositeBorder: token("--border"),
          labelColor: token("--text"),
          altBackground: token("--surface-alt"),
          classText: token("--text"),
          attributeBackgroundColorOdd: token("--surface"),
          attributeBackgroundColorEven: token("--surface-alt")
        }
      };
    }
LOOKJS
}

case "$print_look" in
  "") ;;
  css) look_css; exit 0 ;;
  js)  look_js;  exit 0 ;;
  *)   echo "--print-look takes css or js" >&2; exit 2 ;;
esac

[ -n "$out" ] || { echo "FAIL: -o OUT.html is required" >&2; exit 2; }
[ "${#files[@]}" -gt 0 ] || { echo "FAIL: no input files" >&2; exit 2; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

html_escape() {
  sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'
}
esc() {
  printf '%s' "$1" | html_escape
}

# Fetch the vendored library on first use, so the skill works offline later.
# Inside a project this script is harness/deps/render.sh, next to setup.sh:
# there the library is one of the pinned, checked tools (meta-0011), and an
# unpinned copy from the CDN is never fetched in its place.
ensure_lib() {
  [ -s "$VENDOR_LIB" ] && return 0
  if [ -f "$SCRIPT_DIR/setup.sh" ] && [ -f "$SCRIPT_DIR/deps.lock" ]; then
    echo "FAIL: the pinned Mermaid library is missing — run: bash $SCRIPT_DIR/setup.sh" >&2
    exit 2
  fi
  mkdir -p "$(dirname "$VENDOR_LIB")"
  echo "fetching mermaid (one-time, ~3.5 MB) …" >&2
  if curl -fsSL "$CDN_URL" -o "$VENDOR_LIB.tmp" 2>/dev/null && [ -s "$VENDOR_LIB.tmp" ]; then
    mv "$VENDOR_LIB.tmp" "$VENDOR_LIB"
    return 0
  fi
  rm -f "$VENDOR_LIB.tmp"
  return 1
}

if [ "$lib_mode" != "cdn" ] && ! ensure_lib; then
  echo "WARN: could not obtain mermaid locally; falling back to --cdn" >&2
  lib_mode="cdn"
fi

# Emits one line per diagram into $WORK/index, fields separated by the unit
# separator (a non-whitespace delimiter, so an empty label stays a field):
#   <label> US <body file> US <source file>
SEP=$'\037'
: > "$WORK/index"
n=0

for f in "${files[@]}"; do
  [ -f "$f" ] || { echo "FAIL: no such file: $f" >&2; exit 2; }
  case "$f" in
    *.md|*.markdown)
      # Split out every ```mermaid block; remember the heading above it. Other
      # fenced blocks are skipped whole, so a `# comment` inside one is never
      # taken for a heading.
      awk -v work="$WORK" '
        /^[[:space:]]*```/ {
          if (inblk)   { inblk = 0; next }
          if (infence) { infence = 0; next }
          if ($0 ~ /^[[:space:]]*```mermaid[[:space:]]*$/) {
            inblk = 1; blk++
            print heading > (work "/md-" blk ".label")
            next
          }
          infence = 1; next
        }
        inblk { print > (work "/md-" blk ".mmd"); next }
        !infence && /^[[:space:]]*#+[[:space:]]/ {
          heading = $0
          sub(/^[[:space:]]*#+[[:space:]]+/, "", heading)
          sub(/[[:space:]]+#+[[:space:]]*$/, "", heading)
        }
      ' "$f"
      for blk in "$WORK"/md-*.mmd; do
        [ -e "$blk" ] || continue
        id="${blk##*/md-}"; id="${id%.mmd}"
        label=""
        [ -f "$WORK/md-$id.label" ] && label=$(cat "$WORK/md-$id.label")
        n=$((n + 1))
        mv "$blk" "$WORK/d-$n.mmd"
        rm -f "$WORK/md-$id.label"
        printf '%s%s%s%s%s\n' "$label" "$SEP" "$WORK/d-$n.mmd" "$SEP" "$f" >> "$WORK/index"
      done
      ;;
    *)
      n=$((n + 1))
      cp "$f" "$WORK/d-$n.mmd"
      printf '%s%s%s%s%s\n' "" "$SEP" "$WORK/d-$n.mmd" "$SEP" "$f" >> "$WORK/index"
      ;;
  esac
done

[ "$n" -gt 0 ] || { echo "FAIL: no mermaid diagrams found in the given files" >&2; exit 1; }

mkdir -p "$(dirname "$out")"

# Place the shared library before opening the output stream, so nothing writes
# inside the redirect block that also produces $out.
if [ "$lib_mode" = "shared" ]; then
  shared_lib_path="$(dirname "$out")/mermaid.min.js"
  if [ "$shared_lib_path" -ef "$out" ] 2>/dev/null; then
    echo "FAIL: --shared-lib would overwrite the output file itself" >&2
    exit 2
  fi
  cp "$VENDOR_LIB" "$shared_lib_path"
fi

# The source label of the topbar: the file name when there is one source,
# "<first> + N more" otherwise.
src_label="${files[0]}"
[ "${#files[@]}" -le 1 ] || src_label="${files[0]} + $(( ${#files[@]} - 1 )) more"

{
cat <<'HEAD'
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
HEAD
# Provenance: records which sources this page was rendered from. Freshness is
# the design gate's job and is mtime-based since meta-0004; this page carries
# no hash of its own.
for f in "${files[@]}"; do
  printf '<meta name="rendered-from" content="%s">\n' "$(esc "$f")"
done
printf '<title>%s</title>\n' "$(esc "$title")"
printf '<style>\n'
look_css
printf '</style>\n'
cat <<'STYLE'
</head>
<body>
STYLE

# --- topbar: source label, one jump link per diagram, theme toggle ---
printf '<div class="topbar"><div class="topbar-inner">\n'
printf '  <span class="src" title="%s">%s</span>\n' "$(esc "${files[*]}")" "$(esc "$src_label")"
printf '  <nav class="nav">'
i=0
while IFS="$SEP" read -r label body src; do
  i=$((i + 1))
  shown="$label"
  [ -n "$shown" ] || shown=$(basename "$src")
  printf '<a href="#d%s">%s</a>' "$i" "$(esc "$shown")"
done < "$WORK/index"
printf '</nav>\n  <button class="toggle" id="themeToggle" type="button">Theme</button>\n'
printf '</div></div>\n<div class="wrap">\n'

# --- hero ---
printf '<header class="hero">\n'
[ -z "$eyebrow" ] || printf '  <p class="eyebrow">%s</p>\n' "$(esc "$eyebrow")"
printf '  <h1>%s</h1>\n' "$(esc "$title")"
[ -z "$status" ] || printf '  <span class="pill">%s</span>\n' "$(esc "$status")"
if [ "${#metas[@]}" -gt 0 ]; then
  printf '  <dl class="meta">\n'
  for m in "${metas[@]}"; do
    case "$m" in
      *=*) printf '    <div><dt>%s</dt><dd>%s</dd></div>\n' "$(esc "${m%%=*}")" "$(esc "${m#*=}")" ;;
      *)   printf '    <div><dt>%s</dt><dd></dd></div>\n' "$(esc "$m")" ;;
    esac
  done
  printf '  </dl>\n'
fi
printf '</header>\n'

cat <<'BANNER'
<div class="banner" id="banner">
  <strong>Mermaid could not be loaded</strong> — the diagram sources are shown as text.
  Re-render without <code>--cdn</code> to embed the library in the page.
</div>
BANNER

# --- one card per diagram ---
i=0
while IFS="$SEP" read -r label body src; do
  i=$((i + 1))
  shown="$label"
  [ -n "$shown" ] || shown=$(basename "$src")
  sources=$(grep -m1 -E '^%%[[:space:]]*sources:' "$body" 2>/dev/null || true)
  caption=$(grep -m1 -E '^%%[[:space:]]*caption:' "$body" 2>/dev/null || true)
  printf '<section class="diagram-card" id="d%s">\n' "$i"
  printf '  <h2>%s</h2>\n' "$(esc "$shown")"
  [ -z "$label" ] || printf '  <p class="from">%s</p>\n' "$(esc "$src")"
  if [ -n "$caption" ]; then
    caption="${caption#%%}"; caption="${caption#"${caption%%[![:space:]]*}"}"; caption="${caption#caption:}"
    caption="${caption#"${caption%%[![:space:]]*}"}"
    printf '  <p class="caption">%s</p>\n' "$(esc "$caption")"
  fi
  # meta-0012: one `%% pattern: <Name> — <why>` line per pattern; the name
  # becomes a tag, the rest the reason.
  patterns=$(grep -E '^%%[[:space:]]*pattern:' "$body" 2>/dev/null || true)
  if [ -n "$patterns" ]; then
    printf '  <ul class="patterns">\n'
    while IFS= read -r pl; do
      pl="${pl#%%}"; pl="${pl#"${pl%%[![:space:]]*}"}"; pl="${pl#pattern:}"
      pl="${pl#"${pl%%[![:space:]]*}"}"
      pname="$pl"; pwhy=""
      case "$pl" in
        *" — "*) pname="${pl%%" — "*}"; pwhy="${pl#*" — "}" ;;
        *" - "*) pname="${pl%%" - "*}"; pwhy="${pl#*" - "}" ;;
      esac
      printf '    <li><b>pattern · %s</b>%s</li>\n' "$(esc "$pname")" "$(esc "$pwhy")"
    done <<<"$patterns"
    printf '  </ul>\n'
  fi
  if [ -n "$sources" ]; then
    sources="${sources#%%}"; sources="${sources#"${sources%%[![:space:]]*}"}"
    printf '  <p class="sources">%s</p>\n' "$(esc "$sources")"
  fi
  printf '  <div class="diagram-scroll"><pre class="mermaid">'
  html_escape < "$body"
  printf '</pre></div>\n</section>\n'
done < "$WORK/index"

printf '<footer>Rendered %s from:<ul>\n' "$(date -u '+%Y-%m-%d %H:%M UTC')"
for f in "${files[@]}"; do
  printf '  <li>%s</li>\n' "$(esc "$f")"
done
printf '</ul>Review the design, then approve it in conversation — the agent records <code>approved_by: user</code> in the iteration file.</footer>\n</div>\n'

# --- the library ---
case "$lib_mode" in
  inline)
    printf '<script>\n'
    # Guard against a literal </script> inside the bundle closing the tag early.
    sed 's|</script|<\\/script|g' "$VENDOR_LIB"
    printf '\n</script>\n'
    ;;
  shared)
    printf '<script src="mermaid.min.js"></script>\n'
    ;;
  cdn)
    printf '<script src="%s"></script>\n' "$CDN_URL"
    ;;
esac

printf '<script>\n(function () {\n'
look_js
cat <<'TAIL'
    var root = document.documentElement;
    var stored = null;
    try { stored = localStorage.getItem("mmd-theme"); } catch (e) {}
    // The user's own choice first, then what the host set (a hosted Artifact's
    // viewer puts data-theme on the root), then the system setting.
    var preset = root.getAttribute("data-theme");
    var dark = stored ? stored === "dark"
             : preset ? preset === "dark"
             : window.matchMedia("(prefers-color-scheme: dark)").matches;

    var nodes = Array.prototype.slice.call(document.querySelectorAll("pre.mermaid"));
    var sources = nodes.map(function (el) { return el.textContent; });

    function showBanner() {
      document.getElementById("banner").style.display = "block";
      nodes.forEach(function (el, i) {
        el.setAttribute("data-rendered", "raw");
        el.innerHTML = '<pre class="raw"></pre>';
        el.firstChild.textContent = sources[i];
      });
    }

    function fail(el, e) {
      el.setAttribute("data-rendered", "error");
      el.innerHTML = '<div class="err"></div>';
      el.firstChild.textContent = "Mermaid parse error: " + (e && e.message ? e.message : e);
    }

    function render() {
      root.dataset.theme = dark ? "dark" : "light";
      window.mermaid.initialize(config());
      nodes.forEach(function (el, i) {
        var id = "mmd-" + i + "-" + Date.now();
        try {
          Promise.resolve(window.mermaid.render(id, sources[i])).then(function (res) {
            el.innerHTML = res && res.svg ? res.svg : String(res);
            el.setAttribute("data-rendered", "ok");
          }).catch(function (e) { fail(el, e); });
        } catch (e) { fail(el, e); }
      });
    }

    document.getElementById("themeToggle").addEventListener("click", function () {
      dark = !dark;
      try { localStorage.setItem("mmd-theme", dark ? "dark" : "light"); } catch (e) {}
      if (window.mermaid) { render(); }
    });

    // Highlight the jump link of the card in view.
    var links = Array.prototype.slice.call(document.querySelectorAll(".nav a"));
    if ("IntersectionObserver" in window && links.length > 1) {
      var io = new IntersectionObserver(function (entries) {
        entries.forEach(function (en) {
          if (!en.isIntersecting) { return; }
          links.forEach(function (a) {
            a.classList.toggle("active", a.getAttribute("href") === "#" + en.target.id);
          });
        });
      }, { rootMargin: "-20% 0px -70% 0px" });
      document.querySelectorAll(".diagram-card").forEach(function (c) { io.observe(c); });
    }

    if (window.mermaid) { render(); } else { showBanner(); }
  })();
</script>
</body>
</html>
TAIL
} > "$out"

size=$(du -h "$out" | awk '{print $1}')
echo "rendered $n diagram(s) -> $out ($size, lib: $lib_mode)"

# A path in the terminal is not "shown": say where to look, and with --open do
# the looking. Windows goes through PowerShell's Start-Process: Git Bash's own
# `start` (and `cmd /c start "" FILE` from bash) loses the empty title argument
# on the way to cmd, which then takes the quoted path for a window title, opens
# nothing — and still reports success.
abs_out="$(cd "$(dirname "$out")" && pwd)/$(basename "$out")"
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) page_url="file:///$(cygpath -m "$abs_out")" ;;
  *)                    page_url="file://$abs_out" ;;
esac
# Under WSL the browser is a Windows one: give it the //wsl.localhost/ path.
if [ "$(uname -s)" = "Linux" ] && grep -qi microsoft /proc/version 2>/dev/null \
   && command -v wslpath >/dev/null 2>&1; then
  page_url="file:$(wslpath -w "$abs_out" | tr '\134' '/')"
fi
echo "open: $page_url"

# PowerShell single-quoted string: a ' inside the path is doubled.
ps_open() {
  local p="${1//\'/\'\'}"
  powershell.exe -NoProfile -NonInteractive -Command "Start-Process -FilePath '$p'" 2>/dev/null
}

open_page() {
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*)
      ps_open "$(cygpath -w "$abs_out")"
      ;;
    Darwin)
      open "$abs_out"
      ;;
    *)
      if grep -qi microsoft /proc/version 2>/dev/null && command -v wslpath >/dev/null 2>&1; then
        ps_open "$(wslpath -w "$abs_out")"
      elif command -v xdg-open >/dev/null 2>&1; then
        xdg-open "$abs_out" >/dev/null 2>&1
      else
        return 1
      fi
      ;;
  esac
}

if [ "$open_after" -eq 1 ]; then
  open_page || echo "WARN: could not open a browser — open the page yourself: $page_url" >&2
fi
