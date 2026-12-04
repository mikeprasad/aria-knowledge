#!/bin/sh
# surfacing-eligibility.sh — 2.60.0 spec A D2: a file is named only when it carries 2 or more of
# the matched tags (KT_SURFACE_MIN_COOCCUR, default 2), a matched ticket-style tag
# (^[a-z]{2,}-[0-9]{3,}$), or a matched configured project (the 2.58.0 rule, kept — A2).
#
# Every arm except the one labelled GUARD was seen RED against the 2.59.2 lib, which fired on
# 2 matched tags anywhere in the query and named every file carrying any of them.
# Run under sh or bash only (zsh word-splitting reads 0 matches).
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LIB="${SURFACING_LIB:-$REPO_ROOT/plugin-claude-code/scripts/lib-index-match.sh}"
PASS=0
FAIL=0
ok()  { printf "PASS  %s\n" "$1"; PASS=$((PASS + 1)); }
bad() { printf "FAIL  %s — %s\n" "$1" "$2"; FAIL=$((FAIL + 1)); }
SCRATCH=$(mktemp -d "${TMPDIR:-/tmp}/aria-eligibility-test.XXXXXX") || exit 1
trap 'rm -rf "$SCRATCH"' EXIT
mkdir -p "$SCRATCH/tmp" "$SCRATCH/home" "$SCRATCH/cache" "$SCRATCH/kf"
TMPDIR="$SCRATCH/tmp"; export TMPDIR
HOME="$SCRATCH/home"; export HOME
unset XDG_RUNTIME_DIR
KT_STATE_BASE="$SCRATCH/cache"; export KT_STATE_BASE
# shellcheck disable=SC1090
. "$REPO_ROOT/plugin-claude-code/scripts/lib-state-key.sh"
kt_state_resolve

KF="$SCRATCH/kf"
cat > "$KF/index.md" <<'IDX'
# Knowledge Index

## Projects

### proj1 — Project One
Relevant tags: proj1

## Known Tags

alpha, beta, gamma, dev-1234, rule-22, proj1

## Tag Index

### alpha
- references/a-one.md — alpha only
- references/a-two.md — alpha and beta
- projects/proj1/e.md — project plus alpha

### beta
- references/a-two.md — alpha and beta

### gamma
- references/g.md — gamma only

### dev-1234
- references/b.md — a ticket note

### rule-22
- references/c.md — a rule note

### proj1
- projects/proj1/d.md — project file
- projects/proj1/e.md — project plus alpha
IDX
KT_KNOWLEDGE_FOLDER="$KF"; export KT_KNOWLEDGE_FOLDER
KT_PROJECTS_LIST="proj1:proj1"; export KT_PROJECTS_LIST
KT_PROJECTS_ENABLED=true; export KT_PROJECTS_ENABLED
unset KT_SURFACE_MIN_COOCCUR

# shellcheck disable=SC1090
. "$LIB"

ranked() {
  if [ -n "$KT_MATCH_FILES_TMP" ] && [ -f "$KT_MATCH_FILES_TMP" ]; then
    awk -F ' — ' '{print $1}' "$KT_MATCH_FILES_TMP" | tr '\n' ' ' | sed 's/ $//'
  fi
}
arm() { # NAME QUERY EXPECTED-PATHS
  kt_index_match "$2"; got=$(ranked)
  if [ "$got" = "$3" ]; then ok "$1"; else bad "$1" "expected [$3] got [$got]"; fi
}

arm "two tags on different files name nothing" "alpha gamma" ""
arm "a file carrying both matched tags is named alone" "alpha beta" "references/a-two.md"
arm "a ticket tag alone makes its file eligible" "dev-1234" "references/b.md"
arm "a ticket tag beside a stray tag names only the ticket file" "dev-1234 gamma" "references/b.md"
arm "rule-22 is not a ticket tag (needs 3+ digits)" "rule-22 gamma" ""
arm "GUARD: a lone project tag still names its files (2.58.0)" "proj1" "projects/proj1/e.md projects/proj1/d.md"
arm "project plus a second tag ranks that file first; alpha-only files are out" "proj1 alpha" \
  "projects/proj1/e.md projects/proj1/d.md"
KT_SURFACE_MIN_COOCCUR=3; export KT_SURFACE_MIN_COOCCUR
arm "KT_SURFACE_MIN_COOCCUR=3 excludes a two-tag file" "alpha beta" ""
KT_SURFACE_MIN_COOCCUR=x; export KT_SURFACE_MIN_COOCCUR
arm "a non-integer KT_SURFACE_MIN_COOCCUR falls back to 2" "alpha beta" "references/a-two.md"
unset KT_SURFACE_MIN_COOCCUR

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
