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
# --- C2: promote and maintain ---------------------------------------------------------
CF="$K/rules/pattern-candidates.md"
cand() { # NAME FIRST [DEST-LINE]
  printf '## %s\n\n**First identified:** %s in `logs/x.md`\n%s\n\n### Detection cues\n\n- cue %s\n\n' "$1" "$2" "${3-destination: rules/retrospect-patterns.md}" "$1"
}
{ printf '# Pattern candidates\n\n'
  cand cand-twice 2026-11-20; cand cand-once 2026-11-20 'destination: rules/prospect-patterns.md'
  cand cand-nodest 2026-11-20 ''; cand cand-outside 2026-11-20 'destination: ../outside.md'
  cand cand-old 2026-08-01; cand cand-young 2026-08-04; cand cand-recited 2026-07-01 ''
  cand cand-race 2026-11-20; } > "$CF"
log prospect/2026-11-20-p1.md '[cand-twice, cand-nodest, cand-outside, cand-recited, cand-race]'
log prospect/2026-11-26-p2.md '[cand-twice, cand-once, cand-nodest, cand-outside, cand-recited]'
log prospect/2026-11-27-p3.md '[cand-race]'
hc() { grep -c "^## $2\$" "$1" 2>/dev/null || :; }
pl promote "$K/logs/prospect/2026-11-26-p2.md" >/dev/null
assert_eq "pattern-library promote: a candidate cited by a second log moves to its destination" "1|0" \
  "$(hc "$K/rules/retrospect-patterns.md" cand-twice)|$(hc "$CF" cand-twice)"
assert_eq "pattern-library promote: one cited only by the triggering log stays" "1|0" \
  "$(hc "$CF" cand-once)|$(hc "$K/rules/prospect-patterns.md" cand-once)"
assert_eq "pattern-library promote: missing and outside-rules destinations are never moved" "1|1|absent" \
  "$(hc "$CF" cand-nodest)|$(hc "$CF" cand-outside)|$([ -e "$K/outside.md" ] && echo present || echo absent)"
mkdir -p "$K/archive/pattern-candidates"; echo PRIOR > "$K/archive/pattern-candidates/2026-12.md"
pl maintain --now 2026-12-01 >/dev/null
AR="$K/archive/pattern-candidates/2026-12.md"
assert_eq "pattern-library maintain: a 121+-day uncited candidate is archived (appended) with a pointer" "1|1|0|1" \
  "$(grep -c PRIOR "$AR")|$(hc "$AR" cand-old)|$(hc "$CF" cand-old)|$(grep -c 'cand-old.*archive/pattern-candidates/2026-12.md' "$CF")"
assert_eq "pattern-library maintain: a 119-day one and a re-cited old one stay" "1|1" "$(hc "$CF" cand-young)|$(hc "$CF" cand-recited)"
P3="$K/logs/prospect/2026-11-27-p3.md"
( python3 "$PLY" "$K" promote "$P3" >/dev/null 2>&1 & python3 "$PLY" "$K" promote "$P3" >/dev/null 2>&1 & wait )
assert_eq "pattern-library promote: two concurrent runs move a candidate exactly once" "1|0" \
  "$(hc "$K/rules/retrospect-patterns.md" cand-race)|$(hc "$CF" cand-race)"
python3 -c 'import fcntl,sys,time; f=open(sys.argv[1],"a"); fcntl.flock(f, fcntl.LOCK_EX); time.sleep(3)' "$K/rules/.pattern-candidates.lock" 2>/dev/null &
LP=$!; sleep 1
assert_eq "pattern-library: a held lock skips with a printed reason" "pattern-library: lock busy, skipped" \
  "$(ARIA_PL_LOCK_WAIT=0.5 python3 "$PLY" "$K" maintain --now 2026-12-01 2>&1 || :)"
wait "$LP" 2>/dev/null || :
# --- review fixes (2.60.0 final review) -------------------------------------------------
cand cand-late 2026-11-20 >> "$CF"   # appended below the "## Archived candidates" footer, as a gate would
log prospect/2026-11-28-p4.md '[cand-late]   # template comment'
log prospect/2026-11-28-p5.md '[cand-late]'
pl promote "$K/logs/prospect/2026-11-28-p5.md" >/dev/null
assert_eq "pattern-library promote: an entry appended after the archive footer is still promoted (and a commented patterns_hit counts)" "1|0" \
  "$(hc "$K/rules/retrospect-patterns.md" cand-late)|$(hc "$CF" cand-late)"
touch -t 202001010000 "$CORE"
( for i in 1 2 3 4; do python3 "$PLY" "$K" core --if-stale >/dev/null 2>"$PL_T/core-err-$i" & done; wait )
assert_eq "pattern-library core: four concurrent rebuilds all succeed" "0" "$(cat "$PL_T"/core-err-* | grep -c Traceback || :)"
# --- 2.60.1: older entry shapes still yield a detection and a counter line -------------------
printf '## bold-shape\n\n**First identified:** 2026-11-01\n\n**Detection cues:** detect bold inline\n\n**Counter-discipline:**\ncounter bold next line\n\n## fires-shape\n\n**First identified:** 2026-11-01\n\n### When it fires\n\n- detect fires\n\n### Do instead\n\ncounter instead\n\n' >> "$K/rules/prospect-patterns.md"
log prospect/2026-11-30-q.md '[bold-shape, fires-shape]'
pl core --now 2026-12-01 >/dev/null
assert_eq "pattern-library core: bold-label fields are read" "Detect: detect bold inline|Counter: counter bold next line" \
  "$(grep -A3 '^## bold-shape$' "$CORE" | tail -2 | tr '\n' '|' | sed 's/|$//')"
assert_eq "pattern-library core: 'When it fires' / 'Do instead' are synonyms" "Detect: detect fires|Counter: counter instead" \
  "$(grep -A3 '^## fires-shape$' "$CORE" | tail -2 | tr '\n' '|' | sed 's/|$//')"
printf '## bold-in-section\n\n**First identified:** 2026-11-01\n\n### Detection cues\n\n- detect plain\n\n### Counter-discipline\n\n**Name the control first.** then more\n\n' >> "$K/rules/prospect-patterns.md"
log prospect/2026-11-30-r.md '[bold-in-section]'
pl core --now 2026-12-01 >/dev/null
assert_eq "pattern-library core: a bold sentence inside a section is its content, not a new label" "Counter: **Name the control first.** then more" \
  "$(grep -A3 '^## bold-in-section$' "$CORE" | tail -1)"
rm -rf "$PL_T"
