# ARIA Value Analysis — Evidence Digest

**Last updated:** 2026-12-04 · **Plugin version analyzed:** v2.59.2 (published 2026-11-18), compared side by side with v2.56.0 · **Evidence base:** N=1 (plugin author's projects)

*Everything in this revision was re-measured on 2026-12-04 except where a line says "carried". Carried items: the Opus 5 → Opus 5.5 window comparison in finding #3 (from 2026-10-21), the `--cold` reader's token cost (from the 2.59.0 release notes, 2026-11-16), the savings method, and the single convergence example.*

This document summarizes measured and estimated evidence for whether ARIA is *objectively valuable* when added to Claude Code. It accompanies the [README](../README.md)'s "Evidence and limits" framing with concrete numbers.

> **Limits up front:** All evidence below is from the plugin author's own multi-project work. No controlled A/B study, no inter-developer variance data, no randomized model comparison. Treat these as **calibration anchors for high-capability reasoning models**, not universal claims — results on lower-tier models may differ.
>
> A gate's behaviour is a product of *its skill definition **and** the model executing it*. Since v2.48.0 every gate log records the model that ran it; since v2.57.0 reasoning effort is read from the runtime (`$CLAUDE_EFFORT`) instead of reported by the model. Older logs were backfilled from transcripts where they survive. Of 1,591 model-bearing `/prospect` logs, **51% now carry a harness-recorded effort**, 25% an uncheckable self-report and 25% `unrecorded`.

> **What changed since the 2026-10-21 revision.** The corpus grew ~20%: **2,441 `/prospect` runs carrying a verdict (2,482 logs), 1,066 `/retrospect` logs and 358 `/preflight` logs** (vs 2,033, 851 and 281). No model changed: Opus 5.5 ran the whole window, which makes it the first long steady-state period in this data. Seven things moved:
>
> 1. ⛔ **CORRECTION — the last revision attributed a verdict shift to the model, and the model was not the cause.** It found that Opus 5.5 asked for changes on far fewer plans in which nothing was falsified (91% → 70%) and called that a change in how the model assigns verdicts. In November the **same model, at the same effort, on the same project mix** swung back the other way: needs-changes on unfalsified plans went **58% → 92%** between adjacent windows. The verdict on an unfalsified plan is not a stable property of the model, and its cause is still unmeasured (finding #3).
> 2. ⭐ **The last revision's open question has an answer: clean verdicts did not turn out lenient.** 746 retrospects link back to the plan they close. Among Opus 5.5 plans, the 69 that got a clean PROCEED and were later retrospected had **0 fixes found missing from the bundle** and 45% closed cleanly; the 557 needs-changes plans had 1% and 30%. Small counts and non-random linkage bound this, but nothing indicates that the extra clean verdicts were wrong.
> 3. ⭐ **The external-fetch trigger that fired last revision is closed.** Since v2.57.0 the hook scans only curated knowledge and memory, not retained transcript captures. Side by side on four documentation hosts: **1.8–3.9 s (v2.56.0) → 0.56–0.62 s (v2.59.2)**, inside the 5 s timeout, with a firing positive control on both. The old scan also cited transcript captures as "coverage"; the new one does not.
> 4. ⚠ **A new per-prompt cost, and most of its value goes unclaimed.** Active knowledge surfacing (v2.58.0 ranking) injected pointers on **58% of 2,257 typed prompts**, ~560 B each, and adds ~230–310 ms per prompt. It tells the model to read up to five files, but **only 8% of the 4,481 files it named were touched by any later tool call**.
> 5. **Fixed cost moved +~680 tokens**, almost all of it the rules digest growing (23,425 → 26,152 B). The skill surface shrank (19,756 → 19,259 B), leaving 709 B of budget headroom instead of 212. The SessionStart hook now sends ~0.7–1.5 KB of resolved values to the model and only 221 B to the user terminal (was 12,661 B).
> 6. ⚠ **The pattern libraries have outgrown being read.** The two cross-cutting libraries are now 1.9 MB and 1.3 MB. 22 gate logs since September (15 of them in November) record that they could not be loaded whole and were searched by heading keyword instead. Recall now depends on the keyword choice.
> 7. **Gate volume fell by more than two thirds** from its September peak (851 → 242 `/prospect` runs per month in November), while per-run yield held: **1.05 false premises caught per run in November**, the same ~1.0 it has held since July.
>
> *(The 2026-10-21 revision was written but never published on `main`; this revision carries all of it forward. What it established, still standing: the gate settles **~99% of premises a reasoning pass can settle** and the unsettled remainder is **~95% execution-gated**; every revision through v2.46.5 counted SessionStart guidance as model cost when that channel never reached the model; the pattern-canonicalization backlog had been overstated ~5× by a census that skipped one library; and the external-fetch hook was exceeding its timeout. Earlier lineage: the v2.40.2 → v2.46.5 revision introduced the Evidence-Sourcing Pass counts and retired the needs-changes rate as a plan-quality measure; earlier revisions grew the corpus from 14 and 15 logs.)*

---

## TL;DR

| Question | Answer |
|---|---|
| **What's the core value?** | **Better code, fewer errors, fewer turns.** Higher accuracy + better reasoning + early error catching, compounding into less rework. Without ARIA, the same errors get shipped, then debugged, then re-fixed, then re-verified — each cycle is multiples of the token cost of catching it pre-execution. |
| **Does ARIA measurably improve Claude Code's output?** | **Yes — by direct count.** Across 2,440 `/prospect` runs the Evidence-Sourcing Pass **falsified 2,069 premises before execution**; `/retrospect` found **199 fixes believed shipped but absent from the bundle**. That count is a floor: about 30% of change requests in the recent corpus come from defects that are not a falsified premise. |
| **Are ARIA's gates getting more effective?** | **The yield has been flat for four months, at its ceiling.** ~1.0 false premise caught per run since late July, across two model transitions and a 70% drop in volume. Settling is saturated: ~99% of premises a reasoning pass can settle are settled; the rest is ~95% execution-gated. |
| **So is the underlying *plan quality* improving?** | **Still not claimable.** The needs-changes verdict moved by 34 points with model, effort and work mix all held fixed (finding #3). A metric that moves that much for an unmeasured reason cannot carry a quality trend. |
| **Won't better models make ARIA unnecessary?** | **The data still points the other way.** Each model step made the same gate examine more of each plan (3.49 → 4.37 → 4.78 premises/run in adjacent windows; 5.38 in November), and the gate is what aims that capability at the plan. What a better model cannot settle is execution-gated — the job of `/preflight` and `/retrospect`, not a reason to drop the pre-mortem. |
| **What does ARIA cost per session?** | **~11,550 tokens fixed + ~325 per edit + ~90 per prompt** (default config, model-delivered). Surfacing can add up to ~740 tokens per prompt in file reads (upper bound; mostly not taken up). Heavy edit sessions: ~44K plus prompts. With user-authored rules and a full project config: up to ~14,300 fixed. |
| **What does ARIA save per session?** | **Direct: 0 to ~150K tokens** (typically 20–60K for corpus-engaged sessions). **Indirect (larger): work-shipped-wrong avoided.** At ~1 falsified premise per `/prospect` run (~3K tokens to run), avoided rework dominates the direct savings. |
| **What's the wall-clock impact?** | **~0.6 s per edit, ~0.3 s per Bash call, ~0.5 s per prompt** (side by side, this machine, today). Per-edit and per-Bash costs are unchanged from v2.56.0; per-prompt cost doubled with surfacing. The Rule 22 worst-case wait dropped from 40 s to 5 s (v2.57.3). |
| **When does ARIA pay off?** | Multi-session work, established codebase, critical-path edits, domains with 5+ relevant promoted knowledge files, or a high-capability model to spend. |
| **When does ARIA NOT pay off?** | One-off scratch sessions, greenfield-first-session work, no-edit conversational sessions. |
| **What's the early-adopter cost?** | **~11,550 tokens per session from session 1**, mostly cache-eligible, plus the per-prompt surfacing cost once a knowledge index exists. Quality benefits also start at session 1; token break-even at an estimated ~3–5 weeks of corpus growth. |

---

## What's measured vs estimated vs unmeasurable

| Axis | Fidelity | Method |
|---|---|---|
| **Token overhead** | Measured directly | Ran hooks, counted bytes, computed token equivalents (bytes/4) |
| **Which channel reaches the model** | Measured directly | Transcript record type: `hook_additional_context` reaches the model, `hook_system_message` does not |
| **Token overhead *attribution*** | Measured directly | Old and new hooks run against identical, isolated state; diffed by channel |
| **Per-prompt surfacing cost and take-up** | **Measured directly (new)** | 156 transcripts since 2026-11-20: injections per typed prompt, bytes, and which named files a later tool call touched |
| **Hook latency** | Measured directly | Old and new hooks timed side by side in one run, 5 runs each, minimum reported |
| **Token savings** | Estimated with named assumptions | Counterfactual: what each artifact replaces |
| **Wall-clock impact** | Qualitative + measurable subcomponents | Hook latency measurable; orientation/revision speedup estimable |
| **Errors caught pre-execution** | Measured directly | Evidence-Sourcing Pass frontmatter: candidates → validated / falsified / no-movement |
| **Why a premise stayed unsettled** | Measured directly (since v2.48.0) | `no_movement_capability` / `no_movement_structural`, classified by the gate; label accuracy sample-audited (2026-10-21) |
| **Gate effectiveness (yield) over time** | Measured directly | Premises examined, share settled, falsifications **per run**, by window |
| **Whether a gate verdict held up later** | **Measured, observationally (new)** | `/retrospect` logs that name the `/prospect` log they close, joined on that link |
| **Which model produced a gate run** | Recorded (since v2.48.0) | `model:` frontmatter field |
| **Which effort level produced a gate run** | Recorded from the runtime since v2.57.0 | 51% of model-bearing runs harness-recorded; 25% uncheckable self-report; 25% `unrecorded` |
| **Output quality** | Multiple measurable proxies | Verdict distributions, pattern recurrence, audit dispositions |
| **Plan-quality *trend*** | **Not measurable** | The verdict moves for reasons that are neither model, effort, mix nor detection (finding #3) |
| **Cross-developer applicability** | Not measured | N=1 only |
| **Long-tail value** | Not measured | Knowledge used 6+ months out is uncomputable in a session-scoped review |

---

## Corpus context — what was actually being measured

Numbers come from one author's gate logs over roughly seven months. Because the headline findings turn on *when* and *on what*, the shape of that corpus is part of the evidence:

| Month | `/prospect` runs (with verdict) | `/retrospect` logs | `/preflight` logs | Mean plan size (steps) | Session model |
|---|---:|---:|---:|---:|---|
| May | 82 | 43 | — | 10.3 | Opus 4.7 / 4.8 |
| June | 396 | 132 | — | 6.9 | Opus 4.8 |
| July | 156 | 92 | — | 8.4 | Opus 4.8 → **Opus 5 (from the 25th)** |
| August | 349 | 114 | 37 | 7.3 | Opus 5 |
| September | 851 | 364 | 163 | 7.1 | Opus 5 → **Opus 5.5 (from the 23rd)** |
| October | 359 | 189 | 116 | 7.4 | Opus 5.5 |
| November | 242 | 130 | 41 | 8.1 | Opus 5.5 |
| December (to the 4th) | 6 | 2 | 1 | — | Opus 5.5 |

*(October's row is now the full month; the last revision's row ran to the 21st. May–September reproduce the last revision's counts exactly.)*

**Model timeline.** Opus 4.8 → Opus 5 on 2026-07-25 was reconstructed from transcript metadata. Opus 5 → Opus 5.5 on 2026-09-23 is read from gate frontmatter. **No transition since:** after 2026-10-04 every model-bearing log is Opus 5.5 except a few `claude-fable-5-1` runs (five in the whole corpus, the last on 2026-11-08). 891 logs carry no `model:` field — all logs before v2.48.0 plus a handful after.

**Work mix.** The window spans a design-system/CSS framework, this plugin itself, a client product monorepo, a mobile rebuild, a consumer mobile app, an agency-tooling workspace, several smaller personal projects, and one mature production web/backend codebase. That last one dominates: **64% of August, 67% of September, 63% of October and 65% of November** prospect runs. Per-project decompositions are reported wherever a pooled figure could hide a mix shift.

**Volume is not uniform.** September alone is 35% of the prospect corpus, and November ran at 28% of September's volume. Per-month and per-window figures are reported throughout rather than pooled totals alone.

---

## Measured cost surface

> ⛔ **Which channel a payload uses decides whether it costs model tokens at all.** A SessionStart hook can return `additionalContext` (added to model context) or `systemMessage` (shown to the user, not the model). Through v2.46.5, ARIA's only SessionStart hook used `systemMessage`, so its ~8–12 KB of guidance never reached the model and every earlier revision counted a cost the model did not pay. Since v2.57.5 one SessionStart hook routes by audience: reminders to `systemMessage`, resolved values to `additionalContext`.

### What the model is given each session (v2.59.2)

| Per-session fixed cost (model-delivered) | Bytes | Tokens | Applies |
|---|---:|---:|---|
| Skill-discovery surface (37 skills) | 19,259 | ~4,815 | always |
| Agent-discovery entry (`cold-reader`, new in v2.59.0) | 125 | ~31 | always |
| Working-rules digest — `~/.claude/rules/aria-rules.md` | 26,152 | ~6,538 | always (post-`/setup`) |
| SessionStart values (`ARIA CONFIG`, `ARIA SURFACE`) | ~675 | ~170 | always (post-`/setup`) |
| **Steady-state total (default config)** | **~46,200** | **~11,550** | |
| + project values (`ARIA PROJECTS`, `ARIA CODEMAPS`), measured on a 32-project config | ~780 | +~195 | only with `projects_list` configured |
| + user-authored rules digest — `~/.claude/rules/aria-user-rules.md` (29 rules measured) | 10,101 | +~2,525 | only if you author `rules/user-rules.md` |
| **Worst case (everything configured)** | **~57,100** | **~14,300** | |
| SessionStart reminders (`systemMessage`) | 221 | **0** — user terminal only | always |

**How the rules arrive.** The SessionStart hook writes the bundled digest to `~/.claude/rules/aria-rules.md`; Claude Code loads user-scope rules files through the instruction-file channel. Since v2.57.6 the hook tells the model in one line when it rewrote a rules file that session (a rules file written mid-session reaches the *next* session), and since v2.57.8 an older plugin version never replaces a newer stamped digest. The rules also reach subagents, which the hook channel does not; that multiplies the ~6,500-token digest by the number of delegated agents. *Not measured this pass.*

**What changed since v2.56.0.** Same-state differential, both hooks run against identical isolated state:

| | v2.56.0 | v2.59.2 | Δ |
|---|---:|---:|---|
| Skill-discovery surface | 19,756 B (37 skills) | 19,259 B (37 skills) | −497 B (descriptions trimmed) |
| Rules digest | 23,425 B | 26,152 B | **+2,727 B (~+680 tok)** |
| SessionStart → model | ~320 B (config line, from a second hook) | ~675–1,453 B (one hook, value lines) | +~90 to +280 tok |
| SessionStart → user terminal | 12,661 B | 221 B | costs no model tokens either way |
| PostEdit advisory | 592 B | 592 B | — |

**Skill-discovery budget.** `release.sh` enforces 19,968 B. Live 19,259 B leaves **709 B (~3.6%) of headroom** — up from 212 B.

### Per-prompt cost (new since the last revision)

Two UserPromptSubmit hooks can add model context. Measured across all 156 transcripts written since 2026-11-20 (2,257 typed prompts):

| Hook | Fires on | Bytes when it fires | Average per prompt |
|---|---:|---:|---:|
| Active knowledge surfacing (`ARIA ACTIVE`) | 58% of prompts (1,309) | mean 561 B, max 1,156 B | ~325 B (~81 tok) |
| Usage-threshold alert | 14% of prompts (315) | ~202 B | ~28 B (~7 tok) |

The surfacing line tells the model to read up to five files before answering. Of the 4,481 files it named, **350 (8%) were touched by any later tool call before the next prompt**, and 172 of 1,309 injections (13%) led to any read. Counting each touched file at full size, that is **~3 KB (~740 tok) per prompt on average** — an upper bound, since a `head` or a mere mention also counts as a touch.

⇒ **Surfacing currently costs ~90 tokens per prompt and ~0.25 s, and most of the value it is designed to deliver is not taken up.** Whether that is good ranking ignored or poor ranking rightly ignored is not measured here (see revision triggers).

### Per-edit variable overhead

The PostEdit hook emits a **592-byte** advisory after every Edit/Write — unchanged since v2.18.x. With the Rule 22 marker and scope-check responses, total per-edit overhead ≈ **325 tokens**. When the marker travels in a Bash heredoc (since v2.53.3, because Claude Code 2.1.280+ stops persisting most assistant text), each edit adds one Bash call. *That call's token cost is not measured.*

The PreEdit hook remains silent on compliant edits.

### Opt-in: the `--cold` reader (v2.59.0)

`/prospect --cold` and `/auto cold` dispatch a fresh read-only reader that loads the same startup files the implementer does. *Carried from the 2.59.0 release notes:* one real round in the author's workspace measured a 169,432-token startup load and 293,865 subagent tokens in total (hooks removed for the measurement, so a floor). That startup load includes the workspace's own instruction files, by design. It is the largest single cost ARIA can incur, and it is opt-in: 13 `/prospect` logs mention `--cold` or the cold reader.

### Total at typical edit volumes

| Edit count | Approximate total ARIA token cost (fixed + per edit) |
|---:|---:|
| 10 (light session) | ~14,800 |
| 50 (moderate) | ~27,800 |
| 100 (heavy edit day) | ~44,000 |
| 200 (large refactor) | ~76,500 |

Add ~90 tokens per prompt for surfacing and alerts (~2,700 over 30 prompts), plus any surfaced files the model chooses to read. The fixed portion is cache-eligible if the session stays warm, reducing its effective input cost by roughly 10×.

### Hook latency

Measured **side by side in one run** on 2026-12-04 (v2.56.0 at its tag and v2.59.2, same isolated state, compact JSON input, minimum of 5). This machine read ~30% slower today than in October on the identical v2.56.0 hooks, which is why only the side-by-side comparison is meaningful.

| Hook | v2.56.0 | v2.59.2 | Fires on |
|---|---:|---:|---|
| `session-start-check.sh` | 730 ms | 793 ms | once per session |
| `session-start-rules.sh` (merged into the above in v2.57.5) | 253 ms | — | once per session |
| `pre-edit-check.sh` | 318 ms | 312 ms | per Edit/Write |
| `post-edit-check.sh` | 308 ms | 288 ms | per Edit/Write |
| `post-edit-tautology-check.sh` | 13 ms | 12 ms | per Edit/Write |
| `bash-cd-check.sh` | 260 ms | 269 ms | per Bash call |
| `pre-bash-r22-carrier.sh` | 7 ms | 7 ms | per Bash call |
| `pre-bash-write-check.sh` | 8 ms | 7 ms | per Bash call |
| `pre-commit-preflight-check.sh` | 17 ms | 22 ms | per Bash call |
| `pre-explore-codemap-check.sh` | 21 ms | 28 ms | per Glob/Grep |
| `usage-threshold-inject.sh` | 266 ms | 271 ms | per user prompt |
| `prompt-context-check.sh` (surfacing) | — | 230–310 ms | per user prompt |
| `task-context-check.sh` | 247 ms | 268 ms | per Task dispatch |
| `pre-external-fetch-check.sh` | see below | see below | per new external surface |

**Per edit ~0.6 s and per Bash call ~0.3 s, unchanged.** Per prompt rose from ~0.27 s to ~0.5–0.58 s with surfacing. SessionStart fell from ~0.98 s (two hooks) to ~0.79 s (one). The plugin registers **19 hook entries across 8 events** (was 20 across 9; PostCompact retired in v2.56.1).

**Worst case per edit:** since v2.57.3, when an edit's own transcript line is not yet written (Claude Code 2.1.308 writes it only after the hook returns), `pre-edit-check.sh` waits 5 s and then judges what is on disk. It used to wait up to 40 s and then fail open.

**The external-fetch hook is back inside its timeout.** Four real documentation hosts (a payments API, a CLI's hooks reference, a UI framework, a web framework), each a fresh session:

| Probe | v2.56.0 | v2.59.2 |
|---|---:|---:|
| Host 1 | 3.85 s, 0 B | 0.62 s, 1,587 B deny citing 8 files |
| Host 2 | 1.80 s, 0 B | 0.58 s, 0 B |
| Host 3 | 2.74 s, 0 B | 0.56 s, 0 B |
| Host 4 | 2.65 s, 626 B deny citing 4 files | 0.61 s, 0 B |
| Positive control: one-file corpus that mentions the probed host | 0.32 s, 422 B deny | 0.33 s, 908 B deny |

Since v2.57.0 the hook greps only the curated content dirs and memory dirs, and checks its time budget after each directory. The two non-empty rows show what that changed besides speed:

- **Host 1:** 70 files anywhere in the knowledge folder mention it, so v2.56.0's ambient cap (more than 8 matches = say nothing) kept it silent. Curated content and memory hold 8, so v2.59.2 points at them.
- **Host 4:** v2.56.0's "covering" files sat in archived extracts, transcript captures and gate logs. No curated file mentions that host, so v2.59.2 correctly stays silent.

⚠ The old hook measured 1.8–3.9 s today against 7.5–32 s in October because the knowledge folder itself shrank from 2.1 GB to 583 MB (retained captures were 1.5 GB in October; all of `intake/` is 183 MB now). The ratio between versions is the reading to trust.

---

## Estimated savings surface

These are counterfactual estimates — "what ARIA replaces vs what would otherwise be done." Method is unchanged from the v2.18.x revision.

### CODEMAP precision savings

**Alternative:** Re-orient via Glob + Read 5–10 files = 50–100 KB of context consumed.
**With CODEMAP:** Targeted Read of ~150 lines = ~3 KB.
**Per-event delta:** ~10–22K tokens per "re-enter a project and orient" event.

### ADR avoidance (decision re-debate)

**Alternative:** Re-debate a settled architectural question = ~5–10K tokens of back-and-forth.
**With ADR:** Load the captured decision = ~3–5 KB.
**Per-recall delta:** ~5–7K tokens per ADR reference.

### `/context` selective load vs naive folder read

**Alternative:** Load the whole knowledge folder (now **1,075 promoted files** across the canonical content dirs, README files excluded) or load nothing and ask blindly.
**With `/context <tag>`:** Selective load of 3–7 tagged files = ~30–60 KB.
**Per-event delta:** large reduction per use; the ratio grows as the corpus does.

### Active surfacing

**Alternative:** The model answers without the relevant note, or the user runs `/context` by hand.
**With surfacing:** up to five ranked pointers on a matching prompt.
**Per-event delta:** the same as a `/context` hit when the model reads a relevant file. ⚠ **Measured take-up is 8% of named files**, so the realized saving is currently a small fraction of the potential one, while its ~90-token-per-prompt cost is paid in full.

### External-fetch interception

**Alternative:** Fetch a public doc page already mirrored in the corpus = one round trip plus the fetched page's tokens.
**With the interceptor:** a pointer at the local reference, once per site per session; the deny text tells the agent to retry the fetch whenever the local files do not fully answer.
**Per-catch delta:** roughly the size of the avoided page (commonly 5–20K tokens). Now realized on every site, since the scan finishes well inside its timeout.

### `/extract` retention vs PreCompact-only

**Alternative:** Post-compaction snapshots survive but require re-derivation of insights next session.
**With `/extract`:** Insights staged in backlog, promoted on audit, retrievable via `/context`.
**Per-promoted-item delta:** ~500–2,000 tokens of re-derivation avoided each time the topic recurs.

### Rule 22 revision avoidance

**Alternative:** Same fix shipped wrong, retrospect catches it, re-ship cycle required.
**With Rule 22:** Pre-edit assessment catches the gap before code is written.
**Per-catch delta:** ~15K tokens per catch (based on at least one real session that converged in 5 turns instead of 9 — a 44% reduction).

### Aggregated per-session savings range

| Session class | Conditions | Savings range |
|---|---|---:|
| Light, greenfield, no corpus intersection | No codemap, no ADR, no `/context` | **~0 tokens** |
| Moderate, in established project | 1× codemap consult, 0–1× `/context` | 10–25K |
| Heavy, multi-day arc | 1–2× codemap, 2–3× `/context`, 1× ADR, 1× Rule 22 catch | 30–80K |
| Refactor arc with prospect/retrospect | Plus prospect+retrospect cycle prevention | 60–150K+ |

---

## Measured quality findings

Sample sizes are now ~170× the v2.18.x revision (2,441 `/prospect` runs carrying a verdict and 1,066 `/retrospect` logs, vs 14 and 15). Every yield figure below was produced twice — by this document's reproduction script and by the plugin's own `scripts/usage-metrics.sh` (`/audit usage`) — and the two agree exactly.

### 1. Errors caught before execution (Evidence-Sourcing Pass) — *strongest evidence in this document*

Both gates run an Evidence-Sourcing Pass that identifies unsupported premises in a plan and resolves each one against ground truth, recording the result in frontmatter. This is a **direct count of errors caught**, not a proxy.

Across **2,440 prospect runs** carrying a parseable block (all but one of 2,441):

| Outcome | Count | % of candidates |
|---|---:|---:|
| Candidate premises examined | **10,592** | — |
| Upgraded → **validated** | 6,464 | 61.0% |
| Upgraded → **FALSIFIED** | **2,069** | **19.5%** |
| No movement (not settled in-pass) | 2,181 | 20.6% |

*(The three outcomes sum to 101.2% of candidates: a handful of logs tally more outcomes than candidates. Reported as recorded rather than normalised.)*

**2,069 premises a plan depended on were measured false before any code was written** — up from 1,640 last revision, still at about one per run. A falsified premise is a plan whose stated basis was wrong, not a stylistic correction.

**The count is a floor.** A plan can need changes with nothing falsified: a test that cannot fail, a mutation set missing a member, a snippet using a symbol its target file does not import, a framework version taken from a stale doc. Those are caught by the gate's other steps and do not appear in the sourcing tally. Since the split began (2026-08-26), **30% of needs-changes verdicts (431 of 1,441) came from plans with zero falsified premises.**

On the retrospect side the same machinery runs against shipped work:

| Retrospect sourcing outcome | Count |
|---|---:|
| Fix claims verified present in the shipped bundle | 2,197 |
| **Fix claims found ABSENT from the bundle** | **199** |
| Outcome claims validated | 1,934 |
| Outcome claims partially validated | 565 |
| Outcome claims **invalidated** | 20 |

**199 fixes were believed shipped and were not in the bundle** — a green local test says nothing about whether the change reached the artifact.

**Signal strength: HIGH.** Numerator and denominator are explicit in machine-readable frontmatter on 2,440 of 2,441 runs, and two independent instruments agree.

### 2. Gate effectiveness — the step held, and settling stays at its ceiling

> **In plain terms.** A gate lists a plan's assumptions and tries to check each one. Each ends **confirmed**, **proven false**, or **couldn't tell**. Since v2.48.0 the gate also records *why* it couldn't tell: **couldn't tell yet** (a sharper look would settle it) or **can't be told from here** (it needs running code, an install, live data, or a person's decision). **Almost all of what remains is the second kind.**

#### The 2026-07-25 step has held for four months

Per `/prospect` run, by month (denominator = runs carrying a sourcing block):

| Month | n | Premises/run | Share settled | **Falsifications/run** | Needs changes |
|---|---:|---:|---:|---:|---:|
| May | 82 | 5.27 | 61.3% | 0.77 | 84.1% |
| June | 395 | 3.05 | 64.8% | 0.23 | 62.9% |
| July | 156 | 3.81 | 63.3% | 0.51 | 74.4% |
| August | 349 | 4.33 | 82.3% | **1.02** | 92.6% |
| September | 851 | 4.46 | 85.4% | **1.01** | 91.8% |
| October | 359 | 4.78 | 83.8% | **1.00** | 83.0% |
| November | 242 | **5.38** | 79.6% | **1.05** | 92.6% |

The adjacent-window result from the v2.46.5 revision (Opus 4.8 → Opus 5 on 2026-07-25: premises examined 3.49 → 4.37, false premises caught **0.30 → 1.00 per run, 3.3×**) was a **step that persisted**. About one falsified premise per run has now held across ~2,000 runs, a second model transition, and a 70% drop in monthly volume. November examined the most premises per run of any month since May; its lower share settled reflects more execution-gated premises, not a weaker gate (addressable-settled was 99.2%).

#### What the split shows (1,585 runs since 2026-08-26)

| | Value |
|---|---:|
| Runs recording the split | 1,585 (first: 2026-08-26) |
| Share of examined premises settled | 83.7% |
| Unsettled premises that are **structural** | **95.1%** (1,155 of the 1,214 the split classifies) |
| Unsettled premises that are **capability-limited** | **4.9%** (59) — 0.037 per run |
| **Settled share of *addressable* premises** (examined minus structural) | **99.1%** |

The remaining headroom on "share settled" belongs to execution — `/preflight`, `/retrospect`'s bundle check, a test run — not to model capability. Retrospect shows the same shape: its unsettled bundle claims are 348 structural / 0 capability, and its unsettled outcome claims 717 structural / 13 capability.

⚠ **Bound: the classification is the model's own, made at decision time.** The last revision sampled 15 structural labels at random and found ~12 clearly execution-, data- or human-gated, one documentation question, one borderline and one bare label. Even if ~1 in 15 structural labels is really capability-limited, addressable-settled stays ~98%. *Not re-sampled this pass.*

⚠ **Data-quality note.** The split's two fields sum to 1,214 against a pooled `no_movement` of 1,209 — a handful of logs carry a split that does not match. Reported, not repaired.

#### History: how the confound was found (2026-08-22)

The v2.46.5 revision observed the settled share jumping 57.6% → 80.6% across the 07-25 transition but could not attribute it. An experiment re-gated pre-transition plans at their contemporaneous commits and **returned no attribution**: its first target's six unresolved premises were all execution-gated, so no model could have moved them. The diagnosis — `no_movement` pooled two populations that respond to a better model in opposite ways — produced a schema change rather than a result: the `model`, `effort` and split fields shipped in v2.48.0. ⚑ **A pre-mortem checks the premises you wrote; it cannot check the one you did not think to write.** Full record: `logs/experiments/2026-08-22-attribution/RESULT.md` in the author's knowledge folder.

Load-bearing facts of the 07-25 analysis, unchanged on today's corpus (full version in commit `91d8a4b`):

- **The step is dated.** Needs-changes 68.2% across Jul 1–24 → 87.8% across Jul 25–31. Unresolved-per-examined ran 38.7% → 35.2% → 36.7% (May–July) and halved to 17.7% in August.
- **June's low needs-changes rate (63%) was the least-checked month, not the cleanest.** It had the fewest premises examined per run (3.05) and the fewest falsifications (0.23 per run) of any month.

| Gate yield, per run | Opus 4.8 (Jul 4–24, n=87) | Opus 5 (Jul 25–Aug 22, n=230) | Change |
|---|---:|---:|---:|
| Premises examined | 3.49 | 4.37 | +25% |
| Share of them settled | 57.6% | 79.9% | +22 pts — composition unmeasurable for the 4.8 era |
| **False premises caught** per run | 0.30 | 1.00 | **3.3×** |

| Candidate cause of the 07-25 verdict jump | Result |
|---|---|
| `/auto` arc adoption | Ruled out — the rate was already 87.8% in Jul 25–31, before adoption took off |
| Plan size | Ruled out — August ≈ June in mean steps |
| Work mix | Real but minority — 13–33% of the change |
| Skill definition | Ruled out — one unrelated +1-line commit |
| Reasoning-effort level | Ruled out for July — `xhigh` share 70% before, 71% after (transcript-derived) |

#### The verdict distribution — still not a quality measure

Of 2,441 `/prospect` runs carrying a verdict:

| Verdict | Count | % |
|---|---:|---:|
| **PROCEED-WITH-CHANGES** | 2,065 | **84.6%** |
| PROCEED (clean) | 321 | 13.2% |
| HOLD / kill | 55 | 2.3% |

**Signal strength: HIGH** for falsifications per run and for the structural/capability split. **The plan-quality-trend reading remains withdrawn** — finding #3 is now the strongest reason why.

### 3. The verdict on an unfalsified plan is not a model property

**What the last revision found (carried from 2026-10-21, not re-derived).** Adjacent 21-day windows either side of the Opus 5 → Opus 5.5 transition, restricted to each window's own model:

| Per `/prospect` run | Opus 5 (Sep 2–22, n=565) | Opus 5.5 (Sep 23–Oct 13, n=375) | Change |
|---|---:|---:|---:|
| Premises examined | 4.36 | 4.78 | **+10%** |
| Addressable share settled | 99.0% | 99.5% | +0.5 pts |
| **False premises caught** | **1.01** | **0.96** | **flat** |
| Needs changes | 94.0% | 87.5% | −6.5 pts |
| Needs changes, runs with **zero** falsified premises | 90.8% | 69.9% | −20.9 pts |

It ruled out work mix, plan size, skill definition, detection sensitivity and (on harness-recorded effort) reasoning effort, and concluded that Opus 5.5 assigns verdicts to unfalsified plans differently. The full analysis, including its effort-provenance table and the bounds on its small matched-effort cells, is in that revision (commit `9aa03e8` in this file's history).

**What happened next, same model throughout.** Three windows of Opus 5.5 runs, split at the v2.57.0 effort-recording release and at the 2.59.x install (2026-11-19):

| Opus 5.5, per `/prospect` run | A: Sep 23–Oct 21 (n=444) | B: Oct 22–Nov 18 (n=277) | C: Nov 19–Dec 4 (n=119) |
|---|---:|---:|---:|
| Premises examined | 4.77 | 4.94 | 5.43 |
| False premises caught | 0.97 | 1.12 | 0.94 |
| Addressable share settled | 99.4% | 99.6% | 99.4% |
| Mean plan size (steps) | 7.4 | 7.7 | 7.6 |
| Needs changes | 86.7% | 85.6% | **95.8%** |
| Needs changes, ≥1 falsified premise | 97.8% | 100.0% | 98.6% |
| Needs changes, **zero** falsified premises | 68.6% | **58.3%** | **91.5%** |
| Harness-recorded effort | 65% (`high` 93%) | 98% (`high` 98%) | 98% (`high` 97%) |

Testing the B → C rise against the usual rivals:

| Candidate cause | Test | Result |
|---|---|---|
| **Model** | — | **Ruled out by construction** — one model throughout. |
| **Reasoning effort** | Harness-recorded effort | **Ruled out.** `high` on 98% of runs in both windows; at `high` only, 85.2% → 95.7%. |
| **Work mix** | B's per-project rates on C's mix | **Ruled out.** Predicts 85.4%; observed 95.8%. The dominant project alone went 87% → 96%. |
| **Plan size** | Mean steps | **Ruled out.** 7.7 → 7.6. |
| **Detection** | Addressable share settled; falsifications per run | **Ruled out.** Both flat. |
| **Skill definition** (2.59.0 added command receipts, a human-only decisions table and a confirmed-BLOCKER rule) | Do C's runs use the new features? | **Not supported.** 16 of 119 C logs show receipts and 6 a cold round. Among C's zero-falsified plans, those with receipts asked for changes *less* often (67%, n=6) than those without (95%, n=41). |

The weekly series shows the same instability without any step to pin it to: needs-changes on zero-falsified plans ran 71, 72, 60, 62, 67, **36**, 74, 61, 84, **92**% across the ten weeks from 2026-09-21.

⇒ **The last revision's "change in how Opus 5.5 assigns verdicts" is withdrawn.** The model, its effort, the work mix, plan size and detection were all held fixed, and the same rate moved by 34 points. Whatever drives the verdict on an unfalsified plan, it is something these logs do not record. Sampling C's zero-falsified needs-changes runs shows real defects being sent back (a mutation set missing a member, an unimported symbol in a snippet, a version read from a stale doc, a seed salt left unpinned), so the high rate is not obviously wrong either.

**Did the clean verdicts hold up? (the last revision's open trigger).** 746 of 1,066 retrospects name the prospect log they close. Joining on that link:

| Plans later retrospected | n | ≥1 fix absent from the bundle | ≥1 outcome invalidated | Every linked retrospect closed |
|---|---:|---:|---:|---:|
| Opus 5.5, clean PROCEED | 69 | **0 (0%)** | 2 (3%) | 31 (45%) |
| Opus 5.5, needs changes | 557 | 8 (1%) | 11 (2%) | 168 (30%) |
| Split era (≥ 2026-08-26), clean PROCEED | 82 | 0 (0%) | 2 (2%) | 33 (40%) |
| Split era, needs changes | 932 | 52 (6%) | 12 (1%) | 335 (36%) |

Clean-verdict plans did not later draw more retrospect findings than needs-changes plans. ⚠ **Bounds:** linkage is not random (which plans get retrospected is a choice), clean plans may be simpler work, and the event counts are single digits. This rules out gross leniency; it cannot rank the two verdict rates.

**Signal strength: HIGH** that the verdict rate moves for an unrecorded reason; **LOW** on what that reason is.

### 4. Failure-mode pattern recognition (pattern libraries)

| Metric | Value |
|---|---:|
| Canonical patterns across the three cross-cutting libraries (retrospect 564 · prospect 394 · overbuild 6) | **964** (`usage-metrics.sh`; was 831) |
| Project-scoped definition files | 12 libraries + 91 pattern topic files |
| **Pattern hits recorded across gate logs** | **8,023** across 3,061 of 3,906 gate logs (78%) |
| Canonical patterns that have fired ≥1× | **772 of 962 (80%)** (heading census) |

Most-hit patterns:

| Hits | Pattern |
|---:|---|
| 549 | `guard-scoped-to-the-wrong-unit` |
| 151 | `architectural-claim-without-source-trace` |
| 128 | `census-bound-by-idiom-not-behaviour` |
| 115 | `open-sub-decisions-carried-into-execution` |
| 96 | `empty-result-cannot-distinguish-absent-from-mis-scoped` |
| 87 | `instrument-wrong-before-subject-wrong` |
| 74 | `green-gate-only-covers-its-sample-set` |
| 71 | `new-artifact-without-consumer-trace` |

**Canonicalization.** Across all three cross-cutting libraries and every project library, **164 of 757 recurring names (hit ≥2×) are undefined (22%), carrying 647 of 8,023 hits (8.1%)** — essentially unchanged from 21% / 7.4%. Some of those are spelling variants of defined names (underscores for hyphens) or names of private memory notes cited as patterns, so the true gap is smaller.

⚠ **New: the libraries have outgrown being read whole.** `retrospect-patterns.md` is 1.9 MB and `prospect-patterns.md` 1.3 MB. **22 gate logs since September record that a library could not be loaded whole** (1 in September, 5 in October, 15 in November) and was searched by heading keyword instead. A pattern whose heading does not contain the words the gate thought to search for is now invisible to that run. That is a recall cost that grows with every pattern added, and nothing in the plugin measures it yet.

**Signal strength: HIGH** for the library's catch rate; **MEDIUM** for the library as a complete taxonomy; recall at current size is **unmeasured**.

### 5. Validation discipline

**(a) Per-fix verdicts.** Of 1,066 retrospects, **1,054 (98.9%) record explicit per-fix verdicts** (✅/KEEP/REVERT/REVISE). Stable across six revisions and two model transitions — still the most stable number here.

**(b) Retrospect outcome distribution.** Of 1,036 retrospects carrying an `overall_outcome`:

| `overall_outcome` | Count | % |
|---|---:|---:|
| closed | 458 | 44.2% |
| partial | 375 | 36.2% |
| mixed | 181 | 17.5% |
| unresolved | 20 | 1.9% |
| other (`validated`, `resolved`) | 2 | 0.2% |

"closed" by month: **31% (May) → 66% → 49% → 39% → 46% → 41% → 26% (November)**. Same caution as before — a retrospect that verifies more finds more residual work. **Do not read it as a trend.**

**(c) `/preflight`.** **358 logs since 2026-08-12**, falling with overall volume (163 in September, 41 in November). ⚠ **Still not measurable as a gate:** 134 logs (37%) carry no frontmatter verdict, and those that do use 19 distinct leading tokens (`READY`, `READY-WITH-LIMITS`, `READY-WITH-STATED-LIMITATIONS`, …). The closed vocabulary the last revision called for has not shipped.

**Signal strength: HIGH** for per-fix-verdict presence; the outcome series is not a trend; `/preflight` is unmeasured pending a schema.

### 6. Knowledge promotion gate (audit cadence + dispositions)

| Metric | Value |
|---|---:|
| Audit passes (self-numbered ordinal, authoritative) | **135** (was 129) |
| Dated entries in `logs/knowledge-audit-log.md` | 97 |
| Materialized `archive/audit-<date>/` sweeps | **60** (was 54) |
| Canonical corpus | **1,075 files** across the six content dirs, README files excluded (`usage-metrics.sh`) |

> **Corpus-count reconciliation.** The last revision's 998 counted every `.md` in the six content dirs; the same count today is 1,116 (`approaches` 140 · `references` 120 · `projects` 810 · `rules` 8 · `guides` 17 · `decisions` 21, archive subfolders excluded). `usage-metrics.sh` excludes README files and reads 1,075. Both are right in their own unit; 1,075 is the one `/audit usage` reproduces. The whole knowledge folder is 583 MB (was 2.1 GB).

The promotion *rate* stays retired as a comparable series: since the 126th pass each entry is dispositioned into one of several outcomes (PROMOTED, HOMED, DISPOSITIONED, CLEARED), and per-pass rates reflect what each pass read. The constant the gate enforces: **every entry is read and dispositioned by a human-ruled process before anything loads into future sessions.**

**Signal strength: HIGH** for cadence; promotion rate withdrawn as a series.

### 7. Convergence speedup (single real-session example)

| Metric | With ARIA's Active Knowledge Surfacing | Pre-fix baseline |
|---|---:|---:|
| Turns to converge on correct fix | **5** | 9 |
| Reduction | **44%** | — |

No new controlled convergence data. **Signal strength: MEDIUM** — single data point, not an A/B test. Read it beside the measured 8% take-up of surfaced files in the cost surface: the mechanism can pay off, but it usually is not used.

### Summary — what ARIA measurably improves

1. **Catching false premises before execution.** 2,069 premises measured false across 2,440 `/prospect` runs — about one per run, steady for four months. A floor: ~30% of change requests come from other defects.
2. **Settling what can be settled.** ~99% of the premises a reasoning pass can settle; the remainder is ~95% execution-gated.
3. **Catching work that did not actually ship.** 199 fixes believed shipped were absent from the bundle; 20 outcome claims invalidated outright.
4. **Examining more of each plan as models improve.** Premises examined per run rose at both transitions (3.49 → 4.37 → 4.78) and reached 5.38 in November.
5. **Post-ship verification honesty.** 98.9% of retrospects carry explicit per-fix verdicts.
6. **Failure-mode pattern recognition.** 964 canonical patterns, 80% of them demonstrably fired, 8,023 recorded hits across 78% of gate runs.
7. **Knowledge accumulation discipline.** Every backlog entry dispositioned by a human-ruled audit across 135 passes into a 1,075-file corpus.
8. **Diagnostic convergence speed.** 44% turn-count reduction on at least one real session.

### Summary — what ARIA does NOT measurably improve

1. First-time, novel-domain code quality (no corpus to draw from)
2. Single-edit decisions (Rule 22 ceremony cost > benefit at this scale)
3. Cross-developer applicability (N=1 evidence base)
4. Long-tail decision quality (months-out value uncomputable here)
5. Counterfactual "would have been wrong" cases — narrowed but not closed by falsified premises
6. **Answers informed by surfaced knowledge, as currently used** — the pointers arrive on most prompts and are mostly not read

**And one measurement limit, not a shortfall:** the **trend in underlying plan quality** is not measurable from this corpus. The verdict rate moved by 34 points with every recorded variable held fixed (finding #3). Nothing here indicates the plans or the gates got worse.

---

## When ARIA pays off

ARIA is **net-positive in token cost, wall-clock, AND output quality** when sessions meet at least one of:

1. **Codemap-bearing project.** The codebase has a CODEMAP.md and you don't already hold the structural model.
2. **Persistent-arc work.** Multi-session work where this session's decisions get referenced next session.
3. **Critical-path editing.** Auth, migrations, schemas, routing, external services — asymmetric failure cost. The recent corpus is mostly this work, and the gates have falsified ~1 premise per run on it for four months.
4. **Knowledge-corpus intersection.** Work touches a domain with 5+ relevant promoted files.
5. **A high-capability model to spend.** Measured at both transitions: each model step increased how much of a plan the same gate definition examined. ARIA's gates are **leverage on model capability**, not a substitute for it.

## When ARIA does NOT pay off

1. **Single-file or scratch work.** Rule 22 ceremony outweighs benefit for trivial changes.
2. **Greenfield + first-time domain — *only for token math*.** Corpus-based savings aren't there yet; Rule 22 and `/prospect` still fire from session 1.
3. **No-edit conversational work.** Per-edit cost doesn't fire, but the ~11,550-token fixed cost (mostly cache-eligible) and the per-prompt surfacing cost remain.

### Early-adopters

A fresh default install pays ~11,550 model-delivered tokens per session from session 1 — ~4,800 for skill discovery, ~6,500 for the working rules, ~200 for resolved values. Most of it is cache-eligible in a warm session. Per-prompt surfacing starts once a knowledge index exists. The user-rules digest (~2,500 tokens at 29 rules) applies only once you author rules.

**Quality benefits carry no early-adopter cost.** Rule 22 edit discipline, `/prospect` and its Evidence-Sourcing Pass, `/retrospect` per-fix validation, `/preflight` and the pattern libraries ship with the plugin and apply from session 1. **None of the headline quality numbers depend on corpus size** — falsified premises are caught by measuring the codebase in front of the gate, not by consulting accumulated knowledge.

**Where the token-savings curve crosses** — roughly when the corpus reaches:
- **~50+ promoted knowledge files**
- **3+ CODEMAPs** across active projects
- **Audit cadence sustained** at ≤14 days

Token break-even at an estimated **~3–5 weeks** (unchanged estimate; the fixed cost moved ~6%).

---

## Decision-quality benefit vs token math

The token math captures only *direct context costs and savings*. It does not capture prevented re-ship cycles, corrected architectural claims, or failure-mode recognition.

**The evidence is a count, and the count is steady.** 2,069 specific false premises caught before execution and 199 specific fixes caught as never-shipped. The rate — about one falsified premise per run — held through four months, a model change and a sharp fall in volume. Those are errors that would otherwise have surfaced during or after execution, at multiples of the cost. And the count understates the catch: about a third of the plans sent back had nothing falsified and were sent back for something else.

**The split sharpens what the gates are for.** The pre-mortem's remaining blind spot is not reasoning but *execution*: ~95% of what it cannot settle needs something run, installed, observed or decided by a person. That is the case for the full chain — `/prospect` before, `/preflight` at the end, `/retrospect` after — rather than any one gate.

For workflows where decision quality matters more than token cost — most operationally applied AI coding work — the case for ARIA is stronger than the token-only math suggests, and strongest on the asymmetric-cost work where a plan's premises are most expensive to get wrong.

---

## What this analysis is NOT claiming

- **Not a "use ARIA universally" recommendation.** Match the tool to the workflow.
- **Not a controlled-study claim.** N=1 evidence base. No A/B comparison. No inter-developer variance data.
- **Not a claim that anything got worse.** The needs-changes rate has risen and fallen several times; none of those movements is a quality signal (findings #2 and #3).
- **Not a claim about the trend in underlying plan quality, in either direction.**
- **Not a claim about why the verdict on an unfalsified plan moves.** The last revision's model attribution is withdrawn; no replacement cause is offered.
- **Not a controlled model comparison.** Both transitions are observational before/after on one author's corpus.
- **Not a claim that the structural/capability split is exact.** It is the gate's own classification, sample-audited at ~12 of 15 clearly correct.
- **Not a claim that a falsified premise equals a prevented bug.** It equals a plan whose stated basis was wrong, corrected before execution.
- **Not a claim that surfacing's 8% take-up means its ranking is bad.** Low take-up fits poor ranking and also fits a model rightly skipping files it does not need; this pass did not separate the two.
- **Not a "tokens-only" verdict.** Decision-quality benefits are real but not directly tokenizable.
- **Not a "use ARIA without modification" recommendation.**

## Revision triggers — when to re-evaluate

- ⭐ **The verdict on unfalsified plans.** It moved 58% → 92% under one model, one effort level and one work mix. Recording more of a run's context (the plan's own type, whether it was a spec or a plan, which skill version ran) is the only way to attribute the next move. Until then, report the verdict rate split by falsified/unfalsified and never as a trend.
- ⭐ **Surfacing take-up.** 8% of named files read. Test whether the read files were the relevant ones and whether the skipped ones were irrelevant: if ranking is poor, fix ranking; if the model rightly skips, shrink the injection. Either way the ~90-token-per-prompt cost should buy more than it does.
- ⭐ **Pattern-library size.** 1.9 MB and 1.3 MB; gates now search headings by keyword. Measure recall at this size (does a run find a known-relevant pattern whose heading lacks its search words?) before the libraries grow further, and consider an index the gate can query.
- ⭐ **Settling is saturated.** With addressable-settled at ~99%, watch **premises examined per run** and **falsifications per run**. If falsifications per run drop while premises examined holds, that is the first candidate signal of better plans rather than better detection. (Not seen: November examined more and caught slightly more.)
- ✅ **CLOSED — the external-fetch hook timeout** (fired 2026-10-20; fixed in v2.57.0; 0.56–0.62 s on the same four hosts).
- **The session model or reasoning-effort level changes.** Run matched-effort comparisons on harness-recorded rows only (51% of model-bearing runs, and every run since 2026-10-22 except `unrecorded`).
- **The skill-discovery budget.** Live 19,259 B against 19,968 B, ~3.6% headroom.
- **The always-on rules digest** grew 12% this window (~6,500 tokens per session, and per subagent by design). Re-measure its bytes every release.
- **`/preflight` needs a closed verdict vocabulary and a frontmatter verdict on every log** — still owed since the last revision.
- **Gate frontmatter consistency.** The structural/capability split does not sum to the pooled `no_movement` on a few logs; outcome tallies over-count candidates by 1.2% in aggregate; `sourcing_pass:` is written in two syntaxes. A validator at write time would remove all three.
- **Gate volume.** November ran at 28% of September's volume. The yield per run held, but every monthly figure from here on rests on smaller samples.
- Your active project count drops below ~3, or audit cadence stretches beyond ~14 days.
- A future Claude Code version ships a competing memory primitive, or Anthropic ships a category-aware MCP capability-probe API (ADR-015 anticipates this).
- **Hook output channels change.** If Claude Code changes which hook fields reach the model, re-run the channel check below before trusting any SessionStart figure.

---

## Reproducing the measurements

⚠ **Four harness traps cost this pass a void measurement before they were caught; each is named below.** Set `KB` to your configured knowledge folder first.

```bash
KB=~/Projects/knowledge   # your configured knowledge folder
```

**First instrument: `/audit usage`.** Since v2.57.0, `scripts/usage-metrics.sh` reports the yield totals, retrospect bundle and claim counts, pattern library sizes, fixed-cost bytes and audit passes. On this corpus it agrees exactly with the reproduction script below. Use it as the second instrument on any census.

### Cost side

**Measure what reaches the model, not what a hook prints.** Check the channel in a real session transcript first:

```bash
python3 - ~/.claude/projects/<project>/<session-id>.jsonl <<'PY'
import json, sys, collections
c = collections.Counter()
for i, line in enumerate(open(sys.argv[1])):
    if i > 80: break
    a = (json.loads(line).get('attachment') or {})
    if 'hook' in str(a.get('type')): c[a.get('type')] += 1
print(c)   # hook_additional_context reaches the model; hook_system_message does not
PY
```

Then measure the model-delivered pieces:

```bash
wc -c plugin-claude-code/rules/aria-rules.md
total=0
for f in plugin-claude-code/skills/*/SKILL.md; do
  b=$(awk '/^description:/{flag=1; print; next} flag && /^[a-z_-]+:/{flag=0} flag {print}' "$f" | wc -c)
  total=$((total+b))
done; echo "$total bytes (~$((total/4)) tokens)"
grep -n 'ARIA_SKILL_BUDGET=' release.sh
```

⛔ **Run hooks with an isolated `HOME` and `TMPDIR`.** The SessionStart hook writes `~/.claude/rules/`, and since v2.58.0 it also deletes aged files in the per-user state directory under `TMPDIR`, whichever session wrote them. Write the hook's output straight to a file: `echo "$out"` in zsh interprets the JSON's `\n` escapes and corrupts it.

```bash
H=$(mktemp -d); mkdir -p $H/.claude $H/tmp; cp ~/.claude/aria-knowledge.local.md $H/.claude/
printf '{"session_id":"probe1","source":"startup"}' \
  | HOME=$H TMPDIR=$H/tmp CLAUDE_PLUGIN_ROOT=$PWD/plugin-claude-code \
    bash plugin-claude-code/scripts/session-start-check.sh > $H/out.json
python3 -c "import json,sys; d=json.load(open(sys.argv[1])); print(len(d.get('systemMessage','').encode()), len(d['hookSpecificOutput']['additionalContext'].encode()))" $H/out.json
```

**Same-state attribution differential.** Check out the old version in a detached worktree rather than copying individual scripts — the hooks source shared libraries:

```bash
git worktree add --detach /tmp/aria-old <old-ref>
# run each hook from both trees against the same isolated HOME/TMPDIR
git worktree remove /tmp/aria-old
```

**Latency is measured side by side, never against a recorded number.** This pass found the unchanged v2.56.0 hooks ~30% slower than their October figures — machine state. Four traps, each of which produced a silent 0-byte "result":

1. ⛔ **Send compact JSON.** Several hooks read stdin with `grep '"key":"value"'`. Python's `json.dumps` default writes `"key": "value"`, which those hooks do not match, so they exit at once. Use `separators=(',', ':')`.
2. ⛔ **Pre-create the state directory** (`$TMPDIR/aria-knowledge-<uid>`, mode 700) or run SessionStart first. Hooks that need it exit silently when it is absent.
3. ⛔ **Use a fresh session id per surfacing run.** `prompt-context-check.sh` de-duplicates against a per-session ledger, so runs 2–5 time the "nothing new" path.
4. ⛔ **Every fetch-hook probe needs a positive control in the same run**: a one-file knowledge folder that mentions the probed host must produce a deny. Traps 1 and 2 were caught only because that control failed; without it, eight 0-byte probes read as eight uncovered hosts.

**Per-prompt surfacing cost.** Over transcripts in a date range: count typed user prompts, `hook_additional_context` records from `UserPromptSubmit` containing `ARIA ACTIVE`, their bytes, and, for each named file, whether any `tool_use` input before the next typed prompt contains its path or basename. Report that last figure as an upper bound on reads.

### Quality side

**Measure gate yield first**, and split `no_movement` by cause where the split exists:

```bash
python3 - <<'PY'
import glob, re, os
KB = os.path.expanduser('~/Projects/knowledge')
LO, HI = '2026-09-23', '2026-10-13'
n = c = f = nm = cap = st = 0
for p in glob.glob(f'{KB}/logs/prospect/*.md'):
    m = re.search(r'/(2026-\d\d-\d\d)', p)
    if not m or not (LO <= m.group(1) <= HI): continue
    t = open(p, encoding='utf-8', errors='replace').read()
    if not t.startswith('---'): continue
    fm = t[3:t.find('\n---', 3)]                        # first frontmatter block only
    if not re.search(r'^overall_verdict:', fm, re.M): continue
    if (inl := re.search(r'^sourcing_pass:\s*\{(.*)\}', fm, re.M)):   # inline form
        kv = {k.strip(): int(v) for k, v in (x.split(':', 1) for x in inl.group(1).split(',') if ':' in x)
              if v.strip().isdigit()}
        g = lambda k: kv.get(k, 0)
    elif re.search(r'^sourcing_pass:\s*$', fm, re.M):  # indented block form
        g = lambda k: int(x.group(1)) if (x := re.search(rf'^\s+{k}:\s*(\d+)', fm, re.M)) else 0
    else: continue
    n += 1; c += g('candidates'); f += g('upgraded_falsified'); nm += g('no_movement')
    cap += g('no_movement_capability'); st += g('no_movement_structural')
print(f"runs {n} | premises/run {c/n:.2f} | settled {100*(c-nm)/c:.1f}% "
      f"| addressable-settled {100*(c-nm)/(c-st):.1f}% | falsified/run {f/n:.2f} | cap {cap} struct {st}")
PY

# Model and effort mix — a frontmatter query
grep -h '^model:' "$KB"/logs/prospect/*.md  | sort | uniq -c | sort -rn
grep -h '^effort:' "$KB"/logs/prospect/*.md | sed 's/ *#.*//' | sort | uniq -c | sort -rn
grep -h '^effort:' "$KB"/logs/prospect/*.md | grep -oE '# (corrected )?from transcript' | sort | uniq -c

# Logs before v2.48.0 have no model field. Recover the model from transcript metadata while
# the transcripts survive, and state the sampling bound — a truncated window makes an era's
# start look later than it was:
#   for each ~/.claude/projects/*/*.jsonl: first record carrying message.model + timestamp

# Verdict distribution (some values carry trailing '#' comments)
grep -h '^overall_verdict:' "$KB"/logs/prospect/*.md | sed 's/#.*//' | awk '{print $2}' | sort | uniq -c
```

**Positive control for the yield script:** restricted to logs dated ≤ 2026-10-21, it reproduces the last revision's monthly figures for May through September to the decimal. October differs by 9 runs. 16 logs dated 2026-10-20/21 were committed after that revision measured, which is consistent with the corpus growing underneath a dated cap.

**Effort provenance is read by date.** A trailing `# from transcript …` comment marks a backfilled harness value. A bare value on a log dated 2026-10-22 or later was read from `$CLAUDE_EFFORT` by the runtime. A bare value earlier than that is the model's own report, which disagreed with the harness record on 24% of checkable logs.

**Attributing a verdict change.** In order: (1) adjacent non-overlapping windows, never a sliding split date; (2) a standardization decomposition for work mix — earlier per-project rates on the later mix; (3) the verdict rate at matched, harness-recorded effort; (4) the verdict rate split by whether the run falsified anything. Step 4 located both the 09-23 drop and the November rise in the same place — plans with nothing falsified.

**Joining verdicts to outcomes.** Retrospect frontmatter lists the prospect log it closes under `related:`. Match `logs/prospect/<file>.md` paths there against verdict-bearing prospect logs, then compare bundle-absent and invalidated counts by the prospect's verdict.

**Retrospect sourcing pass is NESTED.** Two sub-blocks (`bundle_marker`, `outcome`) at 4-space indent with different key names (`upgraded_verified` / `upgraded_not_in_bundle` vs `upgraded_validated` / `upgraded_partial` / `upgraded_invalidated`). They share `candidates` and `no_movement`, so a flat sum silently merges them.

**Audit passes are not `## `-delimited.** Read the self-numbered ordinal:

```bash
grep -oE '[0-9]+(st|nd|rd|th) pass' "$KB"/logs/knowledge-audit-log.md \
  | grep -oE '^[0-9]+' | sort -rn | head -1          # authoritative pass count
grep -cE '^- \*\*Date:\*\*' "$KB"/logs/knowledge-audit-log.md   # dated entries
ls -1d "$KB"/archive/audit-* | wc -l                             # materialized sweeps
```

**Scope `patterns_hit` to its own block.** Parse only the lines under `patterns_hit:` (inline `[a, b]` and block-list forms both appear).

**Pattern definitions live in THREE cross-cutting libraries, plus the project ones.** Glob every `rules/*-patterns.md` and every project library before claiming a name is uncanonicalized, and accept both `##` and `###` headings:

```bash
for f in "$KB"/rules/*-patterns.md; do
  printf '%-28s %s\n' "$(basename "$f")" "$(grep -cE '^#{2,3} `?[a-z0-9]+(-[a-z0-9]+)+`?\s*$' "$f")"
done
```

> **General note:** every census here needs a **positive control in the same invocation**. A 0 is indistinguishable from a broken pattern, a missing path, a quoting error, or — as four of this pass's harness runs showed — an input format the subject silently ignores. An *exclusion* from a census is as much a claim as a count.

---

## Related

- [README.md](../README.md) — overall philosophy and feature surface
- [QUICKSTART.md](../QUICKSTART.md) — first-three-sessions walkthrough
- [non-goals.md](non-goals.md) — what ARIA explicitly does NOT do
- [release-validation.md](release-validation.md) — release-time validation patterns
