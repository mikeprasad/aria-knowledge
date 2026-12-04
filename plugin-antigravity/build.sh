#!/bin/sh
# build.sh — assemble plugin-antigravity from canonical plugin-claude-code/ source.
# Run after any plugin-claude-code/ update to propagate canonical changes.
#
# Usage: bash plugin-antigravity/build.sh
# Safe to re-run.
#
# What this script adapts:
#   1. KT_CONFIG default path:   ~/.claude/aria-knowledge.local.md
#                              → ~/.gemini/antigravity/aria-knowledge.local.md
#   2. mkdir paths inside scripts: $HOME/.claude → $HOME/.gemini/antigravity
#   3. SKILL.md path references (7 substitutions, in order):
#        ~/.claude/aria-knowledge.local.md  → ~/.gemini/antigravity/aria-knowledge.local.md
#        ~/.claude/projects/                → ~/.gemini/antigravity/transcripts/
#        ~/.claude/active-batch.json        → ~/.gemini/antigravity/active-batch.json
#        ~/.claude/projects                 → ~/.gemini/antigravity/transcripts   (no-slash)
#        ~/.claude/plugins                  → ~/.gemini/config/plugins
#        ~/.claude/plans/                   → ~/.gemini/antigravity/plans/
#        ~/.claude/                         → ~/.gemini/antigravity/   (catch-all, last)
#   4. ADR-094 runtime-gate prose: stripped from skill descriptions via:
#        \*\*Bare-slash canonical \(Claude Code\)\.\*\*.*RUNTIME GATE:.*\(ADR-094 §Part 3[^)]*\)\.[[:space:]]+
#
# What this script does NOT touch (hand-authored, durable across rebuilds):
#   - plugin.json                  (marker file, never changes)
#   - hooks.json                   (5 named hook entries)
#   - mcp_config.json              (12 servers, manual updates)
#   - GEMINI.md                    (session-lifecycle content)
#   - bin/antigravity/             (5 wrappers + 1 lib + tests)
#   - workflows/                   (10 thin-shim workflows for slash-command invocation)
#   (rules/ was here until 2026-08-26 — now REGENERATED from canonical, see below)
#   - overlays/skills/             (port-specific skill bodies applied after canonical copy)
#   - PORTING.md, README.md, SMOKE-TEST.md

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC="$REPO/plugin-claude-code"
DST="$SCRIPT_DIR"

# --- version.txt sidecar (synced from canonical plugin manifest) ---
# Antigravity's plugin.json schema is marker-only per docs/plugins (just {"name": "..."}).
# /setup needs the version, so we ship it as a sidecar file and sync it here.
CANONICAL_VERSION=$(grep '"version"' "$SRC/.claude-plugin/plugin.json" | head -1 | sed 's/.*"version": *"\([^"]*\)".*/\1/')
if [ -n "$CANONICAL_VERSION" ]; then
  echo "$CANONICAL_VERSION" > "$DST/version.txt"
fi

echo "[aria-knowledge] Building Antigravity port (flat layout) ..."
echo "  Source: $SRC"
echo "  Dest:   $DST"

# --- skills/ (copy + path-substitute + strip ADR-094 prose) ---
rm -rf "$DST/skills" 2>/dev/null || true
cp -R "$SRC/skills" "$DST/skills"

# 7 path substitutions, more-specific first then catch-all
find "$DST/skills" -name 'SKILL.md' -exec sed -i.bak \
  -e 's|~/\.claude/aria-knowledge\.local\.md|~/.gemini/antigravity/aria-knowledge.local.md|g' \
  -e 's|~/\.claude/projects/|~/.gemini/antigravity/transcripts/|g' \
  -e 's|~/\.claude/active-batch\.json|~/.gemini/antigravity/active-batch.json|g' \
  -e 's|~/\.claude/projects|~/.gemini/antigravity/transcripts|g' \
  -e 's|~/\.claude/plugins|~/.gemini/config/plugins|g' \
  -e 's|~/\.claude/plans/|~/.gemini/antigravity/plans/|g' \
  -e 's|~/\.claude/|~/.gemini/antigravity/|g' \
  {} +
find "$DST/skills" -name 'SKILL.md.bak' -delete

# Strip ADR-094 runtime-gate prose from skill descriptions (BSD-sed compatible)
# Two formats handled, corresponding to the two ADR-094 description-format
# eras: v2.19.x leading-clause boilerplate, and v2.20.1+ trailing parenthetical.
# Both encode Code↔Cowork port-collision context that does not apply to the
# Antigravity port (no sibling port, no bare-slash routing collision).
find "$DST/skills" -name 'SKILL.md' -exec sed -i.bak -E \
  -e 's|\*\*Bare-slash canonical \(Claude Code\)\.\*\*.*RUNTIME GATE:.*\(ADR-094 §Part 3[^)]*\)\.[[:space:]]+||g' \
  -e 's| \(Claude Code variant — bare-slash canonical when both ports loaded; see ADR-094\.\)||g' \
  {} +
find "$DST/skills" -name 'SKILL.md.bak' -delete

# Strip the `## Runtime Gate (per ADR-094)` body section entirely from
# antigravity skills (v2.20.1+). The gate logic checks Bash availability to
# fire only on Cowork (no Bash); Bash IS available in Antigravity, so the
# gate never fires here — but the prose ("This is the Claude Code variant",
# "Use /aria-cowork:X instead?") misleads any agent reading the body. Strip
# the whole section; antigravity skills proceed directly to Step 0.
# Pick an interpreter that actually RUNS: on macOS /usr/bin/python3 can be an
# Xcode stub that is executable yet refuses to run (license not agreed).
PYTHON_BIN=""
for cand in /usr/bin/python3 python3; do
  if "$cand" -c 'import re, sys' >/dev/null 2>&1; then
    PYTHON_BIN="$cand"
    break
  fi
done
if [ -z "$PYTHON_BIN" ]; then
  echo "build.sh: no working python3 found (tried /usr/bin/python3, python3); cannot strip Runtime Gate" >&2
  exit 1
fi
find "$DST/skills" -name 'SKILL.md' -exec "$PYTHON_BIN" -c '
import re, sys
for f in sys.argv[1:]:
    with open(f) as fh: t = fh.read()
    t = re.sub(r"## Runtime Gate \(per ADR-094\).*?(?=^## )", "", t, count=0, flags=re.DOTALL | re.MULTILINE)
    with open(f, "w") as fh: fh.write(t)
' {} +

# Strip allowed-tools + argument-hint from SKILL.md frontmatter (not in
# Antigravity's documented schema per docs/skills; recognized fields are
# name + description only).
find "$DST/skills" -name 'SKILL.md' -exec sed -i.bak \
  -e '/^allowed-tools:/d' \
  -e '/^argument-hint:/d' \
  {} +
find "$DST/skills" -name 'SKILL.md.bak' -delete

# Patch setup/SKILL.md to read version from version.txt sidecar
# (Antigravity plugin.json schema has no version field per docs/plugins).
if [ -f "$DST/skills/setup/SKILL.md" ]; then
  sed -i.bak \
    -e 's|\${CLAUDE_PLUGIN_ROOT}/\.claude-plugin/plugin\.json|${CLAUDE_PLUGIN_ROOT}/version.txt|g' \
    "$DST/skills/setup/SKILL.md"
  # Replace the grep+sed bash subshell with a simple cat
  sed -i.bak -E \
    's|^INSTALLED_VERSION=\$\(grep .*version\.txt.* head -1 .* sed .*\)$|INSTALLED_VERSION=$(cat "${CLAUDE_PLUGIN_ROOT}/version.txt")|' \
    "$DST/skills/setup/SKILL.md"
  rm -f "$DST/skills/setup/SKILL.md.bak"
fi

# 2.60.0 (plan P3): the gate skills record aria_version with a command that reads
# .claude-plugin/plugin.json, which this port does not have. Point it at version.txt; a skill
# that no longer carries the canonical command fails the build instead of recording
# `unrecorded` silently.
for s in prospect retrospect preflight; do
  f="$DST/skills/$s/SKILL.md"
  [ -f "$f" ] || continue
  "$PYTHON_BIN" -c '
import sys
p = sys.argv[1]
old = """sed -n '"'"'s/^ *"version": *"\\([^"]*\\)".*/\\1/p'"'"' "${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json" | head -1"""
new = """head -1 "${CLAUDE_PLUGIN_ROOT}/version.txt\""""
t = open(p).read()
if old not in t:
    sys.exit("build.sh: " + p + ": canonical aria_version command not found")
open(p, "w").write(t.replace(old, new))
' "$f" || exit 1
done

# --- Apply port-specific skill overlays ---
# Overlays at plugin-antigravity/overlays/skills/<name>/SKILL.md replace the
# canonical-derived version for skills whose behavioral logic doesn't fit
# Antigravity (e.g., scan Claude Code-specific filesystem layouts). The
# canonical 27 other skills work fine via path-substitution alone; only these
# need port-specific bodies. Overlays run LAST so they override path
# substitutions + frontmatter strip + setup patch (when applicable).
# Drift detection: diff plugin-claude-code/skills/<name>/SKILL.md
#                      plugin-antigravity/overlays/skills/<name>/SKILL.md
if [ -d "$DST/overlays/skills" ]; then
  overlay_count=0
  for overlay in "$DST/overlays/skills"/*/SKILL.md; do
    [ -f "$overlay" ] || continue
    skill_name=$(basename "$(dirname "$overlay")")
    if [ -d "$DST/skills/$skill_name" ]; then
      cp "$overlay" "$DST/skills/$skill_name/SKILL.md"
      overlay_count=$((overlay_count + 1))
    fi
  done
  if [ "$overlay_count" -gt 0 ]; then
    echo "  Applied $overlay_count port-specific skill overlay(s)."
  fi
fi

echo "  Copied $(find "$DST/skills" -maxdepth 1 -type d | wc -l | tr -d ' ') skill directories."

# --- template/ (knowledge folder scaffold) ---
rm -rf "$DST/template" 2>/dev/null || true
cp -R "$SRC/template" "$DST/template"

find "$DST/template" -name '*.md' -exec sed -i.bak \
  -e 's|~/\.claude/aria-knowledge\.local\.md|~/.gemini/antigravity/aria-knowledge.local.md|g' \
  -e 's|~/\.claude/projects/|~/.gemini/antigravity/transcripts/|g' \
  -e 's|~/\.claude/active-batch\.json|~/.gemini/antigravity/active-batch.json|g' \
  -e 's|~/\.claude/projects|~/.gemini/antigravity/transcripts|g' \
  -e 's|~/\.claude/plugins|~/.gemini/config/plugins|g' \
  -e 's|~/\.claude/plans/|~/.gemini/antigravity/plans/|g' \
  -e 's|~/\.claude/|~/.gemini/antigravity/|g' \
  -e 's|`\.claude/settings\.local\.json`|`hooks.json`|g' \
  {} +
find "$DST/template" -name '*.bak' -delete

echo "  Copied template/."

# --- bin/ canonical scripts (copied + uniform path-substituted) ---
# Skip 4 canonical scripts whose hook events were retired in the Antigravity
# port (see PORTING.md "Retired hooks"): pre-compact-check.sh, post-compact-
# check.sh (PreCompact/PostCompact → /snapshot skill); session-start-check.sh
# (SessionStart → GEMINI.md); task-context-check.sh (TaskCreated → inline
# context-loading in /distill, /codemap skills).
# --- rules/ regenerated from canonical (was hand-authored until 2026-08-26) ---
# ⛔ It was a hand-maintained FORK of a generated artifact, and it drifted exactly
# the way a fork does: it hardcoded "ARIA enforces 34 working rules" and covered 34
# while the source had 38 — four rules stale, with a false total. That is the very
# defect the canonical drift gate was written to catch; its comment even names this
# port as the bug's origin, and it never covered this port.
#
# Regenerating removes the fork rather than correcting its contents, so it cannot
# re-drift on the next canonical change. The sed pass further down rewrites the
# ~/.claude paths for this runtime, so the copied file addresses the right directory.
if [ -d "$SRC/rules" ]; then
  rm -rf "$DST/rules"
  mkdir -p "$DST/rules"
  cp "$SRC/rules"/*.md "$DST/rules/" 2>/dev/null || true
  # Path substitution. The uniform sed pass further down is scoped to
  # "$DST/bin" -name '*.sh', so it does NOT reach here — measured: the first
  # regenerated digest still told an Antigravity user its rules lived under
  # ~/.claude/. Markdown only needs the tilde form; the $HOME/ shell forms appear
  # only in code.
  find "$DST/rules" -maxdepth 1 -name '*.md' -exec sed -i.bak \
    -e 's|~/\.claude/rules|~/.gemini/antigravity/rules|g' \
    -e 's|~/\.claude|~/.gemini/antigravity|g' \
    {} \;
  rm -f "$DST/rules"/*.bak
  echo "  Regenerated rules/ from canonical ($(ls -1 "$DST/rules"/*.md | wc -l | tr -d ' ') file(s), paths substituted)."
fi

mkdir -p "$DST/bin"
# Remove stale top-level canonical scripts from prior builds (glob doesn't
# recurse, so bin/antigravity/*.sh wrappers are left untouched).
rm -f "$DST/bin"/*.sh
for f in "$SRC/scripts"/*.sh; do
  name=$(basename "$f")
  case "$name" in
    pre-compact-check.sh|post-compact-check.sh|session-start-check.sh|task-context-check.sh)
      echo "  [skip] $name (no Antigravity equivalent event)"
      continue
      ;;
    session-start-rules.sh|lib-user-rules.sh)
      # Added 2026-08-26. These implement the Claude Code instruction-file channel:
      # the hook ensures ~/.claude/rules/*.md exist and the library renders the
      # user-rule digest for them. Antigravity registers NEITHER in hooks.json, so
      # copying them shipped dead files — measured, session-start-rules.sh appeared
      # in none of this port's hook manifests. Same shipped-but-unwired class the
      # codex port was cleaned of in v2.46.4.
      # ⚠ Antigravity has its own always-on surface (.agents/rules/ via setup Step
      # 7ca). If that ever grows an equivalent writer, wire it in hooks.json FIRST —
      # the canonical setup step gates on registration, not on the file existing,
      # precisely so a copied-but-unregistered script cannot look installed.
      echo "  [skip] $name (Claude Code instruction-file channel; not wired here)"
      continue
      ;;
    pre-bash-write-check.sh)
      # Added 2026-08-27, same reasoning as the two above and measured the same way. This wrapper is
      # a Claude Code PreToolUse:Bash hook and it is NOT registered in this port's hooks.json, so
      # copying it ships a dead file — the shipped-but-unwired class the codex port was cleaned of
      # in v2.46.4.
      # ⛔ It is ALSO structurally broken here even if someone registers it: the wrapper shells out to
      # pre-bash-write-resolve.py, and this loop copies only *.sh, so the resolver can never arrive.
      # Without it the wrapper exits 0 at its `[ -f "$RESOLVER" ] || exit 0` guard — silently, which
      # is a FALSE PASS indistinguishable from a working guard. Wiring it up means copying the
      # resolver AND registering an Antigravity pre-tool event; do both or neither.
      echo "  [skip] $name (PreToolUse:Bash; unregistered here, and its .py resolver is not copied)"
      continue
      ;;
    pre-bash-r22-carrier.sh)
      # Added 2026-09-24 (v2.54.0), same class as pre-bash-write-check.sh above: a Claude Code
      # PreToolUse:Bash hook this port does not register. It records the Rule 22 heredoc carrier for
      # pre-edit-check.sh's Claude Code branch; this port's pre-edit path keys on step_index and never
      # reads the record, so copying it would ship a dead file. Wire both halves or neither.
      echo "  [skip] $name (PreToolUse:Bash carrier recorder; unregistered here, consumer is CC-branch only)"
      continue
      ;;
    prompt-context-check.sh)
      # Added 2026-11-08 (v2.58.0). A Claude Code UserPromptSubmit hook (per-prompt ranked knowledge
      # surfacing). Antigravity has no prompt-submit event and hooks.json registers no equivalent, so
      # copying it would ship a dead file — the shipped-but-unwired class above. The surfacing spec
      # defers a hook equivalent for this port (OQ3); it gets the shared lib, the CLI (aria-surface.sh)
      # and the canonical ARIA ACTIVE CONTEXT directive instead. Wire a PreInvocation equivalent in
      # bin/antigravity/ FIRST if that changes.
      echo "  [skip] $name (UserPromptSubmit; no Antigravity equivalent event — surfacing hook deferred, spec OQ3)"
      continue
      ;;
  esac
  cp "$f" "$DST/bin/$name"
  chmod +x "$DST/bin/$name"
done
# 2.60.0: usage-metrics.sh calls check-gate-logs.py beside it; the loop above copies only *.sh.
cp "$SRC/scripts/check-gate-logs.py" "$DST/bin/check-gate-logs.py"
cp "$SRC/scripts/pattern-library.py" "$DST/bin/pattern-library.py"

# Uniform sed pass across every canonical bin script — covers both $HOME/.claude
# (bash form, in code) and ~/.claude (tilde form, in comments). More-specific
# substitutions first, then catch-alls.
find "$DST/bin" -maxdepth 1 -name '*.sh' -exec sed -i.bak \
  -e 's|$HOME/.claude/aria-knowledge.local.md|$HOME/.gemini/antigravity/aria-knowledge.local.md|g' \
  -e 's|$HOME/.claude/active-batch.json|$HOME/.gemini/antigravity/active-batch.json|g' \
  -e 's|$HOME/.claude/projects|$HOME/.gemini/antigravity/transcripts|g' \
  -e 's|$HOME/.claude/plugins|$HOME/.gemini/config/plugins|g' \
  -e 's|$HOME/.claude/plans|$HOME/.gemini/antigravity/plans|g' \
  -e 's|mkdir -p "$HOME/.claude"|mkdir -p "$HOME/.gemini/antigravity"|g' \
  -e 's|$HOME/.claude|$HOME/.gemini/antigravity|g' \
  -e 's|~/\.claude/aria-knowledge\.local\.md|~/.gemini/antigravity/aria-knowledge.local.md|g' \
  -e 's|~/\.claude/active-batch\.json|~/.gemini/antigravity/active-batch.json|g' \
  -e 's|~/\.claude/projects|~/.gemini/antigravity/transcripts|g' \
  -e 's|~/\.claude/plugins|~/.gemini/config/plugins|g' \
  -e 's|~/\.claude/plans|~/.gemini/antigravity/plans|g' \
  -e 's|~/\.claude|~/.gemini/antigravity|g' \
  {} +
find "$DST/bin" -maxdepth 1 -name '*.bak' -delete

# Patch save-transcript.sh to read transcriptPath from cache file (set by
# pre-invocation-aria.sh hook). Antigravity's transcript lives at a single
# known path per workspace, delivered via hook stdin — not in a directory
# of jsonl files like Claude Code's ~/.claude/projects/ layout.
# The canonical discovery block is multi-line (find | stat | sort | head | cut)
# which is fragile to sed-patch after path substitution. We replace the entire
# file body with a heredoc that preserves all non-discovery logic verbatim.
if [ -f "$DST/bin/save-transcript.sh" ]; then
  cat > "$DST/bin/save-transcript.sh" << 'SAVE_TRANSCRIPT_EOF'
#!/bin/sh
# save-transcript.sh — on-demand transcript snapshot for the /snapshot skill.
# Antigravity port: reads transcript path from cache file written by the
# aria-pre-invocation hook (pre-invocation-aria.sh), which captures
# transcriptPath from hook stdin on every model call. The canonical Claude Code
# variant walks ~/.claude/projects/ for the most-recently-modified *.jsonl —
# that directory layout doesn't exist in Antigravity.
# Mirrors the archival logic from the canonical but uses the cached path.
# Bypasses KT_AUTO_CAPTURE — that gate scopes to hook-driven auto capture,
# not explicit user invocation.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/config.sh"

if [ "$KT_CONFIGURED" = "false" ] || [ -n "$KT_CONFIG_ERROR" ]; then
  echo "aria-knowledge is not configured. Run /setup first." >&2
  [ -n "$KT_CONFIG_ERROR" ] && echo "Config error: $KT_CONFIG_ERROR" >&2
  exit 1
fi

if [ ! -d "$KT_KNOWLEDGE_FOLDER" ]; then
  echo "Knowledge folder not found: $KT_KNOWLEDGE_FOLDER" >&2
  exit 1
fi

# Antigravity port: locate transcript via the cache file written by the
# aria-pre-invocation hook on every model call. If the cache doesn't exist,
# the hook hasn't fired yet — user needs to let the agent respond once first.
TRANSCRIPT_CACHE="$HOME/.gemini/antigravity/.last-transcript-path"
if [ ! -f "$TRANSCRIPT_CACHE" ]; then
  echo "Transcript cache not found at $TRANSCRIPT_CACHE" >&2
  echo "The aria-pre-invocation hook writes this file before each model call." >&2
  echo "Let the agent respond to one message first, then re-run /snapshot." >&2
  exit 1
fi

TRANSCRIPT_PATH=$(cat "$TRANSCRIPT_CACHE")
if [ -z "$TRANSCRIPT_PATH" ] || [ ! -f "$TRANSCRIPT_PATH" ]; then
  echo "Transcript file not found at ${TRANSCRIPT_PATH:-<empty>} (cache may be stale)" >&2
  echo "Cache: $TRANSCRIPT_CACHE" >&2
  exit 1
fi

# Derive a short identifier from the transcript filename for the snapshot name.
# Antigravity transcript files are typically named transcript.jsonl or include
# a conversation id; fall back to a timestamp if neither yields a clean id.
SESSION_ID=$(basename "$TRANSCRIPT_PATH" .jsonl)
SESSION_SHORT=$(printf '%s' "$SESSION_ID" | cut -c1-8)
TODAY=$(date +%Y-%m-%d)

CAPTURES_DIR="$KT_KNOWLEDGE_FOLDER/intake/pre-compact-captures"
mkdir -p "$CAPTURES_DIR" 2>/dev/null

SNAPSHOT_FILE="$CAPTURES_DIR/${TODAY}_${SESSION_SHORT}.md"

if ! cp "$TRANSCRIPT_PATH" "$SNAPSHOT_FILE" 2>/dev/null; then
  echo "Failed to write snapshot to $SNAPSHOT_FILE" >&2
  exit 1
fi

echo "Transcript snapshot saved → $SNAPSHOT_FILE"
echo "Source: $TRANSCRIPT_PATH"
echo "Run /extract now (in-context), or /audit-knowledge will review this snapshot at the next audit cycle."
SAVE_TRANSCRIPT_EOF
  chmod +x "$DST/bin/save-transcript.sh"
  echo "  Patched save-transcript.sh: cache-reading transcript discovery (Antigravity port)."
fi

echo "  Copied + path-substituted $(ls "$DST/bin"/*.sh 2>/dev/null | wc -l | tr -d ' ') canonical bin scripts."

# --- canonical scripts/ → this port's bin/ ---
# Canonical keeps its scripts in plugin-claude-code/scripts/ (since 2.56.0): claude.ai and
# Cowork refuse to install a Claude plugin with a top-level bin/. That rule does not apply
# to Antigravity, so this port keeps bin/ and translates the directory name here, after
# every copy and overlay. Only canonical script names are matched, so an unrelated
# "scripts/" in the text is left alone.
CANON_NAMES=$(ls "$SRC/scripts" | sed 's/\./\\./g' | paste -sd'|' -)
export CANON_NAMES
{ find "$DST/skills" "$DST/template" "$DST/rules" -name '*.md' 2>/dev/null
  find "$DST/bin" -maxdepth 1 -name '*.sh'; } | while IFS= read -r f; do
  perl -i -pe 's#\$\{CLAUDE_PLUGIN_ROOT\}/scripts/#\${CLAUDE_PLUGIN_ROOT}/bin/#g; s#plugin-claude-code/scripts\b#plugin-claude-code/bin#g; s#(?<![\w./\$-])scripts/((?:$ENV{CANON_NAMES})\b|\*|\.archived)#bin/$1#g; s#(?<![\w./\$-])scripts/(?=[\s)])#bin/#g; s#<plugin>/scripts/#<plugin>/bin/#g' "$f"
done

echo ""
echo "[aria-knowledge] Antigravity port build complete."
echo "  Hand-authored files preserved: plugin.json, hooks.json, mcp_config.json, GEMINI.md, bin/antigravity/*, PORTING.md, README.md, SMOKE-TEST.md"
