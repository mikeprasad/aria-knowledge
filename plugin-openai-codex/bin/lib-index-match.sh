#!/bin/sh
# lib-index-match.sh — shared tag-match helper for aria-knowledge
# Sourced by hook scripts and (indirectly via skill-driven Bash) by skills
# that surface knowledge-index matches. Refactored out of the inline matcher
# previously living in task-context-check.sh (v2.14.x → v2.15.0).
#
# Usage:
#   SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
#   . "$SCRIPT_DIR/config.sh"           # provides KT_KNOWLEDGE_FOLDER
#   . "$SCRIPT_DIR/lib-index-match.sh"  # provides kt_index_match
#
#   kt_index_match "fix stripe webhook timeout"
#   if [ "$KT_MATCH_COUNT" -gt 0 ]; then
#     # KT_MATCH_TAGS       — space-separated matched known-tag list
#     # KT_MATCH_COUNT      — integer, files matched (≤5, post-dedupe)
#     # KT_MATCH_FILES_TMP  — path to temp file; one "path — description" per line
#     do_something_with "$KT_MATCH_FILES_TMP"
#   fi
#   kt_match_cleanup
#
# Contract:
#   - Sets/resets KT_MATCH_TAGS, KT_MATCH_COUNT, KT_MATCH_FILES_TMP on entry.
#   - Returns 0 in all states; callers branch on KT_MATCH_COUNT.
#   - Sets KT_MATCH_STATUS on every path, so a caller can tell "nothing to
#     surface" from "could not look":
#       ok             KT_MATCH_COUNT > 0
#       nofire         nothing to surface: empty query, no tag matched, below
#                      the firing rule, or fired on tags that carry no files
#       error:<step>   could not answer — no-knowledge-folder, no-index,
#                      index-unreadable, mktemp, match-failed (every cache and
#                      uncached attempt failed, e.g. a step that died or an
#                      argument list too long for awk)
#     It starts as error:incomplete, so a path that forgets to set it reads as
#     an error, never as nofire. Callers that only read KT_MATCH_COUNT are
#     unaffected.
#   - Caller MUST invoke kt_match_cleanup to remove the temp file when done.
#   - Fires on ≥1 matched tag; a file is eligible with ≥2 matched tags, a matched
#     ticket-style tag, or a matched project tag (2.60.0); caps emission at
#     5 files ranked project-first (order below, at the sort). Changing these
#     is a deliberate cross-cutting policy change, not a per-caller knob.
#
# Inputs (environment):
#   KT_KNOWLEDGE_FOLDER  — absolute path to the knowledge root (required)
#   KT_PROJECTS_LIST     — optional `tag:path,tag:path`; its tags join the
#                          match vocabulary as PROJECT tags (config.sh sets it)
#   KT_PROJECTS_ENABLED  — project tags apply only when this is "true"; unset
#                          or any other value means no project tags
#   KT_STATE_DIR         — set by the caller's kt_state_resolve (lib-state-key.sh);
#                          the parsed-index cache lives there (kt_index_cache_path).
#                          Unresolved or no state directory: no cache, same answer.
#
# What this does NOT cover (caller's responsibility):
#   - Cooldowns / throttling — per-trigger policy, not shared mechanism.
#   - Output formatting — each caller formats matched paths its own way.
#   - Per-session dedup ledger (<state dir>/aria-active-{session_id}) — added in
#     checkpoint 2 across active-mode hooks.
#   - Active vs passive wording — caller branches on KT_ACTIVE_SURFACING.

# Task words for ranking key 3: lowercase, split on non-alphanumerics, drop
# tokens of length <= 2 and a fixed stopword list. One per line, first-seen
# order, deduped. Distinct from the tag-matching tokenizer in kt_index_match,
# which keeps hyphenated tokens whole and keeps short tokens.
kt_index_tokens() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -cs '[:alnum:]' '\n' \
    | awk 'BEGIN {
             n = split("the and for from into with this that are was were have has add fix new update about make use", s, " ")
             for (i = 1; i <= n; i++) stop[s[i]] = 1
           }
           length($0) > 2 && !($0 in stop) && !seen[$0]++'
}

# Path of the parsed-index cache for "$KT_KNOWLEDGE_FOLDER/index.md":
#   <state dir>/aria-surface-<cksum of the index PATH>.tsv
# The state dir is the caller's: it sources lib-state-key.sh and runs kt_state_resolve first.
# Returns 1 (prints nothing) when KT_KNOWLEDGE_FOLDER is unset, or when kt_state_path cannot name
# the file (no state directory, or the caller never resolved one) — kt_index_match then ranks
# without a cache: the same answer, slower.
kt_index_cache_path() {
  [ -z "$KT_KNOWLEDGE_FOLDER" ] && return 1
  _kt_pk=$(printf '%s' "$KT_KNOWLEDGE_FOLDER/index.md" | cksum) || return 1
  kt_state_path "aria-surface-${_kt_pk%% *}.tsv" 2>/dev/null
}

# One awk pass over index.md → the cache, on stdout. $1 index path, $2 the
# first line (format version + cksum of the index content). TAB-separated:
#   @tag    <tag>  <first>  <last>   vocabulary (`### ` under `## Tag Index`, index
#                                    order) and the line range of its group
#   @dir    <dir>  <first>  <last>   a `projects/<dir>/` prefix and its group's range
#   @alias  <alias>  <canonical>     from `[aliases: …]` in `## Known Tags`, first wins
#   @end                             end of the header
#   <carrier>  <path>  <pos>  <line> one row per (carrier, path), grouped: all tag
#       groups, then all dir groups. <carrier> is the tag, or the dir for a dir
#       group; <pos> is the path's first position across Tag Index + Other Tags;
#       <line> is the path's FIRST `path — description` line.
# Groups and ranges exist so a query reads the small header and then pulls only
# the groups it matched (sed), never the whole file: reading the whole cache in
# awk costs about as much as parsing the index.
# Project config is deliberately NOT in the cache — a dir group is a property of
# the paths, and which dirs are projects is decided per query — so a
# projects_list or projects_enabled change never serves a stale result.
# Aliases: `tag [aliases: a, b]` or `tag [aliases: a b]`; an alias containing a
# character the tokenizer splits on (e.g. a dot) can never match and is inert.
_kt_index_cache_build() {
  _KT_HEAD="$2" awk '
    function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
    function pathof(l,   i) { i = index(l, " — "); return i ? substr(l, 1, i - 1) : l }
    BEGIN { sec = ""; tag = ""; known = ""; nv = 0; nd = 0; nl = 0 }
    /^## / { sec = trim(substr($0, 4)); tag = ""; next }
    sec == "Known Tags" { known = known " " $0; next }
    /^### / {
      tag = ""
      if (sec == "Tag Index" || sec == "Other Tags") tag = tolower(trim(substr($0, 5)))
      # A tag holding a TAB or starting with @ can never be matched (tokens are
      # alnum and hyphen, aliases split on whitespace); drop it rather than let
      # it break or mimic a header row.
      if (index(tag, "\t") || substr(tag, 1, 1) == "@") tag = ""
      if (sec == "Tag Index" && tag != "" && !(tag in tn)) { tn[tag] = 0; vorder[++nv] = tag }
      next
    }
    /^- / && (sec == "Tag Index" || sec == "Other Tags") {
      line = substr($0, 3); p = pathof(line)
      if (!(p in pos)) { pos[p] = ++nl; desc[p] = line; k = p; gsub(/\t/, " ", k); key[p] = k }
      if (sec == "Tag Index" && tag != "" && !((tag SUBSEP p) in seen)) {
        seen[tag SUBSEP p] = 1; TG[tag, ++tn[tag]] = p
      }
      if (substr(p, 1, 9) == "projects/") {
        r = substr(p, 10); j = index(r, "/"); d = (j > 1) ? substr(r, 1, j - 1) : ""
        if (d != "" && !index(d, "\t") && !(("/" SUBSEP d SUBSEP p) in seen)) {
          seen["/" SUBSEP d SUBSEP p] = 1
          if (!(d in dn)) { dn[d] = 0; dorder[++nd] = d }
          DG[d, ++dn[d]] = p
        }
      }
      next
    }
    END {
      s = known; na = 0
      while ((i = index(s, "[aliases:")) > 0) {
        pre = substr(s, 1, i - 1); rest = substr(s, i + 9)
        j = index(rest, "]"); if (!j) break
        list = substr(rest, 1, j - 1); s = substr(rest, j + 1)
        n = split(pre, pw, /[ ,`*\t]+/); canon = ""
        for (k = n; k >= 1; k--) if (pw[k] != "") { canon = tolower(pw[k]); break }
        if (canon == "") continue
        m = split(list, al, /[ ,\t]+/)
        for (k = 1; k <= m; k++) { a = tolower(al[k]); if (a != "" && !(a in alias)) { alias[a] = canon; AL[++na] = a } }
      }
      print ENVIRON["_KT_HEAD"]
      at = 1 + nv + nd + na + 2
      for (i = 1; i <= nv; i++) {
        t = vorder[i]
        if (tn[t]) { printf "@tag\t%s\t%d\t%d\n", t, at, at + tn[t] - 1; at += tn[t] }
        else printf "@tag\t%s\t0\t0\n", t
      }
      for (i = 1; i <= nd; i++) { d = dorder[i]; printf "@dir\t%s\t%d\t%d\n", d, at, at + dn[d] - 1; at += dn[d] }
      for (i = 1; i <= na; i++) printf "@alias\t%s\t%s\n", AL[i], alias[AL[i]]
      print "@end"
      for (i = 1; i <= nv; i++) { t = vorder[i]; for (k = 1; k <= tn[t]; k++) { p = TG[t, k]; printf "%s\t%s\t%d\t%s\n", t, key[p], pos[p], desc[p] } }
      for (i = 1; i <= nd; i++) { d = dorder[i]; for (k = 1; k <= dn[d]; k++) { p = DG[d, k]; printf "%s\t%s\t%d\t%s\n", d, key[p], pos[p], desc[p] } }
    }
  ' "$1"
}

# Query step 1, reading the cache header on stdin (it stops at @end); uses
# _kt_head, _kt_words and _kt_plist from kt_index_match. Vocabulary = @tag rows
# ∪ projects_list tags; an alias token is replaced by its canonical tag before
# matching, unless the token is itself a tag. Prints exactly one of:
#   @stale    line 1 is not $_kt_head, or the header ends before @end
#   @nofire   the match does not fire (no tag matched; 2.60.0 — eligibility is the rank step's)
#   @fire, then the matched tags (vocabulary order) on one line, then a sed
#       script, ONE COMMAND PER LINE: the line ranges of the groups carrying
#       them (each matched tag's group, and for a matched project tag the group
#       of every listed path under `projects/<tag>/`), adjacent ranges merged,
#       ending `<last>q`. One per line because BSD sed reads a one-line script
#       in 2,048-byte chunks and fails ("command expected", no output) on any
#       command straddling a chunk boundary (measured); per line has no limit;
#       then a closing @endplan, so a plan cut off mid-output is detectable.
# Anything else (e.g. an awk that died) is treated by the caller as a failure.
_kt_index_cache_plan() {
  _KT_HEAD="$_kt_head" _KT_WORDS="$_kt_words" _KT_PROJECTS="$_kt_plist" awk '
    function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
    function flush() { if (ca) { script = script ca "," cb "p\n"; if (cb > last) last = cb }; ca = 0 }
    function rng(a, b) {
      if (a <= 0) return
      if (ca && a == cb + 1) { cb = b; return }
      flush(); ca = a; cb = b
    }
    BEGIN {
      FS = "\t"
      nw = split(ENVIRON["_KT_WORDS"], W, " ")
      npl = split(ENVIRON["_KT_PROJECTS"], PL, ",")
      for (i = 1; i <= npl; i++) {
        c = index(PL[i], ":"); if (!c) continue
        t = tolower(trim(substr(PL[i], 1, c - 1)))
        if (t != "" && !(t in isproj)) { isproj[t] = 1; porder[++npo] = t }
      }
      nv = 0; nd = 0
    }
    NR == 1 { if ($0 != ENVIRON["_KT_HEAD"]) { stale = 1; exit }; next }
    $1 == "@tag" { if (!($2 in hassec)) { hassec[$2] = 1; vorder[++nv] = $2; ta[$2] = $3; tb[$2] = $4 }; next }
    $1 == "@dir" { if (!($2 in da)) { da[$2] = $3; db[$2] = $4; dorder[++nd] = $2 }; next }
    $1 == "@alias" { if (!($2 in alias)) alias[$2] = $3; next }
    $1 == "@end" { done = 1; exit }
    END {
      if (stale || !done) { print "@stale"; exit }
      for (i = 1; i <= nw; i++) {
        w = W[i]; if (w == "") continue
        c = w
        if (!(c in hassec) && !(c in isproj) && (w in alias)) c = alias[w]
        if ((c in hassec) || (c in isproj)) matched[c] = 1
      }
      out = ""; nm = 0; npm = 0; script = ""; last = 0; ca = 0
      for (i = 1; i <= nv; i++) { t = vorder[i]; if (t in matched) { out = out " " t; nm++; if (t in isproj) npm++; rng(ta[t], tb[t]) } }
      for (i = 1; i <= npo; i++) { t = porder[i]; if ((t in matched) && !(t in hassec)) { out = out " " t; nm++; npm++ } }
      # 2.60.0 (spec A D2): fire on any matched tag; the rank step decides which FILES are eligible.
      if (nm < 1) { print "@nofire"; exit }
      # Dir groups in file order, so ranges stay ascending and can merge.
      for (i = 1; i <= nd; i++) { d = dorder[i]; if ((d in matched) && (d in isproj)) rng(da[d], db[d]) }
      flush()
      print "@fire"
      print substr(out, 2)
      printf "%s", script
      if (last) print last "q"
      print "@endplan"
    }
  '
}

# Query step 2, reading on stdin the cache's line 1 followed by the carrying
# rows step 1 selected; uses _kt_head, _kt_task and _kt_plist. Every row it
# receives belongs to a matched carrier, so the matched set is read from the
# rows themselves (a matched tag with no rows carries nothing). Prints the
# single line @stale when line 1 is not $_kt_head (the file was replaced after
# step 1 read it) or nothing arrived; otherwise one line per candidate:
#   C<TAB>k1<TAB>k2<TAB>k3<TAB>k4<TAB>k5<TAB>k6<TAB>path — description
# and a final @done, so a step that died is never mistaken for "no candidates".
_kt_index_cache_rank() {
  _KT_HEAD="$_kt_head" _KT_TASK="$_kt_task" _KT_PROJECTS="$_kt_plist" awk '
    function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
    BEGIN {
      FS = "\t"
      nt = split(ENVIRON["_KT_TASK"], T, " ")
      for (k = 1; k <= nt; k++) if (T[k] != "") TW[T[k]] = 1
      npl = split(ENVIRON["_KT_PROJECTS"], PL, ",")
      for (i = 1; i <= npl; i++) {
        c = index(PL[i], ":"); if (!c) continue
        t = tolower(trim(substr(PL[i], 1, c - 1))); if (t != "") isproj[t] = 1
      }
      # 2.60.0 (spec A D2): minimum co-occurring matched tags for a file to be eligible.
      minc = ENVIRON["KT_SURFACE_MIN_COOCCUR"]
      if (minc !~ /^[1-9][0-9]*$/) minc = 2
      minc += 0
    }
    NR == 1 { if ($0 != ENVIRON["_KT_HEAD"]) { stale = 1; exit }; next }
    {
      # A carrier never holds a TAB (the build drops such tags), so a TAB-joined
      # list of the carriers of each path is exact. Keeping it here makes the END
      # pass O(rows), not O(candidates x matched tags).
      t = $1; p = $2
      if (!((t SUBSEP p) in carries)) { carries[t SUBSEP p] = 1; cnt[t]++; pc[p] = pc[p] "\t" t }
      if (!(p in cpos)) {
        cpos[p] = $3; l = $0
        for (k = 1; k <= 3; k++) l = substr(l, index(l, "\t") + 1)
        cdesc[p] = l
      }
    }
    END {
      if (stale || NR == 0) { print "@stale"; exit }
      for (p in cpos) {
        k2 = split(substr(pc[p], 2), cs, "\t"); k1 = 0; k5 = 0
        for (i = 1; i <= k2; i++) {
          t = cs[i]; if (t in isproj) k1 = 1
          if (k5 == 0 || cnt[t] < k5) k5 = cnt[t]
        }
        if (!k2) continue
        # 2.60.0 (spec A D2): eligible only with a matched project tag, >= minc matched tags, or a
        # matched ticket-style tag (letters, hyphen, 3+ digits). One generic tag is not evidence.
        hasid = 0
        for (i = 1; i <= k2; i++) if (cs[i] ~ /^[a-z][a-z]+-[0-9][0-9][0-9]+$/) hasid = 1
        if (!k1 && k2 < minc && !hasid) continue
        # Key 3: distinct description tokens that are task words, by set lookup
        # (task words are deduped, so this equals counting the task words found).
        x = tolower(cdesc[p]); gsub(/[^a-z0-9]+/, " ", x)
        m = split(x, xs, " "); k3 = 0; pid++
        for (i = 1; i <= m; i++) { w = xs[i]; if ((w in TW) && seen3[w] != pid) { seen3[w] = pid; k3++ } }
        k4 = (index(p, "logs/") == 1) ? 0 : 1
        printf "C\t%d\t%d\t%d\t%d\t%d\t%d\t%s\n", k1, k2, k3, k4, k5, cpos[p], cdesc[p]
      }
      print "@done"
    }
  '
}

# Rebuild from a SNAPSHOT of index.md into $1, and set _kt_head to the cksum of
# the bytes actually parsed. Parsing the live file while it is being edited
# could label one version's content with another version's cksum; with the
# snapshot, one header always means one byte-identical cache (the build is
# deterministic), which is what makes the header check in each read sufficient.
_kt_index_cache_snapshot_build() {
  _kt_snap=$(mktemp "${TMPDIR:-/tmp}/aria-match-index.XXXXXX") || return 1
  _kt_brc=1
  if cp "$_kt_index" "$_kt_snap" 2>/dev/null; then
    _kt_ssum=$(cksum < "$_kt_snap" 2>/dev/null)
    if [ -n "$_kt_ssum" ]; then
      _kt_head="aria-surface-cache 2 $_kt_ssum"
      _kt_index_cache_build "$_kt_snap" "$_kt_head" > "$1" 2>/dev/null && _kt_brc=0
    fi
  fi
  rm -f "$_kt_snap" 2>/dev/null
  return $_kt_brc
}

# Row selection for the answer step: print line 1 of cache file $2, then the
# line ranges listed in script file $1 (`1p`, then `a,bp` lines, ascending and
# non-overlapping, then `Nq` — what the plan emits). Two implementations of
# this one small step: sed for the cache path (fast), awk for the uncached
# fallback (one pass, so a sed fault cannot take the fallback down too).
# Everything else — parse, aliases, match, rank — has one implementation.
_kt_index_cache_select_sed() { sed -n -f "$1" "$2"; }
_kt_index_cache_select_awk() {
  awk -F '[,p]' '
    NR == FNR { if ($0 ~ /^[0-9]+,[0-9]+p$/) { n++; A[n] = $1 + 0; B[n] = $2 + 0 }; next }
    FNR == 1 { print; r = 1; next }
    { while (r <= n && FNR > B[r]) r++; if (r > n) exit; if (FNR >= A[r]) print }
  ' "$1" "$2"
}

# Answer from cache file $1 into $_kt_raw, selecting rows with function $2
# (one of the two above). Returns 0 when answered (the raw file is empty when
# the match does not fire), 2 on ANY failure: a stale, foreign, short or
# mid-query-swapped cache, a plan cut short, or a step that died. The file is
# opened twice — the plan reads the header, the selector pulls the row groups —
# and EACH read checks line 1 against $_kt_head, so both reads provably came
# from the same cache version.
_kt_index_cache_answer() {
  : > "$_kt_raw"
  _kt_plan=$(_kt_index_cache_plan < "$1" 2>/dev/null)
  [ $? -eq 0 ] || return 2
  case "$_kt_plan" in
    @nofire) return 0 ;;
    "@fire$_kt_nl"*"$_kt_nl@endplan") ;;
    *) return 2 ;;
  esac
  _kt_plan=${_kt_plan#*"$_kt_nl"}
  _kt_plan=${_kt_plan%"$_kt_nl@endplan"}
  _kt_mtags=${_kt_plan%%"$_kt_nl"*}
  _kt_sed=""
  case "$_kt_plan" in *"$_kt_nl"*) _kt_sed=${_kt_plan#*"$_kt_nl"} ;; esac
  _kt_rows=""
  if [ -n "$_kt_sed" ]; then
    # The script goes in a file: no argument-length limit at any match size.
    _kt_sedf=$(mktemp "${TMPDIR:-/tmp}/aria-match-sed.XXXXXX") || return 2
    printf '1p\n%s\n' "$_kt_sed" > "$_kt_sedf"
    "$2" "$_kt_sedf" "$1" > "$_kt_raw" 2>/dev/null
    _kt_selrc=$?
    rm -f "$_kt_sedf" 2>/dev/null
    [ "$_kt_selrc" -eq 0 ] || return 2
    _kt_rows=$(_kt_index_cache_rank < "$_kt_raw" 2>/dev/null)
    case "$_kt_rows" in
      @done) _kt_rows="" ;;
      *"$_kt_nl@done") _kt_rows=${_kt_rows%"$_kt_nl@done"} ;;
      *) return 2 ;;
    esac
  fi
  {
    printf 'T\t%s\n' "$_kt_mtags"
    [ -n "$_kt_rows" ] && printf '%s\n' "$_kt_rows"
  } > "$_kt_raw"
  return 0
}

kt_index_match() {
  KT_MATCH_TAGS=""
  KT_MATCH_COUNT=0
  KT_MATCH_FILES_TMP=""
  KT_MATCH_STATUS="error:incomplete"

  _kt_query="$1"
  if [ -z "$_kt_query" ]; then KT_MATCH_STATUS="nofire"; return 0; fi
  if [ -z "$KT_KNOWLEDGE_FOLDER" ]; then KT_MATCH_STATUS="error:no-knowledge-folder"; return 0; fi

  _kt_index="$KT_KNOWLEDGE_FOLDER/index.md"
  if [ ! -f "$_kt_index" ]; then KT_MATCH_STATUS="error:no-index"; return 0; fi

  # Tokenize: lowercase, then emit TWO kinds of tokens, deduped together:
  #   1. hyphen-preserving whole tokens — so a multi-word directory/tag name
  #      like `web-app` survives as ONE token and can match its exact
  #      `### web-app` known tag (otherwise the hyphen is destroyed and only
  #      the broad parent token `web` matches → wrong files surface).
  #   2. fully-split alnum words — preserves the original single-word matching
  #      (`web`, `app`) for backward compatibility.
  # Both passes feed one deduped set; the matcher still does exact word==tag.
  _kt_lower=$(printf '%s' "$_kt_query" | tr '[:upper:]' '[:lower:]')
  _kt_whole=$(printf '%s' "$_kt_lower" | tr -cs '[:alnum:]-' ' ' | tr ' ' '\n')
  _kt_split=$(printf '%s' "$_kt_lower" | tr -cs '[:alnum:]' ' ' | tr ' ' '\n')
  _kt_words=$(printf '%s\n%s\n' "$_kt_whole" "$_kt_split" | grep -v '^-*$' | sort -u | tr '\n' ' ')
  if [ -z "$_kt_words" ]; then KT_MATCH_STATUS="nofire"; return 0; fi
  _kt_task=$(kt_index_tokens "$_kt_query" | tr '\n' ' ')

  # Project tags exist only when projects are enabled; unset counts as off,
  # matching the other project features (config.sh defaults it to false).
  _kt_plist=""
  [ "$KT_PROJECTS_ENABLED" = "true" ] && _kt_plist="$KT_PROJECTS_LIST"

  _kt_tab=$(printf '\t')
  _kt_raw=$(mktemp "${TMPDIR:-/tmp}/aria-match-raw.XXXXXX") || { KT_MATCH_STATUS="error:mktemp"; return 0; }

  # Parse cache (D1a). The key is the cksum of index.md's CONTENT, stored in
  # the cache's first line; any change to the index rebuilds it. A stale,
  # foreign, unreadable or mid-query-swapped cache is never used for an answer
  # (see _kt_index_cache_answer). When no cache attempt can answer — the cache
  # cannot be (re)written, or any step fails — the answer comes from an
  # uncached private build through the same plan and rank: same answer, slower.
  _kt_sum=$(cksum < "$_kt_index" 2>/dev/null)
  if [ -z "$_kt_sum" ]; then rm -f "$_kt_raw" 2>/dev/null; KT_MATCH_STATUS="error:index-unreadable"; return 0; fi
  _kt_head="aria-surface-cache 2 $_kt_sum"
  _kt_nl='
'
  _kt_arc=2
  _kt_cache=$(kt_index_cache_path 2>/dev/null) || _kt_cache=""
  # Something at the name that is not a regular file is no cache: a FIFO would block the read,
  # and `mv -f` onto a directory moves the temp INTO it. In the private state dir only our own
  # mistake can put one there; rank uncached rather than touch it.
  if [ -n "$_kt_cache" ] && [ -e "$_kt_cache" ] && [ ! -f "$_kt_cache" ]; then _kt_cache=""; fi
  if [ -n "$_kt_cache" ] && [ -f "$_kt_cache" ] && [ -O "$_kt_cache" ] 2>/dev/null; then
    _kt_index_cache_answer "$_kt_cache" _kt_index_cache_select_sed; _kt_arc=$?
  fi
  if [ "$_kt_arc" -ne 0 ] && [ -n "$_kt_cache" ]; then
    # Temp file in the cache's own dir, then mv: a reader never sees half a cache.
    _kt_tmpc=$(mktemp "${_kt_cache%/*}/.aria-surface.XXXXXX" 2>/dev/null) || _kt_tmpc=""
    if [ -n "$_kt_tmpc" ]; then
      if _kt_index_cache_snapshot_build "$_kt_tmpc" && mv -f "$_kt_tmpc" "$_kt_cache" 2>/dev/null; then
        _kt_index_cache_answer "$_kt_cache" _kt_index_cache_select_sed; _kt_arc=$?
      else
        rm -f "$_kt_tmpc" 2>/dev/null
      fi
    fi
  fi
  if [ "$_kt_arc" -ne 0 ]; then
    # Uncached fallback: a private copy built by the same build step, answered by
    # the same plan and rank steps; only row selection differs (awk, not sed).
    _kt_once=$(mktemp "${TMPDIR:-/tmp}/aria-match-cache.XXXXXX") || { rm -f "$_kt_raw" 2>/dev/null; KT_MATCH_STATUS="error:mktemp"; return 0; }
    if _kt_index_cache_snapshot_build "$_kt_once"; then
      _kt_index_cache_answer "$_kt_once" _kt_index_cache_select_awk; _kt_arc=$?
    fi
    rm -f "$_kt_once" 2>/dev/null
    if [ "$_kt_arc" -ne 0 ]; then
      # Every attempt failed: that is "could not look", never "no match".
      rm -f "$_kt_raw" 2>/dev/null
      KT_MATCH_STATUS="error:match-failed"
      return 0
    fi
  fi

  _kt_tags_line=$(grep "^T${_kt_tab}" "$_kt_raw" 2>/dev/null | head -1)
  if [ -z "$_kt_tags_line" ]; then
    # Answered, and the plan said @nofire (the raw file is empty).
    rm -f "$_kt_raw" 2>/dev/null
    KT_MATCH_STATUS="nofire"
    return 0
  fi

  _kt_files=$(mktemp "${TMPDIR:-/tmp}/aria-match-files.XXXXXX") || { rm -f "$_kt_raw"; KT_MATCH_STATUS="error:mktemp"; return 0; }
  # Order (D2): 1 carries a matched project tag · 2 more matched tags ·
  # 3 more task-word overlap (path or description) · 4 authored before logs/ ·
  # 5 rarest matched tag carried (fewest files) · 6 index order. Cap 5.
  grep "^C${_kt_tab}" "$_kt_raw" \
    | sort -t "$_kt_tab" -k2,2nr -k3,3nr -k4,4nr -k5,5nr -k6,6n -k7,7n \
    | head -5 | cut -f8- > "$_kt_files"
  rm -f "$_kt_raw" 2>/dev/null

  if [ ! -s "$_kt_files" ]; then
    # Fired on tags that carry no files: nothing to surface.
    rm -f "$_kt_files" 2>/dev/null
    KT_MATCH_STATUS="nofire"
    return 0
  fi

  KT_MATCH_COUNT=$(wc -l < "$_kt_files" | tr -d ' ')
  KT_MATCH_TAGS=$(printf '%s' "$_kt_tags_line" | cut -f2-)
  KT_MATCH_FILES_TMP="$_kt_files"
  KT_MATCH_STATUS="ok"
  return 0
}

# Release the temp file allocated by kt_index_match. Idempotent.
kt_match_cleanup() {
  if [ -n "$KT_MATCH_FILES_TMP" ] && [ -f "$KT_MATCH_FILES_TMP" ]; then
    rm -f "$KT_MATCH_FILES_TMP" 2>/dev/null
  fi
  KT_MATCH_FILES_TMP=""
}

# Filter currently-matched files against a session ledger: drop any line whose
# path-part (text before " — ") appears in the ledger file. Updates the temp
# file in place and refreshes KT_MATCH_COUNT. No-op if ledger missing/empty
# or no current matches. Used by active-mode hooks to avoid re-surfacing the
# same file twice across triggers within one session.
kt_match_filter_ledger() {
  _kt_ledger="$1"
  [ -z "$_kt_ledger" ] && return 0
  [ ! -f "$_kt_ledger" ] && return 0
  # A link, a non-regular file or a file this user does not own at the ledger's name is not ours
  # (final fix wave F7): never read it, never write through it. The ledger lives in the private
  # state dir (lib-state-key.sh), where only our own mistake can put one there; kept as a second
  # guard (spec D2).
  [ -L "$_kt_ledger" ] && return 0
  [ ! -O "$_kt_ledger" ] && return 0
  [ ! -s "$_kt_ledger" ] && return 0
  [ -z "$KT_MATCH_FILES_TMP" ] && return 0
  [ ! -f "$KT_MATCH_FILES_TMP" ] && return 0

  _kt_filtered=$(mktemp /tmp/aria-match-filtered.XXXXXX) || return 0
  # awk: build a set of ledger paths, then emit only current-match lines whose
  # path-before-em-dash is not in the set. Ledger entries are bare paths
  # (one per line); current-match lines are "path — description".
  awk -F ' — ' '
    NR==FNR { seen[$0]=1; next }
    !($1 in seen) { print }
  ' "$_kt_ledger" "$KT_MATCH_FILES_TMP" > "$_kt_filtered"

  if [ -s "$_kt_filtered" ]; then
    mv "$_kt_filtered" "$KT_MATCH_FILES_TMP"
    KT_MATCH_COUNT=$(wc -l < "$KT_MATCH_FILES_TMP" | tr -d ' ')
  else
    rm -f "$_kt_filtered" 2>/dev/null
    rm -f "$KT_MATCH_FILES_TMP" 2>/dev/null
    KT_MATCH_FILES_TMP=""
    KT_MATCH_COUNT=0
  fi
}

# --- safe create (spec §5) -----------------------------------------------------
# kt_create_new NAME — make NAME a new, empty regular file of ours (status 0), or fail (status 1)
# because something already exists there in any form, mktemp failed, or `link` is missing or
# failed. A temp file is made in NAME's directory and hard-linked to NAME with the POSIX `link`
# utility (link(2)), which fails on ANY existing name — file, directory, symlink (dangling or
# not), FIFO — and never opens or follows it. Not `ln`: given a symlink to a directory, `ln`
# creates the file INSIDE that directory. Not `set -C`: noclobber opens an existing FIFO without
# O_EXCL and blocks. The temp is removed either way; one left by a killed run is swept after 24 h
# (session-start-check.sh; Antigravity's housekeeping).
# kt_is_ours NAME — true iff NAME is not a link, is a regular file, and is owned by the caller.
# Every writer of a predictable name: compute the content, then
#   [ -e "$N" ] || [ -L "$N" ] || kt_create_new "$N" || :
#   kt_is_ours "$N" || return 0
#   <append to "$N">        (the very next line: no command in between)
# The existence test keeps steady state fork-free; a name planted after it only makes `link`
# fail. Bound: once created the file is ours, and in a sticky (/tmp) or private directory no
# other user can replace it before the append; in a non-sticky world-writable directory nothing
# at this layer helps. Identical in lib-prompt-surface.sh, lib-index-match.sh and
# lib-tracked-artifacts.sh (11 copies), pinned by tests/repros/safe-create-census.sh CC1.
kt_create_new() {
  if [ -e "$1" ] || [ -L "$1" ]; then return 1; fi
  case $1 in */*) _kt_cn_d=${1%/*}; [ -n "$_kt_cn_d" ] || _kt_cn_d=/ ;; *) _kt_cn_d=. ;; esac
  _kt_cn_t=$(mktemp "$_kt_cn_d/.aria-new.XXXXXX" 2>/dev/null) || return 1
  _kt_cn_rc=0; link "$_kt_cn_t" "$1" 2>/dev/null || _kt_cn_rc=1
  rm -f "$_kt_cn_t" 2>/dev/null
  return $_kt_cn_rc
}
kt_is_ours() { [ ! -L "$1" ] && [ -f "$1" ] && [ -O "$1" ]; }

# Append currently-matched paths (before " — ") to the session ledger. Used by
# active-mode hooks after a successful surfacing, so subsequent triggers in the
# same session can dedup against it.
kt_match_record_ledger() {
  _kt_ledger="$1"
  [ -z "$_kt_ledger" ] && return 0
  [ -z "$KT_MATCH_FILES_TMP" ] && return 0
  [ ! -f "$KT_MATCH_FILES_TMP" ] && return 0
  # The ledger (in the private state dir) is created only by kt_create_new, and appended to only
  # when it is a regular file of ours that is not a link (final fix wave residual, spec §5; kept as
  # a second guard, spec D2).
  [ -e "$_kt_ledger" ] || [ -L "$_kt_ledger" ] || kt_create_new "$_kt_ledger" || :
  kt_is_ours "$_kt_ledger" || return 0
  awk -F ' — ' '{print $1}' "$KT_MATCH_FILES_TMP" >> "$_kt_ledger" 2>/dev/null
}
