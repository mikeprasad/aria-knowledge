# 2.60.0 spec B — gate logs record why a plan was sent back, and `/preflight` gets a schema

**Status:** spec, `/prospect` 2026-12-04 = PROCEED-WITH-CHANGES; amendments B1–B4 applied (log: `knowledge/logs/prospect/2026-12-04-file-aria-2600-gate-log-schema-spec.md`). **Target:** canonical 2.60.0 (with specs A and C). **Base:** `origin/main` `633e2ce` (v2.59.2 + docs).

**Source.** `docs/value-analysis.md` (2026-12-04 revision):

- Finding #3: the `/prospect` needs-changes rate on plans with zero falsified premises moved 58% → 92% between adjacent windows with model, effort, work mix, plan size and detection all held fixed. Every variable the logs record was already controlled, so the cause cannot be found from existing logs. About 30% of needs-changes verdicts since 2026-08-26 have nothing falsified behind them.
- Finding #3 also could not test the skill-version hypothesis, because no log records which plugin version ran it and only one install date survives.
- Finding #5c: 134 of 358 `/preflight` logs carry no frontmatter verdict and the rest use 19 leading tokens. Measured cause: `skills/preflight/SKILL.md` defines **no frontmatter schema at all** ("write the table to `logs/preflight/<date>-<scope>.md`"); every field in the corpus was improvised.
- Revision triggers: the `no_movement` split does not sum on a few logs; outcome tallies exceed candidates on some; `sourcing_pass:` is written in two syntaxes.

## Decisions only the human can make

| # | Question | Answer | When |
|---|---|---|---|
| H1 | Build this | Yes — "all SPPPE except 4" | 2026-12-04 |
| H2 | Release | Full release when ready | 2026-12-04 |

No build step waits on an open row.

## Agent decisions (ratify at `/prospect`)

- [DECISION] D1 — the reason field is a **closed list of codes**, one entry per change the gate requires, duplicates allowed. Free text was rejected: it cannot be counted, which is the whole defect. Per-step action counts were rejected: they already exist in the report body and did not explain the verdict.
- [DECISION] D2 — codes (8):
  `falsified-premise` (a premise measured false) ·
  `weak-check` (a test, guard or probe that cannot fail, or cannot see the defect it is for) ·
  `missing-work` (a needed step, consumer, call site or case is absent) ·
  `wrong-target` (a step acts on the wrong file, symbol, unit or environment) ·
  `stale-source` (the plan relied on a doc, memory, handoff or version that is out of date) ·
  `scope` (the plan should shrink, split or defer) ·
  `order` (sequencing or dependency is wrong) ·
  `other` (anything else; the report body says what).
  Derived from the measured zero-falsified sample in the value analysis (mutation set missing a member → `weak-check`; unimported symbol → `wrong-target`; framework version from a stale doc → `stale-source`; unpinned seed salt → `missing-work`).
- [DECISION] D3 — every gate log written by 2.60.0+ records `aria_version:`, read by a command, never typed, and recorded verbatim with any port suffix (B1). Sources: Claude Code `sed -n 's/^ *"version": *"\([^"]*\)".*/\1/p' "${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json" | head -1`; Codex the same `sed` on its `.codex-plugin/plugin.json`; Antigravity `version.txt`; Cursor `scripts/aria/VERSION`; Cowork (no shell) `unrecorded`. An empty result is recorded as `unrecorded`. Applies to `/prospect`, `/retrospect` and `/preflight` (retrospect gets only this field; its other frontmatter is unchanged).
- [DECISION] D4 — `/preflight` frontmatter (new):

  ```yaml
  ---
  type: preflight
  date: <YYYY-MM-DD>
  scope: <session | ticket | file>
  target: <one line: the claim this preflight gates>
  model: <model, or unrecorded>
  effort: <output of printf '%s\n' "${CLAUDE_EFFORT:-unrecorded}">
  aria_version: <per D3>
  checks: {P1: <PASS|FAIL|INVALID|SKIPPED>, P2: …, P3: …, P4: …, P5: …, P6: …}
  verdict: <READY | READY-WITH-LIMITS | NOT-READY>
  limits: <one line; required for READY-WITH-LIMITS, empty otherwise>
  patterns_hit: []
  tags: [preflight, <scope>, <project-tag-if-detected>]
  ---
  ```

  Verdict rule (matches the skill's existing Output section): any `INVALID` ⇒ `NOT-READY`. Any `FAIL` ⇒ `NOT-READY`, or `READY-WITH-LIMITS` when the limitation is stated in `limits`. Otherwise `READY`. The body's `VERDICT:` line uses the same token.
- [DECISION] D5 — a new read-only checker, `scripts/check-gate-logs.py`, run by `usage-metrics.sh` and so reported by `/audit usage`. Report-only: it emits counts and paths, never edits a log, always exits 0 when invoked from `usage-metrics.sh`. Checks:
  - all logs: `sourcing_pass:` in block form (inline form flagged, not failed); `no_movement == no_movement_capability + no_movement_structural` where the split is present; `upgraded_validated + upgraded_falsified + no_movement == candidates` — **new-schema logs only** (B3: 292 of 2,443 existing runs break it, because no skill states it). `/prospect` gains the sentence: "Each decisive question is one candidate; the three outcomes sum to `candidates`." Older mismatches are reported as one info count, never per file.
  - logs that carry an `aria_version:` line, any value including `unrecorded` (B2 — older logs lack the line and are never flagged for missing new fields; a version comparison would grandfather every Cowork log, which numbers 1.x): prospect `changes:` present, every code in D2; `PROCEED` ⇒ `changes` empty; `PROCEED-WITH-CHANGES` ⇒ non-empty; preflight fields per D4 and the D4 verdict rule.
- [DECISION] D6 — `usage-metrics.sh` additionally emits `PROSPECT_CHANGES <code> <count>` (2.60.0+ logs) and `PREFLIGHT_VERDICT <token> <count>` so `/audit usage` reports both, and the next value analysis can decompose the verdict by reason.

## Acceptance criteria

- AC1 `/prospect`'s frontmatter schema includes `aria_version` and `changes`, with the D2 codes and the two verdict-consistency rules stated beside the field.
- AC2 `/preflight` defines the D4 frontmatter and verdict rule; its Output example and Recording section agree with it.
- AC3 `/retrospect`'s frontmatter schema includes `aria_version`.
- AC4 `check-gate-logs.py` flags each D5 violation in a fixture set built to contain exactly one of each, and flags nothing in a clean fixture set (both arms in the test).
- AC5 A pre-2.60.0 log missing `changes:` is **not** flagged (grandfathering arm).
- AC6 `usage-metrics.sh` emits `GATE_LOG_ISSUE`, `PROSPECT_CHANGES` and `PREFLIGHT_VERDICT` lines; `/audit usage` shows them; on the real knowledge folder the run completes and its existing keys are unchanged (diff of key lines before/after, new keys excepted).
- AC7 Ports carry the skill-text changes per each port's sync method (generated ports regenerated; hand-synced ports edited and verified line by line), or the port is recorded as not carrying the skill. `check-gate-logs.py` ships beside every `usage-metrics.sh` (claude-code `scripts/`, Antigravity and Codex `bin/`, Cursor `scripts/aria/`). Tests that pin today's schema are updated in the same task: `plugin-claude-code/tests/test-usage-metrics.sh`, `plugin-claude-code/tests/test-gate-effort-field.sh` (B4).
- AC8 The checker reports the share of `changes` entries coded `other`; it can confirm a code is in D2, never that it was the right one (stated in `/audit usage` output).

## Out of scope

Retrofitting old logs. Retrospect's own outcome vocabulary. Any blocking (write-time) enforcement — report-only first, because a gate that blocks a log write loses the log.
