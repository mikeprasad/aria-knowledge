# 2.60.0 spec A — active surfacing names fewer, better files

**Status:** spec, `/prospect` 2026-12-04 = PROCEED-WITH-CHANGES; amendments A1–A4 applied (log: `knowledge/logs/prospect/2026-12-04-file-aria-2600-surfacing-precision-spec.md`). **Target:** canonical 2.60.0 (with specs B and C). **Base:** `origin/main` `633e2ce` (v2.59.2 + docs).

**Source.** `docs/value-analysis.md` (2026-12-04) plus measurements taken while writing this spec, all on the author's transcripts since 2026-11-20 and `knowledge/index.md` as of 2026-12-04:

| Measurement | Result | Instrument |
|---|---|---|
| Prompts that receive an `ARIA ACTIVE` injection | 58% of 2,257 typed prompts | transcript census |
| Named files touched by any later tool call | 8% (350 of 4,481) | transcript census, upper bound |
| Judged relevance of named files (30-injection random sample, blind judge) | 10% relevant (8 of 79 judgeable), 35% marginal, 54% irrelevant | fresh subagent, `read` field hidden |
| Injections whose triggering record is harness text, not typed by the user | ≥ 29% (agent messages 22%, background-task notifications 7%) | parent-record walk; a floor, some parents resolved to tool results |
| Document frequency of the tags the judge named as noise | `setup` 7, `subagent` 9, `access` 12, `health` 13 files; median tag 1 file; 4,398 tags | `index.md` count |
| Per-file tag co-occurrence on the judged sample, files sharing ≥1 prompt tag | relevant: 3 of 6 carry ≥2; irrelevant: 3 of 15 carry ≥2 | indicative only — the sample's prompt pairing is unreliable (17 of 47 labelled files carry zero of their paired prompt's tags) |

Three conclusions follow, and the third rejects the remedy the value analysis first proposed:

1. Harness-delivered text (agent hand-backs, task notifications) is ranked as if the user typed it. `prompt-context-check.sh` strips `<pasted_content>` blocks only.
2. The fire rule counts matched tags across the whole prompt (≥2 anywhere, or one project tag). With 4,398 tags, many of them ordinary English words, any long text matches two by chance, and each matched tag contributes its own files.
3. The noisy tags are **rare**, not common, so weighting by rarity (IDF) would not demote them. Rejected.

## Decisions only the human can make

| # | Question | Answer | When |
|---|---|---|---|
| H1 | Build this | Yes — "all SPPPE except 4" | 2026-12-04 |
| H2 | Release | Full release when ready | 2026-12-04 |
| H3 | Reverse 2.58.0's "a lone project tag fires" rule (approved 2026-11-08) | **Open — judgment J1, not decided here.** This release keeps the rule; AC6 reports project-tag-only injections separately as the evidence for J1 (A2) | — |

## Agent decisions (ratify at `/prospect`)

- [DECISION] D1 — **strip harness frames before ranking**, in `kt_ps_strip_pasted`'s place in the pipeline: `<task-notification>…</task-notification>`, `<agent-message …>…</agent-message>` (with its "Another Claude session sent a message:" lead-in), and `<system-reminder>…</system-reminder>`. If nothing of the user's own words remains, the hook does not fire and logs the nofire reason `stripped-only`, so the strip's effect is countable after install (A4). The strip lives in the shared core (`lib-prompt-surface.sh`) so Cursor and Antigravity get it too; their frames may differ, and a frame a runtime never emits costs nothing to strip.
- [DECISION] D2 — **per-file eligibility** in `kt_index_match` (the single ranking source since 2.58.0): a file may be named only when it carries **at least `KT_SURFACE_MIN_COOCCUR` (default 2) distinct matched tags**, or **one matched identifier tag** (`^[a-z]{2,}-[0-9]{3,}$` — A1: the broader `^[a-z]+-[0-9]+$` admitted 47 non-ticket tags such as `rule-22`, `phase-2`, `p-1`; this form keeps the 291 ticket ids and admits 6 others). **Unchanged (A2):** a lone matched configured-project tag still fires and its files stay eligible, as the approved 2.58.0 spec states; ranking still puts project-tag files first. The prompt-level fire rule becomes: fire when at least one file is eligible. The default `2` is provisional; the plan's evaluation (AC6) fixes it.
- [DECISION] D3 — **the pointer carries each file's index description** (the text after ` — ` on its index line, truncated to 120 characters), so the model can judge relevance without opening the file.
- [DECISION] D4 — **the instruction matches real use:** "Read any that bear on this task, and say in one line which you used and why — or that none applied." (was "Read them before answering …").
- [DECISION] D5 — the cap stays at 5 unless AC6 shows a lower cap loses no relevant file.
- [DECISION] D6 — the digest's `surfacing-ranking` block (the by-hand ranking for runtimes without the hook, and for `/prospect`/`/retrospect` Step 0.5) states the D2 eligibility rule in the same words, so the three paths keep one ranking. The digest may not grow by more than 300 bytes for this (item 4 is measuring that file's cost).

## Acceptance criteria

- AC1 A prompt consisting only of a task notification, an agent hand-back or a system reminder produces no injection (fixture per frame type, plus a mixed prompt where the user's own words still match and do fire).
- AC2 A file matching one non-identifier tag is not named; the same file is named when the prompt also matches a second tag it carries (both arms in one test).
- AC3 An identifier tag alone (fixture tag `dev-1234`) makes its file eligible.
- AC4 A project tag alone still fires and names its files (the 2.58.0 rule, pinned unchanged — A2); a project tag plus one more tag on the same file ranks that file above project-tag-only files.
- AC5 The pointer line for each file includes its index description, truncated at 120 characters; the ledger still records only the path.
- AC6 **Paired evaluation, before release.** 40 typed user prompts sampled at random from real transcripts (string-content user records with more than 4 words, no harness frames), replayed through the 2.59.2 hook and the new hook against the same index. Every file either names is judged blind (relevant / marginal / irrelevant) by a fresh subagent that does not know which hook named it. Pass when (a) the new hook's relevant-share of named files is at least twice the old one's, and (b) it still names at least 80% of the relevant files that either hook named. If no `KT_SURFACE_MIN_COOCCUR` value passes both, the spec's D2 is wrong and the release does not ship it. Both numbers are reported whatever the outcome, and injections reached only through a lone project tag are reported as their own row (evidence for H3/J1). The sample seed, the selection query and the judge's prompt are fixed in the plan before the run; every replay uses a fresh session id (the ledger de-duplicates within a session).
- AC7 `/prospect` and `/retrospect` Step 0.5 rank through the same changed `kt_index_match` (existing shared-ranking tests updated, not bypassed).
- AC8 D2 lands in `lib-index-match.sh` in all four shell-carrying ports (canonical; Antigravity via `build.sh`; Cursor and Codex copies, byte-identical to canonical today, diffed after the edit). D1, D3 and D4 land in `lib-prompt-surface.sh` (canonical, Antigravity, Cursor) **and in Codex's `bin/codex-hook.py`**, which builds its own `ARIA ACTIVE` message (A3). Cowork's by-hand ranking text matches D6. Existing tests that pin current behaviour are updated, not deleted: `plugin-claude-code/tests/test-prompt-context-check.sh`, `tests/repros/surfacing-rank.sh`.

## Out of scope

Rebuilding the tag vocabulary or `/index`. Matching ticket ids in prompt prose against index descriptions (a stronger signal the judge pointed at; deferred to a measured follow-up because it changes `/index`'s output contract).
