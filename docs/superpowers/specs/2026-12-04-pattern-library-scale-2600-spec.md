# 2.60.0 spec C — the pattern libraries stay usable as they grow

**Status:** spec, `/prospect` 2026-12-04 = PROCEED-WITH-CHANGES; amendments C1–C3 applied (log: `knowledge/logs/prospect/2026-12-04-file-aria-2600-pattern-library-scale-spec.md`). **Target:** canonical 2.60.0 (with specs A and B). **Base:** `origin/main` `633e2ce` (v2.59.2 + docs).

**Source.** `docs/value-analysis.md` (2026-12-04) finding #4, plus measurements taken while writing this spec on the author's knowledge folder (2026-12-04):

| Measurement | Result |
|---|---|
| Canonical libraries (`rules/*-patterns.md`) | 962 entries; `retrospect-patterns.md` 1.9 MB, `prospect-patterns.md` 1.3 MB; median entry 2,933 B |
| Entries cited by any gate log | 190 never, 227 once, 124 twice, 421 three or more times |
| New entries per month (`First identified`) | Aug 168 · Sep 329 · Oct 104 · Nov 64 |
| Gate logs stating a library could not be loaded whole | 22 since September (15 in November) |
| Share of all 8,023 pattern hits carried by the top 100 / 200 names | 52% / 66% |
| Recall of the pattern a gate actually cited, retrieving from the plan's goal text (484 logs, 1,123 citations, Oct–Nov) | heading keyword match 13% (68 candidate headings median); ranked index over name + detection cues 8% at top 25 |
| Names cited exactly once | 864, of which 227 are canonical entries; the other 637 never entered a canonical library |

Conclusions:

1. `/prospect` and `/retrospect` Step 2 say "Read the canonical pattern library", which has been impossible for months; each run improvises a keyword search and states its own bound.
2. A search index does **not** fix this: from a plan's text neither method finds the patterns gates actually cite. Gates cite the heavily used core by familiarity, and the top 100 names carry half of all use.
3. 43% of the library is cited at most once. New entries are written on first sighting, so one-offs accumulate.

## Decisions only the human can make

| # | Question | Answer | When |
|---|---|---|---|
| H1 | Build this | Yes — "all SPPPE except 4" | 2026-12-04 |
| H2 | Release | Full release when ready | 2026-12-04 |
| H3 | Move existing low-use entries out of the library | Not in this release — report only (a plugin release does not bulk-rearrange a user's knowledge folder) | 2026-12-04 (agent decision under H1; reversible) |

## Agent decisions (ratify at `/prospect`)

- [DECISION] D1 — **one script owns the libraries' maintenance:** `scripts/pattern-library.py` (Python 3, stdlib only, read-mostly). Subcommands:
  - `core [--if-stale]` — writes `<knowledge_folder>/rules/pattern-core.md`: the canonical entries most cited by gate logs dated in the last 90 days, highest first, each as `## <name>` + `Cited: <n> in 90 days` + the first line of its Detection cues + the first line of its Counter-discipline, until the file would exceed 40,000 bytes (C1: measured — 24,000 B fits 58 entries and a backtest core of that size predicted 37% of the next month's canonical citations; the top 100 predicted 51%. The cap is a script default, not a config key). A generated-file header names the script, the window and the date. `--if-stale` does nothing when the file exists and is under 7 days old.
  - **Lock (C3):** `promote` and `maintain` take an exclusive `fcntl` lock on the candidates file and re-read the candidates file and the destination library under it; a lock not acquired within 5 s skips with a printed reason (the next gate retries). Temp-and-rename alone prevents a torn file, not a lost update between two gate sessions.
  - `promote <log-path>` — for each name in that log's `patterns_hit` that is a candidate (D2) and is also cited by at least one *other* gate log, moves its entry from the candidates file to the library named in its `destination:` line. Prints what it moved.
  - `maintain` — moves candidates older than 120 days and cited by no other log to `<knowledge_folder>/archive/pattern-candidates/<YYYY-MM>.md`, appending (never overwriting), and leaves a one-line pointer per moved entry in the candidates file's footer.
  - `report` — prints counts (`PATTERN_CORE_ENTRIES`, `PATTERN_CANDIDATES`, `PATTERN_LOW_USE <n>` = canonical entries cited ≤1 time and first identified more than 120 days ago, and `PATTERN_CITED_OUTSIDE_CORE <pct>` = share of canonical citations in the last 30 days whose name is not in the current core — the watch for a core that only reinforces itself, C2), consumed by `usage-metrics.sh`.
- [DECISION] D2 — **new canonical patterns start as candidates.** `/prospect` and `/retrospect` §4.9 write a novel *canonical* pattern to `<knowledge_folder>/rules/pattern-candidates.md` (created on first write) with one added line, `destination: rules/retrospect-patterns.md` or `rules/prospect-patterns.md`. Project-specific patterns are unchanged (their libraries are small and loaded whole). After writing its log, each gate runs `pattern-library.py promote <its log>`.
- [DECISION] D3 — **Step 2, both gates, rewritten to what is possible:** (1) run `pattern-library.py core --if-stale`, then read `rules/pattern-core.md` whole; (2) read project libraries whole, as today; (3) search the headings of the canonical libraries and the candidates file for the plan's own risk words and read every matching entry in full; (4) state the bound in the report: "Pattern libraries: core <n> loaded; canonical + candidates searched by heading for: <words>." If the script is unavailable (Cowork has no Bash), read `pattern-core.md` if present and do (2)–(4).
- [DECISION] D4 — `usage-metrics.sh` emits the D1 `report` keys so `/audit usage` shows core size, candidate count and the low-use count.

## Acceptance criteria

- AC1 `core` on a fixture knowledge folder (three libraries, logs with known `patterns_hit`, dates inside and outside the 90-day window) produces entries in the expected order, excludes out-of-window citations, and stops before 40,000 bytes; `--if-stale` leaves a fresh file untouched and rebuilds a 7-day-old one.
- AC2 `promote` moves a candidate cited by two different logs, leaves one cited by only the triggering log, and never writes when the destination line is missing or names a file outside `rules/` (both arms).
- AC3 `maintain` archives a 121-day-old uncited candidate with a pointer, keeps a 119-day-old one and a re-cited old one.
- AC4 Every write is atomic (temp file, then rename) and no subcommand edits a library entry's text. Two concurrent `promote` runs on the same candidate move it exactly once (test with two processes).
- AC5 **Backtest, before release.** Build the core from logs dated 2026-08-04 → 2026-11-02 and report the share of canonical-pattern citations in logs dated 2026-11-03 → 2026-12-03 whose name is in that core. Recorded in the CHANGELOG with its instrument. Measured while gating this spec: 37% at 24,000 B, 51% for the top 100. Pass: the shipped cap reproduces ≥45% on this backtest; below that, revisit the window before release.
- AC6 `/prospect` and `/retrospect` Step 2 and §4.9 carry D2 and D3 in every port that ships those skills; Cowork's Step 2 reads the core and skips the script.
- AC7 On the real knowledge folder, `core` and `report` complete in under 3 seconds (Step 2 runs `core --if-stale` on every gate).

## Out of scope

Moving or deleting existing library entries (reported via `PATTERN_LOW_USE`). Merging duplicate or underscore-spelled names. Changing the pattern entry format.
