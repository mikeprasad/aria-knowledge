# test-check-gate-logs.sh — 2.60.0 spec B D5: scripts/check-gate-logs.py reports gate-log schema
# issues, change-reason counts and preflight verdicts. Report-only: never edits, always exits 0.
# Sourced by run.sh (assert_eq from helpers.sh). Fixtures are built inline below.
CGL="$(cd "$(dirname "$0")/../scripts" && pwd)/check-gate-logs.py"
CGL_T="${TMPDIR:-/tmp}/aria-cgl-$$"; rm -rf "$CGL_T"
mk() { mkdir -p "$(dirname "$1")"; cat > "$1"; }
P_OK='---
type: prospect
date: 2026-12-05
aria_version: 2.60.0
sourcing_pass:
  candidates: 3
  upgraded_validated: 1
  upgraded_falsified: 1
  no_movement: 1
  no_movement_capability: 0
  no_movement_structural: 1
overall_verdict: PROCEED-WITH-CHANGES
changes: [falsified-premise, weak-check]
---
body'
# --- clean folder: zero issues of every kind --------------------------------------------
C="$CGL_T/clean"
printf '%s\n' "$P_OK" | mk "$C/logs/prospect/2026-12-05-file-a.md"
mk "$C/logs/retrospect/2026-12-05-range-a.md" <<'X'
---
type: retrospect
aria_version: 2.60.0
sourcing_pass:
  bundle_marker:
    candidates: 2
    upgraded_verified: 2
    upgraded_not_in_bundle: 0
    no_movement: 0
    no_movement_capability: 0
    no_movement_structural: 0
overall_outcome: closed
---
X
mk "$C/logs/preflight/2026-12-05-a.md" <<'X'
---
type: preflight
date: 2026-12-05
scope: session
target: a claim
model: m
effort: high
aria_version: 2.60.0
checks: {P1: PASS, P2: FAIL, P3: PASS, P4: PASS, P5: SKIPPED, P6: PASS}
verdict: READY-WITH-LIMITS
limits: P2 consumer census not run on the mobile client
patterns_hit: []
tags: [preflight, session]
---
X
cgl() { python3 "$CGL" "$1" 2>/dev/null; }
kind() { printf '%s\n' "$1" | awk -v k="$2" '$1=="GATE_LOG_ISSUE" && $2==k {print $3; f=1} END {if (!f) print "absent"}'; }
RC_C=0; OUT_C=$(cgl "$C") || RC_C=$?
assert_eq "check-gate-logs: exits 0" 0 "$RC_C"
for k in inline-sourcing split-sum outcome-sum missing-changes unknown-change-code verdict-changes-mismatch preflight-field preflight-verdict-rule; do
  assert_eq "check-gate-logs: clean folder reports $k = 0" 0 "$(kind "$OUT_C" "$k")"
done
assert_eq "check-gate-logs: PROSPECT_CHANGES counts codes" "1|1" \
  "$(printf '%s\n' "$OUT_C" | awk '$1=="PROSPECT_CHANGES" && $2=="falsified-premise" {a=$3} $1=="PROSPECT_CHANGES" && $2=="weak-check" {b=$3} END {print a "|" b}')"
assert_eq "check-gate-logs: PREFLIGHT_VERDICT counts the token" 1 \
  "$(printf '%s\n' "$OUT_C" | awk '$1=="PREFLIGHT_VERDICT" && $2=="READY-WITH-LIMITS" {print $3}')"
# --- one violation per kind ------------------------------------------------------------
V="$CGL_T/viol"
printf '%s\n' "$P_OK" | sed 's/^changes: .*$/changes: []/; s/PROCEED-WITH-CHANGES/PROCEED/' | mk "$V/logs/prospect/2026-12-05-file-ok-proceed.md"
printf '%s\n' "$P_OK" | sed '/^sourcing_pass:/,/no_movement_structural/d' | sed 's/^overall_verdict/sourcing_pass: { candidates: 1, upgraded_validated: 1, upgraded_falsified: 0, no_movement: 0 }\noverall_verdict/' | mk "$V/logs/prospect/2026-12-05-file-inline.md"
printf '%s\n' "$P_OK" | sed 's/no_movement_structural: 1/no_movement_structural: 0/' | mk "$V/logs/prospect/2026-12-05-file-split.md"
printf '%s\n' "$P_OK" | sed 's/candidates: 3/candidates: 5/' | mk "$V/logs/prospect/2026-12-05-file-sum.md"
printf '%s\n' "$P_OK" | sed '/^changes:/d' | mk "$V/logs/prospect/2026-12-05-file-nochanges.md"
printf '%s\n' "$P_OK" | sed 's/weak-check/vibes/' | mk "$V/logs/prospect/2026-12-05-file-badcode.md"
printf '%s\n' "$P_OK" | sed 's/^changes: .*$/changes: []/' | mk "$V/logs/prospect/2026-12-05-file-mismatch.md"
mk "$V/logs/preflight/2026-12-05-field.md" <<'X'
---
type: preflight
aria_version: 2.60.0
verdict: READY
checks: {P1: PASS, P2: PASS, P3: PASS, P4: PASS, P5: PASS, P6: PASS}
---
X
mk "$V/logs/preflight/2026-12-05-rule.md" <<'X'
---
type: preflight
date: 2026-12-05
scope: session
target: a claim
model: m
effort: high
aria_version: 2.60.0
checks: {P1: PASS, P2: PASS, P3: INVALID, P4: PASS, P5: PASS, P6: PASS}
verdict: READY
limits:
patterns_hit: []
tags: [preflight]
---
X
printf -- '---\ntype: preflight\nverdict: READY (bounded)\n---\n' | mk "$V/logs/preflight/2026-09-01-legacy.md"
# legacy: no aria_version, no changes, sum broken -> only the info count, never a per-kind issue
printf '%s\n' "$P_OK" | sed '/^aria_version/d; /^changes:/d; s/candidates: 3/candidates: 9/' | mk "$V/logs/prospect/2026-10-01-file-legacy.md"
# a Cowork log: aria_version unrecorded is NEW-schema (field present) and is checked
printf '%s\n' "$P_OK" | sed 's/^aria_version: .*/aria_version: unrecorded/; s/weak-check/vibes/' | mk "$V/logs/prospect/2026-12-05-file-cowork.md"
OUT_V=$(cgl "$V") || :
assert_eq "check-gate-logs: inline sourcing flagged" 1 "$(kind "$OUT_V" inline-sourcing)"
assert_eq "check-gate-logs: split that does not sum flagged" 1 "$(kind "$OUT_V" split-sum)"
assert_eq "check-gate-logs: outcomes that do not sum to candidates flagged (new schema only)" 1 "$(kind "$OUT_V" outcome-sum)"
assert_eq "check-gate-logs: missing changes flagged" 1 "$(kind "$OUT_V" missing-changes)"
assert_eq "check-gate-logs: unknown codes flagged, incl. the Cowork log" 2 "$(kind "$OUT_V" unknown-change-code)"
assert_eq "check-gate-logs: PROCEED-WITH-CHANGES with no codes flagged" 1 "$(kind "$OUT_V" verdict-changes-mismatch)"
assert_eq "check-gate-logs: preflight missing fields flagged" 1 "$(kind "$OUT_V" preflight-field)"
assert_eq "check-gate-logs: INVALID with READY flagged" 1 "$(kind "$OUT_V" preflight-verdict-rule)"
assert_eq "check-gate-logs: legacy log counted only as info" 1 \
  "$(printf '%s\n' "$OUT_V" | awk '$1=="GATE_LOG_INFO" && $2=="legacy-sum-mismatch" {print $3}')"
assert_eq "check-gate-logs: a free-text verdict is bucketed, so lines stay <token> <count>" 1 \
  "$(printf '%s\n' "$OUT_V" | awk '$1=="PREFLIGHT_VERDICT" && $2=="unclassified" {print $3}')"
assert_eq "check-gate-logs: never edits a log" "$(cksum < "$V/logs/prospect/2026-12-05-file-sum.md")" \
  "$(python3 "$CGL" "$V" >/dev/null 2>&1; cksum < "$V/logs/prospect/2026-12-05-file-sum.md")"
# --- review fixes: comments, block lists, empty limits ------------------------------------
W="$CGL_T/review"
printf '%s\n' "$P_OK" | sed 's/^changes: .*$/changes: [falsified-premise]   # [] for PROCEED/' | mk "$W/logs/prospect/2026-12-05-file-comment.md"
printf '%s\n' "$P_OK" | sed 's/^changes: .*$/changes:\n  - weak-check\n  - scope/' | mk "$W/logs/prospect/2026-12-05-file-block.md"
mkdir -p "$W/logs/preflight"; for e in '' '""' '[]' 'none'; do
  printf -- '---\ntype: preflight\ndate: 2026-12-05\nscope: s\ntarget: t\nmodel: m\neffort: high\naria_version: 2.60.0\nchecks: {P1: FAIL, P2: PASS, P3: PASS, P4: PASS, P5: PASS, P6: PASS}\nverdict: READY-WITH-LIMITS\nlimits: %s\npatterns_hit: []\ntags: [preflight]\n---\n' "$e" > "$W/logs/preflight/2026-12-05-empty-$(printf %s "$e" | cksum | cut -c1-6).md"
done
OUT_W=$(cgl "$W") || :
assert_eq "check-gate-logs: a trailing comment and a block list are read as codes (no mismatch)" "0|0" \
  "$(kind "$OUT_W" verdict-changes-mismatch)|$(kind "$OUT_W" missing-changes)"
assert_eq "check-gate-logs: block-list codes are counted" "1|1" \
  "$(printf '%s\n' "$OUT_W" | awk '$1=="PROSPECT_CHANGES" && $2=="weak-check" {a=$3} $1=="PROSPECT_CHANGES" && $2=="scope" {b=$3} END {print a "|" b}')"
assert_eq "check-gate-logs: READY-WITH-LIMITS with empty limits is flagged (4 spellings)" 4 "$(kind "$OUT_W" preflight-verdict-rule)"
rm -rf "$CGL_T"
