# ARIA Value Analysis — Evidence Digest

**Last updated:** 2026-10-21 · **Plugin version analyzed:** v2.56.0 (published 2026-10-20); gate-log effort read after the v2.57.0 backfill · **Evidence base:** N=1 (plugin author's projects)

*Re-derived on 2026-10-21: the corpus tables and findings #1, #2, #3 and #5. Carried from the 2026-10-20 measurement and not re-run: the cost surface and findings #4 and #6.*

This document summarizes measured and estimated evidence for whether ARIA is *objectively valuable* when added to Claude Code. It accompanies the [README](../README.md)'s "Evidence and limits" framing with concrete numbers.

> **Limits up front:** All evidence below is from the plugin author's own multi-project work. No controlled A/B study, no inter-developer variance data, no randomized model comparison. Treat these as **calibration anchors for high-capability reasoning models**, not universal claims — results on lower-tier models may differ.
>
> A gate's behaviour is a product of *its skill definition **and** the model executing it* — and until v2.48.0 only the first half was recorded. Since then every gate log records the model that ran it, so model transitions are now read from the logs rather than reconstructed from transcripts. **Reasoning effort** has been stamped from the runtime since v2.57.0, and older logs were backfilled from the transcript record of the write that created them. About a third of model-bearing runs still read `unrecorded`, because their transcripts no longer exist (see finding #3).

> **What changed since the 2026-08-22 (v2.46.5) revision.** The corpus grew ~2.5×: **2,033 `/prospect` runs carrying a verdict (2,073 logs), 851 `/retrospect` logs and 281 `/preflight` logs** (vs 811, 336 and none counted). Five things moved, and two of them are corrections. A sixth item records two corrections to this revision's own first draft:
>
> 1. ⭐ **The open question from last revision is answered — for the post-v2.48.0 era.** The `no_movement` tally now records *why* a premise stayed unsettled. Across **1,177 runs** that carry the split: of every premise the gate failed to settle, **94.0% are structural** (needs execution, an install, live data or a named human) and only **6.0% are capability-limited**. The gate now settles **~99% of the premises any reasoning pass could settle.** A sampled audit of the labels found ~12 of 15 clearly right (finding #2).
> 2. ⭐ **A second model transition, Opus 5 → Opus 5.5 on 2026-09-23, recorded by the logs themselves.** Premises examined per run rose 4.36 → 4.78 (+10%), the capability-limited residual more than halved, and **falsifications per run held flat (1.01 → 0.96)**. The needs-changes rate fell 94% → 88%, **and the fall survives at matched, harness-recorded effort** (`high`: 93.5% → 88.9%). It sits in plans where the gate falsified nothing: on those, Opus 5 still asked for changes 91% of the time and Opus 5.5 70%. That is a change in how the verdict is assigned, not in detection, and effort does not explain it (finding #3).
> 3. ⛔ **CORRECTION — every earlier revision's SessionStart cost was a cost the model never paid, and the guidance it carried never reached the model.** ARIA's original SessionStart hook emits `systemMessage`, which renders in the user's terminal and is not added to model context; this was found by transcript record type on 2026-08-25 and is re-confirmed in this revision's own session transcript. v2.48.0 moved the working rules into a user-scope rules file delivered through the instruction-file channel. **The model-delivered fixed cost is therefore now ~10,900 tokens (default config), up from a true ~4,900 — and the increase is the price of the rules actually arriving.** The previously published "~5,850" was neither the old delivered cost nor the new one.
> 4. ⛔ **CORRECTION — the pattern-canonicalization backlog was overstated.** Last revision reported 143 recurring pattern names undefined, "including the third-most-hit name". That census never read `rules/prospect-patterns.md`, which already defined that name (verified against the knowledge repo as of 2026-08-22). Re-counted across all three rule libraries, **125 of 607 recurring names are undefined, carrying 7.4% of hits** (finding #4).
> 5. ⚠ **A named revision trigger fired: the external-fetch hook's cost now exceeds its own timeout.** It greps the whole knowledge corpus (now 2.1 GB, 1.5 GB of it retained transcript captures). In 3 of 4 probes with real documentation hosts the scan took **7.5–32 s against a 5 s hook timeout**, so the harness cancels it and the hook never emits — the fetch proceeds and the protection is silently absent (see cost surface).
> 6. ⛔ **CORRECTION (2026-10-21) to this revision's first draft, twice:** (a) the yield census skipped the 37 prospect logs that write `sourcing_pass:` inline (`{ candidates: 3, … }`), so it counted 1,990 runs with a block where all but one of 2,033 carry one; (b) finding #3's matched-effort test used model-self-reported effort, which disagreed with the harness record on 24% of the logs that could be checked — re-run on harness-recorded effort, its "effort explains the verdict drop" reading fails.
>
> *(Prior lineage, retained for the decision trail: the v2.40.2 → v2.46.5 revision grew the corpus ~1.5×, introduced the Evidence-Sourcing Pass counts (401 falsified / 795 runs), located the Opus 4.8 → Opus 5 step on 2026-07-25, and retired the needs-changes rate as a plan-quality measure. The v2.30.1 → v2.40.2 revision grew the corpus ~1.9× and the pattern library 88 → 120. The v2.25.x → v2.30.1 revision grew the corpus ~1.6×. Earlier, v2.18.x → v2.25.x grew the corpus 10–13× and retired a small-sample "only 1 of 14 was clean" artifact. **Every revision through v2.46.5 counted SessionStart guidance as model-delivered cost; correction 3 above supersedes all of those figures.**)*

---

## TL;DR

| Question | Answer |
|---|---|
| **What's the core value?** | **Better code, fewer errors, fewer turns.** Higher accuracy + better reasoning + early error catching, compounding into less rework. Without ARIA, the same errors get shipped, then debugged, then re-fixed, then re-verified — each cycle is multiples of the token cost of catching it pre-execution. |
| **Does ARIA measurably improve Claude Code's output?** | **Yes — by direct count.** Across 2,032 `/prospect` runs the Evidence-Sourcing Pass **falsified 1,640 premises before execution**; `/retrospect` found **186 fixes believed shipped but absent from the bundle**. |
| **Are ARIA's gates getting more effective?** | **The 2026-07-25 step held, and one part of it has hit its ceiling.** Falsifications per run have sat at **~1.0 for three months** across ~2,000 runs and a second model transition. Settling is saturated: the gate settles **~99% of premises a reasoning pass *can* settle**; what remains unsettled is 94% execution-gated. |
| **So is the underlying *plan quality* improving?** | **Still not claimable.** Detection sensitivity and reasoning effort are both controlled for the Opus 5 → 5.5 transition, and the verdict rate still fell — at matched, harness-recorded effort too. The fall sits in plans where nothing was falsified: a change in how the verdict is assigned, not a measured change in plan quality. |
| **Won't better models make ARIA unnecessary?** | **The data still points the other way, with a sharper shape.** At both model transitions the same gate examined more of each plan (3.49 → 4.37 → 4.78 premises/run in adjacent windows), and settling reached its ceiling — and the gate is what aims that capability at the plan. The residual a better model *cannot* touch is execution-gated, which is the job of the execution-side gates (`/preflight`, `/retrospect`), not a reason to drop the pre-mortem. |
| **What does ARIA cost per session?** | **~10,900 tokens fixed + ~325 per edit** (default config, model-delivered). Heavy edit sessions: ~43K. With user-authored rules: up to ~13,400 fixed. Rules also load into subagents (by design; not measured here). |
| **What does ARIA save per session?** | **Direct: 0 to ~150K tokens** (typically 20–60K for corpus-engaged sessions). **Indirect (larger): work-shipped-wrong avoided.** At ~1 falsified premise per `/prospect` run (~3K tokens to run), avoided rework dominates the direct savings. |
| **What's the wall-clock impact?** | **~1–2% from hooks, unchanged since v2.46.5** when measured side by side (~450 ms per edit). Worst cases: an edit whose Rule 22 marker is not yet recorded can wait up to 40 s; the external-fetch hook costs up to its 5 s timeout per new rare surface. |
| **When does ARIA pay off?** | Multi-session work, established codebase, critical-path edits, domains with 5+ relevant promoted knowledge files, or a high-capability model to spend. |
| **When does ARIA NOT pay off?** | One-off scratch sessions, greenfield-first-session work, no-edit conversational sessions. |
| **What's the early-adopter cost?** | **Larger than last revision stated, and real.** A fresh default install pays ~10,900 tokens per session from session 1, mostly cache-eligible. Quality benefits also start at session 1; token break-even arrives at ~3–5 weeks of corpus growth. |

---

## What's measured vs estimated vs unmeasurable

| Axis | Fidelity | Method |
|---|---|---|
| **Token overhead** | Measured directly | Ran hooks, counted bytes, computed token equivalents (bytes/4) |
| **Which channel reaches the model** | **Measured directly (new)** | Transcript record type: `hook_additional_context` reaches the model, `hook_system_message` does not |
| **Token overhead *attribution*** | Measured directly | Old and new hooks run against identical, isolated state; diffed by segment |
| **Hook latency** | Measured directly | Old and new hooks timed side by side in one run, 5 runs each, minimum reported |
| **Token savings** | Estimated with named assumptions | Counterfactual: what each artifact replaces |
| **Wall-clock impact** | Qualitative + measurable subcomponents | Hook latency measurable; orientation/revision speedup estimable |
| **Errors caught pre-execution** | Measured directly | Evidence-Sourcing Pass frontmatter: candidates → validated / falsified / no-movement |
| **Why a premise stayed unsettled** | **Measured directly (new, since v2.48.0)** | `no_movement_capability` / `no_movement_structural`, classified by the gate at decision time; label accuracy sample-audited |
| **Gate effectiveness (yield) over time** | Measured directly | Premises examined, share settled, falsifications **per run**, by window |
| **Which model produced a gate run** | **Recorded (new, since v2.48.0)** | `model:` frontmatter field; earlier runs reconstructed from transcripts |
| **Which effort level produced a gate run** | **Partly recorded, from the harness (since v2.57.0)** | `effort:` is stamped from the runtime; older logs backfilled from the transcript record of the write that created them. Of 1,182 model-bearing prospect logs: 41% harness-recorded, 27% an unverifiable self-report, 32% `unrecorded` or missing |
| **Output quality** | Multiple measurable proxies | Verdict distributions, pattern recurrence, audit dispositions |
| **Plan-quality *trend*** | **Not measurable** | The Opus 5 → 5.5 verdict change survives matched effort and is unattributed (finding #3) |
| **Cross-developer applicability** | Not measured | N=1 only |
| **Long-tail value** | Not measured | Knowledge used 6+ months out is uncomputable in a session-scoped review |

---

## Corpus context — what was actually being measured

Numbers come from one author's gate logs over roughly five and a half months. Because the headline findings turn on *when* and *on what*, the shape of that corpus is part of the evidence:

| Month | `/prospect` runs (with verdict) | `/retrospect` logs | `/preflight` logs | Mean plan size (steps) | Session model |
|---|---:|---:|---:|---:|---|
| May | 82 | 43 | — | 10.3 | Opus 4.7 / 4.8 |
| June | 396 | 132 | — | 6.9 | Opus 4.8 |
| July | 156 | 92 | — | 8.4 | Opus 4.8 → **Opus 5 (from the 25th)** |
| August | 349 | 114 | 37 | 7.3 | Opus 5 |
| September | 851 | 364 | 163 | 7.1 | Opus 5 → **Opus 5.5 (from the 23rd)** |
| October (to 21st) | 199 | 106 | 81 | 7.6 | Opus 5.5 |

**Model timeline.** The 2026-07-25 Opus 4.8 → Opus 5 transition was reconstructed from transcript metadata last revision (bound: the most recent ~160 transcripts). The **2026-09-23 Opus 5 → Opus 5.5 transition is read directly from gate frontmatter**: Opus 5 logs run through 2026-09-23 (13 that day, 5 more through 2026-10-04), and Opus 5.5 begins the same day (82 logs on the 23rd). Small secondary populations: `claude-fable-5` (8), `claude-opus-4-8` (3), `claude-fable-5-1` (2). 891 logs carry no `model:` field — all logs before v2.48.0, plus 26 written after the field shipped.

**Work mix.** The window spans a design-system/CSS framework, this plugin itself, a client product monorepo, a mobile rebuild, a consumer mobile app, an agency-tooling workspace, and one mature production web/backend codebase. That last one dominates the recent corpus: **64% of August, 67% of September and 75% of October** prospect runs. Per-project decompositions are reported wherever a pooled figure could hide a mix shift.

**Volume is not uniform.** September alone is 42% of the prospect corpus. Per-month and per-window figures are reported throughout rather than pooled totals alone.

---

## Measured cost surface

> ⛔ **Read this first: which channel a payload uses decides whether it costs model tokens at all.** A SessionStart hook can return `additionalContext` (added to model context) or `systemMessage` (shown to the user, not to the model). Through v2.46.5, ARIA's only SessionStart hook used `systemMessage`. Its ~8–12 KB of guidance was rendered in the terminal and never reached the model, so earlier revisions counted a cost the model did not pay — and the rules it described were not in effect. Confirmed by transcript record type (`hook_system_message` vs `hook_additional_context`) on 2026-08-25. Re-confirmed in this revision's own session: the ~12 KB status payload is recorded as `hook_system_message` and is absent from model context, while the ~320-byte config line arrives as `hook_additional_context`.

### What the model is given each session (v2.56.0)

| Per-session fixed cost (model-delivered) | Bytes | Tokens | Applies |
|---|---:|---:|---|
| Skill-discovery surface (37 skills) | 19,756 | ~4,939 | always |
| Working-rules digest — `~/.claude/rules/aria-rules.md` | 23,425 | ~5,856 | always (post-`/setup`) |
| Resolved-config line (`additionalContext`) | ~320 | ~80 | always (post-`/setup`) |
| **Steady-state total (default config)** | **~43,500** | **~10,875** | |
| + user-authored rules digest — `~/.claude/rules/aria-user-rules.md` (29 rules measured) | 10,070 | +~2,518 | only if you author `rules/user-rules.md` |
| **Worst case (everything configured)** | | **~13,400** | |
| SessionStart audit/status nag (`systemMessage`) | 12,144 | **0** — user terminal only | always |

**How the rules arrive.** The `session-start-rules.sh` hook (added v2.48.0) writes the bundled digest to `~/.claude/rules/aria-rules.md`, guarded by a byte-compare so it rewrites only when the plugin's copy changes. Claude Code loads user-scope rules files through the instruction-file channel at session start. The hook itself emits only the resolved configuration values the file's conditional directives key on. Two consequences follow from that design, both stated in the hook's own design notes:

- **A rules file written mid-session reaches the *next* session, not the current one** — the instruction-file set is snapshotted at session start.
- **The rules also reach subagents**, which the hook channel does not. That multiplies the ~5,900-token digest by the number of delegated agents. *Not measured this pass* — stated from the design notes, not observed.

**What actually changed since v2.46.5.** Same-state differential, both hooks run against identical isolated state:

| | v2.46.5 | v2.56.0 | Δ |
|---|---:|---:|---|
| Skill-discovery surface | 19,541 B (36 skills) | 19,756 B (37 skills) | +215 B (`/audit rules`) |
| Model-delivered SessionStart content | **0 B** (all `systemMessage`) | ~23,745 B (digest + config line) | **+~5,936 tok — the rules arriving** |
| User-terminal SessionStart nag | 9,257 B | 12,144 B | +2,887 B, costs no model tokens |
| PostEdit advisory | 592 B | 592 B | — |

**Read the delta correctly.** The true model-delivered fixed cost at v2.46.5 was **~4,885 tokens** (skills only), not the ~5,850 published then. It is now **~10,875**. The skill surface is essentially flat; the whole increase is working rules that were previously generated and discarded. That is a cost increase *and* a behaviour increase — prior to v2.48.0 a default install ran without the rules the plugin advertises.

**Skill-discovery budget.** `release.sh` enforces 19,968 B. Live 19,756 B leaves **212 B (~1.1%) of headroom** — tighter than last revision's ~2%. The next skill addition forces trim-or-raise.

### Per-edit variable overhead

The PostEdit hook emits a **592-byte** advisory after every Edit/Write — unchanged since v2.18.x. With Claude's Rule 22 marker and scope-check responses, total per-edit overhead ≈ **325 tokens**. Since v2.53.3 the Rule 22 marker can travel in a Bash heredoc (`cat <<'R22'`) instead of visible text, because Claude Code 2.1.280 was measured (during v2.53.3) to stop persisting most assistant text blocks. When it does, that adds one Bash tool call per edit. *The added token cost of that call is not measured this pass* — the 325 figure covers the advisory and scope check only.

The PreEdit hook remains silent on compliant edits. ⚠ A synthetic invocation with no transcript returns a 292-byte fail-open diagnostic; it is not a real per-edit cost.

**Most of the hook surface costs latency, not tokens.** The plugin registers 20 hook entries across 9 events. On their happy path most emit 0 bytes — every per-Bash, per-Glob/Grep, per-prompt and per-Task hook in the latency table below did — so the enforcement they add is paid in milliseconds, not context.

### Total at typical edit volumes

| Edit count | Approximate total ARIA token cost |
|---:|---:|
| 10 (light session) | ~14,100 |
| 50 (moderate) | ~27,100 |
| 100 (heavy edit day) | ~43,400 |
| 200 (large refactor) | ~75,900 |

The fixed portion is cache-eligible if the session stays warm, reducing its effective input cost by roughly 10×.

### Hook latency

Measured **side by side in one run** (v2.46.5 hooks at the prior revision's commit and v2.56.0 hooks, same isolated state, minimum of 5). This is the instrument to trust. The same v2.46.5 per-edit hooks measured ~15% slower today than on 2026-08-22, which is machine state, not plugin change. Comparing to a recorded number would have read that as a regression.

| Hook | v2.46.5 | v2.56.0 | Fires on |
|---|---:|---:|---|
| `session-start-check.sh` | 580 ms | 720 ms | once per session |
| `session-start-rules.sh` | — | 219 ms | once per session |
| `pre-edit-check.sh` | 228 ms | 238 ms | per Edit/Write |
| `post-edit-check.sh` | 210 ms | 205 ms | per Edit/Write |
| `post-edit-tautology-check.sh` | 10 ms | 9 ms | per Edit/Write |
| `bash-cd-check.sh` | 179 ms | 193 ms | per Bash call |
| `pre-bash-r22-carrier.sh` | — | 9 ms | per Bash call |
| `pre-bash-write-check.sh` | 13 ms | 9 ms | per Bash call |
| `pre-explore-codemap-check.sh` | 12 ms | 16 ms | per Glob/Grep |
| `usage-threshold-inject.sh` | 267 ms | 246 ms | per user prompt |
| `task-context-check.sh` | 179 ms | 183 ms | per Task dispatch |
| `pre-external-fetch-check.sh` | see below | see below | per new external surface |

**Per-edit hooks did not grow** — ~450 ms combined either version, so ~23 s across 50 edits. Per-Bash cost is ~210 ms; the new carrier hook adds 9 ms of it. Still on the order of **1–2% of a 30-minute session**.

**Worst case per edit, by design since v2.54.0:** when the Rule 22 marker cannot be found in the carrier record, `pre-edit-check.sh` waits up to **40 s** for the transcript to flush before failing open, under a 45 s hook timeout. That wait exists because Claude Code writes a streaming response's lines late. In the normal path the carrier record is found immediately.

⛔ **The external-fetch hook has outgrown its timeout.** `pre-external-fetch-check.sh` greps the whole knowledge corpus to decide whether a local reference already covers an outbound fetch. Measured with four real documentation hosts (a payments API, a CLI's hooks reference, a UI framework, a web framework), each a fresh session:

| Probe | v2.46.5 | v2.56.0 | Emitted |
|---|---:|---:|---|
| Host 1 | 2.6 s | 2.5 s | 0 B |
| Host 2 | 8.3 s | 7.5 s | 0 B |
| Host 3 | 17.5 s | 31.7 s | 0 B |
| Host 4 | 18.2 s | 26.6 s | 0 B |
| Positive control: one-file corpus that mentions the probed host | — | fast | **443-byte deny naming the file** |

The hook is registered with a **5 s timeout**, and its own 4 s budget check runs only *after* the scan, so it cannot bound the scan. In 3 of 4 probes the harness would cancel the hook before it decides anything; the fetch proceeds and no pointer is shown. The slow scans are the ones where the term is absent from most large files — which is also where a single local note would be the only coverage, so **the protection is weakest exactly where it is most useful** (inference from how `grep -l` spends its time, not separately measured). The 0-byte results in the fast probes are not individually explained — over the 8-hit ambient cap or simply uncovered; the positive control shows the hook itself emits. The cost is driven by raw capture retention, not by promoted knowledge: the corpus is 2.1 GB on disk, **1.5 GB of it retained transcript captures**, against 998 promoted files. Last revision named "this hook scales with the corpus" as a revision trigger, measured at 1.7 s over 3,260 files; it has now fired.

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

**Alternative:** Load the whole knowledge folder (now **998 promoted files** across the canonical content dirs) or load nothing and ask blindly.
**With `/context <tag>`:** Selective load of 3–7 tagged files = ~30–60 KB.
**Per-event delta:** large reduction per use; the ratio grows as the corpus does.

### External-fetch interception

**Alternative:** Fetch a public doc page already mirrored in the corpus = one round trip plus the fetched page's tokens.
**With the interceptor:** a 443-byte pointer at the local reference, once per surface per session.
**Per-catch delta:** roughly the size of the avoided page (commonly 5–20K tokens). ⚠ **Currently realized only for surfaces whose scan finishes inside 5 s** — see the cost surface. On rare surfaces the catch cannot happen today.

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

Sample sizes are now ~140× the v2.18.x revision (2,033 `/prospect` runs carrying a verdict and 851 `/retrospect` logs, vs 14 and 15).

### 1. Errors caught before execution (Evidence-Sourcing Pass) — *strongest evidence in this document*

Both gates run an Evidence-Sourcing Pass that identifies unsupported premises in a plan and resolves each one against ground truth, recording the result in frontmatter. This is a **direct count of errors caught**, not a proxy.

Across **2,032 prospect runs** carrying a parseable block (both the indented form and the inline `sourcing_pass: { … }` form; this revision's first draft skipped the 37 inline logs):

| Outcome | Count | % of candidates |
|---|---:|---:|
| Candidate premises examined | **8,498** | — |
| Upgraded → **validated** | 5,165 | 60.8% |
| Upgraded → **FALSIFIED** | **1,640** | **19.3%** |
| No movement (not settled in-pass) | 1,783 | 21.0% |

*(The three outcomes sum to 101.1% of candidates: a handful of logs tally more outcomes than candidates. Reported as recorded rather than normalised.)*

**1,640 premises a plan depended on were measured false before any code was written** — up from 401 last revision, at roughly one per run since late July. A falsified premise is a plan whose stated basis was wrong, not a stylistic correction.

On the retrospect side the same machinery runs against shipped work:

| Retrospect sourcing outcome | Count |
|---|---:|
| Fix claims verified present in the shipped bundle | 1,808 |
| **Fix claims found ABSENT from the bundle** | **186** |
| Outcome claims validated | 1,636 |
| Outcome claims partially validated | 437 |
| Outcome claims **invalidated** | 17 |

**186 fixes were believed shipped and were not in the bundle** — a green local test says nothing about whether the change reached the artifact.

**Signal strength: HIGH.** Numerator and denominator are explicit in machine-readable frontmatter on 2,032 of 2,033 runs — all but one.

### 2. Gate effectiveness — the step held, and settling reached its ceiling

> **In plain terms.** A gate lists a plan's assumptions and tries to check each one. Each ends **confirmed**, **proven false**, or **couldn't tell**. Last revision showed the "couldn't tell" pile shrinking sharply after 2026-07-25 but could not say *why* — because "couldn't tell" mixed two different things:
>
> - **couldn't tell yet** — a sharper look would settle it
> - **can't be told from here** — it needs running code, an install, live data, or a person's decision
>
> The gate now records which one each time. **Almost all of what remains is the second kind.** The gate is settling nearly everything that thinking alone can settle; the rest needs something to be *run*.

#### The 2026-07-25 step held for three months

Per `/prospect` run, by month (denominator = runs carrying a sourcing block):

| Month | n | Premises/run | Share settled | **Falsifications/run** | Needs changes |
|---|---:|---:|---:|---:|---:|
| May | 82 | 5.27 | 61.3% | 0.77 | 84.1% |
| June | 395 | 3.05 | 64.8% | 0.23 | 62.8% |
| July | 156 | 3.81 | 63.3% | 0.51 | 74.4% |
| August | 349 | 4.33 | 82.3% | **1.02** | 92.6% |
| September | 851 | 4.46 | 85.4% | **1.01** | 91.8% |
| October | 199 | 4.83 | 84.2% | **0.93** | 82.4% |

The adjacent-window result from last revision (Opus 4.8 → Opus 5 on 2026-07-25; re-derived on today's corpus: premises examined 3.49 → 4.37, false premises caught **0.30 → 1.00 per run, 3.3×**) was a **step that persisted**, not a spike. About one falsified premise per run has held across ~2,000 runs and a second model transition.

#### What the split shows (1,177 runs since v2.48.0)

| | Value |
|---|---:|
| Runs recording the split | 1,177 (first: 2026-08-26) |
| Share of examined premises settled | 84.8% |
| Unsettled premises that are **structural** | **94.0%** (767 of the 816 the split classifies) |
| Unsettled premises that are **capability-limited** | **6.0%** (49) — 0.042 per run |
| **Settled share of *addressable* premises** (examined minus structural) | **99.0%** |

That retires last revision's open question for this era. The 15% of premises still unsettled are not a capability gap a better model will close. **They are execution-gated**, and the remaining headroom on "share settled" belongs to execution — `/preflight`, `/retrospect`'s bundle check, a test run — not to model capability. Retrospect shows the same shape: its unsettled bundle claims are 184 structural / 0 capability, and its unsettled outcome claims 341 structural / 4 capability.

⚠ **Bound: the classification is the model's own, made at decision time.** Last revision's audit found after-the-fact labels unreliable (3 of 5 `ATTEMPTED-FAILED` labels described execution-only work). This revision sampled **15 structural labels at random** from September–October logs. **12 clearly described execution-, data- or human-gated premises** (a held container harness, a live backend, future match outcomes, a golden that must be recorded by running). One read as a documentation question a sharper pass might settle, one was borderline, and one was a bare label with no reason. Even if ~1 in 15 structural labels is really capability-limited, addressable-settled stays ~98%. The conclusion survives the error rate; the exact 99.0% does not need to.

⚠ **Data-quality note.** 4 of 1,177 split runs carry a split that does not sum to the pooled `no_movement` (one omits the pooled field). Reported, not repaired.

#### History: how the confound was found (2026-08-22)

Last revision observed the settled share jumping 57.6% → 80.6% across the 07-25 transition but could not attribute it. An experiment re-gated pre-transition plans at their contemporaneous commits and **returned no attribution**. Its first target's six unresolved premises were all execution-gated, so no model could have moved them. A second sample settled 1 of 2. An audit of all 19 attributable targets found the window held roughly *one* genuinely capability-limited premise. The diagnosis — `no_movement` pooled two populations that respond to a better model in opposite ways — produced a schema change rather than a result: the `model`, `effort` and split fields shipped in v2.48.0 three days later. ⚑ The process note from that run still holds: **a pre-mortem checks the premises you wrote; it cannot check the one you did not think to write.** Full record: `logs/experiments/2026-08-22-attribution/RESULT.md`.

The 07-25 analysis itself, summarised because the step it located is the one that persisted. The full version — the half-month verdict series, the per-project table, and the failed split-date control — is in the prior revision of this file (commit `91d8a4b`). Its load-bearing facts, re-derived on today's corpus:

- **The step is dated.** Nearly the whole verdict jump landed in the seven days after 07-25: needs-changes 68.2% across Jul 1–24 → 87.8% across Jul 25–31. Unresolved-per-examined ran 38.7% → 35.2% → 36.7% (May–July) and then halved to 17.7% in August.
- **June's low needs-changes rate (63%) was the least-checked month, not the cleanest.** It had the fewest premises examined per run (3.05) and the fewest falsifications (0.23 per run) of any month. A rate that reads as "cleanest" when detection is weakest is why the verdict series was withdrawn as a quality measure.
- **The falsified share of *settled* premises also rose:** 9.5% (late June) → 15.4% → 23.2% (July halves) → 29.2% (early August). Better settling alone does not explain that; it stayed confounded between better falsity detection and plans that really contained more false premises. In the split era it sits at 23–28%.

| Gate yield, per run | Opus 4.8 (Jul 4–24, n=87) | Opus 5 (Jul 25–Aug 22, n=230) | Change |
|---|---:|---:|---:|
| Premises examined | 3.49 | 4.37 | +25% |
| Share of them settled | 57.6% | 79.9% | +22 pts — composition still unmeasurable for the 4.8 era (the split began 08-26). *If* the structural share was then what it is now (~15% of examined premises), most of the gain was capability; that premise cannot be checked. |
| **False premises caught** per run | 0.30 | 1.00 | **3.3×** |

| Candidate cause of the 07-25 verdict jump | Result |
|---|---|
| `/auto` arc adoption (ledgers 7 → 69) | Ruled out — the rate was already 87.8% in Jul 25–31, before the explosion |
| Plan size | Ruled out — August ≈ June in mean steps; size moves the wrong way |
| Work mix | Real but minority — 13–33% of the change; the rest was within-project |
| Skill definition | Ruled out — one unrelated +1-line commit |
| Reasoning-effort level | Ruled out for July — `xhigh` share 70% before, 71% after (transcript-derived; local transcripts begin 2026-07-06, so May/June carry no effort control) |

#### The verdict distribution — still not a quality measure

Of 2,033 `/prospect` runs carrying a verdict:

| Verdict | Count | % |
|---|---:|---:|
| **PROCEED-WITH-CHANGES** | 1,702 | **83.7%** |
| PROCEED (clean) | 278 | 13.7% |
| HOLD / kill | 53 | 2.6% |

The rate is downstream of detection, so last revision withdrew it as a quality trend in either direction. That withdrawal stands. Detection is now saturated, which removes the confound it was withdrawn for — but finding #3 shows the verdict still moving, for a reason that is neither detection nor effort.

**Signal strength: HIGH** for falsifications per run and for the structural/capability split (machine-recorded, sampled for label accuracy). **The plan-quality-trend reading remains withdrawn.**

### 3. The Opus 5 → Opus 5.5 transition (2026-09-23) — the first transition read from the logs

This is what last revision asked for: a model change measurable from gate frontmatter on day one. Adjacent 21-day windows, restricted to runs by the window's own model:

| Per `/prospect` run | Opus 5 (Sep 2–22, n=565) | Opus 5.5 (Sep 23–Oct 13, n=375) | Change |
|---|---:|---:|---:|
| Premises examined | 4.36 | 4.78 | **+10%** |
| Share settled | 84.8% | 85.8% | +1.0 pts |
| Addressable share settled | 99.0% | 99.5% | +0.5 pts |
| Capability-limited residual per run | 0.048 | 0.021 | more than halved (both tiny) |
| **False premises caught** | **1.01** | **0.96** | **flat** |
| Falsified share of settled premises | 27.4% | 23.4% | −4.0 pts |
| Needs changes | 94.0% | 87.5% | −6.5 pts |
| Clean PROCEED | 3.0% | 11.5% | +8.5 pts |

**What is solid:** Opus 5.5 examines ~10% more of each plan, and settling — already at its ceiling — moved to 99.5% of what is settleable. Falsifications per run did not change. Unlike 07-25, this transition did not move the error-catch rate, which is what a saturated detector predicts.

**What is not:** the needs-changes drop. Tested against the usual rivals:

| Candidate cause | Test | Result |
|---|---|---|
| **Work mix** | Standardization: earlier window's per-project rates on the later window's mix | **Ruled out.** Mix explains −0.3 of the −6.5 pt change; the rest is within-project (−5 to −11 pts in each of the three projects with n ≥ 15). |
| **Plan size** | Mean steps | **Ruled out — wrong direction.** Plans grew 7.1 → 7.5 steps, which predicts *more* changes, not fewer. |
| **Skill definition** | `git log` on `/prospect`'s SKILL.md | **Ruled out.** One 2-line change in the window, on 09-11, unrelated to strictness. |
| **Detection sensitivity** (last revision's confound) | Addressable share settled | **Ruled out.** 99.0% → 99.5% — flat. |
| **Reasoning effort** | Verdict rate at matched, **harness-recorded** effort | **Ruled out.** At `high`: Opus 5 93.5% (n=77) → Opus 5.5 88.9% (n=270). Putting Opus 5's per-effort rates on Opus 5.5's effort mix moves the rate only −0.2 pts; the other −4.1 is within effort. Counting every recorded value, self-reports included, gives the same answer (`high` 92.6% → 88.6%; −5.8 of −6.5 within effort). |

⛔ **This reverses the first draft of this revision**, which found the rate flat at matched effort (92.7% vs 93.3% at `high`) and the whole drop in `unrecorded` runs. Those values were self-reported by the model running the gate, which cannot see its own effort setting; on the logs that could be checked against the harness record, 24% of self-reports were wrong. v2.57.0 stamps effort from the runtime, and a backfill re-read older logs' effort from the transcript record of the write that created each one. How much of each window that reaches:

| Effort provenance | Opus 5 (n=565) | Opus 5.5 (n=375) |
|---|---:|---:|
| Harness-recorded (transcript stamp, or a self-report the transcript confirms) | 96 (17%) | 295 (79%) |
| Self-reported, not checkable (no transcript survives) | 211 (37%) | 13 (3%) |
| `unrecorded` | 254 (45%) | 67 (18%) |
| `effort:` field absent | 4 (<1%) | 0 |
| Mix of the harness-recorded runs | `high` 80% · `xhigh` 15% · `medium` 5% | `high` 92% · `xhigh` 7% · `medium` 1% |

**Where the drop does sit — plans in which nothing was falsified:**

| | Opus 5 | Opus 5.5 |
|---|---:|---:|
| Runs with ≥1 falsified premise → needs changes | 95.5% (n=381) | 98.3% (n=232) |
| Runs with **zero** falsified premises → needs changes | **90.8%** (n=184) | **69.9%** (n=143) |
| Same, harness-recorded `high` only | 95.2% (n=21) | 72.3% (n=94) |
| Share of runs with zero falsified premises | 32.6% | 38.1% |

⇒ **Effort does not explain the verdict change, and neither does detection.** When a premise is proven false, both models ask for changes almost every time. When nothing is false, Opus 5 still asked for changes on 91% of plans and Opus 5.5 on 70%. The shift is in how the verdict is assigned to an unfalsified plan. It is not evidence that the plans got better or worse; whether Opus 5.5's extra clean verdicts were right is a question for `/retrospect` (see revision triggers).

⚠ **Bounds.** The per-effort cells are small: Opus 5 has 96 harness-recorded runs, and the matched-`high` difference is about 1.4 standard errors on its own (the pooled −6.5 pts is about 3.3). 45% of the Opus 5 window still reads `unrecorded` because the transcripts that would date it are gone — but those runs asked for changes at the same rate as its recorded runs (94.5% vs 93.5%), so they do not hide a different result. The zero-falsification split is consistent across effort provenance; it is an observation of model behaviour on this one corpus, not a controlled comparison.

**Signal strength: HIGH** for premises examined and falsifications per run; **MEDIUM** for the verdict-assignment shift (it holds across projects and across effort provenance, but its matched-effort cells are small).

### 4. Failure-mode pattern recognition (pattern libraries)

| Metric | Value |
|---|---:|
| Canonical patterns, cross-cutting `retrospect-patterns.md` (`^## ` headings) | **474** (was 186 at the prior revision's commit; 185 reported) |
| Canonical patterns across all three cross-cutting libraries (retrospect 478 · prospect 347 · overbuild 6, `##`/`###` headings) | **831** |
| Project-scoped libraries | 7 `retrospect-patterns.md` files (59 headings) + 87 pattern topic files |
| **Pattern hits recorded across gate logs** | **6,336** across 2,453 logs (84% of all gate runs) |
| Canonical patterns that have fired ≥1× | **644 of 831 (77%)** |

Most-hit patterns:

| Hits | Pattern |
|---:|---|
| 467 | `guard-scoped-to-the-wrong-unit` |
| 139 | `architectural-claim-without-source-trace` |
| 106 | `open-sub-decisions-carried-into-execution` |
| 97 | `census-bound-by-idiom-not-behaviour` |
| 71 | `empty-result-cannot-distinguish-absent-from-mis-scoped` |
| 60 | `plan-spec-violates-its-own-invariant` |
| 58 | `new-artifact-without-consumer-trace` |
| 58 | `instrument-wrong-before-subject-wrong` |

⛔ **Correction to last revision's governance finding.** It reported 143 of 231 recurring names (hit ≥2×) undefined anywhere, "including the third-most-hit name in the corpus (61 hits)". That census read `retrospect-patterns.md` and the project libraries but **not `rules/prospect-patterns.md`**. That file has existed since 2026-05-08, held 123 patterns on 2026-08-22, and **defined that exact name** — checked against the knowledge repo at the revision's date. Re-counted across all three cross-cutting libraries and every project library: **125 of 607 recurring names are undefined (21%), and they carry 472 of 6,336 hits (7.4%).** The most-hit undefined name has 38 hits. Pattern naming does still outrun canonicalization, but the gap is about a fifth of the size stated, and it touches a small share of actual catches.

**Signal strength: HIGH** for the library's catch rate; **MEDIUM-HIGH** for the library as a complete taxonomy.

### 5. Validation discipline

**(a) Per-fix verdicts.** Of 851 retrospects, **839 (98.6%) record explicit per-fix verdicts** (✅/KEEP/REVERT/REVISE). Stable across five revisions (97% → 98% → 98.5% → 98.6%) and two model transitions — the structural measure it was last revision, and still the most stable number here.

**(b) Retrospect outcome distribution.** Of 821 retrospects carrying an `overall_outcome`:

| `overall_outcome` | Count | % |
|---|---:|---:|
| closed | 394 | 48.0% |
| partial | 302 | 36.8% |
| mixed | 106 | 12.9% |
| unresolved | 17 | 2.1% |
| other (`validated`, `resolved`) | 2 | 0.2% |

"closed" by month: **31% (May) → 66% → 49% → 39% → 46% → 46% (October)**. Same caution as before — a retrospect that verifies more finds more residual work. **Do not read it as a trend.**

**(c) `/preflight` (new to this analysis).** The executed pre-completion checklist, the gate aimed at what finding #2 shows is the real residual. **281 logs since 2026-08-12.** Of the 165 carrying a machine-readable `verdict`, 159 are READY-family, 4 are NOT-READY and 2 are PASS-with-a-qualifier. ⚠ **It is not yet measurable as a gate:** 116 logs (41%) carry no frontmatter verdict, and those that do use 18 distinct leading verdict tokens (`READY`, `READY-WITH-LIMITS`, `READY-WITH-STATED-LIMITATIONS`, …). A closed vocabulary is owed before its yield can be reported.

**Signal strength: HIGH** for per-fix-verdict presence; the outcome series is not a trend; `/preflight` is unmeasured pending a schema.

### 6. Knowledge promotion gate (audit cadence + dispositions)

| Metric | Value |
|---|---:|
| Audit passes (self-numbered ordinal, authoritative) | **129** |
| Dated entries in `logs/knowledge-audit-log.md` | 91 |
| Materialized `archive/audit-<date>/` sweeps | **54** (was 47) |
| Total canonical corpus | **998 files** across the six content dirs |

> **Corpus-count reconciliation (method unchanged).** 998 counts `.md` files in the six canonical content dirs (`approaches` 138 · `references` 111 · `projects` 703 · `rules` 8 · `guides` 17 · `decisions` 21), up from 952. A broad `.md` sweep of the whole folder returns **6,251** (was 3,260) — mostly gate logs and retained captures. The content-dir count remains the reproducible one.

⛔ **The promotion *rate* is retired as a comparable series.** Since the 126th pass the audit dispositions every entry into one of several outcomes — PROMOTED, HOMED (already covered; linked), DISPOSITIONED, CLEARED — where earlier passes reported promoted-or-not. Rates across the last four passes span 1% to 57% (126th 3/311 · 127th 47/181 · 128th 110/259 · 129th 36/63). That spread reflects what each pass read and the vocabulary in use, not gate strictness. Last revision's pooled 5.7% is not comparable to any of them. The constant the gate still enforces: **every entry is read and dispositioned by a human-ruled process before anything loads into future sessions.**

⚑ **The audit also measures itself.** The 127th pass found the backlog counter under-reporting the live population by 35% (117 counted, 181 true). That fed the v2.55.0 shape-agnostic counter.

**Signal strength: HIGH** for cadence; promotion rate withdrawn as a series.

### 7. Convergence speedup (single real-session example)

| Metric | With ARIA's Active Knowledge Surfacing | Pre-fix baseline |
|---|---:|---:|
| Turns to converge on correct fix | **5** | 9 |
| Reduction | **44%** | — |

No new controlled convergence data. **Signal strength: MEDIUM** — single data point, not an A/B test.

### Summary — what ARIA measurably improves

1. **Catching false premises before execution.** 1,640 premises measured false across 2,032 `/prospect` runs — about one per run, steady for three months.
2. **Settling what can be settled.** The gate settles ~99% of the premises a reasoning pass can settle; the unsettled remainder is 94% execution-gated.
3. **Catching work that did not actually ship.** 186 fixes believed shipped were absent from the bundle; 17 outcome claims invalidated outright.
4. **Examining more of each plan as models improve.** Premises examined per run rose at both transitions, in adjacent windows: 3.49 (Opus 4.8) → 4.37 (Opus 5) → 4.78 (Opus 5.5). (Not monotonic over the whole corpus — May's smaller sample averaged 5.27.)
5. **Post-ship verification honesty.** 98.6% of retrospects carry explicit per-fix verdicts — stable across five revisions and two model transitions.
6. **Failure-mode pattern recognition.** 831 canonical patterns across three libraries, 77% of them demonstrably fired, 6,336 recorded hits across 84% of gate runs.
7. **Knowledge accumulation discipline.** Every backlog entry dispositioned by a human-ruled audit across 129 passes into a 998-file corpus.
8. **Diagnostic convergence speed.** 44% turn-count reduction on at least one real session.

### Summary — what ARIA does NOT measurably improve

1. First-time, novel-domain code quality (no corpus to draw from)
2. Single-edit decisions (Rule 22 ceremony cost > benefit at this scale)
3. Cross-developer applicability (N=1 evidence base)
4. Long-tail decision quality (months-out value uncomputable here)
5. Counterfactual "would have been wrong" cases — narrowed but not closed by falsified premises

**And one measurement limit, not a shortfall:** the **trend in underlying plan quality** is not measurable from this corpus. Detection sensitivity and reasoning effort are both controlled for the 2026-09-23 transition, and the verdict still moved — in how a plan with no falsified premise is judged (finding #3). Nothing here indicates the plans or the gates got worse.

---

## When ARIA pays off

ARIA is **net-positive in token cost, wall-clock, AND output quality** when sessions meet at least one of:

1. **Codemap-bearing project.** The codebase has a CODEMAP.md and you don't already hold the structural model.
2. **Persistent-arc work.** Multi-session work where this session's decisions get referenced next session.
3. **Critical-path editing.** Auth, migrations, schemas, routing, external services — asymmetric failure cost. The recent corpus is mostly this work, and the gates have falsified ~1 premise per run on it for three months.
4. **Knowledge-corpus intersection.** Work touches a domain with 5+ relevant promoted files.
5. **A high-capability model to spend.** Measured twice now: each model step increased how much of a plan the same gate definition examined. ARIA's gates are **leverage on model capability**, not a substitute for it.

## When ARIA does NOT pay off

1. **Single-file or scratch work.** Rule 22 ceremony outweighs benefit for trivial changes.
2. **Greenfield + first-time domain — *only for token math*.** Corpus-based savings aren't there yet; Rule 22 and `/prospect` still fire from session 1.
3. **No-edit conversational work.** Per-edit cost doesn't fire, but the ~10,900-token fixed cost (mostly cache-eligible) remains.

### Early-adopters

**The early-adopter cost is larger than last revision stated, because last revision undercounted it.** A fresh default install pays ~10,900 model-delivered tokens per session from session 1 — ~4,900 for skill discovery and ~5,900 for the working rules that now actually load. Most of it is cache-eligible in a warm session. The user-rules digest (~2,500 tokens at 29 rules) applies only once you author rules.

**Quality benefits carry no early-adopter cost.** Rule 22 edit discipline, `/prospect` and its Evidence-Sourcing Pass, `/retrospect` per-fix validation, `/preflight` and the pattern libraries ship with the plugin and apply from session 1. **None of the headline quality numbers depend on corpus size** — falsified premises are caught by measuring the codebase in front of the gate, not by consulting accumulated knowledge.

**Where the token-savings curve crosses** — roughly when the corpus reaches:
- **~50+ promoted knowledge files**
- **3+ CODEMAPs** across active projects
- **Audit cadence sustained** at ≤14 days

With the fixed cost roughly doubled in model-delivered terms, token break-even moves out from ~2–4 weeks to an estimated **~3–5 weeks** (estimate, scaled from the fixed-cost change, not separately measured).

---

## Decision-quality benefit vs token math

The token math captures only *direct context costs and savings*. It does not capture prevented re-ship cycles, corrected architectural claims, or failure-mode recognition.

**The evidence is a count, and the count is steady.** 1,640 specific false premises caught before execution and 186 specific fixes caught as never-shipped. The rate — about one falsified premise per run — held through three months and a model change. Those are errors that would otherwise have surfaced during or after execution, at multiples of the cost.

**The split sharpens what the gates are for.** The pre-mortem's remaining blind spot is not reasoning but *execution*: 94% of what it cannot settle needs something run, installed, observed or decided by a person. Better models made the reasoning half near-complete and left that half untouched. That is the case for the full chain — `/prospect` before, `/preflight` at the end, `/retrospect` after — rather than any one gate. A plan whose premises are all settled can still rest on one that only running it will test.

For workflows where decision quality matters more than token cost — most operationally applied AI coding work — the case for ARIA is stronger than the token-only math suggests, and strongest on the asymmetric-cost work where a plan's premises are most expensive to get wrong.

---

## What this analysis is NOT claiming

- **Not a "use ARIA universally" recommendation.** Match the tool to the workflow.
- **Not a controlled-study claim.** N=1 evidence base. No A/B comparison. No inter-developer variance data.
- **Not a claim that anything got worse.** The needs-changes rate rose through August and fell after 2026-09-23; neither movement is a quality signal, for reasons stated in findings #2 and #3.
- **Not a claim about the trend in underlying plan quality, in either direction.**
- **Not a controlled model comparison.** Both transitions are observational before/after on one author's corpus. At matched, harness-recorded effort the two Opus 5-series models did *not* produce the same verdict rate: Opus 5.5 gave a clean PROCEED to more plans in which nothing was falsified. Whether those clean verdicts were right is not measured here.
- **Not a claim that the structural/capability split is exact.** It is the gate's own classification, sample-audited at ~12 of 15 clearly correct; the conclusion survives that error rate, the exact figure does not need to.
- **Not a claim that a falsified premise equals a prevented bug.** It equals a plan whose stated basis was wrong, corrected before execution.
- **Not a "tokens-only" verdict.** Decision-quality benefits are real but not directly tokenizable.
- **Not a "use ARIA without modification" recommendation.**

## Revision triggers — when to re-evaluate

- ⭐ **The session model or reasoning-effort level changes.** Model is recorded (`model:` since v2.48.0), and since v2.57.0 effort is stamped from the runtime rather than self-reported; older logs were backfilled from the transcript record of the write that created them. Of model-bearing prospect logs, 32% still read `unrecorded` or lack the field and 27% carry a self-report no surviving transcript can check, so **run any matched-effort comparison on harness-recorded rows only** — the self-reported values reversed finding #3 in this revision's first draft. Those shares only shrink as new runs accrue.
- ⭐ **The verdict-assignment shift in finding #3.** Opus 5.5 gives a clean PROCEED to more plans in which nothing was falsified (needs-changes on those plans 91% → 70%). The test of whether that is better calibration or leniency is downstream: do clean-verdict plans later draw `/retrospect` findings (absent fixes, invalidated outcomes) at a higher rate than needs-changes plans? Not yet measured.
- ⭐ **Settling is saturated.** With addressable-settled at ~99%, "share settled" can no longer show a model improving. Watch **premises examined per run** and **falsifications per run** instead. If falsifications per run ever drop while premises examined holds, that is the first candidate signal of better plans rather than better detection.
- ⛔ **FIRED — the external-fetch hook now exceeds its timeout** (8–32 s scans on rare hosts vs a 5 s timeout; silent fail-open). Candidate fixes, unbuilt: bound the scan itself rather than checking the budget afterwards, exclude retained captures from the scan, or replace the scan with an index. Re-measure after any of them.
- **The skill-discovery budget.** Live 19,756 B against 19,968 B is ~1.1% headroom; the next skill addition forces trim-or-raise.
- **The always-on rules digest is now a real fixed cost** (~5,900 tokens per session, and per subagent by design). Re-measure its bytes every release; growth here is paid in every session and every delegated agent.
- **`/preflight` needs a closed verdict vocabulary and a frontmatter verdict on every log** before its yield can be reported.
- **Gate frontmatter consistency.** 4 of 1,177 split runs do not sum; outcome tallies over-count candidates by 1.1% in aggregate; and `sourcing_pass:` is written in two syntaxes (indented block and inline `{ … }`), which every census must parse — skipping the inline form cost this revision's first draft 37 runs. Small, but a validator at write time would remove all three.
- **Per-edit hook latency** did not grow this window when measured side by side — keep measuring it that way.
- Your active project count drops below ~3, or audit cadence stretches beyond ~14 days.
- A future Claude Code version ships a competing memory primitive, or Anthropic ships a category-aware MCP capability-probe API (ADR-015 anticipates this).
- **Hook output channels change.** Every earlier revision mis-counted a `systemMessage` payload as model cost. If Claude Code changes which hook fields reach the model, re-run the channel check below before trusting any SessionStart figure.

---

## Reproducing the measurements

⚠ **Three of last revision's methods gave wrong answers this pass, and each is named below with its correction.** Set `KB` to your configured knowledge folder first. Hook scripts moved from `plugin-claude-code/bin/` to `plugin-claude-code/scripts/` in v2.56.0.

```bash
KB=~/Projects/knowledge   # your configured knowledge folder
```

### Cost side

**Corrected method 1 — measure what reaches the model, not what a hook prints.** A SessionStart hook's bytes cost model tokens only if they arrive as `additionalContext` (or through an instruction file). Check the channel in a real session transcript first:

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
# Rules digest (delivered via ~/.claude/rules/) and the skill-discovery surface
wc -c plugin-claude-code/rules/aria-rules.md
total=0
for f in plugin-claude-code/skills/*/SKILL.md; do
  b=$(awk '/^description:/{flag=1; print; next} flag && /^[a-z_-]+:/{flag=0} flag {print}' "$f" | wc -c)
  total=$((total+b))
done; echo "$total bytes (~$((total/4)) tokens)"
grep -n 'ARIA_SKILL_BUDGET=' release.sh
```

⛔ **Run SessionStart hooks with an isolated `HOME`.** `session-start-rules.sh` *writes* `~/.claude/rules/aria-rules.md`, so running an old or uncommitted copy against your real home replaces your live rules file:

```bash
H=$(mktemp -d); mkdir -p $H/.claude; cp ~/.claude/aria-knowledge.local.md $H/.claude/
echo '{}' | HOME=$H bash plugin-claude-code/scripts/session-start-rules.sh | wc -c   # 1st run may emit a fallback payload; run twice
```

**Same-state attribution differential.** Check out the old version in a detached worktree rather than copying individual scripts — the hooks source shared libraries, and a partial copy runs a different program:

```bash
git worktree add --detach /tmp/aria-old <old-ref>
echo '{}' | HOME=$H bash /tmp/aria-old/plugin-claude-code/bin/session-start-check.sh | wc -c
echo '{}' | HOME=$H bash plugin-claude-code/scripts/session-start-check.sh          | wc -c
git worktree remove /tmp/aria-old
```

**Corrected method 2 — latency is measured side by side, never against a recorded number.** Time old and new hooks in the same run, one timer process around each spawn, N runs, minimum. This pass found the unchanged v2.46.5 hooks ~15% slower than their recorded figures — machine state, which a recorded-number comparison would have reported as a plugin regression. For `pre-external-fetch-check.sh`, include a **positive control**: a one-file knowledge folder that mentions the probed host must produce the 443-byte deny. Without it, a 0-byte result cannot distinguish "no coverage" from a broken hook.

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

# Model and effort mix — now a frontmatter query, no transcript archaeology needed
grep -h '^model:' "$KB"/logs/prospect/*.md  | sort | uniq -c | sort -rn
grep -h '^effort:' "$KB"/logs/prospect/*.md | sed 's/ *#.*//' | sort | uniq -c | sort -rn
# Effort provenance: '# from transcript …' or '# corrected from transcript …; was <old>' = harness.
# No comment = a self-report from before v2.57.0 (or one the backfill found already matching).
grep -h '^effort:' "$KB"/logs/prospect/*.md | grep -oE '# (corrected )?from transcript' | sort | uniq -c

# Logs before v2.48.0 have no model field. Recover the model from transcript metadata while
# the transcripts survive, and state the sampling bound — a truncated window makes an era's
# start look later than it was:
#   for each ~/.claude/projects/*/*.jsonl: first record carrying message.model + timestamp

# Verdict distribution (downstream of yield; some values carry trailing '#' comments)
grep -h '^overall_verdict:' "$KB"/logs/prospect/*.md | sed 's/#.*//' | awk '{print $2}' | sort | uniq -c
```

**Positive control for the yield script:** restricted to logs dated ≤ 2026-08-22 and with the inline form skipped (last revision's method), it must reproduce last revision's monthly settled shares (May 61.3%, June 64.9%, July 64.1%). It does, to the decimal. Parsing both forms moves June and July to 64.8% and 63.3%. Over the whole corpus the script, the plugin's `usage-metrics.sh` and an independent census agree exactly: 2,032 runs, 8,498 candidates, 1,640 falsified, 49 capability-limited, 767 structural.

**Attributing a verdict change.** In order: (1) adjacent non-overlapping windows, never a sliding split date — sliding the boundary changes both buckets, so a step reads as a drift; (2) a standardization decomposition for work mix — earlier per-project rates on the later mix; (3) **the verdict rate at matched effort, on harness-recorded effort only** — self-reported effort reversed finding #3's conclusion in this revision's first draft; (4) the verdict rate split by whether the run falsified anything. Step 4 located finding #3.

**Retrospect sourcing pass is NESTED.** Two sub-blocks (`bundle_marker`, `outcome`) at 4-space indent with different key names (`upgraded_verified` / `upgraded_not_in_bundle` vs `upgraded_validated` / `upgraded_partial` / `upgraded_invalidated`). They share `candidates` and `no_movement`, so a flat sum silently merges them.

**Audit passes are not `## `-delimited.** Read the self-numbered ordinal:

```bash
grep -oE '[0-9]+(st|nd|rd|th) pass' "$KB"/logs/knowledge-audit-log.md \
  | grep -oE '^[0-9]+' | sort -rn | head -1          # authoritative pass count
grep -cE '^- \*\*Date:\*\*' "$KB"/logs/knowledge-audit-log.md   # dated entries
ls -1d "$KB"/archive/audit-* | wc -l                             # materialized sweeps
```

**Scope `patterns_hit` to its own block.** Parse only the lines under `patterns_hit:` (inline `[a, b]` and block-list forms both appear). A naive indented-list sweep matches list items under any frontmatter key.

**Corrected method 3 — pattern definitions live in THREE cross-cutting libraries, plus the project ones.** Last revision's census read `rules/retrospect-patterns.md` and `projects/*/{retrospect-patterns.md,patterns/*.md}` but not `rules/prospect-patterns.md` (or `rules/overbuild-patterns.md`). It therefore reported a name defined since May as undefined. Glob every `rules/*-patterns.md` before claiming a name is uncanonicalized, and accept both `##` and `###` headings:

```bash
for f in "$KB"/rules/*-patterns.md; do
  printf '%-28s %s\n' "$(basename "$f")" "$(grep -cE '^#{2,3} `?[a-z0-9]+(-[a-z0-9]+)+`?\s*$' "$f")"
done
```

> **General note:** every census here needs a **positive control in the same invocation**. A `grep | wc -l` returning 0 is indistinguishable from a broken pattern, a missing path or a quoting error. A control can also be the wrong instrument for the question — and, as corrected method 3 shows, an *exclusion* from a census is as much a claim as a count.

---

## Related

- [README.md](../README.md) — overall philosophy and feature surface
- [QUICKSTART.md](../QUICKSTART.md) — first-three-sessions walkthrough
- [non-goals.md](non-goals.md) — what ARIA explicitly does NOT do
- [release-validation.md](release-validation.md) — release-time validation patterns
