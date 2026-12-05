#!/bin/sh
# gate-log-schema-text.sh — 2.60.0 spec B (+ C, from Task C3): the gate skills define the log
# fields later tooling parses. Asserts the FIELDS and the closed vocabularies in each skill's
# frontmatter template, not prose wording. Every arm was seen RED on 2.59.2.
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SK="$ROOT/plugin-claude-code/skills"
PASS=0; FAIL=0
ok()  { printf "PASS  %s\n" "$1"; PASS=$((PASS + 1)); }
bad() { printf "FAIL  %s — %s\n" "$1" "$2"; FAIL=$((FAIL + 1)); }
# fm FILE — the first ```yaml block that opens with "---" (the log frontmatter template).
fm() { awk '/^ *```yaml *$/ {inb=1; buf=""; next} inb && /^ *```/ {if (buf ~ /type: /) {print buf; exit} inb=0; next} inb {buf = buf $0 "\n"}' "$1"; }
has_key() { printf '%s' "$1" | grep -qE "^[[:space:]]*$2:"; }

P=$(fm "$SK/prospect/SKILL.md"); R=$(fm "$SK/retrospect/SKILL.md"); F=$(fm "$SK/preflight/SKILL.md")
[ -n "$P" ] && [ -n "$R" ] && ok "control: prospect and retrospect templates found" || bad "control: templates found" "prospect/retrospect template not extracted"

for k in aria_version changes; do has_key "$P" "$k" && ok "prospect template has $k" || bad "prospect template has $k" "missing"; done
has_key "$R" aria_version && ok "retrospect template has aria_version" || bad "retrospect template has aria_version" "missing"

CODES="falsified-premise weak-check missing-work wrong-target stale-source scope order other"
CL=$(printf '%s' "$P" | grep -E '^[[:space:]]*changes:')
n=0; for c in $CODES; do case "$CL" in *"$c"*) n=$((n + 1)) ;; esac; done
[ "$n" -eq 8 ] && ok "prospect changes line names all 8 codes" || bad "prospect changes line names all 8 codes" "found $n in [$CL]"
grep -qF 'Each decisive question is one candidate; the three outcomes sum to `candidates`.' "$SK/prospect/SKILL.md" \
  && ok "prospect states the outcome-sum rule" || bad "prospect states the outcome-sum rule" "sentence absent"

for f in prospect retrospect preflight; do
  grep -qF '"${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json"' "$SK/$f/SKILL.md" \
    && ok "$f reads aria_version from the plugin manifest" || bad "$f reads aria_version from the plugin manifest" "command absent"
done

AG="$ROOT/plugin-antigravity/skills"
for f in prospect retrospect preflight; do
  if grep -qF '"${CLAUDE_PLUGIN_ROOT}/version.txt"' "$AG/$f/SKILL.md" && ! grep -qF '.claude-plugin/plugin.json' "$AG/$f/SKILL.md"; then
    ok "antigravity $f reads aria_version from version.txt"
  else bad "antigravity $f reads aria_version from version.txt" "build.sh patch missing"; fi
done

[ -n "$F" ] && ok "preflight has a frontmatter template" || bad "preflight has a frontmatter template" "none"
for k in type date scope target model effort aria_version checks verdict limits patterns_hit tags; do
  has_key "$F" "$k" || { bad "preflight template has $k" "missing"; continue; }
  ok "preflight template has $k"
done
VL=$(printf '%s' "$F" | grep -E '^[[:space:]]*verdict:')
case "$VL" in *READY*READY-WITH-LIMITS*NOT-READY*) ok "preflight verdict is the closed set" ;; *) bad "preflight verdict is the closed set" "[$VL]" ;; esac
OUTV=$(grep -E '^VERDICT: ' "$SK/preflight/SKILL.md" | head -1 | sed 's/^VERDICT: \([A-Z-]*\).*/\1/')
case "$OUTV" in READY|READY-WITH-LIMITS|NOT-READY) ok "preflight Output example uses a closed token" ;; *) bad "preflight Output example uses a closed token" "[$OUTV]" ;; esac

# 2.60.0 spec C (D2, D3): Step 2 loads the generated core; novel canonical patterns go to candidates.
for f in prospect retrospect; do
  S2=$(awk '/^## Step 2:/{f=1} /^## Step 3/{f=0} f' "$SK/$f/SKILL.md")
  WB=$(awk '/^### Pattern library write-backs/{f=1} /^### /&&!/write-backs/{f=0} f' "$SK/$f/SKILL.md")
  for needle in 'pattern-library.py" "<knowledge_folder>" core --if-stale' 'rules/pattern-core.md' 'rules/pattern-candidates.md' \
      'Pattern libraries: core <n> loaded; canonical + candidates searched by heading for: <words>.' 'If the script is unavailable'; do
    case "$S2" in *"$needle"*) ok "$f Step 2: $needle" ;; *) bad "$f Step 2: $needle" "absent" ;; esac
  done
  for needle in 'rules/pattern-candidates.md' 'destination:' 'pattern-library.py" "<knowledge_folder>" promote' 'pattern-library.py" "<knowledge_folder>" maintain'; do
    case "$WB" in *"$needle"*) ok "$f write-backs: $needle" ;; *) bad "$f write-backs: $needle" "absent" ;; esac
  done
done

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
