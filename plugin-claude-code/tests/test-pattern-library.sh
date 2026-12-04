# test-pattern-library.sh — 2.60.0 spec C D1: scripts/pattern-library.py `core` and `report`.
# Sourced by run.sh (assert_eq from helpers.sh). The fixture is built inline below.
PLY="$(cd "$(dirname "$0")/../scripts" && pwd)/pattern-library.py"
PL_T="${TMPDIR:-/tmp}/aria-pl-$$"; rm -rf "$PL_T"
K="$PL_T/kf"; mkdir -p "$K/rules" "$K/logs/prospect" "$K/logs/retrospect" "$K/logs/preflight"
entry() { # NAME FIRST-IDENTIFIED [HEADING-PREFIX]
  h="${3:-##}"; s="${h}#"
  printf '%s %s\n\n**Tier:** canonical\n**First identified:** %s in `logs/x.md`\n\n%s Detection cues\n\n- detect %s first\n- detect %s second\n\n%s Counter-discipline\n\ncounter %s first\nmore\n\n' \
    "$h" "$1" "$2" "$s" "$1" "$1" "$s" "$1"
}
{ printf '# Retrospect patterns\n\n'; entry alpha-one 2026-01-01; entry beta-two 2026-01-01; entry gamma-three 2026-01-01; } > "$K/rules/retrospect-patterns.md"
{ printf '# Prospect patterns\n\n'; entry delta-four 2026-01-01; entry zeta-six 2026-11-15; } > "$K/rules/prospect-patterns.md"
{ printf '# Overbuild patterns\n\n## Entries\n\n'; entry epsilon-five 2026-01-01 '###'; } > "$K/rules/overbuild-patterns.md"
LONG=$(printf 'w%.0s' $(seq 1 300))
printf '## long-cue\n\n**First identified:** 2026-11-01\n\n### Detection cues\n\n- %s\n\n### Counter-discipline\n\nshort\n\n' "$LONG" >> "$K/rules/prospect-patterns.md"
log() { printf -- '---\ntype: x\npatterns_hit: %s\n---\nbody\n' "$2" > "$K/logs/$1"; }
log prospect/2026-11-20-a.md '[alpha-one, beta-two]'
log prospect/2026-11-21-b.md '[alpha-one, epsilon-five]'
printf -- '---\ntype: x\npatterns_hit:\n  - alpha-one\n  - delta-four\nother: 1\n---\n' > "$K/logs/retrospect/2026-11-22-c.md"
log retrospect/2026-11-25-d.md '[beta-two, not-a-pattern]'
log preflight/2026-11-28-e.md '[epsilon-five]'
log prospect/2026-11-29-f.md '[beta-two]'
log prospect/2026-06-01-old.md '[delta-four, gamma-three]'
log prospect/2026-08-01-g.md '[delta-four]'
log prospect/2026-11-30-h.md '[long-cue]'
pl() { python3 "$PLY" "$K" "$@" 2>&1 || :; }
CORE="$K/rules/pattern-core.md"
names() { grep '^## ' "$CORE" | sed 's/^## //' | tr '\n' ' ' | sed 's/ $//'; }

pl core --now 2026-12-01 >/dev/null
assert_eq "pattern-library core: order by count then name; out-of-window and uncited excluded" \
  "alpha-one beta-two epsilon-five delta-four long-cue" "$(names)"
assert_eq "pattern-library core: count line" "Cited: 3 in 90 days" "$(grep -A1 '^## alpha-one$' "$CORE" | tail -1)"
assert_eq "pattern-library core: first detection cue and counter line" "Detect: detect alpha-one first|Counter: counter alpha-one first" \
  "$(grep -A3 '^## alpha-one$' "$CORE" | tail -2 | tr '\n' '|' | sed 's/|$//')"
assert_eq "pattern-library core: a ###-named library is read" "Cited: 2 in 90 days" "$(grep -A1 '^## epsilon-five$' "$CORE" | tail -1)"
assert_eq "pattern-library core: header names the script and window" "1" \
  "$(head -1 "$CORE" | grep -c 'pattern-library.py core.*90 days.*2026-12-01')"
DL=$(grep -A2 '^## long-cue$' "$CORE" | tail -1)
assert_eq "pattern-library core: a long cue line is cut to 160 characters ending in an ellipsis" "160|…" \
  "$(printf '%s' "${DL#Detect: }" | python3 -c 'import sys; t=sys.stdin.read(); print(f"{len(t)}|{t[-1]}")')"
pl core --now 2026-12-01 --cap 400 >/dev/null
assert_eq "pattern-library core: --cap stops before the cap" "1|1" \
  "$([ "$(wc -c < "$CORE")" -le 400 ] && echo 1 || echo 0)|$([ "$(grep -c '^## ' "$CORE")" -lt 5 ] && echo 1 || echo 0)"
age() { python3 -c 'import os,sys,time; os.utime(sys.argv[1], (time.time()-86400*int(sys.argv[2]),)*2)' "$CORE" "$1" 2>/dev/null || :; }
echo 'MARKER' >> "$CORE"; age 1; pl core --now 2026-12-01 --if-stale >/dev/null
assert_eq "pattern-library core --if-stale: a 1-day-old file is left alone" 1 "$(grep -c MARKER "$CORE")"
age 8; pl core --now 2026-12-01 --if-stale >/dev/null
assert_eq "pattern-library core --if-stale: an 8-day-old file is rebuilt" 0 "$(grep -c MARKER "$CORE")"

printf '<!-- hand -->\n## alpha-one\nCited: 3 in 90 days\n' > "$CORE"
printf '# Candidates\n\n## cand-one\n\ndestination: rules/retrospect-patterns.md\n' > "$K/rules/pattern-candidates.md"
R=$(pl report --now 2026-12-01)
rk() { printf '%s\n' "$R" | awk -v k="$1" '$1==k {print $2}'; }
assert_eq "pattern-library report: PATTERN_CORE_ENTRIES" 1 "$(rk PATTERN_CORE_ENTRIES)"
assert_eq "pattern-library report: PATTERN_CANDIDATES" 1 "$(rk PATTERN_CANDIDATES)"
assert_eq "pattern-library report: PATTERN_LOW_USE (old and cited once; a recent uncited entry is not)" 1 "$(rk PATTERN_LOW_USE)"
assert_eq "pattern-library report: PATTERN_CITED_OUTSIDE_CORE (7 of 10 recent citations)" 70 "$(rk PATTERN_CITED_OUTSIDE_CORE)"
rm -rf "$PL_T"
