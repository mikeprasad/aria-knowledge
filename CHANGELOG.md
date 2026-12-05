# Changelog

All notable changes to ARIA will be documented in this file.

## 2.60.1 — 2026-12-05

**Active surfacing removes a harness frame only when it is closed.** A user who typed about a frame tag (for example an unclosed `<system-reminder` in prose) lost the rest of the prompt, and words after a closing tag on the same line were dropped. Now a frame is removed only when closed, the words around it are kept, and an unclosed tag stays as typed. Pastes keep their 2.58.0 rules. The stripper no longer uses jq `index()`, which returns byte offsets on jq 1.6 and so cut in the wrong place after non-ASCII text; it uses regex, which counts characters on every jq (jq 1.6 itself was not run). Codex mirrors the same rules.

**The pattern core reads older entry shapes.** Entries that write their fields as inline bold labels (`**Detection cues:** …`) or under "When it fires", "Trigger" or "Do instead" now give the core a detection and counter line. Across the 962 canonical entries: empty detection 36 → 18, empty counter 16 → 1. The backtest still covers 54%.

**Decided, not changed.**

- A single matched project tag still fires surfacing on its own (the 2.58.0 rule). The 2.60.0 evaluation tested tag co-occurrence, not this rule, so there is no measurement against it.
- The rules digest keeps its main-session-only directives. Measured: SESSION STATE, PROJECT PICKER and PROJECT CONTEXT are 4,438 of 26,160 bytes (17%), loaded by every subagent that loads the digest. The only channel subagents never receive is SessionStart output, which is replaced by a short preview past a size threshold that is not documented (the startup payload is already 1,083 characters, and a 35 KB first-install digest once arrived as a 2 KB preview). Moving 4.4 KB there would risk losing handoff resume to save about 1.1k tokens per subagent, so it was not built.

Also removed: a scratch test runner (`plugin-claude-code/tests/.run-one.sh`) committed by mistake in 2.60.0. It was never in a release zip.

Ports: Codex `2.60.1-codex.0`, Cursor `2.60.1-cursor.0`, Antigravity `2.60.1`. Cowork stays 1.8.6 (no change).

## 2.60.0 — 2026-12-05

Three changes from a new value analysis (`docs/value-analysis.md`): active surfacing named the wrong files, gate logs could not say why a plan changed, and the pattern libraries had grown past what a gate can read.

**Active surfacing ignores harness frames and shows each file's description.**

- **Frames are not the task.** A task notification, an agent hand-back, a system reminder, or the "Another Claude session sent a message:" lead-in is stripped before tags are matched, in the hook (Claude Code, Antigravity) and in Codex's adapter. A prompt that is only a frame injects nothing and logs `stripped-only`. Before, the reminder text inside a frame matched tags and surfaced files for work the user never asked about.
- **Each pointer carries its index description** (`- <path> — <description>`, cut to 120 characters), and the header asks the model to say which files it used and why, or that none applied. The ledger still records paths only.
- **Not shipped: a two-tag eligibility rule.** It was built, then evaluated on 40 sampled prompts replayed through the real hook and judged blind (59 file pairs): relevant share 5% → 5% at two tags and 7% at three, recall 67% at both, against a pass rule declared before the run (share at least 2× and recall at least 80%). It was reverted. Bound: only 3 files were judged relevant in total, so the run cannot show a relevance gain; it did name fewer irrelevant files (14 → 5).
- **Open (your call):** whether a single matched project tag should still fire surfacing on its own. This release keeps the 2.58.0 behaviour: it does.

**Gate logs record why a plan changed, and `/audit usage` checks them.**

- `/prospect` logs gain `aria_version` (read from the plugin manifest, never typed) and `changes:`, one code per change the verdict requires from a closed set of 8 (`falsified-premise`, `weak-check`, `missing-work`, `wrong-target`, `stale-source`, `scope`, `order`, `other`). `PROCEED` means no codes; `PROCEED-WITH-CHANGES` needs at least one. `/retrospect` logs gain `aria_version`.
- `/preflight` logs gain a full frontmatter schema and a verdict rule: any INVALID is NOT-READY; any FAIL is NOT-READY, or READY-WITH-LIMITS when the limit is stated; otherwise READY.
- New `scripts/check-gate-logs.py` (read-only, run by `usage-metrics.sh`) reports 8 issue kinds with paths, change codes and preflight verdicts. Logs without an `aria_version` line are never flagged for the new fields; their outcome-sum mismatches are one info count. On the author's corpus today: 45 inline `sourcing_pass` blocks, 5 split-sum mismatches, 322 older logs whose outcomes do not sum to candidates.
- Each port reads its own version: Codex `.codex-plugin/plugin.json`, Antigravity `version.txt`, Cursor `scripts/aria/VERSION`, Cowork records `unrecorded` (no shell).

**Gates read a generated pattern core, then search the full libraries.**

- New `scripts/pattern-library.py`. `core` writes `rules/pattern-core.md`: the canonical patterns gate logs cited most in the last 90 days, each with its count and first detection and counter line (cut to 160 characters), under 40,000 bytes, rebuilt when a week old. Step 2 of `/prospect` and `/retrospect` reads it whole, reads project libraries whole, searches every canonical library's and the candidates file's headings for the work's own risk words, and states that bound in the report.
- **Backtest** (core built from logs up to 2026-11-02, scored on citations 2026-11-03 → 12-03): full first lines fit 71 entries and covered 42%, under the 45% bar. The window was not the lever (41–44% from 30 to 365 days); cutting each line to 160 characters fits 111 entries in the same 40,000 bytes and covers 54%. `core` + `report` take 0.45 s.
- New canonical patterns start in `rules/pattern-candidates.md` with a `destination:` line. After writing its log, a gate runs `promote` (a candidate another gate log also cites moves to its library) and `maintain` (a candidate older than 120 days and cited by no second log is archived to `archive/pattern-candidates/<YYYY-MM>.md` with a pointer). Both take an exclusive lock and skip with a printed reason when it is busy. Cowork reads the core if present and leaves promotion to a Claude Code gate.
- `/audit usage` shows core size, candidates, low-use entries (cited at most once and older than 120 days; reported, never moved) and the share of recent citations outside the core.

**Measured, not changed: the rules digest's reach.** 91% of subagent transcripts (324 of 358) load `aria-rules.md`; 31% of sessions start subagents (median 5, max 35). The digest grew from 21,221 bytes (2.48.2) to 26,160 (+23%), in steps at 2.55.0 and 2.57.5.

**Known minors, not fixed:** a frame tag typed in prose without its closing tag drops the rest of that prompt from surfacing (the unterminated-block rule); 4 of about 110 core entries show an empty detection line because their library uses a different heading.

Ports: Codex `2.60.0-codex.0`, Cursor `2.60.0-cursor.0`, Antigravity `2.60.0`, Cowork `1.8.6`.

## 2.59.2 — 2026-11-18

**The Bash write check reads sed and perl option grammar** ([#3](https://github.com/mikeprasad/aria-knowledge/issues/3), reported by Matt Abate). `pre-bash-write-resolve.py` decided "edits in place" by testing whether a token was `-i` or started with `-i`, so bundled and long flags were missed: `perl -pi`, `perl -pi.bak`, `perl -lpi`, `perl -0pi`, `perl -Mstrict -pi`, `sed -ni`, `sed --in-place[=SUF]`, `sed --in` and BSD `sed -I`. The same test also reported the script file in `sed -i -f script.sed f`, and `perl -pe '…' f -i`, where perl has stopped reading switches and nothing is edited. The resolver now reads each tool's options a character at a time; an option that takes an argument ends the cluster. A plain regex such as `^-[A-Za-z]*i` was not used: it would report `perl -Mstrict -e` and `perl -Ilib -e`, where the `i` belongs to the module name or path. What the check covers is unchanged (sed/perl/awk in-place edits and `>>` onto source files). New repro `tests/repros/bash-write-inplace-flag-forms.sh` (29 cases; 15 of the original 28 failed on 2.59.1). Codex and Cursor carry the same file; Antigravity does not ship it. Ports: Codex `2.59.2-codex.0`, Cursor `2.59.2-cursor.0`, Antigravity `2.59.2`; Cowork stays 1.8.5 (no change).

## 2.59.1 — 2026-11-16

**`/prospect --cold` counts the reader prompt with a tool, never an estimate.** Step 3.6 asked to "record the prompt's character count" without naming an instrument, so a live 2.59.0 run reported "~790" for a prompt measured at 732. Step 3 now writes the filled template to a new scratch file with the runtime's file-write tool (never a shell redirect), counts it with a tool — in Claude Code `wc -m < <file>` under a UTF-8 locale, because under `LC_ALL=C` `wc -m` counts bytes and the template contains an en dash — dispatches exactly that file's text, and records the number with the command. Step 6 and the §4.8 Cold read block report the counted number plus the command that produced it. Same text in Claude Code, Codex and Cowork; Antigravity and Cursor regenerated. No skill's frontmatter description changed. Ports: Codex `2.59.1-codex.0`, Cursor `2.59.1-cursor.0`, Antigravity `2.59.1`, Cowork 1.8.5. `tests/repros/prospect-adoptions.sh` gains arm P11.

## 2.59.0 — 2026-11-16

**`/prospect` and `/auto` adopt the findings of a field report** that compared an `/auto plan` + `/prospect` run against a plan built by hand over many sessions. The hand-built plan caught problems the gates missed for one main reason: someone who had not been in the conversation read it. Every change below is opt-in or additive; no skill's frontmatter description changed.

**`/prospect --cold`: a fresh-reader review round (Step 3.6).** Off unless `--cold` is passed. One subagent with the implementer's startup environment and none of this conversation reads the plan and reports, in a fixed five-item template (byte-identical in every port), the steps it would run, what it cannot reach, where instructions conflict, what it could mistake for a separate task, and every instruction file and hook message it received. Findings are ranked BLOCKER / FRICTION / COSMETIC.

- **Who reads.** Claude Code dispatches the new `aria-knowledge:cold-reader` agent, or `general-purpose` when that type is not available (said in the report). Codex uses `spawn_agent` and Antigravity `invoke_subagent`. Cowork and Cursor cannot start a subagent and print `Cold read: not run — this runtime cannot start a subagent`; a round stopped by a cap, a budget gate or an error prints `Cold read: not run — <reason>`. A round is never skipped silently.
- **What it reads.** A `file` scope is read in place. A plan that is not yet a file is written to a new scratch file with the file-write tool. The prompt is the filled template and nothing else: no goal, ticket or background. The environment line comes from the plan's own stated execution environment; a plan that states none is a finding.
- **Capability, not intent.** "Read only" in a prompt constrains nothing, so `git status --porcelain` is recorded before and after the dispatch and any difference flags the round.
- **Findings are leads.** Each is checked against the plan and marked confirmed or refuted. A confirmed BLOCKER sets that step's action to something other than PROCEED, and the overall verdict cannot be PROCEED while one stands. §4.8 prints a Cold read block (subagent type, where the plan was read, environment line, prompt length, `git status` result, findings, the reader's instruction list compared with the implementer's, five known gaps); gate 12 checks it was printed.

**New agent: `aria-knowledge:cold-reader`** (Claude Code; `plugin-claude-code/agents/cold-reader.md`). Tools Read, Grep, Glob, Bash. Its whole body: follow the prompt, do not create, edit or delete any file. It is a plugin-shipped agent rather than the built-in Plan agent because it loads the same startup instruction files as the implementer (see Known limits). `tests/repros/cold-reader-agent.sh` pins the file exactly, and `tests/repros/claude-ai-upload-limits.sh` now holds `agents/*.md` descriptions to the same rules as skill descriptions, with a positive control and a planted bad agent.

**`/prospect`: command receipts, inherited claims first, human-only decisions, in-flight work, `--summary`.**

- **Command receipts.** Every command a plan hands to someone else carries `$ <command>`, an `expected:` line written before running it, then `exit <n>` and the first output line, or `not run: <reason>` (the expected answer for a push, deploy or shared-data write). A handed-over command with neither is at least ⚠, never ✅. A read-only command handed over without one is a candidate for the evidence pass to run and record.
- **Inherited claims first.** A claim the plan took from a handoff, ticket, earlier doc or memory is checked against the system before the report repeats it.
- **DEFER on an unanswered human-only decision.** A step that depends on an unanswered row of the plan's "Decisions only the human can make" table is DEFER, citing the row.
- **A fourth frame question:** what in-flight work edits the files this plan touches, and does each unit ship before or after it. "None found" names the instrument.
- **`--summary`.** Chat shows only the anchor block, the overall verdict and action list, open asks and the log path; the full report still goes to the log.
- `argument-hint` gains `[--cold] [--summary]` (Claude Code, Codex, Cowork); Claude Code's `allowed-tools` gains `Agent`.

**`/auto`.**

- **`cold` · `cold=<N>`**, a gate option rather than a seventh axis. Every `/prospect` the arc runs (arc steps 3 and 5) passes `--cold`, and rounds repeat until one finds no confirmed BLOCKER or N rounds have run (default cap 4). Leftover FRICTION is fixed with one clause each, without another round. Opt-in only: no mode or modifier turns it on, `full` included. Each round counts toward the `agents=` cap. It rides the same ends-of-arguments scan as every other modifier, so a mid-goal "cold" stays goal text. `/auto config` gains an eighth knob for it, and the arc contract states it.
- **Peers line in the arc contract.** What was measured of other sessions' activity (live peers where the runtime lists them, in-progress `SESSION.md` entries, recent commits in other worktrees on the same paths), stated as activity, never ownership. A shared file it names is edited only by targeted edits after a fresh re-read.
- **Cut a step whose own checks keep failing review.** When two consecutive rounds find problems in one step's verification machinery rather than its substance, offer SHRINK or KILL for that step, with what removing it costs, before another fix round.
- **From the third amendment round, regenerate.** Rewrite the spec or plan whole from current evidence and produce an identifier diff against the previous version; every dropped id carries a reason.
- **"Decisions only the human can make".** The spec carries one table of them (id, question, dependent steps, answer, date) before any build step; a dependent step does not proceed while its row is unanswered. Distinct from the judgment ledger, which records decisions you made but could not validate.
- **Receipts in the plan** (as in `/prospect`), and **execute re-runs the plan's pre-execution checks** before the first unit, comparing files changed upstream since planning with the files the plan touches.

**Public hygiene: shipped skills no longer cite rules by private memory-file names.** `/prospect` and `/retrospect` in every port cited working rules by the maintainer's own memory-file names, which mean nothing to anyone else and expose the shape of a private memory corpus. Each is now stated in plain words. Gate D (`check-public-hygiene.sh`, Claude Code and Antigravity) fails a release when a tracked file under a `plugin-` path contains such a name, with a self-test arm that must fire and one that must stay silent; `tests/repros/public-hygiene-memory-names.sh` covers it.

**Two shipped patterns** in `template/rules/retrospect-patterns.md` (all five ports): `contract-restated-anywhere-is-a-divergence-already-scheduled` (keep one normative copy of a contract and cite it) and `re-run-pre-execution-checks-empirically-at-execution-start`.

**Ports.** Codex `2.59.0-codex.0` and Cowork 1.8.4 were edited by hand with the same text; Antigravity was regenerated by `build.sh`; Cursor's `.mdc` rules were regenerated and its `knowledge/` pattern file was copied by hand. Cowork has no `/auto`. Repros: `tests/repros/prospect-adoptions.sh`, `tests/repros/auto-modes.sh` (extended), `tests/repros/shipped-patterns-2590.sh`.

**Known limits in 2.59.0.**

- **The reader is fresh, never instruction-free, in every runtime.** Claude Code: it loads your startup CLAUDE.md, rules and hooks like the implementer, and the project's auto memory (`MEMORY.md`, measured on 2.1.326), but not SessionStart hook output, it has its own system prompt, and its startup files follow the session's working directory, not the plan's location. Codex: `AGENTS.md` from the project root down to the working directory. Antigravity: unrecorded.
- **Why not the built-in Plan agent.** It skips startup CLAUDE.md and the rules files (measured 2026-11-15 on Claude Code 2.1.325), so it does not read the plan the way the implementer will.
- **No `model` key.** The agent runs on the default subagent model, and a small one can fail under a large instruction load.
- **Cost per round.** One real round in the author's workspace measured a 169,432-token startup load and 293,865 subagent tokens in total (Claude Code 2.1.326, this plugin's hooks removed for the measurement, so a floor). The load is your own startup instruction files, so a smaller setup costs less.
- **`git status` cannot see writes outside the repository.** It is the only guard when the `general-purpose` fallback (which has Edit and Write) runs.
- **A plugin with an `agents/` directory has not yet been installed on claude.ai.** The upload-limits check applies the published skill rules to the agent as a precaution; claude.ai's rules for agents are unpublished.
- **Descriptions deliberately unchanged** (claude.ai per-skill cap), so `/auto`'s discovery text does not mention `cold` and `/prospect`'s does not mention `--cold` or `--summary`.
- **Codex `/auto` `argument-hint`** lacked `workflow`, `fanout=` and `agents=` before this release; 2.59.0 added only `[cold|cold=<N>]` there.
- **`PORT-LEDGER.json`** is re-baselined for Antigravity only (fully regenerated). Codex, Cowork and Cursor stay at their previous baseline: their hand-synced or generated surfaces beyond `prospect`, `auto` and the pattern template were not re-verified line by line for this release.
- **Not yet verified live:** `/prospect file <plan> --cold` in Claude Code (dispatch, template-only prompt, `git status` unchanged, the reader's instruction list compared); `/auto plan <goal> cold=2` stopping at a BLOCKER-free round or the cap; Cowork printing the not-run line; the plugin zip with `agents/` installing on claude.ai.

## 2.58.0 — 2026-11-16

**Active surfacing ranks project-first, fires on a single named project, and runs on every prompt in Claude Code.** Before this, the hooks ordered matched tags by the *length of the tag name*, the skills used first-appearance order, and the always-on directive left the order unspecified, so each session improvised one. A short project tag lost to any longer generic tag: a task naming a project and "payments" surfaced another project's payments logs.

**One ranking, everywhere.** `kt_index_match` (`scripts/lib-index-match.sh`) is the single implementation; the shell ports carry byte-identical copies tracked by `check-port-drift.sh`, and Cowork carries one canonical paragraph guarded by a test.

- **Fires** on ≥2 matched tags, **or on one matched configured-project tag** — a project the user names is the strongest signal there is. ⚠ This means more surfacing on messages that name a single project.
- **Order:** carries a matched project tag → carries more of the matched tags → more task-word overlap with the file's path or index description → authored before `logs/` → rarest matched tag → index order. Cap stays 5.
- **Configured projects surface without a hand-promoted tag.** Every project in `projects_list` joins the match vocabulary, and its candidates include index entries under `projects/<tag>/`, so a newly configured project needs no index rebuild.
- **Aliases are honoured.** `tag [aliases: a, b]` (commas or spaces) in `## Known Tags` maps each alias to its tag before matching.
- The Tag Index is parsed once into a cache file named by the checksum of the index's PATH and validated by the checksum of its CONTENT, stored in the file's first line (in the private state directory described below), so a query does not re-parse a large index and any edit to the index rebuilds it.

**Per-prompt surfacing (Claude Code).** A new `UserPromptSubmit` hook (`prompt-context-check.sh`) ranks each prompt and injects the file paths as `additionalContext`. It strips `<pasted_content>` blocks first (pasted text is not the user's words), drops paths this session already surfaced (the session's `aria-active-<session>` ledger in the private state directory), stays silent when nothing new ranks, injects paths only, and always exits 0. The `ARIA ACTIVE CONTEXT` directive no longer asks the model to run a selection algorithm on Claude Code; it reads what was injected.

**`scripts/aria-surface.sh` takes references, never text.** A model-composed shell command carries no task text, plan heading or commit subject: the skills pass `--file '<path>'` (a plan, spec or a scratch file the model wrote with its file-write tool) and `--git-range '<a>..<b>'`, so nothing a user, a ticket or a commit wrote is ever parsed by a shell. Text enters only programmatically (stdin `-`, or argv from a program that execs it without a shell); only the Codex hook uses the CLI, and it uses stdin (Claude Code, Cursor and Antigravity rank in-process through `lib-prompt-surface.sh`). A positional `--word` is an unknown option, and the `unavailable: unknown option …` line names only the option up to its first whitespace, never the text after it. It prints `tags: …` and the ranked paths; nothing only when the matcher reports no match or there is no text; and one `unavailable: <reason>` line when it could not look (no config or knowledge folder, the matcher library failing to load, no or unreadable `index.md`, a missing or unreadable reference, a temp-file or cache failure). It exits 0 whenever it runs to completion. `kt_index_match` now sets `KT_MATCH_STATUS` (`ok`, `nofire` or `error:<step>`) on every path; callers that read only `KT_MATCH_COUNT` are unaffected. The `/prospect` and `/retrospect` Step 0.5 copies pass references only; the SessionStart hook sends an `ARIA SURFACE — "<path>"` value line naming the CLI. A skill reports an `unavailable:` line, a missing command or a non-zero exit as "unavailable", never as "0 matches". The per-prompt hook needs `jq` and is silent without it, so when active surfacing is on and `jq` is missing, SessionStart tells the user (in the banner, not the model context) to install it.

**No instruction tells a model to put user, ticket, pasted or stored text in a shell command, enforced by a class guard.** A repro-suite guard reads every instruction file in every port and every tracked hook script (`git ls-files` over each port's `scripts/` and `bin/`, so a new emitter cannot be left off a list; a script's escaped backtick spans are checked as the commands the model will read) and fails on any shell command that carries a free-text placeholder (`<task>`, `<goal>`, `<rationale>`, a stored prompt, …), invokes the CLI with anything but `--file`/`--git-range` arguments, or passes a resume token to `kt_ss_ledger_token_locate` / `kt_ss_ledger_consume_active`. One exemption is recorded in the guard: the Rule 22 `cat <<'R22'` heredoc carries only the model's own marker text, no third-party content. Closing the class also fixed `/preflight` and `/retrospect` shell pipelines, the Cursor edit-intent command (the skill text and, since this release's final review, the `beforeFileEdit` hook's own reminder, which still asked for a `"<rationale>"` argument) and a Cowork probe that put text in double quotes or a heredoc. `/preflight`'s authorization census now uses `git grep --untracked` with case-insensitive test-file excludes, so an untracked consumer is not missed (files ignored by `.gitignore`, such as `node_modules`, are still skipped).

**Session ledger without free text.** `/handoff` and `/wrapup` no longer pass the prior focus, next action or stored prompt as shell arguments (stored prompt text was code execution waiting to happen). `kt_ss_ledger_demote_active` demotes a waiting prompt and `kt_ss_ledger_add_file` files a new entry from a file the model wrote with its file-write tool; both are code-only, verify that the entry landed (header count must rise by the entry's own header lines) and refuse rather than lose a prompt. The compare block they build is now a private temp file in `$TMPDIR`, not a `SESSION.md.<pid>.vblk` file beside the ledger.

**The resume token travels in a file.** The SESSION STATE directive (the digest and the Codex and Cursor session-start copies) used to have the model pass the `aria-handoff:` token, copied from the user's pasted opener, as a shell argument. The model now writes the token to a new file with its file-write tool and calls `kt_ss_ledger_token_locate_file <root> <file>` and `kt_ss_ledger_consume_active_file <root> <session id> <now> <file>`; they refuse a symlink, a non-regular file, a file the user does not own and any token not of the form `aria-handoff: <project>/<sid>@<at>` (one line), then call the existing functions in-process.

**Session ledgers are not read or written through a link.** The `aria-active-<session>` ledger has a predictable name (it lived in `/tmp` until this release), so every reader and writer (the capture core's recorder, the ledger filter, the tracked-artifacts filter and recorder, the post-compaction re-surface in Claude Code and Codex, and the Codex prompt hook) now skips a symlink, a non-regular file or a file another user owns.

**Capture hooks for Cursor and Antigravity.** A shared core, `lib-prompt-surface.sh`, ranks a prompt in code and records only what was delivered; the Claude Code hook uses it too, and the per-port copies are byte-identical and tracked by `check-port-drift.sh`.

- **Cursor:** `beforeSubmitPrompt` ranks the prompt and stores the result; `postToolUse` injects it once per generation. ⚠ A prompt the agent answers with no tool call gets no injection.
- **Antigravity:** a `PreInvocation` hook takes the newest `USER_INPUT` from the last 400 lines of the transcript. It needs the POSIX `link` utility (macOS and GNU coreutils have it) to create its state files without ever opening an existing path; without `link` it fails safe — nothing is written, nothing is injected, and the debug log says "state refused".
- ⚠ If Antigravity records the user turn only after PreInvocation fires, the injection lands one model call late (still exactly once).
- Both hooks log failures and host-version changes to `aria-surface-hook.log` in the private state directory.

**Ports.** Codex's per-prompt surfacing now calls the shared CLI instead of its own Python ranking (it sends the prompt as UTF-8 with unencodable characters replaced, so a lone surrogate or a non-UTF-8 locale no longer crashes the hook); Codex and Cursor carry the canonical matcher and CLI; Antigravity uses the CLI from skills and its own capture hook. Each port's session-start emitter sends the canonical ranking paragraph inside a directive written for that port: Codex's names its prompt hook's `ARIA ACTIVE —` injection as the only source, Cursor's names its capture hooks' injection (delivered after the first tool call) and Antigravity's its PreInvocation hook's, and none names a Claude Code session variable, which those runtimes never set. Codex's hook passes the prompt on stdin (`-`), so a prompt that begins with `--` still ranks. ⚠ Codex skill surfacing (Step 0.5 running the CLI) has not yet been verified in a live Codex session. **Cursor's sessionStart payload was invalid JSON** whenever `auto_capture` was not `false` (a literal `\xe2\x98\x85` escape that `kt_json_escape` and `echo` mangled into `Invalid escape`), so nothing in it reached the model; it now parses.

**Known limits.** ⚠ Cursor and Antigravity capture and the new Step 0.5 reference form are **not yet verified in a live runtime** (owed); they are proven by fixture tests only. ⚠ The single-quoted `ARIA SURFACE` path would break if an install path contained a `'` (none known). ⚠ A git ref or plan path containing `'`, a backtick or `$` is not passed; the skill uses commit hashes or reports "unavailable (unsafe reference)". ⚠ Session-ledger entries written before 2.58.0 are not rewritten. In such an entry, an unfenced entry header at the start of a line inside a terminated body cannot be told apart from a real entry that follows; new entries cannot create this (see the session-ledger section below).

**Public-hygiene gate D** also reads an untracked private-terms list (`~/.claude/aria-private-terms.txt`), so names that must never ship can be checked without writing them into this public repo (`9fbe412`).

**Measured on the maintainer's real index before release** (inputs and per-message results are kept privately; aggregates only):

- 13-phrasing evaluation set, real lib under `bash`: fires on 12/13 (was 9/13), **60/65** top-5 files relevant to the task's project (was 30/65); both ARIA control phrasings 5/5 (was 5 and 3). The single miss names no known tag or alias.
- 40 real opening messages sampled systematically by date from local transcripts: fired on 33 (was 32); project relevance@5 **89%** (was 49%); task relevance@5, judged per file, 21% strict / 36% lenient (was 9% / 17%). Better on 20 of the 32 messages where both fired, worse on 6.
- Across all 287 eligible opening messages it fired on 232 (was 208) and never where the old lib fired and it did not. Of the 24 new firings, 22 come from a single project tag; judged by hand, 7 surfaced a task-relevant file, 7 only background, 8 nothing useful or unclear.
- Known weaknesses seen in that sample: task-word overlap is lexical and promoted an unrelated file through a shared word in 5 of the 33; and when no configured project matches, rarest-tag order can rank a generic tag above the one that names the subject. Aliases for project nicknames close several of the misses.

**Tests:** `tests/repros/surfacing-rank.sh` — the matcher's first tests, on a synthetic fixture index. Each behaviour arm was seen red against the old lib first; the arms labelled GUARD pass on both libs by design and pin what must not change.

**The session ledger can no longer be broken by a stored prompt.** `/handoff` and `/wrapup` keep earlier handoff prompts in `SESSION.md` under `## Pending handoffs`. A stored prompt that quoted a heading, an entry header, a code fence or the entry-end line could be read as structure: in tests, a resume reported success while destroying the handoff, prune cut off the end of a waiting prompt, and a live entry stopped being offered. In every port that keeps a ledger (Claude Code, Codex, Cursor, Antigravity):

- **One definition of where each section starts and ends.** Every ledger reader and writer (add, demote, consume, prune and the candidate list) now uses the same region walker, so no writer changes a place no reader looks at. On the maintainer's own ledgers (measured 2026-11-11), the old prune would have turned 6 consumed handoffs back into live ones in each of 6 copied files; the new prune revives none and loses no live entry.
- **Stored prompt lines are escaped.** A new entry stores, with one extra leading backslash, any prompt line that begins with `## `, `### ` or ```` ``` ````, and any line that is exactly `<!-- aria:entry-end -->`; a line that already has backslashes before one of those gets one more, so the original text can always be recovered. `/handoff`'s resume step (Claude Code, Codex, Cursor, Antigravity) tells the model to read such a line without that one backslash and never to copy the backslash into a command; the Codex and Cursor session-start directives tell it to read the line without that one backslash.
- **Safe file creation.** Files the hooks create under a predictable name are created with the POSIX `link` utility, so an existing file, link or FIFO at that name is never opened or overwritten (all shell ports). Codex opens its state files without following a link or blocking on a FIFO.

**All hook state moves into one private directory per user.** Until this release the hooks kept their short-lived state (surfacing ledgers and caches, cooldowns, circuit-breaker counts, Rule 22 records, the `/preflight` marker, debug logs) under predictable names in the shared `/tmp` and `$TMPDIR`. Every port now keeps it in one directory:

- **Where.** The base is the first of these that is set and not empty: `XDG_RUNTIME_DIR`, `TMPDIR`, on macOS the per-user temp directory (`getconf DARWIN_USER_TEMP_DIR`), then `/tmp`. (`KT_STATE_BASE` overrides it, for tests only.) The directory is `<base>/aria-knowledge-<your uid>`, created with mode 700 when missing.
- **Checked on every hook run.** It must be a directory, not a link, owned by you, mode exactly 700, with no ACL. If any check fails the hooks do **not** try another location — two processes could otherwise disagree about where state lives, and whoever broke the first choice could pick the second.
- **Without a usable directory the hooks fail safe.** The Rule 22 and commit (`/preflight`) gates still deny; their circuit breakers cannot count, so they never trip into allowing. The Rule 22 gate judges from the transcript alone. The external-fetch gate allows (it is advisory). Reminders (directory change, CODEMAP, task context, usage bands) and knowledge surfacing go silent rather than repeat on every call. The `SESSION.md` in-progress mark is still written. `/preflight`, `/extract` and `/audit knowledge` say the directory is unavailable and why, and write nothing anywhere else. Claude Code adds one line at session start: `ARIA: private state directory unavailable (<reason>) — hooks are running without state.` The reasons: not created, not a directory, is a link, not owned by you, mode not 700, has an ACL, permissions not verifiable.
- **New command: `aria-state.sh path <name>`** (Claude Code `scripts/`, Codex and Antigravity `bin/`, Cursor `scripts/aria/`) prints where a state file lives, or the reason there is no directory (exit 1). Skills use it instead of guessing a temp path. Its `key <id>` form exits 0 only for a session id the hooks accept (`A-Za-z0-9._-`), so a skill can refuse an id before naming a file the hooks would never read.
- **The model is told the paths.** Claude Code's `ARIA CONFIG` line gains `state_dir=` and `ledger=` (`none` when there is no directory); Codex, Cursor and Antigravity each emit their own `ARIA CONFIG — state_dir=… ledger=…` line. The rules digest now says to skip the paths in the file named by `ledger=`, instead of naming a `/tmp` pattern.
- **`/preflight`** reads the session id from `CLAUDE_CODE_SESSION_ID` (Codex: `CODEX_THREAD_ID`) and does not write the session marker when the id is empty or holds a character outside `A-Za-z0-9._-` — the rule the commit gate keys its state by, which the skill now asks through a new `aria-state.sh key <id>` instead of writing a marker the gate would never read. On Codex it also writes a per-repository marker, even when the id is empty, and the Codex commit gate accepts that marker. Before, it read `CLAUDE_SESSION_ID`, which Claude Code does not set in the model's shell.
- **`KT_SURFACE_CACHE_DIR` is retired** and ignored: the surfacing caches live in the state directory.
- **Cleanup.** At session start, aged files are removed from the state directory (Claude Code, Codex, Cursor; Antigravity on the first invocation of a session). Records that show a gate ran or was bypassed are kept for 30 days: the `/preflight` markers (`aria-preflight-<session id>`, `aria-preflight-skipped-*`, `aria-preflight-repo-*`), `aria-r22-bypass-*`, `aria-active-*` and `aria-ag-surfaced-*`. Everything else (cooldowns, breaker counts such as `aria-preflight-denies-*`, caches, a killed writer's temporary files) is removed after 24 hours. Only regular files at the top level are removed; a directory or link is kept and never followed. For this release only, the same pass also removes the old `/tmp` and `$TMPDIR` aria files you own that are older than 24 hours (top level only, matching named patterns such as `aria-active-*` and `aria-surface-*`, never following a link); that legacy cleanup is unchanged.
- **Codex encoding fixes.** The Codex hook's text subprocesses, state files and `SESSION.md` writes use UTF-8 whatever the locale, so a lone surrogate in input or a non-UTF-8 locale no longer crashes the hook or empties `SESSION.md`.
- **Codex keys a session exactly as the shell does.** The Codex hook reads the session key from the raw input text with the same rule as the shell hooks (`session_key_raw`), so the two agree on an id written with JSON escapes and on input that repeats the key. The hook also reads its input without newline translation (`read_stdin_raw`); on macOS and Linux this changes nothing, and it matters where the platform translates line endings, such as Windows.
- **Antigravity: the Rule 22 wrapper now honours the check's deny.** `pre-edit-aria.sh` decides from the check's standard output, with its standard error kept apart: a deny object means deny; a `systemMessage` means allow and the message is passed on; empty output with exit 0 means allow; a non-zero exit, or output that is not exactly one JSON object, means deny (fail closed); a missing or non-executable check also denies. Before this, the wrapper never denied (and allowed when the check was missing). This claims the wrapper's decision only; live detection is listed under "Not yet verified live" below. Antigravity's own test suites also now run with a scratch `HOME`, so they no longer write under the real `~/.gemini/antigravity/`; a census test fails if any suite that invokes an Antigravity wrapper has not set one before the call.
- **Maintainers: `plugin-antigravity/build.sh` picks a Python that actually runs.** An Xcode-stub `/usr/bin/python3` that refuses to run is skipped, and the build stops with an error if none works.

**What to do.** Nothing, normally. If Claude Code reports the state directory unavailable, run `sh <plugin>/scripts/aria-state.sh path test` to see the reason; on Linux, a `/tmp/aria-knowledge-<uid>` owned by another user must be removed by an administrator. Re-run `/preflight` once if a session was started under an older version.

**Known limits in 2.58.0.**

- **Old ledger entries.** Entries written before 2.58.0 are not rewritten. An entry under the old `## Prior sessions` heading that has no end line, followed by a raw end line inside the active prompt, is still closed at that line — exactly as before this release. Consumed entries written before 2.58.0 that quote an entry header or an end line inside a code fence are now kept by prune rather than cut at the quoted line (6 such entries on the maintainer's ledgers, measured 2026-11-11); delete them by hand if you want them gone.
- **Windows line endings.** In a prompt pasted with CRLF line endings, an end line followed by a carriage return is stored unescaped. No reader treats it as an end line either, so the entry stays intact.
- **The rules digests' resume path for a pending entry does not mention the escape** — in Claude Code and in Antigravity, whose own SESSION STATE directive also lacks it. `/handoff`'s resume step and the Codex and Cursor directives do; the Claude Code digest is held at its size bound.
- **Your own tools that read stored prompts** from `SESSION.md` will see escaped lines with their extra backslash; strip one to recover the original text.
- **Without the `link` utility on `PATH`** (every shell port: Claude Code, Cursor, Antigravity, and Codex's shell scripts), ledgers and the debug log are not written. This fails safe — nothing is created — but the record of what was already surfaced is lost, so a file can be surfaced again. macOS and GNU coreutils include `link`.
- **File permissions.** Files made by the safe create are now mode 600; before, they took your umask (typically 644).
- **The first session after installing deletes old files.** The old `/tmp` cleanup never ran on macOS, because `/tmp` is a link there and the sweep did not follow it; it does now. Measured on the maintainer's Mac on 2026-11-14, the first run would remove about 527 old aria files from `/tmp` and about 360 from `$TMPDIR` — all owned by that user, top level only, older than 24 hours. The `/tmp` and `$TMPDIR` cleanup exists for 2.58.0 only and is removed in the next release.
- **Linux: someone else's `/tmp/aria-knowledge-<uid>`.** If another user creates that directory first (it matters only when the hooks fall back to `/tmp`, because neither `XDG_RUNTIME_DIR` nor `TMPDIR` names another place), the hooks stay in the fail-safe mode above until an administrator removes it. Claude Code says so at session start; the other ports state `state_dir=none`. There is deliberately no fallback to your home directory.
- **An ACL on the base directory.** An inherited ACL makes the state directory fail its check ("has an ACL"), so the hooks run in fail-safe mode: surfacing goes silent, the gates still deny. `aria-state.sh path <name>` prints the reason.
- **Switching plugin version mid-session** restarts that session's state once: files may be surfaced again, breaker counts restart at zero, the fetch cooldown restarts, a `/preflight` marker written by the old version is not seen (re-run `/preflight`), and Rule 22 records written before the switch are not used (the gate falls back to the transcript).
- **The cleanup can clear another session's records.** Every session start (Claude Code, Codex, Cursor; Antigravity on its first invocation) deletes aged files in your state directory, whichever session wrote them. Proof records (the `/preflight` markers, `aria-r22-bypass-*`, `aria-active-*`, `aria-ag-surfaced-*`) are kept for 30 days, roughly how long a session can still be resumed; a session idle for longer loses its `/preflight` marker and its next code commit is asked for `/preflight` again. Everything else goes after 24 hours: a session idle for a day also loses its Rule 22 last-edit record (the Rule 22 gate then reads the transcript) and its record of files changed through the shell, so its `/wrapup` or `/handoff` reports fewer of them. On macOS the state directory sits inside the system temp folder, which macOS may clear on its own sooner; 30 days is the most aria keeps, not a guarantee. No gate lets through anything it would otherwise stop. Before 2.58.0 the plugin never removed these files; only macOS's own temp-folder cleanup did. If a commit asks for `/preflight` again, re-run `/preflight`.
- **A missing `lib-state-key.sh`** (a partial install) degrades to the no-state path: the Rule 22 and `/preflight` gates still deny, reminders and surfacing go silent, and `aria-state.sh` exits 1 with a message.
- **`/preflight` refuses in Cursor and Antigravity.** Neither runtime exposes a session id to the shell (`CLAUDE_CODE_SESSION_ID` / `CODEX_THREAD_ID`). Before 2.58.0 they wrote a marker that no gate read.
- **Codex: `SESSION.md` is replaced atomically** (temporary file, then rename). Its inode changes, so a hard link to it breaks, and the temporary file is briefly visible in the project directory.
- **Cursor:** the session-start output uses the key `agentMessage`, which is not among Cursor's documented hook outputs (unchanged from earlier releases); and Cursor's session-start prints `kt_resolve_account: command not found` on stderr on every configured run that gets past the first-run welcome (also unchanged; its JSON output is unaffected).
- **One scratch file still uses `/tmp`.** The tag matcher creates a random-named temporary file under `/tmp` (`aria-match-filtered.*`) while it runs. It is not predictable, so it is exempt from the state directory; the matcher deletes it when done, but one left by an interrupted run is not swept.
- **Not yet verified live:** Antigravity Rule 22 detection against a live Antigravity transcript (it stores conversations as protobuf here and no real hook payload has been captured; an I-check is owed); the `/preflight` marker satisfying the commit gate in a live Claude Code session; whether a sandboxed Bash command in Claude Code sees the same `TMPDIR` as the hooks (the skill warns when `state_dir=` differs from where it wrote); `TMPDIR` inside Codex, Cursor and Antigravity hooks; a launchd or cron run of the plugin's own jobs; Linux as a whole; the Codex runtime end to end; Linux ACL detection (Python checks extended attributes, the shell hooks read the `+` in `ls -l`: argued equivalent, not run); and a clean timing of Claude Code's per-prompt hook (160 ms warm median measured on 2026-11-12 under a load average of 7–9, against a 150 ms 95th-percentile target).

## 2.57.9 — 2026-11-08

**Two test-and-enforcement gaps closed, one set of stale reference text corrected, and the Codex and Cowork port records brought current.**

**A compliant commit resets the commit-gate breaker.** The preflight commit gate degrades to a warning after three denials, and its contract says three *consecutive* denials with no compliant commit between them. Nothing ever removed the counter, though. After a preflight the old count survived, and if the session marker was later lost (macOS clears old `$TMPDIR` files, and sessions run for days), the gate degraded after one denial instead of three.

- The breaker key is now computed before the compliant exit, and that exit removes it. Codex has two compliant exits, the session marker and its per-repo marker, and both reset.
- Same fix in all four hooks: Claude Code, Antigravity (regenerated), Codex and Cursor.
- ⚠ The report that queued this said a *skip* left the count behind. A skip writes the same marker as a preflight, and that exit runs before the breaker is read, so the stale count only matters once the marker is gone. The new test drives that path.
- Tests: blocks `[10c]` (all four hooks, which share one input contract) and `[10d]` (Codex's repo-marker exit), seen red on the old hooks with 5 failures, each on "3 denials … all deny". Each of the 5 reset sites, removed alone, turns only its own arm red. Codex and Cursor's hooks had no test at all before this.

**Each always-on digest line is locked to the rule it summarises.** `test-aria-rules-digest.sh` checked only that `rules/aria-rules.md` names the same rule *numbers* as `working-rules.md`, so a digest whose Rule 23 text had been reverted passed (measured 2026-08-26).

- `tests/fixtures/aria-rules.digest-lock.tsv` records, per rule, the sha256 of the source section and of the digest line. The test goes red naming the rule and the direction (` source:7`, ` digest:23`) when either half changes without the other being reviewed.
- `tests/relock-rules-digest.sh <rule#>…` refreshes the named rules after review. It has no bulk mode, refuses an existing lock on `--init`, and refuses to lock an empty extraction.
- Everything lives under `tests/`, which ships in no artifact. The installed rules files are unchanged.
- Forced red both ways before it was trusted: reverting Rule 23's digest line to `4af3d98^` gives `digest:23` only, and one word added to rule 7's source gives `source:7` only.

**Cowork's descriptions of aria-knowledge name its scripts where they now live.** Eleven places in three cowork skills (`/audit-knowledge`, `/audit-config`, `/extract`) named aria-knowledge's `config.sh`, `count-backlog-entries.sh`, `migrate-ideas-backlog.sh` and `digest-transcript.sh` under `bin/`. Canonical moved them to `scripts/` in 2.56.0 and quotes the plugin root since 2.57.2. Two are "for reference" code blocks under `/audit-knowledge` steps that Cowork skips, so they never ran; the rest are prose. All now match canonical. Sentences saying Cowork itself has no `bin/` are unchanged.

- The first pass searched for `${CLAUDE_PLUGIN_ROOT}/bin/` and found 3. The pre-release check searched for bare `bin/config.sh` and backticked `` `bin/<name>.sh` `` and found 8 more. The last search finds 0 in cowork and 52 in this CHANGELOG, so it works.

**Checked and closed, no code change:**

- A worktree under `/tmp` failing the bash-write tests is a location constraint, already documented in `RELEASING.md` ("build outside `/tmp`").
- The desktop app blocking Edit/Write in other repos from a worktree session is not this plugin: no aria hook contains a worktree guard.
- Not checked: the 2.54.2 Scope-line fix in a live Antigravity or Codex session. Neither runtime was available.

**Ports.** `PORT-LEDGER.json` re-baselined for all five ports at 2.57.9.

- **Codex** had stayed at 2.57.4 because its hand-synced `handoff`, `wrapup` and `setup` were never verified. They now are: every line the canonical 2.57.6 and 2.57.8 commits added to those skills is present in Codex. The three canonical commits Codex did not take don't apply to it: the `bin/`→`scripts/` rename (Codex keeps `bin/`), the claude.ai upload limits (touched no Codex file), and the single-emitter re-key of `/setup` Step 7ea (gated `skip` in Codex either way). Its `kt_ss_read_live_prompt` and `kt_ss_ledger_consume_active` match canonical byte for byte.
- **Cowork** has none of the 2.57.5–2.57.8 mechanisms in its skills or templates, and every surface matched its baseline before this release's reference fix.

**Versions:** Claude Code `2.57.9`, Antigravity `2.57.9`, Codex `2.57.9-codex.0`, Cursor `2.57.9-cursor.0`. Cowork's source changed (the reference text above), but it is not re-released here; it stays at 1.8.1.

## 2.57.8 — 2026-11-07

**Three fixes for operations that were correct with one actor and silently lost something with two.**

**Rules written by a newer aria-knowledge are no longer overwritten.** The SessionStart hook copied its bundled rules over `~/.claude/rules/aria-rules.md` (and re-rendered `aria-user-rules.md`) whenever the bytes differed. A session started before an upgrade kept running its old hook and put older rules back (measured: a 2.57.4 session overwrote 2.57.5's digest), and two installs can run at once (measured: the Claude Code registry named 2.57.5 while the desktop app's own copy was 2.57.6).

- Each writer puts its version on line 1 of both files (`<!-- aria-knowledge <version> -->`) and never replaces a file stamped with a newer version. An unstamped or unparseable stamp is replaced as before.
- When a file is held, the model context gets an `ARIA RULES NOT REFRESHED` line naming the file and both versions. To downgrade on purpose, delete the two files and start a new session.
- A version bump that leaves the rules unchanged is not announced as a rules change.
- ⚠ Sessions running 2.57.7 or older have no guard and still overwrite until they are restarted.

**Resuming a handoff consumes only the prompt you located.** `kt_ss_ledger_consume_active` took no token and consumed whatever was in the active slot when it ran. Resume is two calls with a model turn between them, so a handoff another session wrote in that window was demoted, marked consumed, and the call reported success (seen twice). It now takes the located token as a required fourth argument and refuses (non-zero, with a message naming both tokens) when the slot holds anything else. The SESSION STATE directive passes the token and says what to do on a refusal: locate again with the same token, never consume whatever is now active.

**Release zips survive removing a release worktree.** The built zips are ignored files, and `git worktree remove` deletes ignored files without asking. New `release-worktree-finish.sh` copies every artifact to the main checkout, verifies each copy, and only then removes the worktree; it refuses on a failed copy or an empty artifact set. `RELEASING.md` gains an ordered "Releasing from a worktree" section. Proven on a scratch worktree of this repo with a real build: both zips arrived with the checksums recorded before removal.

- Tests: `session-start-single-emitter.sh` VG1–VG8, `session-state.sh` blocks W and X (X runs the contract against all four port libraries), `session-state-token-directive.sh` B6 (all four directive copies), new `release-worktree-finish.sh` (C1 is a control that shows the loss). Each was seen red first; a mutation of the version compare turns VG1, VG2 and VG8 red.
- Ports: `consume_active` and the directive in Codex and Cursor (spliced, function bodies identical) and Antigravity (regenerated); `/setup`'s description of the rules writer in every port. The rules writer itself is Claude Code only.

**Versions:** Claude Code `2.57.8`, Antigravity `2.57.8`, Codex `2.57.8-codex.0`, Cursor `2.57.8-cursor.0`. Cowork is unchanged at 1.8.1.

## 2.57.7 — 2026-10-30

**Fix a 2.57.5 regression: the in-progress mark works again after `/wrapup` and `/handoff`.** 2.57.5 stopped the first-edit hook from rewriting a `SESSION.md` whose `## Next session prompt` holds a live handoff. Its emptiness test counted fence lines as content, so the empty fence pair that `/wrapup` and `/handoff` both leave in that slot read as a live prompt. After either one, the next session's first edit was never marked in progress (measured on an installed 2.57.5: an empty-fence file stayed `wrapup`, the same file without a fence was marked). Nothing was overwritten or lost.

- `kt_ss_read_live_prompt` drops fence-only lines before testing for emptiness. An empty fence, a fenced `(session in progress)` and a fence with an info string all count as empty; a fence around real text is still live.
- Tests: O6 (an empty fenced slot is marked in progress) and V5 (`consume_active` leaves an empty fence byte-identical), both seen red on the 2.57.5 library. Every earlier empty-slot fixture had no fence, which is why the suite was green.
- Ports: the same function in Cursor and Codex (spliced, existing drift unchanged) and Antigravity (regenerated). Codex never calls the hook, so the change only affects `consume_active` there.

## 2.57.6 — 2026-10-29

**The model is told when its rules changed at session start.** Claude Code loads `~/.claude/rules/` before SessionStart hooks run, so when the hook rewrites `aria-rules.md` (a plugin update) or `aria-user-rules.md` (an edit to your `user-rules.md`), the session that triggered the rewrite holds the previous text. Measured on the first session after installing 2.57.5: its context carried the complete 2.57.4 digest while disk held the new one, and nothing said so. The session right after you add a rule was therefore not following it.

- **Rules notice:** the hook checksums both files before and after it writes them. When either changed, or was installed for the first time, the model context starts with one `ARIA RULES REFRESHED` line naming the file(s) and telling the model to read them before its next tool call. When `~/.claude/rules` cannot be written at all, an `ARIA RULES NOT INSTALLED` line names the copy inside the plugin and your source `user-rules.md` instead.
- **First install no longer inlines the digest.** That arm emitted 35.3 KB; measured, the harness delivered a ~2 KB preview that stopped before the first working rule. It is retired, and every case now points at a file the model can read.
- **A test that could never fail is gone.** `test-aria-rules-digest.sh` asserted "the delivered prefix reaches the first rule" using `cut -c1-2000`, which truncates each line rather than the payload, so the "prefix" was nearly the whole text. Reproduced: the first rule sits at character 2,102 and still passed. The suites now assert the rules in the files the notice names.
- **Tests:** eight new arms (RN1–RN8) in `tests/repros/session-start-single-emitter.sh`, all seen red on the previous hook, each mutation-checked; the repro's `has()` helper now passes `--` to grep, because a needle starting with `-` was read as an option and made absence checks vacuous.
- **Ports:** Claude Code only. Antigravity's build excludes this hook; Codex and Cursor do not write these files.

**`/wrapup` and `/handoff` no longer describe the 2.57.5 hook fix's old behaviour as current.** Both skills explained their rules with "`post-edit-check.sh` stamps the current session's id over another session's prompt — the routine state", and `/wrapup` cited `tests/repros/session-state.sh` block O as asserting it. Since 2.57.5 the hook leaves a file holding a live prompt alone, and block O guards against the overwrite.

- Seven passages per skill pair now say what happened before 2.57.5 and why it still matters: files stamped then, and older installs, still carry the wrong header. The instructions they justify are unchanged — do not gate the demote on `sessionId`, demote an in-progress marker that holds a real prompt, flag a hook-stamped sid as a `HOOK ARTIFACT`, and trust the token over the front matter.
- The same stale claim is corrected in `kt_ss_read_active_token`'s comment and in a comment in `tests/repros/wrapup-demotes-before-rewrite.sh`.
- Ports: Codex by hand (same sentences, each matched once); Antigravity and Cursor regenerated. Cowork has none of this text.

**Versions:** Claude Code `2.57.6`, Antigravity `2.57.6`, Codex `2.57.6-codex.0` and Cursor `2.57.6-cursor.0` (both carry the `/wrapup` and `/handoff` wording change). Cowork is unchanged at 1.8.1.

## 2.57.5 — 2026-10-29

**SessionStart has one emitter, and each message goes to the audience it is for.** Two hooks used to run at session start. `session-start-check.sh` put everything into `systemMessage`, which the user sees and the model never does, so the project picker and the "CODEMAP found" list had never reached any model. The old banner was also invalid JSON: `echo` under macOS `sh` halved its backslashes, and a strict parse failed at character 7,701.

- **One hook, two channels:** `session-start-check.sh` now does both jobs and prints one JSON object with `printf`. Reminders and nags go to `systemMessage` (user only). Everything the model needs goes to `hookSpecificOutput.additionalContext`. `session-start-rules.sh` is archived in `scripts/.archived/`.
- **No banner after compaction:** on `source=compact` the user-facing banner is dropped, so idle compaction no longer repeats the audit nags.
- **Values in the hook, behaviour in the digest:** the hook emits short value lines (`ARIA CONFIG`, `ARIA PROJECT`, `ARIA PROJECTS`, `ARIA CODEMAPS`, `ARIA USAGE`, tracked artifacts). What to do with them lives in `rules/aria-rules.md`, which is installed to `~/.claude/rules/`. Measured payload: startup 1,083 characters (the banner is 295, down from 12,660), compact 1,172.
- **Two old defects this exposed:** the CODEMAP scan's 5-map cap could fill with copies inside hidden `.wt-*` worktrees, hiding the real ones; and when two configured project tags mapped to the same path, the tag was picked by list order. The scan now skips hidden directories before applying the cap, and a tie goes to the tag that matches the directory name.
- **`/setup` Step 7ea** looked for the retired script by name and would have skipped the rules-file install; it now looks for the rules writer in `session-start-check.sh`.
- **Tests:** new `tests/repros/session-start-single-emitter.sh` (40 checks, including strict JSON parses of both channels) and `tests/repros/setup-rules-precondition.sh`. Both test runners now fail if a run changes the real `~/.claude/rules` files.
- **Ports:** Antigravity regenerated, Cursor rules regenerated. Codex and Cursor keep their own session-start scripts and routing; only the project-tag tie-break is not ported there. Versions: Antigravity `2.57.5`, Codex `2.57.5-codex.0` and Cursor `2.57.5-cursor.0` (both also carry the session-state library change below). Cowork is unchanged at 1.8.1.

**The first-edit in-progress mark no longer takes over another session's waiting handoff.** `post-edit-check.sh` calls `kt_ss_mark_inprogress` on a session's first edit in a project. It rewrote `lastEvent`, `at`, `branch`, `headCommit` and `sessionId` even when the `## Next session prompt` held another session's unconsumed handoff, so a pasted `aria-handoff:` token then located as the session that happened to edit first. Measured 2026-10-29: a token naming `5ce12827…@23:12:55Z` located as `879f0754…|23:16:12Z`, and resolved only after the front matter was restored by hand.

- **Writer:** a live active prompt now leaves `SESSION.md` untouched. An empty slot or a `(session in progress)` marker is marked as before. aria-atlas reads `at` as the handoff time, which the old behaviour overwrote.
- **Readers:** `kt_ss_ledger_token_locate` (active slot) and `kt_ss_ledger_candidates` (active row) report the sid/at in the prompt's own token, falling back to front matter only for prompts without one. `kt_ss_ledger_consume_active` already did. This also fixes files stamped before this change.
- **One predicate:** new `kt_ss_read_live_prompt` holds the active-block boundary and the empty-state test; `consume_active` and `mark_inprogress` both use it.
- **Known bound:** the hook marks once per session per project. A session that consumes a prompt after its first edit leaves `lastEvent: handoff` and the consumed sid in front matter until another session's first edit.
- **Tests (`tests/repros/session-state.sh`):** block O inverted from a characterization of the overwrite into a guard with positive controls; block D's stored prompt moved to `## Pending handoffs`; new block V adds the first committed tests for `consume_active` and the two reader arms. O1, O5, V3 and V4 were seen red on the old library; O3/O4 and V2 were seen red under mutation.
- **Ports:** the same library change in Cursor and Codex (spliced; their existing drift from canonical unchanged) and Antigravity (regenerated). Codex's hook adapter never calls `kt_ss_mark_inprogress`, so only the reader fix applies there.

**Codex `/snapshot` now copies the Codex session it runs in.** The Codex helper was a copy of the Claude Code one: it searched `~/.claude/projects`, never found a Codex thread, and fell back to the newest Claude Code transcript.

- **Codex (`2.57.4-codex.1`):** `save-transcript.sh` finds `${CODEX_HOME:-~/.codex}/sessions/YYYY/MM/DD/rollout-*-<thread id>.jsonl` by `$CODEX_THREAD_ID` (then an id argument) and checks its `session_meta` record. A known id with no match writes nothing; no id at all guesses the newest rollout and says so.
- **Codex capture names use the last 8 characters of the thread id** in the snapshot, pre-compact and subagent captures. Codex ids are UUIDv7 and start with a timestamp: 37 of 57 measured local rollouts shared their first 8 characters, so captures from sessions started close together overwrote each other.
- **Claude Code `/snapshot` no-id fallback works on Linux.** It used a BSD-only `stat -f` mtime idiom; GNU `stat -f` reports filesystem status and exits 0, so the fallback found no file. It now uses `ls -t`. Only reachable on a Claude Code too old to set `CLAUDE_CODE_SESSION_ID`.
- **`/extract` wording:** the "why sweep all captures" note no longer says a skill cannot learn its session id. The behaviour is unchanged.
- **Tests:** five new Codex port tests and a GNU-`stat` arm in `tests/repros/snapshot-session-id.sh` (now 7 arms), all seen red on the previous helpers.
- **Ports:** Antigravity and Cursor regenerated (the `/extract` note only); Antigravity's own snapshot locator is unchanged. Codex and Cowork parity re-verified against 2.57.4 and their ledger entries re-baselined. Cowork stays 1.8.1.

## 2.57.4 — 2026-10-24

**The external-fetch gate still blocks first, and its message now says when to go external.** Measured 2026-10-24: a subagent was denied on `help.shopify.com` and returned without retrying, and the parent answered from memory. The retry would have passed: it did, as soon as the subagent was told to try again. The three files the gate cited only mentioned `shopify.com` in passing (brand extraction, image URLs, a design-system list), but the old message said they "already cover this surface" and put "the retry will pass" last.

- **New deny text (`pre-external-fetch-check.sh`):** says the pause is not a refusal; says the files matched by domain name only and may not be about the question; tells the agent to retry the same fetch if none of them is about the question, they do not fully answer it, what they say needs validating against the current source, or they may be stale; allows skipping the fetch only when a local file fully answers and is believed current; and says not to stop or ask the user to fetch or paste the page.
- **Each cited file shows its modified date**, so staleness can be judged (`date -r`, BSD and GNU; the date is omitted if it cannot be read).
- **Unchanged:** matching, the once-per-site cooldown, the circuit breaker, the hit cap, the time budget, fail-open and the output schema.
- **Tests:** `test-external-fetch-gate.sh` AC-R1..R3 (11 assertions), all seen red on the previous hook. They check the wording; whether agents now retry needs a live denial after install.
- **Ports:** the same change in Antigravity (`2.57.4`, regenerated), Codex (`2.57.4-codex.0`) and Cursor (`2.57.4-cursor.0`). Cowork has no hooks and stays 1.8.1.

## 2.57.3 — 2026-10-22

**The Rule 22 gate denies again when an edit is the first tool call of its response.** Measured on Claude Code 2.1.308: such an edit has its own transcript line written only after its own PreToolUse hook returns (a transcript watcher saw it land 0.12 s after the hook exited). `pre-edit-check.sh` waited up to 40 s for that line, could never find it, and failed open — every such edit without a recorded heredoc carrier was allowed after a 40 s stall, with "could not verify this edit". Census of the last 250 project transcripts (events dated 2026-10-10 or later): 143 of those fail-opens against 130 real denials, and every fail-open since 2026-10-02 ran the full 40 s.

- **Tail mode:** the hook waits 5 s (`ARIA_R22_FLUSH_WAIT_MS`, was 40 s) for its own line — measured landing times are 1.18 s (a Bash-less subagent's first-tool Write) and ~1.6 s (a later tool in a response), and a too-short wait would falsely deny a compliant edit — then judges the transcript already on disk — the same window walk as before, started at end-of-file. A readable transcript now always yields allow or deny.
- **Previous-edit anchor:** each check records its `tool_use_id` in `${TMPDIR}/aria-r22-lastedit-<session><agent>`. In tail mode, a previous edit that has not landed yet returns the loud "could not verify" rather than a verdict whose window could reach that edit's marker (one marker, one edit).
- **Expected effect, measured by replay:** run over the 144 recorded fail-opens with each edit's own line removed, the new hook denies 143 and allows 1. Of the 143: 108 had no marker at all, 23 only post-edit `[Rule 22 · Scope]` lines, and 12 wrote the marker mid-line (`echo "[Rule 22] …"`), a form the gate has never accepted — the heredoc carrier (`cat <<'R22'`) is the reliable path. Bound: carriers and anchors were not reconstructed, and the replay sees slightly more of the transcript than the live hook did.
- **Still a loud fail-open:** a missing or unreadable transcript, or a python failure.
- **Docs:** the change-decision framework (all five ports), the always-on rules digest and the SessionStart RULE 22 ORDERING message no longer promise a 40 s wait for visible text.
- **Tests:** `r22-tool-input-marker-and-flush.sh` H2a/H2b/H4/H5/H6, `4-8-thinking-and-failopen.sh` E/E2, `r22-circuit-breaker.sh` test 3, `r22-carrier-side-channel.sh` W1/R3, and the new `r22-tail-anchor.sh` (T1–T6). The final suites run against the 2.57.2 hook fail exactly the eleven predicted controls.
- **Ports:** Antigravity (`2.57.3`) regenerated; its hook is byte-identical to canonical. Codex, Cursor and Cowork have no transcript wait and are unchanged.

## 2.57.2 — 2026-10-21

**Every hook now runs when the plugin is installed in a folder whose path contains a space.** The Claude desktop app (3.1623.1) installs plugins under `~/Library/Application Support/Claude/…`. Each hook command was `bash ${CLAUDE_PLUGIN_ROOT}/scripts/<x>.sh` with the path unquoted, so the shell split it at the space and bash exited 127. Claude Code treats that exit as a non-blocking error, so the hook was skipped and the tool call went ahead. Every aria hook stopped running in desktop-app sessions, including the Rule 22 edit gate, which failed open. Terminal installs under `~/.claude/plugins/` have no space and were not affected.

- **All 19 Claude Code hook commands quote the root:** `bash "${CLAUDE_PLUGIN_ROOT}/scripts/<x>.sh"`.
- **Skill instructions quote it too.** Claude Code substitutes the root into skill text, so a skill telling the agent to run `bash ${CLAUDE_PLUGIN_ROOT}/scripts/x.sh` handed it the same broken command. The 21 command-position references are quoted; plain path mentions are unchanged.
- **New guard, `tests/repros/hook-commands-survive-spaced-plugin-root.sh`:** runs every hook command from a stub root whose path contains a space, with the variable both exported and substituted into the string, and scans every port's skills for an unquoted root after `bash`, `sh`, `.` or `source`. It failed on all 27 hook commands and 56 skill references before the fix.
- **Ports:** Codex (`2.57.2-codex.0`) quotes its 8 hook commands and 14 skill references. Antigravity (`2.57.2`) is regenerated, and its two hand-written overlays are quoted. Its hooks use relative paths and were not affected. Cursor stays at `2.57.1-cursor.0` (relative paths, no defect) and Cowork stays at 1.8.1.

## 2.57.1 — 2026-10-21

**`/audit usage` no longer miscounts a verdict or outcome that carries a comment.** Gate logs are sometimes annotated after the fact (`closed  # was partial; …`, `PROCEED  # was HOLD …`). The older verdict and outcome counters matched values exactly, so an annotated value was counted in the total but in the wrong bucket, or in none. This dates from v2.41.0, when the counters were added; the keys added in 2.57.0 already handled it.

- **One helper now reads all four counters** (verdict and outcome, totals and month buckets) and strips a trailing `# comment` and trailing spaces before matching.
- **On the author's knowledge folder:** closed retrospects 391 → 394, three verdicts move from HOLD to their real buckets, and all nine counters match an independent count.
- **Ports:** Codex (`2.57.1-codex.0`), Cursor (`2.57.1-cursor.0`) and Antigravity (`2.57.1`) carry the same script. Cowork has no `/audit usage` and stays at 1.8.1.

## 2.57.0 — 2026-10-21

**`/audit usage` now reports what the gates caught, the external-fetch gate searches only your curated notes, and `/prospect` and `/retrospect` take the reasoning-effort level from the runtime instead of guessing it.** All three were found by re-measuring the plugin's own value analysis.

**`/audit usage` reports what the gates caught, and the real fixed cost.**

- **New figures:** errors caught (premises falsified before execution, per run; fixes found missing from the shipped bundle; outcome claims invalidated), the settled share and, where logs record the split, the addressable settled share.
- **Fixed cost now includes the always-on working-rules digest** (`~/.claude/rules/aria-rules.md`, loaded every session since 2.48.0) as well as the skill descriptions. It used to count the descriptions only, about half the real figure. The user-rules digest is shown separately, as opt-in.
- **The verdict mix is no longer presented as plan quality.** It tracks how much the gate finds. Trends are reported only for falsifications per run and premises per run, and only for months with at least 10 runs.
- **Both forms of `sourcing_pass` frontmatter are read**, block and inline `{ … }`. A parser that read only the block form dropped the 37 logs written in the inline form in the author's own knowledge folder.
- **Two counts are corrected under the same key names.** `PATTERN_COUNT` counts every `rules/*-patterns.md` library, not only the retrospect one. `AUDIT_PASSES` reads the numbered pass ordinal; it used to count `## ` headings, which do not match the log's format.
- **New keys:** `RULES_DIGEST_BYTES`, `USER_RULES_DIGEST_BYTES`, `FIXED_COST_BYTES`, `PROSPECT_YIELD`, `PROSPECT_YIELD_MONTH`, `RETRO_BUNDLE`, `RETRO_CLAIMS`, `GATE_MODEL`, `GATE_EFFORT`, `PATTERN_LIB`, `AUDIT_DATED_ENTRIES`.
- **On Codex and Cursor** no bundled rules digest sits beside the script, so `RULES_DIGEST_BYTES` reads `unmeasured` and `FIXED_COST_BYTES` is marked `partial`: a lower bound, labelled as one. Cursor's skill-description bytes read 0 for the same reason.

**The external-fetch gate searches curated knowledge only.** The gate is opt-in (`external_fetch_gate: on`) and ships off.

- It now searches `approaches`, `references`, `projects`, `rules`, `guides` and `decisions` (one list, `KT_CONTENT_DIRS` in `config.sh`) plus the memory directories. It no longer searches retained transcript captures, gate logs or root-level files.
- **Why:** on a 2.1 GB knowledge folder holding 1.5 GB of transcript captures, the old whole-folder scan took 7.5 to 32 seconds against the hook's 5-second timeout. The hook was cancelled and never pointed at a local note. It now takes about 0.5 seconds. The time budget is checked after each directory, so a single very large curated directory can still run long.
- ⚠ **If you turned the gate on, its decisions change in both directions:**
  - **It now denies, with a pointer to your note, fetches it used to allow:** fetches that previously timed out, and hosts that counted as "ambient" (over the 8-hit cap) only because transcripts mentioned them. One host went from 58 hits to 2.
  - **It now allows fetches it used to deny:** a host mentioned only in `intake/`, `logs/`, root-level files, `distill/`, `stitch/`, or a top-level directory you created yourself.

**Gates record the reasoning-effort level from the runtime, never a guess.**

- `/prospect` and `/retrospect` fill the log's `effort:` line from `$CLAUDE_EFFORT`, which Claude Code sets in Bash subprocesses (a subagent reads its own level). Where it is unset they record `unrecorded`. The model used to guess; on 140 logs that could be checked, 24% of the guesses disagreed with the harness.
- **New tool `scripts/backfill-gate-effort.py`** (Claude Code only) repairs existing logs from the transcript record of the Write that created each one. It is a dry run by default: `--apply` writes, and `--correct-self-reported` also replaces a value that disagrees with the transcript. It changes only the `effort:` line, re-checks each file at write time, writes atomically, never writes when the match is ambiguous, and is safe to re-run. Its `SUMMARY` line counts filled, corrected, ambiguous, unmatched, errors and skipped.

**No release zip can ship Python bytecode.** Every release script excludes `__pycache__` and `*.pyc` when staging and fails the build if one appears. The 2.56.2 zip contained one harmless `.pyc`; a test run could otherwise have shipped one carrying an absolute local path.

**Other ports.** Codex (`2.57.0-codex.0`) and Cursor (`2.57.0-cursor.0`) carry all three fixes. The Cursor rules regeneration also brings earlier generator changes (`bin/` → `scripts/` path wording) that had not been regenerated since 2.55.1. Antigravity is regenerated at 2.57.0. Cowork carries the new effort-line wording in source only (it records `unrecorded`, because Cowork cannot read the effort level); there is no Cowork release in this cut, and Cowork stays at 1.8.1.

## 2.56.2 — 2026-10-20

**The plugin now passes claude.ai's upload validation.** With the top-level `bin/` gone (2.56.0), claude.ai checked the rest and refused the plugin with 27 errors. None of them show in Claude Code, which installs the plugin as is.

- **Plugin description** is 452 characters; claude.ai allows at most 500 (it was 1,400).
- **No tag-shaped text in skill descriptions.** Thirteen skills used `<path>`-style placeholders, which claude.ai rejects as XML tags. Placeholders are now written `{path}`. Anthropic's published skill validator rejects any `<` or `>`, so `/audit rules` and `/audit style` now say "at least 2" instead of `>=2`.
- **Square brackets removed from descriptions as a precaution.** A reported claude.ai bug drops a skill whose description contains `[name]`, silently. Option lists such as `[auto|snap]` are now in parentheses.
- **`/auto` and `/handoff` descriptions are under 1,024 characters**, the skill limit (they were 1,183 and 1,229). Their trigger phrases are kept.

Only the description lines changed; skill bodies and argument hints are untouched. The other 12 errors were the same skills flagged a second time for declaring `allowed-tools` while failing validation; they clear with the fixes above.

Tests: new `tests/repros/claude-ai-upload-limits.sh` checks the two ports claude.ai installs (Claude Code and Cowork): plugin description at most 500 characters, every skill description at most 1,024 characters and bytes with no `<`, `>`, `[` or `]`, a declared skill name matching its folder, and no top-level `bin/`. Each check has a planted control that must fire. Run against the commit claude.ai rejected, it reports all 27 errors.

**Cowork 1.8.1** carries the same fixes for its three affected skills; see `plugin-claude-cowork/CHANGELOG.md`. Antigravity is regenerated at 2.56.2; Codex and Cursor are not rebuilt (they are not installed through claude.ai).

## 2.56.1 — 2026-10-20

**After `/compact`, the model is reminded again that the working rules still apply.** The PreCompact and PostCompact hooks printed their messages as `hookSpecificOutput`, and Claude Code's hook schema has no variant for either event, so every compaction ended with `Hook JSON output validation failed` and the messages were dropped. The docs also say both events discard `systemMessage`, so no output from them reaches the model or you. Two messages were being lost: the prompt to `/extract` the pre-compaction snapshot, and the reminder to re-read the working rules.

**They now come from SessionStart with source `compact`**, which runs after every compaction and whose `additionalContext` does reach the model. `session-start-rules.sh` adds, in this order:

- **The rules pointer first**: the working rules and your own rules are at `~/.claude/rules/`; Read them if they are no longer in context. It leads because the hook channel delivers only about the first 2,000 characters.
- **The knowledge files surfaced earlier this session**, when active surfacing is on.
- **This session's pre-compaction snapshot** and a prompt to offer `/extract` on it. It is matched by session id; the old message counted every snapshot in the folder, from any session.

Other session starts are unchanged.

- `pre-compact-check.sh` still saves the snapshot and now prints nothing.
- The PostCompact hook is unregistered; its script is kept in `scripts/.archived/` with a note saying where each part went.

Tests: the old check asserted only that the output was valid JSON, which held while the harness rejected every emission. New assertions drive the SessionStart `compact` path (event name, pointer first, ledger, this session's snapshot, startup unaffected). A new guard checks every registered hook: each event name it emits must match its registration and be one the hook schema accepts (pinned to Claude Code 2.1.305). Each was mutation-checked: restoring the PreCompact output, moving the pointer, or sending the block on every start turns the matching assertion red. Callers of `session-start-rules.sh` in the test suites now pass stdin explicitly; the hook reads stdin, and a caller with a never-closing stdin would otherwise block.

Claude Code port only. Antigravity, Cursor and Cowork have no compaction hooks. ⚠ Codex routes its own PreCompact and PostCompact through `codex-hook.py` on the Codex runtime, whose output schema is not verified here.

## 2.56.0 — 2026-10-20

**First published release since 2.55.0.** 2.55.1 was never tagged or released, so its changes (below: the `/snapshot` session-id fix and every port brought to parity) reach users with this release.

**The plugin installs on claude.ai and in Cowork again.** Both refuse any plugin with a top-level `bin/` directory, whether it arrives by organization sync or by direct upload, and reject it with `Plugin contains a top-level bin/ directory`. Claude Code puts a plugin's `bin/` on the Bash tool's PATH, and those executables are not shown on the admin approval screen. The plugin's scripts now live in `scripts/`, the location the Claude Code plugin docs recommend.

Nothing in the plugin relied on PATH. Every hook and skill already called its script by full path (`${CLAUDE_PLUGIN_ROOT}/…`), and scripts load each other relative to their own location, so behaviour is unchanged: the same 43 scripts and the same 20 hook commands, at a new path.

**If you reference the old path yourself, update it after upgrading:**

- **Morning review (`/aria-assist`, macOS launchd).** The job file names the script's installed path, which now ends in `scripts/pm-morning-run.sh`. Re-run `sh ${CLAUDE_PLUGIN_ROOT}/scripts/pm-schedule.sh` once from the new install (`/setup` offers it), or the job keeps pointing at a file that no longer exists.
- **Permission rules** that name `plugin-claude-code/bin/…` (for example the `/auto` self-restart wrapper allowlist) need `scripts/` instead.
- **Status line:** no action. `/statusline` copies the meter to `~/.claude/`, so its path does not move.

**Other ports.** Antigravity keeps its own `bin/`, because claude.ai's rule does not apply there. Its `build.sh` now reads canonical `scripts/` and translates the name back, and the regenerated port is byte-identical apart from its version (Antigravity `2.56.0`). Cursor's `port-skills-to-mdc.py` follows the new canonical path; every path it translates produces identical output. **Codex, Cursor and Cowork are not rebuilt this release**: their content is unchanged since their 2.55.1-era builds (Codex `2.55.1-codex.0`, Cursor `2.55.1-cursor.0`, Cowork `1.8.0`), and those builds are the downloads published with this release.

Verified: the built zip contains no `bin/` entries (the 2.55.1 zip had 46) and every script a hook calls is present. `tests/run.sh` 48/48 and the plugin suite 353/353.

## 2.55.1 — 2026-10-14

**`/snapshot` now captures your session, not whichever session wrote last.** The helper copied the most recently modified `*.jsonl` under `~/.claude/projects`. With several Claude Code sessions open, that was often another session's transcript, and it still printed "saved" with exit 0. It now looks the transcript up by session id: `$CLAUDE_CODE_SESSION_ID`, then the `${CLAUDE_SESSION_ID}` the skill passes as an argument.

- **An id with no matching transcript is an error.** The helper exits 1 and writes nothing rather than guessing.
- **Non-transcript files can no longer be captured.** The old search also matched deeper `.jsonl` files, such as subagent transcripts and plugin logs (`vercel-plugin/skill-injections.jsonl`), and would save one as `<date>_skill-in.md`. Only top-level `<project>/<id>.jsonl` files are considered now.
- **No id at all** (older Claude Code): the helper keeps the newest-transcript fallback and prints a `⚠ GUESSED` line naming the session it took.

Tests: new `tests/repros/snapshot-session-id.sh` (6 arms). It fails on the old helper, which captured the plugin log. Claude Code port only. Antigravity reads a hook-written path cache and Cowork has no shell. ⚠ Codex's `save-transcript.sh` now carries the same id-first locator and `GUESSED` warning, but it still searches Claude Code's `~/.claude/projects`, not Codex's own session store. That is a pre-existing Codex defect and is not fixed here.

**Every port is back at parity with this release.** Cowork and Codex had last synced at 2.46.4 and Cursor partly at 2.53.1. Each port's skills were brought forward by a 3-way merge per file (base = the canonical version the port last synced, ours = the port, theirs = canonical now), so port-specific adaptations survived. Merged changes that a runtime cannot run were adapted or marked as not run, never left as instructions.

- **Codex `2.55.1-codex.0`.** Gains `/audit rules`, which its `/audit` dispatcher already routed to. `lib-session-state.sh` gains the full SESSION.md ledger. Codex's `/handoff` and `/wrapup` already called `kt_ss_ledger_add` and `kt_ss_ledger_prune`, which its lib did not define, so those steps failed with `command not found`. SessionStart resumes a handoff by its `aria-handoff:` token. Two never-wired copies of `pre-edit-check.sh` and `post-edit-check.sh` are removed (`codex-hook.py` implements both).
- **Cursor `2.55.1-cursor.0`.** `/audit rules` is compiled into `aria-audit.mdc`. The generator strips Bash-capability preconditions as it already stripped ADR-094 gates, and drops Claude Code hook mechanics from the Rule 22 rule. Generation now fails if such text or a `/aria-cowork:` route reaches a compiled rule. The session lib gains token resume and the 2.53.2 `mark_superseded` fix. The shell-write warning now judges the resolved write target, not whether the command mentions `/tmp`, and edit-time handoff consumption is removed. `knowledge/` is re-mirrored.
- **Antigravity `2.55.1`.** Regenerated from canonical with no content change; it was already at parity.
- **Cowork `1.8.0`.** See `plugin-claude-cowork/CHANGELOG.md`.

Tests: `tests/repros/session-state.sh` block N now asserts per-function parity of the ledger across all four ports, including Codex. Previously it asserted that Codex carried none, as a tripwire for this change. It was mutation-checked: a one-line change to Codex's `kt_ss_ledger_add` turns it red, naming `cx`. Codex port suite 25/25.

## 2.55.0 — 2026-09-30

**The backlog count now sees every live entry, not just `### ` headings.** Every count in the plugin was `awk '… /^### /{c++}'`. On a real knowledge folder it read 117 against a true 181: standalone `## ` entries and mis-levelled `####` entries were invisible. Because that count is also the audit's scope, invisible entries were never audited.

**New `bin/count-backlog-entries.sh`**, one counter for the SessionStart trigger and `/audit knowledge`, so the two can no longer disagree. It reports three kinds of live entry: `canonical` (`### `, the old number, kept as a control), `h2` (a `## ` heading with content under it), and `h4suspect` (a dated `####` on or after the last audit whose heading carries no disposition marker). `live` is their sum. `--list` names each non-`### ` entry by file and line.

- **The date only narrows the window; the marker classifies.** A pass stamped in one timezone demoted entries dated the next day in another, so a date-only rule would have miscounted processed entries as live.
- **The marker is read from the heading only.** In a real corpus, every bracketed token found only in a body was content (`[DRAFT …]`, `[IDEA]`), never a disposition.

**The SessionStart prompt** now counts `rules-backlog.md` (the audit skill did, the hook did not), and names mis-levelled entries: *"… 32 entries (21 not at ### level) ready for review."* Expect it to fire sooner until your next audit pass marks old demotions.

**`/audit knowledge` Step 7 gains an explicit clearing contract.** "Clear from backlog" was never defined, and passes improvised it. Clearing now means: demote the heading to `#### ` in place **and** append `[<DISPOSITION> YYYY-MM-DD (<Nth> pass) → <destination>]` to the heading. Without the marker, a processed entry is indistinguishable from one written at the wrong level.

**The INSIGHT CAPTURE directive states the heading format** — `### YYYY-MM-DD — <project> — <title>`, never a `## ` group header or a `####`. It named no level before, so sessions invented their own. `/stats` and `/backlog` now describe their counts via the counter.

Tests: 16 new assertions, including the first coverage of the SessionStart count and prompt; each counter guard was mutation-checked against its own assertion. Antigravity is rebuilt at 2.55.0. **Codex, Cursor and Cowork carry the change in source but their artifacts are not rebuilt this release** — their ports have unrelated, unverified drift, and a version bump would claim a parity they don't have.

⚠ Known and not fixed here: the SessionStart hook prints its JSON with `echo`, which under macOS `sh` halves backslashes, so the payload fails to parse. This predates 2.55.0.

## 2.54.2 — 2026-09-25

**The post-edit `[Rule 22 · Scope]` line no longer satisfies the next edit's pre-edit gate.** Found by 2.54.1's live check: a `doc-updater` Write with no assessment was allowed because the line above it was the subagent's answer to the previous edit's scope check. Every matcher accepted `[Rule 22 · <anything>]`, while the framework names `· Scope` as the post-edit line and ADR 036 requires an assessment before every edit — so an agent answering each scope check never had to assess. Live where visible text is saved (subagents); mostly latent on the Claude Code 2.1.280 main thread.

All six matchers now reject a `· Scope` variant: `pre-edit-check.sh` (text and line-start-in-tool-input), the carrier recorder (a Scope-only heredoc records no carrier), codex's `has_rule22_marker` (codex prompts for a Scope line after every edit), codex's unwired `pre-edit-check.sh`, and antigravity by regeneration. Every post-edit form measured in local transcripts is excluded — `Scope`, `scope`, `SCOPE`, `Scope check`, `Scope-check`, and a double space — while a different word such as `· Scoped change`, and every pre-edit form (`[Rule 22]`, `· Planning`, `· Batch N/M`, `· Implementation`), still counts. The exclusion is a lookahead rather than an allow-list because `· Implementation` is heavily used and undocumented. ⚑ The first design (`(?!(?i:scope)\])`) still accepted `Scope check` and `Scope-check`, and a lookahead after an optional `\s*` let backtracking hide `Scope` behind a space; both were caught by tests before commit. The deny message, the always-on digest and the framework now say that a Scope line does not count.

**The plugin test suite no longer touches the real `$TMPDIR`.** `plugin-claude-code/tests/run.sh` did not isolate it, so tests wrote hook state there and `test-external-fetch-gate.sh`'s `ef_reset` ran `rm -f ${TMPDIR:-/tmp}/aria-extfetch-*` — deleting every live session's external-fetch cooldowns and breaker counters on each run (28 files leaked per run, measured). The runner now exports an isolated `TMPDIR`.

New repros: `tests/repros/r22-scope-line-not-a-marker.sh` (15 controls on real transcript bytes) and `tests/repros/plugin-suite-leaves-real-tmpdir-alone.sh` (runs the real suite against a sandbox inherited `TMPDIR` and asserts nothing in it is created or removed). New codex test `test_scope_line_is_not_a_pre_edit_marker`. The previous code fails exactly the declared set; all eight named mutations are caught. Codex ships as `2.46.5-codex.0` (it is not at canonical parity, so it keeps its own version line).

## 2.54.1 — 2026-09-24

**Inside a subagent, the Rule 22 gate now reads the subagent's own transcript — 2.54.0 made every such edit without a carrier stall 40 s and then fail open.** Measured live after installing 2.54.0: a `doc-updater` Write with a visible-text marker took **41,171 ms** and was allowed unverified. A subagent's hooks receive the **parent** session's `transcript_path`, and that file never contains a subagent's calls — they are only in `<dir>/<session_id>/subagents/agent-<agent_id>.jsonl`, which is written per response (0.11–0.13 s after each call, measured). So these edits had always failed open; 2.54.0's longer wait turned a 1.5 s stall into a 40 s one. `pre-edit-check.sh` now reads that file when it exists and keeps `transcript_path` when it does not, so a harness that ever passes the subagent path directly still works.

**All three denial breakers are now keyed per agent** — Rule 22, the preflight commit gate and the external-fetch gate. A subagent carries its parent's `session_id`, so three denials inside a subagent could switch off the **parent's** enforcement. A new `bin/lib-state-key.sh` (`kt_agent_suffix`) appends `.agent-<id>` to each key; the suffix is empty on the main thread, so every main-thread key is unchanged, and the lib returns without starting python when the input has no `agent_id`. The agent id is sanitised to `A-Za-z0-9._-`, so it cannot address a path. The preflight "ran this session" marker and the fetch cooldowns stay session-level on purpose: those are facts a subagent should inherit.

New repro `tests/repros/r22-subagent-transcript.sh` on a scrubbed real subagent transcript (5 controls), plus a per-agent breaker case in the preflight and external-fetch suites and a hostile-`agent_id` parity case (C12) in the carrier suite — the recorder sanitises in Python and the reader in shell, and C12 fails if the two ever disagree. Against the previous code the repro fails exactly the three declared controls; all seven named mutations are caught. ⚑ One control was vacuous as first written: the traversal test built its directory beside the wrong file, so removing sanitisation left it green. A mutation found it, not a re-read.

Ports: `plugin-antigravity` picks up the lib and all three hook changes by regeneration (it has no `agent_id`, so its keys are unchanged). The hand-maintained preflight and external-fetch copies in `plugin-openai-codex` and `plugin-cursor-template` are **not** changed. Cowork has no hooks.

⚠ Known and not changed here: the preflight breaker has no reset on a compliant commit (it only increments), which predates this release.

## 2.54.0 — 2026-09-24

**The Rule 22 carrier is now recorded the moment it runs, so the gate no longer depends on when Claude Code writes the transcript.** 2.53.3's retrospect found early calls of a multi-call response still failing open; measuring why showed the transcript is written **all at once when the model finishes streaming the response** — a controlled 5-call batch created at +0.00…+2.93 s reached disk together at +3.06 s — while each tool call's hook runs during streaming. Over 2,031 edits in 40 sessions, **20%** are not the last call of their response; for those the remaining stream is p50 3.1 s · p90 9.1 s · max 30.9 s, so **~16% of all edits** were still unverified on 2.53.3.

**New `bin/pre-bash-r22-carrier.sh`** (a 4th `PreToolUse` `Bash` hook): when a Bash call's input has a line-start `[Rule 22…]` marker — the `cat <<'R22'` heredoc — it records `{prompt_id, tool_use_id}` to a per-session, per-agent state file. `pre-edit-check.sh` consumes that record before touching the transcript: **one carrier authorises exactly one edit** (ADR 062), only within the same session, agent (`agent_id`, present inside subagents) and user turn (`prompt_id`, per code.claude.com/docs/en/hooks). A missing `prompt_id` fails closed to the transcript path. The recorder never blocks or prints, and non-carrier Bash calls exit on a shell fast path without starting python.

**Visible-text markers still count**, through the transcript, which now waits up to **40 s** for the response to be written (was 1.5 s); the `pre-edit-check.sh` hook timeout rises from 5 s to **45 s**. The cap stays under the timeout on purpose: the docs say a PreToolUse hook cancelled at its timeout "doesn't block the tool call" and its output is discarded — a silent fail-open — so the hook must always reach its own loud one first. This path matters because agents without Bash (`doc-updater`, `plugin-dev:agent-creator`) have no carrier; in subagent transcripts on 2.1.280 only 5% of responses lose their text, so the fallback works for them. A carrier-only rule was considered and rejected for exactly this reason.

New repro `tests/repros/r22-carrier-side-channel.sh` (16 controls: recorder, consumer, isolation both directions, fail-closed, fallback wait, registration). Against the previous code it fails exactly the 11 expected controls; all ten named mutations (prompt equality, consumption, agent key both sides, anchoring, fast path, default wait, timeout, consumer guard, registration) are caught, restored byte-identical. ⚑ Three test-harness defects were caught on the way, each by a prediction that failed: `set -e` aborting the suite at a missing recorder, POSIX-mode errexit leaking into `$(...)`, and stdin fixtures built with `": "` separators that the hook's compact-JSON greps never match — the live harness sends compact JSON. Two existing suites gained a short wait override after measurement (3.4 s → 40.9 s and 4.0 s → 42.4 s without one); the others were unchanged and left alone.

`plugin-antigravity/build.sh` skips the recorder (unregistered there; its pre-edit path keys on `step_index`), beside the `pre-bash-write-check.sh` precedent. Codex, Cursor and Cowork unchanged. ⚠ **Requires `/reload-plugins` (or a restart) after install** — this release adds a hook registration, unlike 2.53.3's script-only change.

## 2.53.3 — 2026-09-23

**The Rule 22 pre-edit gate denied correct, visible markers on Claude Code 2.1.280 — and separately fail-opened on most edits on every version.** Two defects in the same detector, both measured on local transcripts before any code changed.

**Claude Code 2.1.280 stopped persisting most assistant text blocks.** Same days, same model: 2.1.278 responses carry a text block ~85% of the time and "thinking but no text" 0%; 2.1.280 drops to 24–31% text and ~50% thinking-only. Reproduced live three times — a `[Rule 22]` marker emitted as visible prose directly above an edit was saved as an empty thinking block plus a *paraphrase* of the prose with no marker token, and in one case the text block held nothing but the marker. The hook was reading the file correctly; the marker was not in it. ⚑ A first diagnosis read the same transcript the hook reads and concluded "the denials are genuine misses" — a check that shares its subject's input shares its blind spot. Only a live probe could separate "not emitted" from "emitted but not recorded".

**The marker is now also accepted at the start of a line in a string input of a non-edit tool in the same window.** Tool inputs are persisted verbatim. Recommended carrier, visible to the user in the tool output:

```
cat <<'R22'
[Rule 22] Low Impact — <change> (<why low>)
R22
```

Line-start anchoring keeps a mere mention (`grep '[Rule 22]' notes.md`) from authorising; content-carrying tools (Edit, Write, NotebookEdit, MultiEdit) are excluded so file content can never authorise an edit; the window is unchanged. Text-block markers still work. Accepting the marker in thinking was rejected on evidence — the persisted paraphrase dropped the token in all three live repros.

**The hook usually ran before its own tool call was on disk, and fail-opened.** Over 40 sessions: **1,640** `could not verify` fail-opens against 70 denials, on 2.1.278 and 2.1.280 alike. Replaying the real hook against the final transcripts for 30 sampled cases: 30/30 resolve, and **15/30 would have been denied** — about half the bypassed edits carried no marker. Timing: hooks that missed their line had started ~10 ms (p50) after the tool call was created; hooks that found it started later, and single-call hooks found it as early as 3 ms, so the write is not held until the hook exits. The hook now re-reads the transcript for up to 1.5 s (`ARIA_R22_FLUSH_WAIT_MS`, 50 ms interval) before failing open; the timeout stays loud. Registered hook timeout is 5 s against a ~0.35 s typical run. Evaluating the transcript tail "as if" the call were appended was rejected: in the same race the preceding lines can be unflushed too, which manufactures false denials — the reported symptom.

New repro `tests/repros/r22-tool-input-marker-and-flush.sh` (12 controls), built on `tests/fixtures/transcript-cc21280-real-base.jsonl` — **real 2.1.280 transcript lines**, values sanitized and every account/org/session UUID remapped, keys, nesting and line splits untouched, because hand-authored fixtures would test the hook against a belief about the format. Against the previous hook the suite fails **exactly** G1, G1b, H1, H1b and H3 (5 of 12); every control is mutation-verified by the control named for it (anchor removed → G3; exclusion emptied → G2b; window break removed → G4; poll disabled → H1/H1b/H3; env override ignored → H3; channel disabled → G1/G1b/H1), restored byte-identical each time. ⚑ Three controls were rewritten during verification, all self-caught: G2 could not fail (the target edit's own input is structurally never scanned), so G2b now guards the exclusion; an absolute timing ceiling flaked at load average ~60, so H3 is a differential (1200 ms cap vs 400 ms cap) that cancels interpreter startup; and H2's `>= cap` lower bound was measured **passing on the pre-poll hook** (startup alone took 359 ms), so H2 now asserts only the loud fail-open and H3 alone proves the wait.

Contract text updated in all four places that state it — deny message, `rules/aria-rules.md`, the SessionStart message, `template/rules/change-decision-framework.md` — with one wording. `plugin-antigravity` regenerated (its `bin/pre-edit-check.sh` is a copy of canonical). Codex and Cursor are not affected (different transcripts; Cursor has no transcript proof at all).

## 2.53.2 — 2026-09-17

**Handoff consumption had never once been recorded, and nothing anywhere said so.** `kt_ss_ledger_mark_consumed` rewrites only `### ` headers, and the active prompt under `## Next session prompt` has none — so calling it on a live prompt matched nothing, changed nothing, and returned 0. Measured on a real ledger: **142 entries, 0 consumed, 142 unconsumed**. Because `kt_ss_ledger_prune` reaps only a word-bounded `consumed`, nothing in that file had ever been prunable; it had reached 636,898 characters with 53 stale handoffs still being offered as live. The documented resume path told every session to call exactly the function that could not work.

**`kt_ss_ledger_consume_active` (new)** demotes the active prompt into `## Pending handoffs`, marks that entry consumed, and clears the active slot. Clearing is required rather than cosmetic: `kt_ss_ledger_token_locate`'s ACTIVE branch prints the literal string `unconsumed`, so a prompt left in the active slot is re-offered forever no matter what is written elsewhere. **`kt_ss_read_active_token` (new)** reads the `aria-handoff:` provenance token from inside the prompt fence — the token wins over the front matter, which `kt_ss_mark_inprogress` overwrites with a later session's identity while passing the body through.

⛔ **Two pre-existing defects surfaced by testing, both silent, both returning 0.** `kt_ss_ledger_add` discarded the entry whenever the section heading was the file's last line: the splice awk opens its tail file only on reaching a line *after* the anchor, so `cat` exits non-zero, the `&&` short-circuits, and `mv` never runs. Two-sided — heading-last added 0 entries, heading-with-anything-after added 1. Latent (no live ledger was in that state) but load-bearing here, because `consume_active` clears the active slot after calling it; on that path a silent discard destroys the handoff outright. Fixed in all three carrying ports, which the suite's parity contract requires.

`kt_ss_ledger_mark_superseded` still used the retired unescaped-regex matcher **despite a comment claiming it mirrored `mark_consumed` verbatim**. Asked to retire sid `a.c` it also retired the unrelated entry `abc`, and it matched the whole line rather than field 1, so a sid appearing in an entry's title matched too. It now mirrors `mark_consumed` exactly, including the optional fifth `at` argument — required because 12 sids on one real ledger carry two timestamps and 8 of those mix a retirable entry with a live one, so a sid-only call retires live handoffs. ⚑ The false parity claim is what let this survive: an assertion that two things agree is precisely what stops the next reader from checking.

`consume_active` verifies the demote actually landed before clearing anything, because `ledger_add` returns 0 whether or not it wrote. With `ledger_add` neutered the prompt stays put; without that guard the first fixture lost it outright.

⛔ **The edit-time auto-consume in `post-edit-check.sh` is REMOVED.** It inferred "someone resumed this prompt" from "someone edited a file here", fired on 1 of 62 live ledgers, could not reach the active prompt at all, and passed no `at`. Consumption now happens **only** on the session-start path, gated on a provenance token actually present in the pasted opener. The always-on digest and the SessionStart hook had also drifted into describing two different resume procedures — the digest carried the pre-token one — and now agree.

No new hooks; one existing SessionStart directive changed. Suites bare exit 0: session-state 92, plugin-claude-code 332. Every acceptance criterion was mutation-verified red for the right reason before being cited.

## 2.53.1 — 2026-09-16

**The public-hygiene gate was blind to the form the identifier actually takes.** Its code pattern excluded a slash immediately before the identifier, so it fired on the identifier preceded by a space and stayed silent on the same identifier preceded by a slash — that is, inside a path like a home-relative `Projects/<code>/CODEMAP.md`, which is the single most likely shape for a private directory name. **Both shipped self-test arms passed the whole time and neither could see it:** one asserts the space-prefixed form fires, the other asserts an innocent word ending in the same two letters stays silent. There was no arm for a path. The exclusion is in the gate's founding commit rather than a repair for any measured false positive, so nothing was being preserved by keeping it.

⭐ **Found by verifying the published v2.53.0 artifact rather than by any gate.** An ad-hoc grep with a narrower exclusion caught five occurrences the sanctioned gate had passed over. Three are the gate's own self-test specimen and header documentation, correctly self-excluded — a gate that detects a pattern must contain that pattern to prove it can fire. **Two were real**, in the `/context` skill's example output, and they shipped in 2.52.8 and earlier as well.

Widening the boundary class adds **22 findings across 10 files and zero false positives**, every one classified by reading the line rather than counted. ⚑ Two of those lines were already *half*-genericized — one naming three project codes in a row with only the first genericized, another a home path whose directory segment was left intact while the repo name beside it was replaced — which is direct evidence that an earlier cleanup pass ran and missed exactly what the gate could not see. A partial clean is what a blind spot looks like from the outside.

Mutation-verified two-sided: reinstating one path-form occurrence turns the gate red at exit 1; restoring from a byte backup returns it to 0; and **the old pattern stays silent on that same mutation**, which is what makes the widening the load-bearing change rather than an incidental edit. A third self-test arm now pins the path form so it cannot go blind again.

⚠ Also in this release: **the v2.53.0 tag was lightweight** where every prior release tag is annotated. It pointed at the correct commit, so nothing was broken, but it dereferenced to nothing — a provenance inconsistency. It has been rewritten as an annotated tag at the same commit.

No behaviour change beyond the gate: 22 genericized occurrences, one widened character class, one new self-test arm. Suites all bare exit 0 — repros 41 suites, plugin-claude-code 332 passed, the codex port suite, and antigravity's 24 bats.

## 2.53.0 — 2026-09-16

**A handoff was reported destroyed by `kt_ss_ledger_prune`, four days after the prune fix was verified installed. Prune is innocent, and the report was wrong on three of its four claims.** Line count did not grow (8476 before, 8476 after). The entry was not destroyed — it was promoted, and its work shipped. What actually happened is worse than the reported version, because it is silent and it recurs: **the active prompt's only attribution channel is the front-matter, and `kt_ss_mark_inprogress` rewrites that front-matter on a session's first edit while passing the prompt body straight through.** So one session's close-out deleted another session's Pending entry believing it was its own earlier duplicate, and left stale front-matter behind; a later commit then correctly read those stale values and stamped the wrong identity onto the prompt permanently. Two entries ended up holding each other's metadata — one carrying another session's header, focus and next against its own body, the other filed under a session id and timestamp that had never existed. Both were restored from the pre-damage commit, headers 128 before and 128 after, bodies byte-identical.

**The fix is that a prompt now carries its own identity, rather than borrowing it from a field anyone may overwrite.** `/handoff` emits a provenance token as the first line inside its opener fence — project, session id and timestamp together — and every consumer prefers that token over the front-matter when the two disagree. The structural check gained a warning for exactly that disagreement, which previously had no detector at all. The token is tested **before** the fence-skip, deliberately: it lives inside a fence, so a reader that skips fences first can never see it.

**`kt_ss_ledger_mark_consumed` was matching session ids as a REGEX, and could consume the wrong entry.** The matcher interpolated the id into a pattern, so a metacharacter matched something other than itself and a prefix matched a longer id. It is now a literal `index()` test against the header's first field, with an optional timestamp conjunct so a session id reused across two entries resolves to exactly one.

**An ordering guard, because nothing compared timestamps at all.** Measured: zero comparisons of the incumbent's `at` existed in the library. The front-matter is single-valued and last-writer-wins across concurrent sessions, so an older session's close-out silently regressed a newer session's state. A session that would overwrite a newer incumbent now self-demotes — its work lands in `## Pending handoffs` and the incumbent's front-matter is left untouched. ⛔ **The fail direction is the conservative one and is load-bearing**: a missing, absent or unparseable stamp yields today's behaviour, never a block. A new guard must not invent a new way to lose a write.

⚑ The stamp shape gate accepts **second-precision `Z` only**, and the first draft was over-engineered against the wrong population — it argued for minute-precision support by citing a stamp that was an *entry header* when this guard reads *front-matter*, and one that the same session had already renamed away. Re-measured on the correct population: 8 of 8 tracked ledgers carry second-precision. A live local-offset stamp does exist in the corpus, which is why non-`Z` is rejected rather than compared: it sorts wrong against a `Z` stamp while looking entirely reasonable.

**`/handoff resume` and a picker**, so a stored prompt can be resumed without being hunted for. ⚠ The picker's first cap was 5 rows, which **hid 39 of 44 fresh candidates** — the fix was rendering, not policy: one-line rows show all 44 in less space than 5 multi-line ones.

⚠ **Reported and deliberately NOT fixed: the codex port references `kt_ss_ledger_add` twice in its `handoff` skill and once in `wrapup`, and ships no ledger functions at all.** Those calls cannot succeed there today, so the demote silently does not run and the rewrite destroys a prior pickup. Porting this arc's guard there would have added a *second* reference to a helper the port does not ship — more correct-looking, no more runnable. The defect predates this arc; fixing it means either shipping six helpers or removing the clauses, both real decisions with their own blast radius, and neither belongs inside a parity pass.

⭐ **A hygiene finding this release also fixes, and a gap it exposes.** Five unpushed commit messages named a client project directory, which this repo's fatal public-hygiene gate correctly refuses to publish. Rewriting them re-SHAed 22 commits and left 38 citations across 8 documents pointing at objects that no longer exist; all 38 were repointed, length-preserving, and every replacement verified to resolve against a firing negative control. The rewrite ran inside an isolated linked worktree rather than the shared one, so a peer session's uncommitted edit never had to be moved. ⛔ **The gap: that gate scans `origin/main..HEAD`, so commit messages on any other local branch are invisible to it** — the backup branch created during this work held all five violations and the gate read clean. It was deleted rather than kept.

Gate B measured rather than assumed: **449 bytes of headroom**, and an earlier probe of the same budget read **−2,761** because it counted stripped characters in Python where the gate counts bytes of the raw `description:` lines. That probe would have killed the resume mode on a false reading.

**Also in this release, and it had gone undocumented: the status-line snapshot was erasing the account's 5-hour and 7-day usage on every fresh session's first render.** Claude Code omits `rate_limits` from the status-line payload until a session's first API response, and the snapshot was rewritten *whole* on every render — so a new session's first render blanked the usage figures for the entire account, and the threshold hook then read a snapshot with no usage and stayed silent. **The first prompt of a fresh session, which is exactly when a 5-hour warning matters most, was the one moment the warning was structurally guaranteed not to fire.**

ADR 098 had already named this failure mode when it rejected a single-file-plus-account-guard design — *"two active sessions interleaving renders flap the file, so a session can miss its OWN real alert."* Per-account keying closed the cross-account half and left same-account interleave live; this closes it. Observed live rather than reasoned: one account's snapshot changed twice in eight seconds carrying two different session ids, neither of them the observing session's.

The fix partitions the snapshot by **scope** instead of merging it — render-scoped fields are always rewritten, account-scoped usage fields are preserved. ⛔ A blanket non-empty merge was rejected on a traced reason, not a stylistic one: it would preserve `context_pct` across a `/compact`, and the threshold hook deliberately treats an absent `context_pct` as *unknown* rather than as the old high value, so the tidier fix would reintroduce a defect the current design prevents on purpose. Two shipped `/statusline` doc claims were also false — the threshold default and the example line — and are corrected.

Suites: `tests/repros/session-state.sh` 63 → 92 passing, plus a new 11-arm suite asserting the emitted SessionStart directive itself rather than the internal finding key it does not print. Every new assertion mutation-verified, and three vacuous arms were caught and rewritten — six arms went green with the helper entirely absent, because a `127` collapsed into a falsy result.

## 2.52.8 — 2026-09-14

**The 2.52.7 release ran neither of the two port generators, and every signal said it was fine.** `plugin-antigravity/build.sh` and `plugin-cursor-template/scripts/port-skills-to-mdc.py` are the documented re-sync steps after canonical skill edits. Neither ran. Both port worktrees read clean the whole time — which is the finding, not an aside: **a clean `git status` cannot tell you whether a GENERATED file matches its generator.** It answers "has anyone edited this?", and nobody had. The question worth asking was "does running the generator change anything?", and it did, by 38 files.

**Cursor was 473 lines behind canonical.** It was missing the `/audit` dispatcher's expansion from four sub-audits to six (`rules` and `share`), the `/audit <verb>` canonical-form migration with its compatibility aliases, argument passthrough (`/audit rules promote R1 R3`), and the 2026-09-10 `/index` tag-provenance rules. **Antigravity was missing an entire skill** — `audit-rules/SKILL.md` and `bin/check-rule-lead-bytes.sh` did not exist in that port at all.

⭐ **And the generator caught a defect in 2.52.6 that no test could have.** `0b0cc45` mirrored the `pm-morning-run.sh` claude-resolution fix into antigravity by hand: it updated the candidate-path **code** at line 41 and left the **comment** at line 33 still naming the old path. Nothing tests a comment. `build.sh`'s uniform path substitution fixed both, because it does not distinguish code from prose. That is the argument for running the generator rather than hand-patching a generated port, and it is why this release exists.

**A documentation trap in the same area, fixed here.** `CLAUDE.md` named `aria-audit.mdc`, `aria-context.mdc`, `aria-core.mdc` and `aria-rule-22.mdc` as the `.mdc` files to hand-edit "outside the scripted path". Measured against `port-skills-to-mdc.py`'s own `RULES_DIR` constants, the script **overwrites three of those four**; only `aria-core.mdc` is genuinely hand-authored. Follow the doc, hand-edit `aria-audit.mdc`, then run the re-sync the same doc mandates, and the edit is gone at exit 0 with no diff to notice. The same class from the other direction: there a generated file drifted from its generator, here a doc invited edits to a generated file.

**Two version records had gone stale silently.** `plugin-antigravity/plugin.json` read **2.48.2** against a `version.txt` sidecar reading 2.52.7 — four minor versions apart, because `build.sh` auto-syncs the sidecar and deliberately *preserves* `plugin.json` as hand-authored. Two version sources, one automated and one manual, fails exactly this way; the manual one is now at 2.52.8. `PORT-LEDGER.json` had not moved since v2.46.4 (2026-08-20), which is where the drift checker's "synced to 2.46.4" lag line came from.

⚠ **Two ports deliberately did NOT move, and the reason is the same one that moved the other two.** `plugin-openai-codex` is hand-synced and has genuine content drift across roughly ten skills — bumping its version would assert a parity that does not exist. `plugin-claude-cowork` is on its own `cowork-vX.Y.Z` cadence with 32 files changed since `cowork-v1.7.0`; that is its own release decision, not something to fold into a canonical bump. The ports whose versions moved are exactly the two whose generators were run and whose output was verified.

⚑ Instrument note, because it cost three wrong readings in one session: `check-port-drift.sh`'s per-file `drifted` is **not** a staleness signal for a generated port. Codex strips ADR-094 Runtime Gates, antigravity rewrites paths and frontmatter — so those files differ from canonical by construction and always will. Only running the generator, or the recorded watermark in `PORT-LEDGER.json`, answers staleness.

No behaviour change to canonical: 38 regenerated port files, one documentation correction, three version records. All four suites bare exit 0 — `tests/run.sh` 40 suites, `plugin-claude-code/tests/run.sh` 332 passed, `plugin-openai-codex/tests/run.sh`, and `plugin-antigravity/tests/` 24 bats.

## 2.52.7 — 2026-09-11

**`/auto` D1 told a session to pause at 95% while two other standing directives told it not to, and nothing adjudicated.** D1 says *"At 95% 5h, PAUSE"*; the TASK BUDGET directive says a budget figure is never yours to convert into a decision to stop; U20 forbids citing usage to shorten a required step. Under an explicit overnight grant D1 was the odd one out, so a run that had been *asked* to cross the five-hour wall had to decide the conflict in the moment rather than follow a rule. D1 now records that **an explicit overnight or unattended grant supersedes the pause** — crossing the wall is the point of such a request. Absent a grant the pause stands exactly as written.

**And a resume schedule armed from the arming moment fired 94 minutes early.** A five-hour usage window *slides*; a cron carries *fixed wall-clock time*. D1 now says to compute the fire time from the reset (`five_hour_resets_at`), not from `now`. This was measured on the 2026-09-11 CS DEV-1493 arc, not reasoned.

Both clauses reached **two** ports, and that scope was measured rather than assumed: the patch asserted the D1 block occurs exactly once and byte-identically in claude-code and antigravity before writing. **The codex port is deliberately untouched** — its D1 is a genuinely different rule (*"Usage budget is explicit in Codex"*), a port-specific adaptation rather than a copy, so the same text would not be a correction there. The matching user-side rule is `user-rules.md` U28; both surfaces were ruled because a user rule alone leaves D1 reading "pause at 95%" unqualified, and one always-loaded surface asserting two things is a failure this project has already paid for.

**A judgment-ledger disposition that named open work with no owner cost a fully duplicated arc.** J8 of a CS ledger was dispositioned `revisit` with its remaining work described precisely — a complete, actionable task with no assignee, in a file every session reads on resume. **Two sessions each read it as their own next action.** Both built it, into the same file, within hours. Neither erred; the entry did not say whose it was. D7 gains an `Owner:` field, required whenever a disposition names open work and omitted when nothing is owed. All **three** ports carry D7's entry shape byte-identically, so unlike D1 this is one edit applied three times.

⭐ The entry also records the cheap half of the fix, because it generalises past ledgers: the duplication surfaced **only** because one session reported a count *with the instrument that produced it* — "five, resolving the receiver by import binding" — which let the other re-run it with a different variable and find that the two counts differed by **unit, not by fact**. A prose summary of the same work would have read as agreement and both versions would have shipped. That is U23 paying off across sessions rather than within one.

**And 2.52.6's own `pm-morning-run` fix had left `main` red for two hours, in a suite nobody ran.** `0b0cc45` made the script report its real outcome instead of a fixed `"ok"` — correct, and comprehensively covered by the 217-line repro suite it shipped with. What it could not see is that `plugin-claude-code/tests/test-aria-assist.sh` had a fixture which *never could succeed*: it creates no `$HOME/Projects` for the script's `cd`, and stubs `claude` to exit 0 writing no digest. The old always-`"ok"` masked both. So that block was pinning the defect, and removing the defect reddened it — `characterization-test-becomes-a-defect-pin`.

The two suites then asserted **opposite** outcomes for the same condition: the repro suite's AC3 says that exact fixture yields `error` / `no-digest`, while the older block still asserted `ok`. The fixture is now completed from the harness AC2 and `pm_env` already prove — `mkdir -p $HOME/Projects` and a digest-writing stub — leaving both of its asserts unchanged, because the block's job is the overlay-file integration its own heading names. Both additions mutation-verified: dropping either one reddens the suite.

⚠ Worth recording because the gate worked exactly as designed: the commit ran `tests/run.sh` 32 times and `plugin-claude-code/tests/run.sh` **zero** times, and reported "40 suites green" — a true statement about one of the two suites gate A runs. The check that would have caught it is `release.sh` itself, which that session correctly declined to run because no release had been asked for.

No code, no hooks, no behaviour change — three skill documents, one user rule, one test fixture. Suite 332 passed / 0 failed, the same count as before, since no test was added.

## 2.52.6 — 2026-09-11

**Four always-loaded skills told every session the Rule 22 bypass ledger did not exist, while a live hook was writing it.** They said *"There is no ledger to read any more … retired 2026-08-26 as its only writer."* Measured: nineteen ledger files present in `$TMPDIR` with real content, `bin/pre-bash-write-check.sh` on disk, writing that exact path unconditionally given a session id, and **wired in the plugin's hooks block**. The writer was **replaced**, not retired — the retired guard decided from the command string, the replacement resolves the mutation target and is deliberately record-only. So `/wrapup` and `/handoff` in claude-code and antigravity dropped a real signal and told the reader to judge it by hand instead. The codex port was correct throughout and is unchanged.

The false sentence carried its own removal trigger — *"until a replacement exists"* — and the trigger fired unnoticed for sixteen days. A stated retirement condition with no assertion is a wish, so it now has one: a two-directional check across all six wrapup/handoff skills that the read is instructed and the retired claim stays absent. Either arm alone would be satisfied by deleting the step.

**`kt_ss_mark_inprogress` was unguarded for cross-port drift, and the obvious guard was the wrong unit.** It is absent from the library parity set and has already diverged — identical across claude-code, antigravity and cursor, different on codex. Adding the name to that set would have reddened its fourth arm for a *correct* state, since codex legitimately carries the function, and whole-function byte parity would be red forever because codex differs only in `.gitignore` handling. What is asserted instead is the invariant the demote clauses reason about: the five front-matter keys are matched and the body passes through, across all four carrying ports. If that ever stops holding in a runtime, the corrected clause's stated reason becomes false there while every other check stays green.

**The public-hygiene gate reported an empty commit-message range as checked.** Its range is deliberate and the code says why — once a commit is pushed the remedy is a history rewrite, not something a release gate should force — so the range is unchanged. What was missing is one case of the file's own principle: it already prints "NOT CHECKED" when there is no upstream, under a comment that a silent skip is indistinguishable from a clean result, but said nothing when the range was present and empty. Building after a push leaves it empty, which is exactly what happened on the 2.52.5 release. It now reports the commit count, and this release was built before pushing so the arm covers real commits.

**Mutation found three defects in the two new guards, which is why they are trustworthy now.** One arm grepped a bare key literal that also appears in an insert branch's `print`, so breaking the match branch was invisible to it. Another counted with `grep -c`, which prints 0 and exits 1 on no matches — under `set -e` that aborted the suite, so the arm could not fail, only kill the run, and the neighbouring block's comment documents that exact trap. And the mutation harness itself silently applied nothing on its first pass, producing four "survived" results that were the unmutated tree. All three were fixed and each mutation then reddened its own named arm.

Suites 507 → 509 and 332 → 332, both green.

## 2.52.5 — 2026-09-11

**The demote gate in `/wrapup` and `/handoff` was a conjunction, and v2.48.2 fixed one of its two conjuncts.** Reported from a live near-miss: an operator read Step 6.5's gate during a `/wrapup`, found it said no-demote, demoted anyway on the body test, and reported the discrepancy. Following the gate literally would have destroyed a 61-line unconsumed pickup with an undone `nextAction`.

v2.48.2 widened the entry-type conjunct — from ``an unconsumed `handoff` entry`` to *an unconsumed entry carrying a non-empty prompt block, whatever its `lastEvent`* — and carried `(different or absent sessionId)` forward verbatim. `git log -S` returns exactly one commit for the survivor: the original demote fix. So the clause stated two disagreeing tests two sentences apart, a trigger that vetoed on a matching `sessionId` and an "only if" override saying a marker carrying a real prompt MUST be demoted.

**Why `sessionId` is the wrong field, now stated in the clause instead of left implicit.** It names whoever last *touched* the file, not whoever wrote the *body*: `post-edit-check.sh` stamps the current session's id onto the front-matter while `kt_ss_mark_inprogress` passes the body through, so your own id sitting over another session's prompt is the routine state rather than an edge case. `bin/lib-session-state.sh` had already recorded the same finding for the ledger key — *"the key can hold a value a HOOK wrote rather than the author"* — so this propagates a ruling that already existed one layer down. The library is unchanged; it was right.

`by:` does not rescue it either. That field *is* preserved by `kt_ss_mark_inprogress`, and it is in the canonical session contract — but it is person-granular, and the state above is produced by the same person in a second session. Both front-matter identity fields fail to discriminate, for different reasons. A prompt you wrote yourself and a prompt a hook re-badged as yours are indistinguishable at the gate, so both are demoted. One consequence is stated as chosen behaviour rather than left as a side effect: `/handoff` then `/wrapup` in one session now demotes your own pickup into `## Pending handoffs` instead of erasing it.

**Nothing caught it because a control asserted it.** Assertion `B` in `tests/repros/wrapup-demotes-before-rewrite.sh` *required* the retired phrase, and its failure message argued to restore it — so the suite was green over a self-contradicting clause, 16 passed and 0 failed. It is re-pointed, not deleted: absence of the retired conjunct is asserted with an exact string, and the positive arms key on ``whatever its `sessionId` `` rather than the bare word, because the corrected clause necessarily explains `sessionId` and a bare-word arm would be satisfied by the prose.

**Also closed: a demoted entry's attribution.** `kt_ss_ledger_add` takes the prior `sessionId` from the front-matter, which may be the demoting session's own id, so a correctly-demoted entry was misattributed to whoever demoted it. Both clauses now instruct annotating that in `focus` — never in the sid, which is what `kt_ss_ledger_mark_consumed` and `is_entry_header` key on. Two operators had already hand-written this warning, weeks apart, before it was specified.

**All four ports closed, and parity is now enforced rather than noted.** The census had to be corrected twice: the first figure counted one spelling of the conjunct and missed the ledger clauses, which use the other, so five sites rather than three. And `plugin-openai-codex` was two generations behind, not one — its handoff still keyed on ``an unconsumed `handoff` entry`` and on ``has `lastEvent: handoff` and its `sessionId` differs``, the exact string this suite's own assertion `H2` asserts must be absent. Codex `wrapup` had no demote step at all under a "Full rewrite", i.e. the original data-loss path still live in that runtime, and it ended with *"Unconsumed handoffs survive at full fidelity"* — the sentence assertion `D` guards against because it is true of ledger entries and false of a handoff in the active body.

The per-runtime prose note that was supposed to track this was wrong three times: false as shipped, understated after its first correction, and would have gone false again the moment the ports closed. Its job moves to a new assertion, block `P`, which scopes itself to every port carrying `kt_ss_ledger_add` and fails on any of the three retired spellings. Keying on the demote's presence rather than on section structure matters twice — the six wrapup/handoff files have genuinely distinct layouts, so slicing them by heading would silently examine nothing, and a port is covered automatically the moment it gains a demote, which is how codex `wrapup` entered the set. `plugin-claude-cowork` is correctly outside it: that runtime uses in-memory dedup rather than the ledger.

Ten mutations, every expectation pre-declared and every count matched. The two that carry the weight: reverting handoff's 3f line alone reddens its own assertion and leaves the ledger clause's green, so a partial fix across the two sites is detectable; and dropping a port's demote reddens block `P`'s anti-vacuity arm, so the per-port loop cannot pass having examined nothing. Suites 498 → 507 and 332 → 332, both green.

Two adjacent defects are recorded and deliberately not bundled: `kt_ss_mark_inprogress` is absent from the library port-parity set and has already drifted on one port — harmless today, since all four pass the body through identically, but unguarded; and codex `wrapup` still instructs reading a retired R22-bypass ledger that has no writer, which reports "no bypasses" from an empty file.

## 2.52.4 — 2026-09-10

**Five measured defects in `/index` and `/setup`, and two of them were specified for ports that do not carry the code.**

`/index` Step 8d matched filename stems across project directories to find cross-project promotion candidates. ARIA's own conventions put identically-named files in every project directory, so filename identity is the norm there rather than a signal — the `/setup` spec itself says `projects/{tag}/rules/` "lands `working-rules.md` here". Measured on a 3,030-file corpus the step returned exactly three candidates and all three were false by construction (`retrospect-patterns.md` across 7 projects, `working-rules.md` 6, `prospect-patterns.md` 4); genuine candidates: zero. Six convention names are now excluded from heuristic 1 only — tag overlap and title similarity are untouched, so such a file can still surface when it genuinely shares tags.

Steps 8 and 8b said "all promoted files", so on a log-heavy corpus they computed millions of pairs over files that cannot contribute to the result. Both are now scoped to the authored tiers. The measurement behind it was corrected before shipping: an earlier pass recorded "0 of 2,124 log files carry a `## Related` section" and it is **1 of 2,127**, against 727 of 948 authored. An absolute zero written into a spec is falsifiable, and that one was already false — the note states a dated ratio instead.

Step 8's reverse-link check treated hub asymmetry as a defect. It is not: making a foundational note link back to all eleven of its consumers turns it into a link farm and makes it worse to read. Measured 756 gaps across 367 distinct targets, diffuse, max 11 each, with the top targets exactly the hub notes. Hubs are now exempt above a tunable threshold, default 5, and the spec records that absence of a `## Related` section is the norm — 374 of 912 authored files have none — rather than a finding.

`/setup` Step 7f skipped its rules pointer only when `CLAUDE.md` carried an `## ARIA Rules` heading. Measured on a real workspace: no heading, but the file already pointed at both rules files three times. The literal check passed and the step would have appended the exact duplicate it exists to prevent. The skip now fires on pointer **or** heading.

Step 7d called its `/audit share` offer "the cold-start sweep" while firing whenever `projects_shared_knowledge` was non-empty. It now probes the `_project-knowledge/` folders first and offers only when they are empty; when populated it states what exists in one line. Measured 33 files across 5 populated locations — the offer was noise on every re-run. That figure was also corrected: an earlier count said 32 across 4 and had missed the workspace-repo-level folder.

**Two items were specified for ports whose anchor does not exist, and the gate caught both before anything was written.** The hub fix was specified for all four ports including cowork, reasoned from hub asymmetry being a property of knowledge rather than of logs — sound, but cowork's index skill has zero hits for the reverse-link clause against a canonical control of one, and its Step 8 is a documented lighter variant. The Step 7f fix was specified for three ports; `plugin-openai-codex` has no Step 7f at all. Both absences are recorded rather than patched, because adding either would be new functionality. This is the inverse of the census error 2.52.2 documented — there a `plugin-*/bin/` glob under-reached, here a design argument over-reached; the shared cause is a port scope asserted without counting the anchor.

One further item was assessed and dropped: Step 8b's entity detection returns filenames and language keywords, but its genuine survivors are already covered by language tags, so its ceiling is low even repaired.

## 2.52.3 — 2026-09-10

**The provenance fix reaches the remaining ports, and gate D learns to read commit messages.**

`plugin-antigravity`, `plugin-openai-codex` and `plugin-cursor-template` carried 2.52.2's defect verbatim — the `sle`/`sat`/`sbr`/`shc`/`ssid` flags set and never tested, so a stacked `SESSION.md` frontmatter block lost every entry but the first. All three now test them. Verified per port against the same fixture, using each port's own library: 7 of 7 history values destroyed before, 0 after, current `sessionId` stamped exactly once, and single-entry output byte-identical to the previous build so the ordinary path is untouched.

Two scoping errors in 2.52.2's note are corrected above. Cowork never had this code; cursor did, and was invisible because its library lives under `scripts/aria/` rather than `bin/`. A census is bounded by the path shape it globs — which is the same lesson that produced the fix itself.

**Gate D now scans unpushed commit messages, not only shipped files.** It cleared 2.52.2's release while that release's own commit body named a private project; the leak surfaced only because someone read `git log` by hand. A message is public the moment the branch is pushed, so the file scan alone was the wrong unit.

The check lives inside `check-public-hygiene.sh` rather than as a second gate in `release.sh`, because a copy of the term list in a second place is a copy that drifts — and the file's own header says so. Its findings feed the verdict derivation, which that header also demands: two earlier classes printed without being counted, and the fatal gate reported leaks while exiting 0.

Scoped to `@{upstream}..HEAD` deliberately. Once a commit is published the remedy is a history rewrite, which is not a decision a release gate should force; the range also means a commit that legitimately discusses this gate stops being reported once pushed. **No upstream means NOT CHECKED, and that is printed** — on stderr and in the clean summary — because a skip that prints nothing cannot be told from a clean result.

Verified four ways in an isolated repo with a real upstream: clean repo exits 0 and names the range; a private name in a commit message with clean tracked files exits 1 and names the finding (tracked-file occurrences measured at 0, so it fired on the message); no upstream states the bound and still exits 0. Unchanged: the exit-2 self-test path, which this change does not touch.

⚠ Still open: only `release.sh` invokes gate D. The port release scripts do not, so a private identifier could still ship in a port artifact.

Also in this release, from a parallel session: `/index` Step 4's ephemeral filter was scoped to stamp shapes rather than to per-run vocabulary (`a54232c`, all three ports).

## 2.52.2 — 2026-09-10

**`kt_ss_mark_inprogress` was destroying handoff provenance, and the guard that would have stopped it was already written — just never tested.** The awk that refreshes `SESSION.md`'s first frontmatter block sets `sle`/`sat`/`sbr`/`shc`/`ssid` on each match and then never reads them, so every matching line in the block was rewritten rather than only the first. A block carrying stacked entries had all of them collapsed onto the current session, silently, on the session's first edit.

Stacked blocks are not hypothetical or hand-made: a `SESSION.md` unioned across a branch merge produces them. Measured on a real repo at `5dc18dd` and `0745626` — `at`, `branch`, `headCommit` and `sessionId` each ×3 — and the shape survived into ordinary non-merge commits afterwards, so the exposure window lasts until the next handoff happens to write a single-valued block. One sampled commit shows `sessionId×2` against `branch×3`, which is a partially-collapsed state: this had already fired at least once before anyone noticed.

Reproduced against a fixture before fixing: 11 of 11 provenance values destroyed. Note the arm that misleads — outside a git repo `branch` and `headCommit` come back empty and hit the `else print` path, so they survive and the damage looks half as bad. The git-repo arm is the real one.

The fix is to test the flags the code already sets. Entry 1 is the current-state slot and is still refreshed; entries 2..N are history and are now preserved verbatim. Verified two-sided: stacked input loses nothing and stamps the current `sessionId` exactly once, and single-entry output is byte-identical to the previous release, so the ordinary path is untouched.

Blast radius was always bounded to the first frontmatter block — `### ` ledger entries below the fence were never affected. Claude Code port only; the other ports carry the same shape and are unfixed.

> **Corrected 2026-09-10 (in 2.52.3):** "the other ports" was wrong in both directions. `plugin-claude-cowork` does **not** carry this code — it has no `lib-session-state.sh` at all (0 occurrences of `kt_ss_mark_inprogress`, against a control of 4 in antigravity). And `plugin-cursor-template` **does** carry it, at `scripts/aria/lib-session-state.sh` — a path a `plugin-*/bin/` census structurally could not see. The real set was antigravity, codex and cursor; all three are fixed in 2.52.3.

## 2.52.1 — 2026-09-10

**`kt_ss_ledger_prune` was destroying section headings, and the instruction that produced the damage told callers it was safe.** Both are fixed, and both turned out to be wider than the first reading.

An unterminated *consumed* ledger entry had no boundary except the terminator it was missing, so `drop` stayed set until the next well-formed entry header — taking any `## ` section heading in between, and everything under it. Measured on a fixture: 16 lines to 9. This is the class that deleted two unconsumed handoffs from a real `SESSION.md` on 2026-09-04.

Three simpler fixes were prototyped and all three are falsified. The old unconditional `/^## /` reset leaks (the function docstring already recorded that). An unconditional `if (drop) next` swallows a live handoff — `M9c` exists to fail exactly that form. Closing the pass-1 span at any column-0 heading is fence-blind: a `## ` inside a fenced prompt then marks a terminated entry as unterminated. What ships instead discriminates per entry — pass 1 records which entries actually *have* a terminator, and the recovery branch is scoped to the ones that do not, so a block with a declared end keeps declared boundaries.

**The instruction, and why wording was the right fix.** `/handoff` 3f said: *"Block boundaries are declared by an explicit terminator, so a stored prompt may safely contain column-0 `## ` lines and nested fences."* True of the shell helpers, false of every heading-scoped reader — the SESSION STATE directive and `tools/check-session-ledger.py` both read by heading, and to those a `## ` line ends the ledger section. A caller acted on it: one demoted entry carried all three of `## Where we left off`, `## Next session pickup` and `## Next session prompt`, which is the signature of passing the prior session's whole body rather than its prompt. 75 downstream entries fell outside the ledger.

The structural alternative — have `kt_ss_ledger_add` fence the prompt when it is not already fenced — is **falsified on the measured payload**: the broken body contains an unfenced heading *and* a fenced opener further down, so it already contains a fence and the conditional skips it. A variable-length-fence version would work, but the detector tracks fences with a naive toggle and lives in another repo, so shipping half of it would make the detector newly wrong. The instruction now names the fragment to pass, and says which reader the terminator boundary holds for.

**Ports.** The prune fix reached three ports, and porting it surfaced that `plugin-cursor-template` was *two* fixes behind — it had no `is_entry_header()` at all, so it also missed the 2026-08-27 D4 fix and nothing reported it. The parity arm covered `kt_ss_ledger_add` alone. It is now a function **list**, so a shared function added without joining that list is the only way to re-open the silence. `plugin-openai-codex` carries no prune and is correctly out of the set.

**Release hygiene.** All four release scripts stage with `rsync -a` from the working tree and excluded only their own known junk, so a stray `*.bak` shipped into the zip past a verification that greps for `.DS_Store`. Not hypothetical — every port had one on disk. Gitignoring them does nothing, because rsync does not consult git. Excludes plus a second verification pass are added to all four.

Suite 38 suites / 498 assertions, bare exit 0.

⚠ **Known, not fixed in this release.** `plugin-openai-codex` ships 2 of the 7 `kt_ss_*` functions and has no ledger at all, while its handoff skill instructs calling `kt_ss_ledger_add` and `kt_ss_ledger_prune` — so on that port the demote cannot run and the rewrite that follows destroys a prior pickup. It is consistent with the recorded six-version port lag (all four non-canonical ports read `synced to 2.46.4 → canonical 2.52.0`, `sla=undeclared`) rather than a one-off, and it needs a port arc rather than a patch. `post-edit-check.sh` also still stamps `sessionId` over another session's prompt without demoting first.

## 2.52.0 — 2026-09-05

**The always-on user-rule digest no longer severs a claim — and the 240-byte window turns out to be a contract, not a setting.** 15 of 25 rules in a real corpus rendered with their operative text cut to an ellipsis. A severed qualifier can invert a rule: a lead reading *never X unless Y*, cut before *unless*, instructs the opposite of the rule.

The obvious fix was to raise the window until the corpus fits. This release does not, and the reason is narrower than it first appeared. `/audit rules` Step 7 tells an author to verify a new lead fits the budget and `bin/check-rule-lead-bytes.sh` checks it at promotion, so the two numbers are paired and must move together; and the pairing is measurably shaping authoring — the seven newest rules all land between 209 and 234 bytes against a 240 budget. ⚠ **What it is not: an independently-ruled budget.** The gate holds 240 because the generator does (its own wording is descriptive), and it exists to fix a chars-vs-bytes unit error. So widening the window remains available as a coordinated two-constant change, and a test now asserts that relationship rather than the literal. What this release fixes is the *rendering*, which was severing claims at any window.

**A lead now renders in one of four ways, none of which severs a claim** (`bin/lib-user-rules.sh`):

- fits the window → the full lead
- over, with a `. ` boundary inside the window → cut there, so the line ends on a whole sentence
- over, with no boundary → **carried whole**, because a few extra bytes are cheaper than an inverted rule
- over, no boundary, and past an absolute ceiling → the title alone, so one malformed rule cannot emit without bound

Measured on a 25-rule corpus: 10 / 7 / 8 / 0, **zero ellipses**, +710 B. The mid-word backoff is gone — nothing truncates mid-lead any more, so the problem it solved stopped existing.

**Also fixed: a multi-line lead silently lost everything after its first line.** The capture guard was `para == ""`, so only the first line survived and the remainder was discarded with no ellipsis and no signal — worse than truncation, which at least marks itself. `check-rule-lead-bytes.sh` joins the whole paragraph, so the gate and the generator had been measuring different quantities; they now agree by construction. Latent, not live: no rule in the measured corpus was multi-line, which is the only reason they had agreed, and the fix is byte-identical on that corpus.

**And the generator now runs its awk under `LC_ALL=C`, matching its own gate.** Without it the unit of `length()` is awk-and-locale dependent — BSD awk counts bytes, gawk under a UTF-8 locale counts characters — so the two would have silently disagreed about what "240" means anywhere off macOS.

⛔ **And the fix would have reached nobody, which a failing acceptance check is what caught.** The hook regenerated the installed digest only when the *source* was newer than the output — a test blind to the **generator** changing. So this release's rendering change produced a **byte-identical file** through it, and every existing user would have kept their old severed digest until they happened to edit `user-rules.md`. Adding the generator to that timestamp test does not repair it either: the plugin ships as a **zip**, and unzip preserves stored mtimes, so a freshly-installed generator is routinely *older* than the user's existing rendering. The guard now compares **content**, which is what the sibling arm eight lines above it already did and for the reason its own comment gives — *"exact, self-healing across plugin upgrades, and no version marker to keep in sync."* Rendering to a temp and moving it also makes the write **atomic**, where the old in-place redirect truncated the live always-on file and could leave it partial. Cost measured at 12 ms per session start against the hook's 10 s timeout. Mutation-proven both directions: the content guard heals a corrupted rendering, the timestamp gate leaves it corrupted.

**And the gate and the generator now share ONE definition of a rule's lead — they did not.** Reported by KW Low: `bin/check-rule-lead-bytes.sh` appeared to measure 24 bytes for every rule. The symptom reproduced exactly; the cause was not the one reported, and the difference changes the fix. The script extracts the first non-empty paragraph correctly — on a 27-rule corpus it reads real leads from 53 to 565 bytes. What it lacked was any concept of a **metadata paragraph**. The generator had exactly one (`**Origin:`); the gate had none.

So on an `**Origin:`-first rule — the shape `/audit rules` Step 7.1 tells every author to write — the generator rendered the lead while the gate measured the provenance block. Measured: 71 bytes against 62, no error on either side. And a rule leading with any other marker (`**Last updated:`) had that marker rendered as its entire always-on body, with the gate reporting `OK`.

Both files now carry the **same** marker set — `Origin`, `Last updated`, `Status`, `Superseded` — skipped when they lead, ending the lead when they follow. Two new gate outcomes: `NOLEAD U<n>` (non-zero exit) when a rule has no operative paragraph at all, and a non-fatal `UNKNOWNLABEL U<n>` when a lead opens with an unrecognised bold label. ⛔ `Why` and `How to apply` are **deliberately absent and must never be added** — they are body structure per Step 7.1, so skipping them would discard real rule content; an unlisted label is reported rather than guessed.

⛔ **A metadata-only rule was rendering a dangling separator, and branch (iv) never covered it.** `flush()` computed `length(p)` on an empty lead = 0, which satisfies `length(p) <= window`, so **branch (i)** fired and emitted `- **U1 — Title** — ` with nothing after it. Branch (iv)'s guard is `length(p) > ceiling` and an empty lead is the smallest possible value, so it was unreachable. Present at HEAD before this release, since `**Origin:` was already skipped. Now an explicit first branch renders title-only, with no separator.

**The class-close is a test, not a shared implementation.** A single shared awk program was considered and rejected: the gate must stay standalone-runnable by path (Step 7.2 invokes it directly), and a `-f` dependency is the coupling class that once shipped `session-start-rules.sh` without its own library — the hook exited 1 emitting zero bytes. Instead `[UD13]` asserts the two sides select the **same paragraph**, compared against **each other** rather than against literals; `[UD19b]` asserts the two marker sets are identical. Suite 315 → 331 assertions. Seven mutations, each RED for its **named** control and each restored from a byte backup verified with `cmp`.

⚑ **One of those seven came back GREEN first time, and it was the mutation that was wrong, not the guard.** Adding `Why` to the skip set changed nothing observable because no fixture led with `Why` — an unfaithful mutation reads exactly like a working guard. A `Why`-led fixture was added and the mutation then failed two independent controls. Byte-identity on the real corpus is reported **with** a positive control (`OK U1 67 bytes` → `NOLEAD U1` on a metadata fixture), because an unchanged diff alone is equally consistent with a change that does nothing.

`KT_USER_RULES_MAX` moves 20,000 → 21,000. The old value could not fire: the digest was 8,097 B and the channel's remaining room was 2,577 B, so the channel truncated its own tail long before the valve tripped — the graceful degradation was present, correct, and unreachable. The new value is stated as a relationship (the user's digest may not exceed what the plugin's own rules digest takes) rather than derived from channel capacity, which the always-on delivery design forbids: that threshold is per-tool and remotely mutable, so no payload may be sized against it.

New suite `tests/test-user-rules-digest.sh`, 20 assertions, auto-discovered. Five mutations, each killed by its **named** control and each restored from a byte backup verified with `cmp`: reverting the paragraph accumulation, deleting the sentence branch, deleting the carry-whole branch, removing the ceiling, and raising the window. The window guard asserts the **relationship** to the gate's default rather than the literal — a literal pin would guard spelling and go red on a correct coordinated change to both.

Gate A: plugin 313/0 and the hook-repro suite, both bare exit 0. Gate B unchanged (no frontmatter touched). Gate D clean, positive-controlled. **Minor bump on precedent, not mechanics:** v2.48.0 made this same class of change — the U-rule block went from a bare title index to a digest — and took a minor; v2.42.0 states the rule, a new always-on injection being a new user-inheritable surface. Counter-argument recorded rather than hidden: these are defect fixes, so a patch was arguable. **Ports:** `lib-user-rules.sh` exists in `plugin-claude-code` only — the antigravity build carries an explicit skip arm for it — so there is no port drift to reconcile.

## 2.51.0 — 2026-08-28

**Runtime gates self-correct instead of asking. Bare `/skillname` belongs to Code.**

⚠ **Behaviour change:** invoking a skill from the wrong runtime no longer stops to ask. The gate
announces the mismatch in one line and runs the correct variant with your original arguments.
**The `n` branch — "run the mismatched variant anyway" — is gone**, deliberately: the Cowork
variant inside Claude Code is *strictly worse*, since it skips the memory and plans paths precisely
because it assumes no shell. There is nothing legitimate to preserve.

**The detection was never the problem.** Bash-availability already identified the right variant
without user input; the gate then stopped to ask anyway — its own text conceded the point, reading
*"This is the default-yes path — auto-redirect is the helpful action."* Now it just does it.

**Bare forms belong to Code (ADR-094 §Part 1), and that is enforced by description content**, not
by any harness rule: Code descriptions carry the bare triggers, Cowork descriptions carry only
`/aria-cowork:<x>`. Measured, 22 of 24 already complied. One did not — `cowork/interview`
advertised bare `'/interview'` against a colliding Code skill, and now advertises the namespaced
form with the marker its siblings carry. `aria-setup` and `daily-audit` lack the marker and are
**correct**: their names are deliberately distinct, so no bare collision exists.

**The two halves compose into a self-correcting system**, which is why they shipped together: bare
`/x` → Code → redirects to Cowork if the runtime is Cowork; `/aria-cowork:x` → Cowork → redirects
to Code if the runtime is Code. Neither entry point can strand you, and neither change alone
achieves that.

⛔ **Seven Code gates are deliberately excluded** — `audit`, `audit-rules`, `audit-style`,
`audit-usage`, `auto`, `recap`, `roadmap`. No Cowork counterpart exists, and **a redirect gate is
only honest when a redirect target exists**; they keep a capability-precondition shape. This is the
v2.49.0 lesson, and `[RG2]` now guards it so it cannot decay.

⛔⛔ **The inverse defect, found while sweeping: three Code gates claimed a counterpart was missing
that exists.** `foundational-review`, `interview` and `readiness-audit` each asserted *"No Cowork
variant ships yet"* while Cowork ships **all three** — so a Cowork user invoking `/readiness-audit`
was offered a *degraded Code run* instead of the Cowork-native variant that was sitting right
there. Corrected on all three and guarded by `[RG4]`.

**First test coverage these gates have ever had.** Zero tests touched any of the 57 runtime gates
before this release — measured, not assumed. `tests/test-runtime-gates.sh` derives the in-scope set
from **counterpart existence** rather than a hardcoded list (a hardcoded list rots the next time a
skill is ported), and all four assertion families are mutation-verified: each mutation reds its
named control and restores byte-identical.

**Gates:** plugin suite **293 passed / 0 failed** (was 286), hook-repro **38 suites / 484
assertions**, both bare exit 0; Gate B unchanged at 19,519 of 19,968. ADR-094 amended in place —
§Part 1 stands, §Part 2's question and §Part 3's auto-mode exception are superseded. Design record:
`docs/superpowers/specs/2026-08-28-runtime-gate-auto-redirect-design.md`; plan gated
PROCEED-WITH-CHANGES before any code.

## 2.50.0 — 2026-08-27

**`/audit share` becomes a verb; `/audit all` is removed.**

⚠ **Breaking:** `/audit all` no longer exists. It degrades to the unknown-verb branch, which
lists the valid verbs — an explicit message, not a silent failure or a wrong action. Note that
v2.49.0's release notes, published earlier the same day, named `all` as a valid verb.

**`/audit share`.** `audit-share` was the one member of the family unreachable by the family's
own canonical form. W2 (v2.49.0) made `/audit <verb>` the advertised way in and demoted the
hyphen forms to unadvertised compat — which left `/audit share` hitting *"'share' is not a valid
/audit sub-command"*, an error implying a working skill does not exist. It is now the sixth verb,
with a delegation target, a menu entry and a demoted one-line description like its four siblings.
⛔ The exclusion was never a decision: the W2 spec and plan do not mention `audit-share`, and
`git log -S` shows the dispatcher has never named it. Inheritance, not intent.

**`all` is removed.** Six sub-audits is past the point where "run them all in sequence, each to
completion" is a sensible default — and **four of the six are opt-in by design**, explicitly
excluded from cadence, so a run-everything was firing them against their own stated posture.
Share makes that sharper still: it writes into a team-shared and possibly public repo, which is
the wrong thing for a blind sequence to reach. Removing `all` dissolved that objection rather
than forcing an exception into it.

**Sibling-surface sync — 16 sites across 5 files**, not the one the plan first named. Found by
running the ratchet's own regex as a census, the instrument that polices this afterwards. Seven
were in `/setup`, which **invokes** the skill inline as the post-setup cold-start sweep — a
behavioural surface, not documentation. Two more sit inside the README template this skill writes
into teammates' repos.

**A guard that could not fail.** `[AR11]` claimed to assert *"all runs five sub-audits"* via
`grep -c 'five sub-audits'` — satisfied by an unrelated intro sentence, so it stayed **green
through the deletion of the entire `/audit all` section**. It now asserts the canonical verb list
where it is enumerated for the user, delegation per verb (named individually, so a missing one
identifies itself), and `all`'s absence. The MC2 hyphen ratchet gained `share`; without that the
newly-canonical form would have shipped with no ratchet at all.

**Gates:** plugin suite **286 passed / 0 failed** (was 280), hook-repro **38 suites / 484
assertions**, both bare exit 0. Gate B **19,519 of 19,968** — headroom grew 315 B → **449 B**, the
demotion paying for itself. Ratchet mutation-verified: a planted `/audit-share` command form reds
`[AR14]` specifically, then restores byte-identical. Design record:
`docs/superpowers/plans/2026-08-27-audit-share-verb-and-all-removal-plan.md` (gated —
PROCEED-WITH-CHANGES; the gate falsified the plan's own sibling-surface step before any code).

## 2.49.0 — 2026-08-27

**New `/audit rules` sub-audit + the audit family commits to its space forms.**

*Pre-release retrospective fixes (same day):* the leftover-parenthetical cleanup had fixed the
knowledge nudges and missed the identical config twins (`guard-scoped-to-the-wrong-unit`, on the
fix itself); and the dispatcher rewrite had re-shipped inherited false claims — `/aria-cowork:audit`
named as the Cowork variant when cowork has no dispatcher, and `audit-style`'s gate offering the
nonexistent `/aria-cowork:audit-style` (a `y` reply would have failed). All closed as a class:
config nudges fixed, the dispatcher's canonical line states reality, `audit-style` and
`audit-usage` gates are now honest Bash capability preconditions. A full-file rewrite owns every
claim in it, inherited ones included.

**W1 — `/audit rules`** mines the user's distilled knowledge corpus (memory feedback rows and their
indexes, the rules backlog incl. `/audit style`'s staged output — never transcripts) for recurring
corrections that deserve promotion to numbered standing rules. Clusters by theme, verifies every
quote at its source file (an index row's slug is never evidence), classifies TRANSCRIPTION vs
DERIVED per Rule 23's one-step test, ranks on a ≥2-distinct-sessions recurrence bar with a visible
watch list, and **writes a rule only on an explicit approval naming the candidates** — the default
disposition stages to the rules backlog. Promotion mechanics include a new
`bin/check-rule-lead-bytes.sh` (the always-on digest truncates rule leads at 240 **bytes**, so a
chars check passes leads that truncate mid-claim — measured), digest regeneration through
`session-start-rules.sh` only, and cue-preserving collapse of superseded index rows. Opt-in, never
cadence-fired. Dogfood-validated live against a fixture corpus (clustering, the recurrence bar,
dedupe-with-citation, and the contradicting-index-row gate all exercised).

**W2 — audit verb migration.** The `/audit <verb>` space forms are now the canonical, advertised
invocations for the whole family; the hyphenated direct forms (`/audit-knowledge`, `/audit-config`,
`/audit-style`, `/audit-usage`, `/audit-rules`) survive only as unadvertised compatibility aliases
(the legacy-`linear`-spellings posture — the sub-skill files remain the dispatcher's delegation
targets). The dispatcher gains **argument passthrough** (`/audit style recent`,
`/audit rules promote R1 R3`) — args are legal only after a recognized verb, so the unknown-verb
branch is unweakened. 111 prose occurrences migrated across 34 files under a reviewed, path-safe
sweep (archived tombstones untouched); the four sub-skill descriptions demoted to one-line internal
form with their trigger vocabularies absorbed into `/audit`'s description; the SessionStart cadence
nudges name the space forms; a permanent test ratchet keeps unadvertised hyphen forms at zero.
Also fixed in passing: `/help` had never gained a `/audit usage` command-table row (v2.41.0 gap).

**Gate B (skill-discovery budget):** 19,622 B before → **19,653 of 19,968 after** — the four
demotions (~1,150 B freed) funded both the absorbed umbrella description and the new skill's
451 B; no budget raise needed. Tests 280 passed / 0 failed (new `tests/test-audit-rules.sh`:
byte-helper arms incl. the bytes-not-chars discriminator, dispatcher/skill text invariants, the
zero-hyphen ratchet with an archived-copies positive control; three mutations each caught by their
named assertion). Design records: `docs/superpowers/specs/2026-08-27-audit-rules-sub-audit-design.md`,
`docs/superpowers/specs/2026-08-27-audit-verb-migration-design.md`,
`docs/superpowers/plans/2026-08-27-audit-rules-and-verb-migration-plan.md` (all gated).
Ports: antigravity/cursor inherit at their next build-script run; codex hand-sync; cowork keeps its
hyphen forms (no dispatcher there — settled cap won't-fix).

## 2.48.2 — 2026-08-27

**SESSION.md ledger integrity — a demote gate resting on a false premise, and matchers that could only see the format they wrote.**

Four defects, all reproduced before being fixed. Two came from a reviewer's reports; two were found while validating those.

**D1 — the demote gate destroyed live pickups.** `/wrapup` and `/handoff` both carved out an exception: *never demote a `lastEvent: in-progress` marker, because it carries no prompt.* The premise is false. `kt_ss_mark_inprogress` rewrites only front-matter keys and passes the body through with a bare `{ print }`, so such a marker routinely carries the previous session's entire `## Next session prompt` — and `post-edit-check.sh` creates that state automatically whenever a second session edits in a project holding a handoff. The consequence was not stale state; it was **overwriting a live handoff**.

The rule is now *demote when the prompt block is non-empty*, skipping only the fresh marker whose body is `(session in progress)` — the one state that would store an empty entry. **Four edit sites, not one:** the positive gate keyed on `handoff` in three places, so an `in-progress` entry never reached the demote path at all and editing the clause alone was a measured no-op.

**D2 — the matchers accepted only the exact format `kt_ss_ledger_add` writes.** A backticked sid, a trailing ` · title`, or a bold `**unconsumed**` left the file byte-unchanged: both helpers returned 0 and changed nothing, so the fail-safe contract hid the class. Self-perpetuating, because the failed automatic mark forces a manual one in exactly the format that breaks it. Fixed with **three** interlocking edits — a looser header match, a word-bounded status test, and (the one that matters) **a write that replaces the WORD rather than an end-of-line-anchored phrase**. With the first two applied and not the third, decorated headers *matched* and were never *rewritten* — the same silent no-op relocated one layer in, now reading as "handled".

Word-bounding is what keeps the inverse safe: a naive `/consumed/` also matches `unconsumed`, which would make prune **delete live handoffs**.

**D4 — a stored prompt containing a column-0 `### ` line hijacked the block boundary.** `kt_ss_ledger_prune` reset its drop state on any `^### `, so a consumed block whose prompt held such a heading leaked its tail. The same failure the function's own comment says it fixed for `## `.

⛔ **The obvious fix for D4 is worse than the bug, and this was measured rather than reasoned.** Removing that reset unconditionally closes the leak *and* swallows a live handoff whenever a consumed block lacks a terminator, because the reset is the only recovery path in that case — one fixture was reduced to its bare heading. It also passes a leak-only fixture, so a suite covering just the original bug certifies it. What ships instead is a **discriminated** boundary: a `^### ` line ends an open block only if it is a real entry header, defined as carrying at least two `" · "` separators. That threshold is measured across every `SESSION.md` on one machine — 25 of 25 real entry headers carry three or more, 3 of 3 prose headings carry none. A token-shape test was tried first and failed on 2 of 25, both hand-written headers with a parenthetical after the sid.

**D3 — a status verb outside `{unconsumed, consumed}` was permanently stuck.** One live entry read `⛔ RETIRED`, matched by neither helper and closed by neither D2's fix nor prune. Ruled: a closed set at the writer, plus a one-off hand fix of that entry. ⛔ Deliberately **not** implemented as a rejection branch — both writers embed their status literal and take no status parameter, so a validating branch would be unreachable code. The invariant is asserted behaviourally instead, on the file the writers emit, with a control proving the check can see a violation.

**Validation:** 11 mutations, each caught by one named control, each proven to have created its condition on disk, every file restored byte-identical. `session-state.sh` 44 → 55 assertions; `wrapup-demotes-before-rewrite.sh` 9 → 14. Full suite 38 suites, 0 failed, bare exit 0.

⚑ **A pre-existing assertion could not fail for the right reason.** `wrapup-demotes-before-rewrite.sh` tested that Step 6.5 contained the string `in-progress` — which both the false rule and any correction contain, so it passed either way; and had the corrected wording dropped the hyphenated form, it would have *failed* while its own message asserted the false premise. It now asserts the retired rationale's exact wording is **absent** and the non-empty-prompt condition is **present**, on both skills. Three of the four D1 edit sites had no assertion at all before this release.

**Ports:** antigravity rebuilt (library byte-identical to canonical; both skills carry the fix). `build.sh` now **skips** `pre-bash-write-check.sh` — copying it shipped a dead file, unregistered in that port's `hooks.json` and unable to work anyway because the loop copies only `*.sh` and the wrapper shells out to a `.py` resolver. codex and cursor stay tracked-drift and still carry the D1 clause.

## 2.48.1 — 2026-08-27

**Restored — `pre-bash-write-check.sh`, with the method replaced rather than tuned.**

v2.48.0 removed this guard and affirmed its purpose in the same breath: *"The intent was sound; the method decided from the command string instead of resolving the mutation target."* It also recorded why the fix was not attempted — resolving the real target needs a shell-command parser handling redirections, quoting, compound statements and heredocs. That parser now exists, is measured, and is what ships here.

The guard warns when a shell command mutates a file in place, because that routes around the Edit/Write tools and therefore around the Rule 22 pre-edit gate — the change lands with no scope assessment recorded.

**Both of the retired guard's failure directions close with one mechanism**, because both came from the same root:

- **False negative.** The old exemption fired when the command *string mentioned* a temp path, so `cp f /tmp/bak && sed -i '' s/a/b/ f` was silent — backup-then-mutate, the careful pattern, disarmed the check. The exemption now applies to the **resolved target**, so it fires.
- **False positive.** The old idiom match was unanchored, so a `git commit` whose *message* quoted `sed -i` was flagged. Heredoc bodies are stripped before tokenizing and a quoted argument is a single token, so neither form matches.

**Warn-only, and it can never deny.** It exits 0 unconditionally and speaks through `additionalContext`. A blocking design for this same idea was measured to produce three distinct false-positive classes, one of which denied *valid* `[Rule 22]` markers. Warn-only removes all three by construction: no ledger of prior calls, so no cross-session attribution; no transcript parsing, so no marker verdict to get wrong; no denial to be wrong about. Escalating to deny would need a fresh measurement, exactly as the retired guard's own header said.

**Scope is unchanged from the retired guard, deliberately** — in-place mutation only, which was measured across 25,508 real Bash calls at a 0.674% fire rate. `>` creation stays out of scope: widening it would raise the fire rate far above that baseline and turn a guard that fires 1-in-148 into noise. Expect it to fire somewhat *more* than 0.674% now, because that figure could not count what the old exemption was blind to.

⛔ **One thing is narrower than the original: `Path.write_text()` is dropped.** Its target lives inside Python source text, which a shell lexer cannot reach, so keeping it would mean matching the raw command string — precisely the method this release replaces. That loses a measured real lapse; it returns when a resolver can parse Python source. Stated rather than quietly omitted.

Also: a resolved target is reported only if it **exists on disk**. In-place mutation presupposes existence, so this is a definition rather than a heuristic — and it keeps a sed *script* like `s/a/b/` from being named as a mutated file in a message a human reads.

**Tests.** New `tests/repros/bash-write-target-resolution.sh` — 13 controls in which AC1 and AC2 *are* the two historical defects stated executably. Every control mutation-verified; two mutations initially **survived**, revealing that AC2 and AC5 were passing via the existence rule rather than via heredoc stripping and the scope rule, and both fixtures were strengthened until each rule is isolated. `lapse-guards.sh` C1 previously pinned the retirement and correctly went red on restoration; it now pins the restoration plus the invariant that survives it — **the archived copy must never become the registered one**.

⚠ **Residual: the Cursor port still ships a live, registered copy of the old method** (`plugin-cursor-template/scripts/aria/pre-bash-write-check.sh`). Censused: it is the only other copy, and `plugin-antigravity` / `plugin-openai-codex` carry none. Not fixed here — each port needs its own verification.

## 2.48.0 — 2026-08-26

**Added — the working rules, the standing directives and the user's own rules are delivered through instruction files, and they reach subagents.**

Measured before this release, in every session since install: **2 of 38 working rules arrived, 0 of 8 standing directives, 0 of the user's own rules, and subagents received nothing at all.** The rules were generated correctly and then discarded, because `additionalContext` on a hook is delivered as roughly the first 2,000 characters plus a file path. The digest led the payload, so a reader received Rule 1, half of Rule 2, and a pointer to a file nobody opened.

Delivery moves to `~/.claude/rules/`, which is delivered in full and additionally reaches **subagents** — the hook channel does not, so every delegated agent previously ran with zero ARIA rules.

- `~/.claude/rules/aria-rules.md` — 38 working rules plus every standing directive, each variant present, gates written as conditionals the model evaluates, with an explicit default for "no configuration reached you".
- `~/.claude/rules/aria-user-rules.md` — the user's own U-rules as a **digest** (title plus a one-line summary), not a bare title index. Previously the plugin's rules arrived ready to apply while the user's arrived as headlines they would have to go and read; that asymmetry was an artifact of how each was built, not a decision.
- The `SessionStart` hook now emits only the **resolved configuration values** a static file cannot know. A truncated emission therefore costs "which posture is selected" and nothing else — the design is degradation-tolerant rather than sized against a cap that is per-tool and can change with no client release.
- `/setup` gains Step 7ea, which installs both files by invoking the hook's own ensure function rather than re-implementing the copy. Its precondition tests hook **registration**, not file presence, so it correctly skips in runtimes that carry the script unwired.
- `post-compact` emits a pointer at the installed files instead of re-sending the digest. It was `cat`ing ~20 KB into the same capped channel — the same defect in a second place, and it got worse when the digest absorbed the directives.

**Removed — `pre-bash-write-check.sh`, a guard that was provably wrong in both directions.**

It warned when a shell command mutated a file in place, bypassing the Rule 22 gate. The intent was sound; the method decided from the **command string** instead of resolving the mutation **target**. It exempted any command whose text merely *mentioned* a temp path, so backup-then-mutate — the careful pattern — was silent; and its idiom match was unanchored, so a commit whose *message* quoted `sed -i` was flagged as an in-place mutation. Archived with the mechanism recorded rather than deleted.

**Fixed — `post-push-retrospect-check.sh` missed every `git -C <dir> push`.**

Its gate was `case "$COMMAND" in *"git push"*)`, so a scripted push produced no retrospect offer at all. This is the identical defect v2.46.1 fixed in `pre-commit-preflight-check.sh`; the fix existed forty lines away and had not been applied to its sibling.

**Fixed — the antigravity port's bundled rules file was a stale fork.**

It hardcoded "ARIA enforces 34 working rules" and covered 34 while the source had 38 — the exact defect the canonical drift gate exists to catch, in the port the gate's own comment names as the bug's origin and never covered. Closed by removing the fork rather than correcting it: `build.sh` now regenerates `rules/` from canonical. The port also stopped shipping two scripts it registers nowhere.

**Note on versioning.** There is no 2.46.5 or 2.47.0 entry. Both were built and installed locally but never pushed, tagged or released, so nothing depends on either; this entry is written self-contained and covers the whole window. Reconstructing retrospective entries is left as a deliberate decision rather than done silently — the same call made at v2.45.1.

**2.46.5** carried one body-only change to `/auto`, folded in here rather than given its own entry: the D7 judgment-ledger instruction now **pins a required frontmatter block** (`type`, `date`, `arc`, `status`, `tags`). It previously pinned the ledger's path and no schema at all, so the block was session-authored — 19 of 71 ledgers carried frontmatter, and those 19 used 23 distinct keys agreeing on none beyond four. `status` is the field that makes the corpus queryable: *which arcs still have judgments waiting on a ruling*, previously answerable only by reading prose. `tags` are required because a ledger is a knowledge artifact and belongs in the tag index beside `/prospect` and `/retrospect` logs. The tag shape — family, then artifact-kind, then project, then topics — was derived from a census rather than from one file: `auto` leads 13 of 16 tagged ledgers, while `judgment-ledger` and the older `judgments` split 8/7. An earlier draft pinned a different set and called it "the convention the corpus already uses"; that was measured false, and the caveat against deriving a convention from a single ledger now ships in the instruction itself.

## 2.46.4 — 2026-08-20

**Fixed — the preflight gate read the wrong repository when a commit named one that does not exist.**

`bin/pre-commit-preflight-check.sh` parses a leading `cd <dir>` to decide which repo's index to enumerate. When that target was not a directory it blanked `REPO_DIR`, which fell through to `REPO_DIR="."` — the hook's own cwd. So `cd /some/typo-path && git commit` denied the commit while citing staged files from a repository the command never named. The comment four lines above the resolver says reading the wrong repo's index "would make every verdict meaningless rather than merely wrong"; the code did exactly that. Section `[11]`'s stated contract — *every input the hook cannot read must behave as approval* — was not true for this input.

Now: if a `cd` target was named, does not exist, and no `git -C` supplied an alternative, the hook exits 0. The `git -C` fallback and the `.` default are both preserved for their real cases.

**The test that should have caught it had certified it as working.** `[11]`'s "nonexistent repo -> fail open" asserted `""`, and `""` is produced *both* by the intended fail-open branch *and* by the cwd fallback finding nothing staged. It was therefore vacuous whenever it was green, and it only ever went red when a developer happened to have files staged — which is how it surfaced. It now runs from a fixture repo that **has** `app.py` staged, so a cwd fallback would deny and `""` proves the intended branch ran; a new armed-fixture control asserts that same cwd does deny a commit with no `cd`, or the main assertion could pass against an unarmed fixture. **147 passed / 0 failed with nothing staged and again with files staged** — the condition that used to flip it. Mutation-proven: removing the guard turns the assertion red for its own named reason.

**Removed — three hook scripts the Codex port never wired.** `plugin-openai-codex/bin/` shipped `post-edit-tautology-check.sh`, `post-plan-prospect-check.sh` and `post-push-retrospect-check.sh` to users while referencing none of them. Codex routes every hook through the single `bin/codex-hook.py` entrypoint, where all three behaviours already live as `tautology_message()`, `auto_prospect_message()` and `auto_retrospect_message()` — each verified defined *and* called against a negative control. Found as one file and censused as a class: of the 27 scripts in that directory, exactly these three had zero references. Verified safe four ways before deleting (no test, no release gate, no ledger surface, and `PORTING.md`'s own claim is "Codex **adapter** coverage"), and `PORTING.md` now records the convention so a future hand-sync does not re-copy them. The hazard was never the bytes — it was the same logic in two places with only one of them running.

**Documented — why `check-port-drift.sh`'s lag line compares version strings.** Comment-only, zero executable lines changed. This was opened as a defect ("a patch bump marks every port as lagging even when nothing portable changed") and the measurement falsified it: across the 11 canonical tag-to-tag transitions from v2.40.0 to v2.46.3, **10 of 11 bumps carried change under `plugin-claude-code/{skills,template}`**, and 3 of 5 *patch* bumps did. The claim had been generalised from a single observation. Both cheaper-looking alternatives die on the same data — severity-filtering is wrong in both directions, and there is no well-defined portable surface to hash (cursor compiles to `.mdc`, cowork diverges by ADR-014, some canonical skills have no port). The note exists so the next reader does not re-derive the wrong conclusion and break a working detector.

Ports: canonical + codex artifacts rebuilt. The two `bin/` changes are Claude-Code-canonical (the preflight hook exists in exactly one runtime), so no mirrored surface moved and the port ledger is re-baselined on that measured basis.

## 2.46.3 — 2026-08-19

**A ports release.** Canonical's only change is a comment genericization (below); no behaviour moves. The version bumps so the four port artifacts can ship, since all six stable aliases attach to a canonical release tag.

### Public-hygiene fix — internal project names in four shipped files

A mechanical pre-push sweep caught internal project names in code comments across **all four ports** — `bin/lib-session-state.sh` and `skills/audit-style/extract-user-prose.py` (plus the cursor and codex copies of the latter), six occurrences in total. Canonical's copies were **already public**, shipped in v2.46.2; the port syncs in this release would have propagated them to three more.

This is the same class the v2.45.1 sweep caught, and it recurred the same way: the prose surfaces get genericized and *the file that actually ships* is missed. Fixed in all four ports rather than only the not-yet-public three, per Rule 38 — a fix that leaves siblings carrying the defect is not a fix. The comments keep their technical content; only the identifying names are removed. Severity is low (project names, not credentials — a tight scan for credential-shaped values across the whole push came back clean against a positive control), but the repo carries a zero-internal-names invariant and there is now a documented history of it recurring.

**All four ports reach v2.46.2 content parity, and `check-port-drift.sh` reports 106 ok / 0 lag / 0 drifted / 0 missing for the first time.**

### Ports

- **antigravity** — synced in `0a856ad` (2026-08-18) and committed but never pushed, so it had not shipped either. Skill set is identical to canonical's 36.
- **openai-codex** — 2.36.0-codex.0 → 2.46.2-codex.0. Adds 7 skills and 6 hook scripts. Skill set is 35 vs canonical's 36; the absentee is `/statusline`, documented at `PORTING.md:61-63` as intentionally not ported because Codex exposes no plugin statusline slot — a correct divergence, guarded by its own test. Validated by the port's own suite, 24/24, bare exit 0. No interpreter here has pytest, so the suite ran under a minimal zero-arg runner whose ability to report failure was proven first with an injected failing control.
- **cursor-template** — 2.36.0-cursor.0 → 2.46.2-cursor.0. Validated by the compiler, which is the real oracle for a compiled port: re-running `port-skills-to-mdc.py` against current canonical skills reproduced the committed `.mdc` byte-for-byte, with a positive control confirming `git diff` could see a change at all.
- **claude-cowork** — v1.5.0 → **v1.7.0**; see `plugin-claude-cowork/CHANGELOG.md`. `/intake` absorbs `/clip`, `/clip-thread` and `/extract-doc` (breaking); `/audit-knowledge` gains Step 2f, which is what makes clip-whole safe; `/interview` defaults to `guided`; the two missing working-rules preamble paragraphs and `retrospect-patterns.md` land.

### Two detectors that could not have caught this

Both are the same shape as the v2.46.2 fixes: a check whose form prevented it from reporting.

- **cowork's `release.sh` template-parity check never ran.** Its canonical path resolved to `<repo>/aria-knowledge/plugin/template`, a doubled directory that has never existed in this layout, and the miss branch logged through `vlog` — silent at normal verbosity, so a broken path and a clean result were indistinguishable. That is why cowork's rules drift accumulated unseen. Separately, its drift counter used `wc -l` on filtered diff output, counting diff *metadata* alongside content, so a file whose only difference was the sanctioned `/setup` ↔ `/aria-setup` header still counted 2 and warned — it flagged the exact divergence it exists to tolerate, on every plugin-managed rules file, every run. Both fixed; mutation-proven in three directions (clean → clean, injected drift → named, broken path → warns at default verbosity).
- **The lag line keys on the version string, so a canonical patch bump marks every port as lagging even when nothing portable changed.** Bumping 2.46.2 → 2.46.3 immediately produced four `lag` rows against byte-identical canonical content. The ports were re-baselined to 2.46.3 on the measured precondition that canonical's content is unchanged between the two tags. Worth recording as a known property rather than a bug: it is the same "a permanent signal is not a detector" failure v2.46.2 removed, surfacing in a different operand.

### Known residual — cowork

Five canonical skills remain absent from cowork: `audit` (dispatcher), `audit-share`, `audit-style`, `recap`, `roadmap`. All five declare `Bash` in `allowed-tools`; **zero of cowork's 24 skills do** (canonical: 25 of 36). `audit-style` mines local session logs through a shell and a bundled Python script, which a skills-only runtime cannot do at all. Porting all five also costs +2,702 description chars against 990 of headroom under a 9,000 cap that fails the install empirically at 9,233.

**`PORT-LEDGER.json` cannot express this** — it hashes files that exist, so an unported skill is invisible to it rather than "drifted". The residual is therefore recorded in `plugin-claude-cowork/CLAUDE.md`, and a clean drift report should not be read as meaning those five are done.

**Resolved same day as won't-fix** (Mike, 2026-08-19) once each was measured individually rather than as a group: `audit-style` and `audit-share` are genuinely impossible in a skills-only runtime (a shell plus a Python script over local session logs; git-native `ls-files`/`add`). `recap` and `roadmap` are *partially* portable — their synthesis is git-free and only their git modes are not — so each is a redesign rather than a copy, and neither fits the budget. `audit` is **fully** portable and does fit (+404 → 8,414), and is excluded on value instead: it routes to four sub-audits and cowork has two, both directly invocable. The deciding constraint is the description cap — `audit` + `roadmap` alone reach **9,019 against a 9,000 hard cap** that fails the install at 9,233, so only one of the five fits at all. Reopening starts with a trimming pass across the existing 24 skills, not with porting.

## 2.46.1 — 2026-08-16

**Fixed — the preflight gate never fired on `git -C <dir> commit`, and always fired on `git commit-tree`.**

`bin/pre-commit-preflight-check.sh` decided whether a command was a commit with a literal substring: `case "$COMMAND" in *"git commit"*)`. That is wrong in both directions.

A `git -C <repo> commit` contains the text `git -C … commit` and never the substring `git commit`, so the hook exited before reading anything — the gate did not fire on scripted or `git -C` commits at all, **including in a repository named by `preflight_deny_repos`, the strongest setting available**. Measured two-sided against one repo with one staged file: `cd <repo> && git commit` denied, `git -C <repo> commit` was silent.

The hook's own `REPO_DIR` resolver is written for exactly the `git -C` form, and was therefore unreachable — the admission `case` had already exited on every command that would have needed it. That unreachable branch is what establishes the wider unit was intended, rather than a narrowing someone chose and left undocumented.

In the other direction, `git commit-tree` (and `git commit-graph`) **denied**, contradicting the comment directly above the guard which claimed they were excluded. `git commit` is a prefix of `git commit-tree`, so the pattern never excluded them.

Replaced with an ERE that encodes the actual grammar — `git`, then any number of option-like tokens (each starting with `-`, optionally followed by a non-`-` value), then `commit` as a whole word. `case` cannot express this: any pattern loose enough to admit `git -C /d commit` (`*"git "*" commit"*`) also admits `git status -m "commit "`, which is the whole distinction. The trailing `([[:space:]]|$)` is what rejects `commit-tree`/`commit-graph`; the leading `(^|[[:space:];&|(])` makes `git` start a word so `mygit commit` does not match while a compound `cd /a && git commit` does.

Validated by measuring the ERE against 17 command forms before any edit landed — 9 must-match (bare, `-m`, compound `cd &&`, `-C <dir>`, `-c k=v`, `--no-pager`, `-C` and `-c` combined, parenthesised subshell, quoted `"$B"`) and 8 must-not-match (`commit-tree`, `commit-graph`, `git -C /a commit-tree`, `git status -m "commit "`, `git log | grep commit`, `ls -la`, `mygit commit`, `git push`) — 17/17. Seven new assertions in `tests/test-preflight-gate.sh`; five observed RED against unmodified `HEAD` and RED again under a mutation reverting the guard. **146 passed / 0 failed** and **36 repro suites / 0 failed**, both on bare exit codes.

Two notes worth keeping. `[15e]` (`git status -m "commit "` is silent) is deliberately green in **both** arms and is therefore *not* evidence this change landed — the old guard passes it too, since that command contains no `git commit` substring. It is a guard against a future over-broadening rewrite, and the pre-mortem caught it being mislabelled as landing evidence. And an accepted residual is unchanged from before: a command that merely quotes the phrase (`echo "run git commit later"`) still matches — the safe direction for a gate that any single recorded `/preflight` satisfies for the whole session.

**Not changed: the `docs/` filter.** A commit whose staged set is *entirely* docs-filtered stays silent even in a gated repo — pinned by test `[14g]` as intended behaviour (2026-08-01: a gate that fires on a README edit is the one that gets disabled wholesale). Re-measured this release and it is narrower than previously recorded: the early exit is on `[ -z "$CODE_FILES" ]`, so a **mixed** docs-plus-code commit still denies.

Claude-Code-canonical. This hook exists in exactly one runtime — verified by grepping the guard across all five `plugin-*/` trees, which returned 1. No port propagation, no `PORT-LEDGER` change.

## 2.46.0 — 2026-08-16

**Added — `session_state_tracked`, so a project can declare `SESSION.md` a tracked artifact instead of an ignored one.**

`/wrapup` Step 6.5 and `/handoff` shared one unconditional instruction: gitignore `SESSION.md`, never stage it. Its rationale is that the file is ephemeral because `PROGRESS.md` is the durable log. That rationale does not hold in a repo with **no** `PROGRESS.md` — there `SESSION.md` *is* the durable log, and the decision trail it carries lives in no repo at all, so an overwrite is unrecoverable.

New config key `session_state_tracked` (default `false`). At the default nothing changes for existing users. Set `true` and both skills stop writing an ignore line, stage `SESSION.md` with their commit, and remove an ignore line if one is already present — because leaving one makes the config assert something git is not doing. Registered in `bin/config.sh` with the same three pieces as its sibling (parse, default, boolean validation) and documented in `/setup`, both in the schema block and the prose bullet. A key the wizard writes but never surfaces is the defect that surfaced this one.

**Fixed — the ignore-line clause appended on every run.**

The precondition asked *"does `.gitignore` already ignore `SESSION.md`?"*. An ignore rule is a **no-op on an already-tracked path**, so for a tracked file the answer is permanently "no" and every wrapup or handoff appended another line. One observed `.gitignore` had accumulated four identical `SESSION.md` lines, and because the file also shows as permanently modified in `git status`, the noise trains a reader to stop looking at a dirty tree. The precondition now tests `git ls-files --error-unmatch`, which asks the question the clause actually depends on. This is a real defect at **either** setting of the new key.

Both skills also record why `git check-ignore` cannot serve as that test: it consults the index, so it reports a **tracked** file as *not ignored*. That inversion reads backwards until you know it, and it is how a `.gitignore` and reality came to disagree silently. Stated in the skill so the next reader does not rediscover it.

**Validation.** `sh -n` clean; the new key resolves `true` from a real config, defaults to `false` when the field is absent, and falls back to `false` on a malformed value — all three arms exercised, not just the happy path. Gate B is unaffected by construction: the edits are skill **bodies**, and the budget measures frontmatter descriptions only.

Ports: canonical `plugin-claude-code` only. The same clause exists in `plugin-antigravity` and `plugin-openai-codex` — in **both** `wrapup` and `handoff` — and `plugin-claude-cowork` has none; those three stay tracked-drift.

## 2.46.2 — 2026-08-17

Two bugfixes, both in guards that had been silently doing the wrong thing for a long time, and both traceable to the same mechanic: **`git check-ignore` consults the index, so it reports a TRACKED file as "not ignored."**

**Fixed — `lib-session-state.sh` appended `SESSION.md` to a project's `.gitignore` on every run, forever.**

The block guarded with `! git check-ignore -q SESSION.md`. Because `check-ignore` consults the index, a **tracked** `SESSION.md` exits 1 ("not ignored"), making the negation always true. Measured: it exits 1 **even when `SESSION.md` is already listed in `.gitignore`**, so the guard could never be satisfied and the append had no upper bound. One line per session per project, indefinitely — one project's `.gitignore` reached 4 duplicate lines, was cleaned with an explicit DO-NOT-ADD comment, and had accumulated 2 more directly beneath that warning two days later.

It also never read `session_state_tracked`, so the standing ruling that some repos deliberately **track** `SESSION.md` had no effect here. That knob was wired into `wrapup` and `handoff` in 2.46.0; this shell library was a **third** code path nobody had touched — and the plugin's own docs already prescribed the correct test (`git ls-files --error-unmatch`) in three places.

The guard is now four conditions, each closing a different hole: honour `session_state_tracked` · is it a git repo · is `SESSION.md` **tracked** (an ignore rule is a no-op on a tracked path, so appending achieves nothing but growth) · is the line already present. The comment explaining why `check-ignore` cannot be the test is deliberately verbose, because without it the next reader reintroduces it.

Validated in throwaway repos across four arms — tracked (no write), untracked (exactly one line, idempotent across runs), `session_state_tracked: true` (no write at all), and sourced **without** `config.sh` so the variable is unset (the remaining guards still hold; the library reads `${VAR:-}` rather than the bare form its calling hooks use, precisely because it must survive being sourced alone). The old guard was then restored and observed to fail the tracked arm for the stated reason: six runs produced six lines.

Scope: **canonical `plugin-claude-code` only.** All four runtimes carry a copy of this library and the four files have four **distinct** checksums, so this is four separate edits rather than one propagation — antigravity, codex and cursor remain tracked-drift, matching the 2.46.0 precedent for the same knob.

**Fixed — port-drift lag was measured against a frozen ledger pair, so it could not see drift.**

`check-port-drift.sh` replaced prose tracked-drift narration in 2.30.0. Its lag line compared a port's own `version` to its `parity_target` — but both are written together by `--update`, so they are equal by construction the moment a baseline is taken and never diverge as canonical moves on. The line was silent for the only lag that exists: the kind accruing *after* a baseline. Measured: antigravity read `2.36.0 / 2.36.0` and reported nothing while canonical was nine minor versions ahead. The one lag line that did fire was a constant — a port on an independent version scheme that could never match a target, so it flagged on every run forever.

Lag now compares `parity_target` to **live** canonical. Removing the port's own version as an operand also dissolves that permanent false positive without an exemption; it was a symptom of comparing the wrong two things. An unresolvable canonical emits **no** lag line — `canonical_version()` is tolerant by design (empty when the manifest is absent, correct for its `--update` caller), and empty as a comparison operand would make every port "differ."

`version_for_target_compare()` loses its only caller and is removed. Two of the existing test assertions went **vacuous** rather than red once the port's own version left the comparison — they asserted an absence that became true by construction — so they were replaced rather than adjusted; six assertions now cover behind / current / independent-scheme / baseline-excluded / absent-manifest / exit-code-unchanged, each mutation-proven to fail for its own reason.

**Changed — Gate C's `TODO(v2.31.0): make fatal` is retired rather than re-dated.** It had slipped fifteen minor versions, which makes it a false promise rather than a plan. Fatality now keys on a **declared SLA** — machinery that already exists, and which `is_failure()` already tolerates as `undeclared` — so a port stays advisory until someone commits to its cadence, and the gate becomes meaningful per-port automatically when one is declared. Gate C's behaviour is unchanged.

## 2.45.1 — 2026-08-14

**Fixed — the external-fetch gate no longer denies prose `WebSearch` queries.**

The gate's contract is domain coverage: deny the first fetch per session aimed at a domain the knowledge folder or memory dirs already cover. `bin/pre-external-fetch-check.sh` had two branches feeding one pattern. The URL branch extracted a registrable domain and grepped for it literally — sound. The query branch took the four longest non-stopword query words and built `(w1|w2|w3|w4)\.[a-z]` — **the URL branch's domain shape, applied to prose**. Against prose that reads "any query word followed by a dot and a lowercase letter", which matches every `guidelines.md`, `screening.md` and dotted path in a markdown corpus.

**Measured cost:** three consecutive medical-literature searches denied in one session, citing mobile-notification prospect logs and design-token decision docs — zero topical relation. The entire match was the substring `guidelines.m`, seven times: the word "guidelines" inside a *filename*. Isolated per word, `guidelines` hit 4 files while `screening` and `participation` hit 0 — one common English word did 100% of the work. Two of the three lost citations were never recovered.

**Word filtering cannot fix this, and that was measured rather than assumed.** The design intended dictionary-filtered vendor stems, but `/usr/share/dict/words` holds `guideline` and not `guidelines`, so every English plural reads as a vendor stem — while `render` *is* in the dictionary, so filtering would also stop detecting `render.com`, a vendor a real corpus covers. Wrong in both directions. Also rejected: requiring all N words to co-occur in one file, still a weak topical proxy over the same category error at higher complexity.

**The fix.** A query gates only on a domain it actually names (`cdc.gov vaccination schedule`, `site:auanet.org …`), where the URL branch's logic applies unchanged; otherwise the gate stays silent. The TLD allowlist is load-bearing — a generic `\.[a-z]{2,}` reintroduces the bug by matching `screening.the`. Requiring a real TLD is what makes a match *mean* "domain".

**This also repaired the documented retry promise, which was structurally false.** The cooldown key was the four longest words, so *rephrasing* a denied query minted a different key and denied again — punishing the natural response to a blocked search, and the reason one denial became three. Keying on the domain means a rephrased query about the same domain reuses the cooldown, so "the retry will pass" is now true. The reason text's `(${EF_KEY})` also stops naming a word-blob that is not a file.

**A second defect, in the tests rather than the code.** Two assertions encoded the buggy behavior as an acceptance criterion (a bare vendor *word* denying), and after the fix a third would have passed **vacuously** — with prose never gated, its "shares the cooldown" check returns empty whether or not a cooldown exists. Rewritten to the narrowed contract, plus three genuinely new assertions: prose-without-a-domain never denies, a file extension does not satisfy the TLD list, and a prose query and a URL on one domain share one key. A new fixture file holds `guidelines.md` / `screening.md` so the negative fails for the right reason — without it the assertion is green whether or not the fix exists, the same trap the existing stopword traps were added for.

**Validation.** Parse check clean; suite 139 passed / 0 failed (was 136); the 3 stale assertions observed RED before any test edit, and the 2 new negatives observed RED under a mutation that was restored byte-identical via `cmp`. Live end-to-end on the real corpus: all three original denied queries now allow, a prose query naming a covered domain denies, and the **positive control** (a URL on a covered domain) still denies with real paths — without that control, a fix that disabled the gate entirely would look identical to one that works. Note the handoff's suggested `cdc.gov` control was checked first and would have been misleading: the corpus has zero `cdc.gov` mentions, so "allow" is the correct answer there, not a failure.

**Transferable lesson.** A pattern borrowed from a branch where it is correct can be silently wrong in the branch it moves to; `\.[a-z]` is exactly right for a registrable domain and meaningless for a prose word, and because both branches fed one pattern consumed by one grep, nothing marked the boundary where the meaning changed. The diagnostic tell needed no code reading: the "surface" name *changed when one word of the query changed*. A genuine reference to a stored file cannot depend on how the question was phrased — if a gate's identifier tracks the input rather than the thing it claims to have found, the identifier is synthesized. Same class as a guard scoped to the wrong unit: the threshold was never the problem.

Also in 2.45.1 — **`/interview` asks adaptively by default.** The skill offered two cadences and *recommended* the all-at-once one in three of four cases, so the effective default was a numbered wall of questions answered by scrolling and referencing numbers — and because a batch is derived before any answer arrives, it kept asking things an earlier answer had already made irrelevant. The default is now `guided`: small dialogs of 1–4 questions via the platform's question/picker affordance, each question carrying suggested answers plus the always-available custom fill, re-derived after every dialog. Cluster size is gated on mutual independence — anything that branches goes alone. `--socratic` pins the grain to exactly one question per dialog for when the clustering judgment shouldn't be trusted; `--battery` keeps the old all-at-once set as an opt-in, mentioned once and only past ~12 questions. Two cadences, three spellings: they differ on *when* questions are derived, not how many appear at once.

Ports: canonical `plugin-claude-code` only; codex/cursor/antigravity/cowork tracked-drift (the hook has no port counterpart).

## 2.45.0 — 2026-08-10

> Written retrospectively on 2026-08-14. 2.45.0 was committed, pushed and installable but never cut as a GitHub release and never given an entry here, so `/latest/` served 2.44.1 for twelve days. Reconstructed from the release commits (`b23a792..c60801e`, 8 of them), the design spec, and the shipped code — each load-bearing claim re-verified rather than transcribed from the project's own summary, which is how the inaccuracy noted at the end of this entry was found.

**New — surface a recorded local reference before an external fetch.**

`bin/pre-external-fetch-check.sh` is a `PreToolUse` hook on `WebFetch|WebSearch`. When a recorded local reference already covers the surface being fetched, it denies the **first** fetch per session per surface, names the matched paths, and passes on retry. Two config keys, `external_fetch_gate` and `external_fetch_max_hits` (default 8), both parsed by `config.sh` and surfaced in `/setup`. **The gate ships off.**

**Origin.** An agent hit a Bitbucket auth wall and fetched a vendor's docs twice while a memory recording exactly that lesson sat unread — a memory itself written after the same failure once before. So this was never a missing rule; it was a rule that nothing surfaced at the moment it applied, and adding more prose is the intervention that had already failed twice.

**Two cheaper designs died on measurement.** The existing tag-index matcher returned 5 files for the real URL, all 5 about an unrelated homonym — two generic tags cleared its relevance floor while the vendor name was not a known tag at all, so no tag match could reach the file that would have helped. A cached domain inventory cost 7.32s against a 5s timeout; measuring that revealed the inventory was never needed, collapsing the cache, its invalidation, and a dictionary dependency in one step.

**It is an interrupt, not a verification** — it cannot confirm the reference was read, and no acceptance criterion claims otherwise. Its scope is coverage, not currency: "a local note exists" is not "the note is true."

**Both prospect gates caught what the other structurally could not.** The spec gate falsified two assumptions inherited by copying a precedent's *structure without its history*: the cooldown idiom was borrowed from an **advisory** hook, where an unchecked write is safe — in a **denying** hook a failed write is deny → retry → deny, unbounded (fixed: write and verify *before* denying, allow if it did not land). And this was the plugin's second denying hook, inheriting none of the deny-rate circuit breaker the first one gained only *because that deadlock had already happened in production*. The plan gate caught that an acceptance criterion would have reported the breaker working while it never ran — two of its three denials collapse to one registrable domain, so the counter reached 2 and the "4th call not denied" assertion passed via the *cooldown* instead.

**Execution found three more, all by running rather than reading.** A `case` pattern's `)` inside `$( )` is ambiguous with the substitution terminator and `sh` failed to parse the whole file — and the first isolation test **passed because it dropped the `$( )`**, removing the feature under test. One assertion was a tautology, green even with a word deleted from the stopword list, because the fixture held nothing a leaked stem could match. A third passed **vacuously** with no counter file in existence.

**Validation.** 136 assertions; 6 mutations each confirmed landed and restored byte-identical via `cmp`; and a live smoke against the real corpus denying the exact incident URL and naming the right file in 1.28s — the check a green fixture suite cannot substitute for. Gates: A green · B 19,362 / 19,968 bytes, byte-identical to before (body-only skill edits leave the description budget untouched — predicted, then measured) · C report-only.

**One of its own recommendations was falsified before it shipped.** After the vendor name was promoted to a known tag, "try the tag matcher first, fall back to host-grep" was proposed — then measured across 6 documentation URLs, where **4 of 6 returned a confident 5-file result and 3 of those were entirely wrong**. The fallback condition was "returns nothing" while the real failure mode is "returns five confident wrong files," which preempts it. Root cause: generalising from the one query that worked *because its tag had just been promoted in the same session*.

**Correcting this release's own description.** The project summary described the query branch as matching "dictionary-filtered vendor stems from prose." The dictionary was never a runtime dependency and was never meant to be — the spec is explicit that it was consulted **once, offline**, to derive a frozen ~51-word stopword list, because `/usr/share/dict/words` is a macOS symlink not guaranteed on Linux. That is a sound portability decision, but the shorthand hid the consequence: **a frozen list derived from a dictionary at one moment cannot cover an open set of English words.** `guidelines` was not on that list — and is not in the dictionary either, which holds only the singular. That is the defect fixed in 2.45.1, and the description is part of why it went unnoticed: it names a filter stronger than the one that shipped.

Ports: canonical `plugin-claude-code` only; the hook is Bash with no port counterpart.

## 2.44.1 — 2026-08-01

**New — the pre-commit preflight gate, and the two defects found while first configuring it.**

2.44.0 introduced `/preflight` and a `PreToolUse` commit gate (`preflight_gate`, `preflight_deny_paths`) but was never released. Configuring those keys for the first time surfaced two defects, both fixed here; 2.44.1 is what users actually receive.

**Fixed — deny patterns were expanded against the hook's working directory.** `for pat in $KT_PREFLIGHT_DENY_PATHS` is an unquoted expansion, so every pattern word was pathname-expanded *before* `case` saw it. Measured: from a repo root, `src/*` became the 17 literal entry names inside `src/`, and a staged `src/components/Foo.jsx` matched none of them; from the directory holding the file, `*theme.css` collapsed to the bare basename and stopped matching its own nested staged path. The gate silently stopped denying, and **which files were protected depended on where the tool happened to be** — a fail-open guard whose scope, not its threshold, was wrong. `set -f` now disables pathname expansion for the whole matching section; `case` glob-matching is unaffected, which is exactly the split required.

**New — `preflight_deny_repos`, escalation scoped to a repository.** `preflight_deny_paths` structurally cannot express *"always gate this repo"*: staged paths are repo-relative, so the repository name appears nowhere in the string a path glob matches, and `*my-repo/*` matches nothing ever. The new key takes comma-separated substrings matched against the resolved absolute git toplevel — resolved deliberately, since `REPO_DIR` is `.` whenever the command carried no `cd` or `git -C`. Matching is substring rather than equality, so it over-matches a same-named sibling; for a gate that is the safe direction, because under-matching is the silent-stop failure above. Like `preflight_deny_paths` it is an **escalation independent of the baseline**, not a sub-setting: `gate: warn` plus either list means warn generally, deny on a match. A non-matching repo list still lets the path list decide, and `gate: deny` outranks both and owns the denial message.

**Unchanged by design:** docs-only commits stay silent under every combination, including inside a gated repo. A gate that fires on a README edit is the one that gets switched off wholesale — so "always gate this repo" deliberately does not extend to documentation.

**`/auto` now satisfies the gate instead of colliding with it.** `/auto` had no awareness of the commit gate, and the failure mode was not a stalled arc — it was three denials tripping the circuit breaker, **degrading the gate to allow-with-warning for the rest of the session**, and carrying on. An arc now runs `/preflight` for real before its first gated commit (one session-scoped run clears the arc), with three shortcuts named and forbidden because each looks like progress: writing the marker file, flipping `preflight_gate: off`, and letting the breaker do the work. A recorded FAIL satisfies the gate and is not a stop.

**Breaking (minor): `/auto preflight` is retired as an alias for `/auto config`.** One word had come to name both a settings picker and a verification gate. It is retired rather than repurposed — "run the checklist" is `/preflight`, "check the plan first" is `/prospect`, and a third spelling would add a word and no capability, the same reasoning that retired the `loop` modifier in v2.43.0. **Retired, not deleted:** the parser still recognises `preflight`, runs nothing, and routes you to `/preflight` or `/auto config`. Bare removal would have let it fall through to a goal, turning `/auto full preflight` into an arc building something called "preflight". Use `/auto config` for the settings picker.

**`/audit-knowledge` — a capture-derived finding must be re-verified against HEAD before it is presented as live.** A transcript capture records a *moment*, not current state, and the session it captures very often fixed the thing minutes later. Steps 2d and 2e now require checking the current source before any present-tense defect claim reaches review, marking each **STILL LIVE (verified at HEAD)** or **ALREADY FIXED (closed by `<sha>`)**. Basis: two capture-derived findings were surfaced as live security hazards when a commit that same day had already closed both by name — under a standing grant to file findings without asking, that would have filed two duplicate security tickets. A grant makes the check more necessary, not less. Adversarial `/prospect` and `/retrospect` captures are the densest source of this, since finding defects is their job.

Also: `/setup`'s Advanced Options bundle now offers all three preflight keys (it wrote them but never surfaced them, which is how a config could go without them indefinitely), and `CONFIG.md` documents all three for the first time. Tests cover the expansion trap with a non-vacuity guard proving the trap is armed, plus repo matching, implicit-cwd resolution, attribution precedence, and the docs residual — 105 passing, every new assertion observed failing first.

## 2.43.1 — 2026-07-30

**Fixed — a scoped `attended` run no longer strands its own unfinished goal at the usage wall.**

v2.43.0 shipped three surfaces that silently disagreed about when a resume is armed: **D1** said "at 90% 5h, arm or re-arm the resume schedule" unconditionally; **Step 6** said "only for an unattended, away-from-keyboard run"; and **config knob 6** said "only offered/meaningful when #2 = `continue`". For `/auto full attended <goal>` those resolve to **not arming** — so a scoped run that hit the 95% pause mid-goal simply stopped, goal unfinished, with nothing scheduled to pick it up.

The gate was on the wrong axis. **`continue` governs whether to find _new_ work once the planned queue is clear; it says nothing about _finishing the goal already given_.** Arming now keys on the question that actually decides it: **is the work I was given done?** Not "will there be more after it?", and not "is anyone watching?".

- **Step 6** re-keyed: *arm whenever work remains unfinished and the binding budget is usage, not context.* Explicitly **not gated on presence, not gated on `continue`**, with the v2.43.0 defect recorded inline so the gate is not re-narrowed.
- **Presence changes only how the resume behaves, never whether it exists** — an `unattended` resume fires silently; an `attended` resume **announces itself** so you know work restarted while you were away. Both armed on the same condition.
- **Config knob 6** renamed to "Resume at the usage wall", ungated, and defaulted to *arm* for a non-trivial goal.

Guarded by a new `ARM` assertion group (5) that tests **agreement between the surfaces**, not just the new wording — the defect was silent disagreement, so a guard checking only one surface would reproduce it. One of those assertions was caught passing vacuously first (a bare `unfinished` stem matched "unfinished investigation" ~200 lines away) and tightened to a distinctive phrase.

`auto-modes.sh` 130 → 135 assertions; 37 repro suites + 70 plugin tests green. Body-only, so the Gate B skill-discovery budget is unaffected.

## 2.43.0 — 2026-07-30

**`/auto` gains modifiers and seven standing directives; three rules that prose could not hold become hooks.**

The invocation surface was wrong in two ways, measured against 75 real `/auto` invocations mined from 328 local session transcripts. Some clauses were retyped nearly every run — "local only" (~20×), "use MCP/plugins" (~8×), "set a croncreate" (~10×), the gate chain spelled out longhand (~6×) — all of them things `/auto` already did. A default the user cannot see is a default the user retypes. Others were multi-knob intents with no name: "run this overnight" meant setting three separate knobs, so it was described in prose every time and set inconsistently.

### Added

- **Three orthogonal axes, one word each — plus `tickets`.** **Authority** `full` (maximum latitude on every axis **except push**, which D4 makes ungrantable by any modifier; it raises the three Step 5 fan-out stopgaps but does not remove them, since an unattended max-authority run is the case most exposed to unbounded spend). **Presence** `attended` | `unattended` — is a human reachable? Two-valued, **always stated in the arc contract**, asked by `config` when unspecified, defaulting to `attended`. It decides what happens to every question the run produces: `attended` surfaces a non-blocking residual immediately, `unattended` batches it to the handoff and arms a resume. This narrows D6 rather than repealing it — the run still never idles waiting for a reply. **Duration** `continue` | `stop`. And `tickets` binds work selection to the connected tracker with a ticket comment per commit. Every combination is expressible: `/auto full attended`, `/auto full unattended continue`, and so on.
- **No `loop` modifier — deliberately.** A draft had one meaning "unattended + continue + self-restart", but once resume-arming moved to the presence axis where it belongs, `loop` reduced to a strict alias for `unattended continue` — a word carrying no capability. It had already produced the drift a redundant word invites (both `full` and `loop` claimed to arm the resume), and it was the worst of the mid-prose collisions. Retiring it also deleted three contradiction rules (`loop stop`, `loop attended`, "loop sets three axes"). Tombstoned in the skill with its rationale, and guarded by an assertion so it is not reintroduced from the modifier list alone.
- **Modifiers are recognised only at the ENDS of the invocation, never mid-prose.** They were previously matched anywhere in the args — so `/auto fix the render loop bug` silently became an unattended self-restarting run, and "do a full review" or "close the tickets" the same way. Now only the contiguous run at the start (after any mode keyword) and the run at the end are scanned; once goal prose begins, every remaining token is goal.
- **A bare `/auto` opens the `config` picker instead of inferring a goal.** With no mode keyword and no goal text, guessing one from `SESSION.md` is exactly the stale-resume hazard "verify before you trust" warns about — a saved prompt may describe work already shipped. Modifiers and toggles do not count as goal context (they say *how*, never *what*), so `/auto`, `/auto full` and `/auto unattended` all open the picker, **pre-seeded** with whatever was typed.
- **Rule 22 bypasses are recorded and reported.** The in-place-write guard stays warn-only — denying would block legitimate work — but a warning that is ignored previously left no trace, and an ignored gate is the failure the guard exists to catch. Each detection now appends one line to `${TMPDIR}/aria-r22-bypass-<session_id>` (no analysis, no blocking, best-effort), and `/handoff` and `/wrapup` report the count and idioms at close.
- **Pending handoffs are checked at three points** — `/handoff`, `/wrapup`, and resume. `/wrapup` matters most: a clean close does not consume another session's pickup, so it is the last chance to notice an unconsumed prompt before the session is gone.
- **The tautology guard covers shell self-comparisons** (`[ $a = $a ]`), restored after being dropped by the portability rewrite that removed regex backreferences. This repo's own guards are shell, so a self-comparison inside a repro suite is precisely the false green the hook exists to catch. Its header also now documents a **known limit**: field extraction stops at the first escaped quote, so a file containing a double quote is only partially examined — failing toward a missed warning, never a spurious one, and stated rather than hidden.
- **`plan` mode** — produce a prospected, cold-executable plan and stop before any code. The mirror of `execute`. Both shapes were already being run by hand; they had no name.
- **`arc` as an explicit mode keyword** — `/auto arc fix X` previously mis-parsed "arc" as goal text.
- **Standing Directives D1–D7**, always on, stated in the arc contract so they stop being retyped: 5h-binds/7d-ignored usage gating with a 90% arm and a 95% pause (and *ask* rather than infer when no statusline is visible) · prose-first scheduled prompts · foundational-always · local-only with push never grantable · live-model reporting at checkpoints · non-blocking stops never idle.
- **The judgment ledger (D7).** Any decision that could not be **validated, deterministically, traceably, and confirmed after** is logged to `<knowledge_folder>/logs/auto/`, reported *first* at arc close, and reviewed by the user per entry. It is a filter over the existing `[DECISION]` trail, not a parallel system. **An empty ledger is stated, never omitted** — "0 judgment calls" — so silence and zero stay distinguishable.
- **`bin/pre-cron-check.sh`** — denies a scheduled prompt beginning with `/`, on both scheduling verbs. A leading slash is parsed as a command; when it does not resolve the whole mandate is silently discarded. This rule shipped as prose in v2.37.3 and was violated twice afterward, which is the evidence that prose in a rarely-executed step is not enforcement.
- **`bin/pre-bash-write-check.sh`** — warns when a shell command mutates a file in place, routing around the Edit/Write tools and therefore around the Rule 22 gate.
- **`bin/post-edit-tautology-check.sh`** — warns when a test file gains an assertion that cannot fail (Rule 36). Syntactic subset only, and the message **discloses its own blind spot**: semantic tautologies are out of reach for any static rule, and a hook quiet about what it cannot see would itself be a false green.

### Fixed

- **`/auto` no longer hardcodes one ticket vendor.** Seven sites genericized, including the frontmatter `description` and `argument-hint` that every user loads each session whether or not they invoke it. The tracker is resolved by probing the connected project-tracker MCP (as `/digest` does) and by honoring `ticketing_plugins`, read straight from the config file the way `/audit-knowledge` reads it — and, per that skill's rule, **never verifying that a mapped command is installed**. The regression assertion tests vendor *lock*, not vendor *mention*: naming a vendor in an example list helps the probe; treating one as *the* tracker is the defect.
- **Two more free-text extractions were escape-unsafe, and the guard was blind to them.** `task_subject` and `task_description` in `task-context-check.sh` are genuinely free text and were silently truncating. The root cause is worse than the two sites: the extraction guard matched a field list **written from memory** rather than derived from the code, so it was structurally incapable of detecting members of the very class it names, and reported green while they were broken. Guard widened to all six free-text fields, and its header now records the derivation command so the list is enumerated rather than recalled. Remaining `echo` sites re-verified by enumeration — identifiers, numerics and POSIX paths, none of which can carry an escape.
- **`/prospect` and `/retrospect` are tracker-agnostic too.** The same vendor lock the `/auto` fix removed also ran through both review skills — 20 and 10 sites respectively, including the `linear` scope, the `--linear-post` flag, "Linear MCP", "Linear-style ticket IDs", "Linear comment", and a hard-coded `mcp__linear__list_comments` call. Canonical names are now `ticket` / `--ticket-post`; **every legacy spelling (`linear`, `--linear`, `--linear-post`) remains an accepted alias**, since those are documented CLI contract and dropping them silently would be its own defect. Vendor names survive only inside sibling lists, and the tracker MCP is probed rather than assumed. New repro `tracker-agnostic.sh` (13 assertions) enforces lock-vs-mention across all three skills *and* asserts the aliases still work.
- **`/auto` Step 6 no longer instructs `durable: true`**, which the tool documents as inert. Removing it exposed the real question — not which mechanism is most capable, but which one *exists* in the caller's runtime. `CronCreate` remains the baseline and default as the only mechanism present in every runtime; session-only is an accepted constraint, since an unattended run keeps its session open by design. Reach past it only when a resume must survive the session ending, and then probe rather than assume. Never promise durability the runtime cannot deliver.

- **SESSION.md holds several valid next-session prompts again — and `/handoff` may no longer skip writing one.** Three compounding gaps meant a handoff was routinely abandoned rather than preserved: nothing anywhere forbade *skipping* SESSION.md to avoid clobbering (the worst outcome — your opener is lost entirely); the demote trigger only fired on `lastEvent: handoff` while the live on-disk state is almost always `in-progress`; and the writer was told `sessionId:` was optional even though the demote guard keys on it, making that guard unevaluable and so read as "does not apply". Now: **a never-skip invariant** in both `/handoff` and `/wrapup`, an absent `sessionId` treated as *someone else's*, `sessionId` **required**, and an explicit rule to **never demote a `lastEvent: in-progress` marker** (it is a live breadcrumb, not a handoff).
  **Unconsumed prompts are kept at full fidelity** — the old one-line collapse degraded a mandate nobody had used yet. That required fixing a **confirmed leak** in `kt_ss_ledger_prune`: a consumed block containing a column-0 `##` lost its boundary and leaked its tail into the file. Block boundaries are now **declared** by an explicit `<!-- aria:entry-end -->` terminator rather than inferred, so a stored prompt may safely contain headings and nested fences; a first pass detects legacy files and keeps the original rule for them, so nothing is orphaned. The section is renamed `## Prior sessions` → **`## Pending handoffs`** — these are still-valid prompts awaiting use, not history, and "prior" is what made demotion read as a downgrade worth avoiding. `session-start-check.sh` now also surfaces unconsumed pending handoffs at resume; a prompt stored but never offered is lost in practice. `session-state.sh` 33 → 44 assertions.

### Notes

- Gate B skill-discovery budget **18,938 → 18,814 bytes** — *down*, despite this release adding a mode, three axes and a tracker-resolution mechanism. The `/auto` description was rewritten from 1,248 B to 1,143 B, paying for the new vocabulary and returning 124 B; the `/prospect` declass returned another 19 B. Headroom 6 B → **130 B**. Every figure measured before writing, not estimated.
- Claude-Code-canonical only. cowork / codex / cursor / antigravity remain tracked-drift.
- The `pre-bash-write-check.sh` rule was **narrowed by measurement**, not by guess: across 25,508 real Bash calls, file *creation* (`cat > probe.py`) is a legitimate and frequent pattern while *in-place mutation* (`sed -i`, `.write_text()`) is the actual lapse. The shipped rule fires on 0.674% of calls, about 1 in 148.
- **Hook input extraction is now escape-safe.** All four hooks that read a free-text field (`command`) use `printf '%s'` rather than `echo`. The hazard was measured, and the measurement **corrected an earlier overstatement in this arc's commit messages**: `bash`'s `echo` leaves backslashes alone while POSIX `sh`'s interprets them, and `plugin.json` invokes every hook as `bash …` — so the affected hooks were **not** broken in production, contrary to what commit `dc37b91` claimed. The real defect is that every `bin/` script declares `#!/bin/sh` while only ever being exercised under `bash`: the shebang and the invocation disagree, so the scripts are correct by accident of how they are called, and anything running one directly or under a POSIX `sh` gets a silent fail-open. Fixed at the two free-text sites (`bash-cd-check.sh`, `post-push-retrospect-check.sh`); the ~18 sites reading `session_id` / `file_path` / `transcript_path` are deliberately untouched, since those values cannot contain an escape and `echo` and `printf` are equivalent there. New repro `hook-json-extraction.sh` proves the divergence on the host, proves `printf` is safe under both shells, and pins the rule.

## 2.42.0 — 2026-07-25

**Rule 35's quality bar now binds asking as well as deciding; canonical Rule 38 "Close the class"; and `user-rules.md` finally loads every session.** Three related gaps — all wiring, not missing policy.

- **Rule 35 — the Step 4/5 bar binds BOTH branches.** Routing a fork to the human had become an escape hatch from the analysis: an *incomplete* option set forces the human to redo your work to find the option you missed, and an *unfiltered* one offers a known-bad option as a co-equal choice. Both spend the turn the routing table exists to protect. New **filter clause** — an option carrying an objective, validated, provable defect is a finding, not a choice; present only what survives the Step 3 criteria and record what was filtered in one line *beside* the question, never as a row inside it (silent filtering costs the human the ability to catch a bad filter, which is much of why you asked). Two carve-outs (only-viable-option; clear overpowering offset) and a falsifiability bar: *if you cannot state the defect in one falsifiable line, it is a preference, not a proof — the option stays.* New **malformed-ask diagnostic** — pushback that yields a dominating option which you then produce immediately, with no new information gathered, proves the option was derivable before you asked; audit the routing rather than proceeding gratefully. The usual cause is a false dichotomy whose properties were never actually coupled.
- **Rule 35 — the `autonomy` levels are specified in the rule for the first time.** `default` / `balanced` / `autonomous` semantics previously existed *only* inside the SessionStart shell strings, with no human-readable spec anywhere. Now a 3-row table — and load-bearing, since Rules 18 and 38 both defer to it by name.
- **Rule 38 "Close the class, not the instance" — promoted to canonical.** A fix that provably leaves potential for the same class of bug elsewhere is not viable; viability requires closing the *class*, and elimination-of-potential sits above "does it work." Carries the four-vector recurrence test (sibling call-site / disagreeing source of truth / stored-data residual / unversioned artifact) with its matching closures (census, unify, backfill-or-grandfather, version), the "this is not scope creep — it is the acceptance bar" framing, the product-fork carve-out, and five worked examples remapped onto the four vectors so they read as translatable rather than as a web-only checklist.
- **Rules 18 + 38 — the escalation route an absolute acceptance bar was missing.** Rule 38 as promoted left an agent facing a much larger foundational fix with only two rule-breaking moves: patch silently, or unilaterally absorb the scope. Rule 18 now routes a *contested* foundational-vs-patch call to the human at `default`/`balanced`, naming both failure modes (quietly patching **and** quietly absorbing a much larger scope). Rule 38 gains the matching waiver: **the bar is the agent’s to meet, not the agent’s to waive** — only the human waives it, explicitly. Under `autonomy: autonomous` there is no waiver to seek: take the foundational fix and absorb the scope, escalating only when doing so would change **what the arc IS** (scope boundary, deliverable, completion criteria) rather than merely make it bigger.
- **`user-rules.md` is now always in force.** It previously reached context on exactly two paths — inside `/auto` (Step 0.4) and on a `/rules` lookup — so in an ordinary session a user’s standing rules were simply absent, and the only instructions for fixing that lived *inside the unloaded file itself*. The SessionStart hook now injects the user’s U-rule **headers** as an always-loaded index, with bodies read on demand (two-tier, matching the memory-index pattern; a mature `user-rules.md` runs 50 KB+). Absent file or zero rules injects nothing, so a fresh install pays nothing. Applied to the `plugin-claude-code`, `plugin-openai-codex`, and `plugin-cursor-template` hooks.
- **`user-rules.md` template now ships empty.** The four sample rules (`U1` linter / `U2` fixtures / `U3` return types / `U4` `[RETIRED]` yarn) read as real directives on a fresh install. Removed, leaving the preamble plus an empty landing section. Six consumer sites across five `SKILL.md` files converted from "matches the shipped sample text" to a simpler, more robust empty-state test.
- **SessionStart injection** also gains the filter/presentation clause on *both* postures plus the foundational carve-in on `autonomous`.

Gate A: 32 suites + 70 tests, 0 failed. Gate B unaffected — body-only `SKILL.md` edits, no frontmatter description changes (surface stays 18,938 B against the 18,944 B budget). Minor bump (new canonical rule + new always-on injection = new user-inheritable capability surface, per the v2.41.0 precedent). **Ports:** Claude-Code-canonical release. Rule 35 and Rule 18 were applied to all five `template/rules/working-rules.md` copies in source and the injection to all three port hooks, so codex/cursor/antigravity/cowork carry the changes in-tree and ship them on their own cadence. Rule 38 was deliberately **withheld** from the three 35-rule ports — antigravity/cursor/codex still lack canonical Rules 36–37 from v2.38.0, so adding 38 there would open a numbering gap; it ships in `plugin-claude-code` and `plugin-claude-cowork` only.

## 2.41.0 — 2026-07-19

**New `/audit usage` sub-audit + `bin/usage-metrics.sh` — a value/ROI report over your OWN knowledge corpus.** The published `docs/value-analysis.md` is the plugin author's N=1 evidence digest (cost-surface token math + prospect/retrospect quality distributions + confound-aware analysis); until now a plugin user had no way to generate the equivalent for their own corpus. `/audit usage` closes that gap.

- **`bin/usage-metrics.sh`** — deterministic emitter (POSIX sh). Reads `KT_KNOWLEDGE_FOLDER` via `config.sh` and prints a labeled metrics block: prospect verdict distribution (+ month buckets), retrospect outcome distribution + per-fix-verdict rate (+ month buckets), canonical pattern count, per-content-dir corpus counts, skill-discovery byte surface, and audit-pass count. The single source of truth for the value-analysis reproduction recipe; grep keys verified against the live corpus. Zero-corpus / missing-folder paths emit zeros / a single error line, never crash.
- **`/audit usage`** (new sub-audit under the existing `/audit` dispatcher) — shells out to the metrics script once, then writes a **sample-size-honest** analysis to `{knowledge_folder}/references/usage-analysis.md` (stamped with `synthesized_at` + `measured_at_corpus`). Trend tables render only for months with ≥10 logs; a zero corpus stops with a "run some cycles first" message rather than fabricating. Renders an inline summary. **Opt-in only** — never fired by a cadence nudge, exactly like `/audit style`.
- **Dispatcher** — `/audit usage` added to the grammar, bare-menu (option 4), delegation, `/audit all` (now four legs + tally clause), unknown-verb list, and the never-auto-run rule.
- Carries the standard ADR-094 Runtime Gate (Cowork-native variant: `/aria-cowork:audit-usage`).

New `tests/test-usage-metrics.sh` (15 assertions: distributions, corpus, cost, zero-corpus, missing-folder); full suite 70/0. Skill-discovery surface 18,938 B — within the 18,944 B Gate B budget (no raise needed; ~6 B headroom, so the next skill addition will require a trim or a deliberate raise). Minor bump (new user-inheritable capability surface, per the v2.40.0 precedent). **Ports:** Claude-Code-canonical only; codex/cursor/antigravity/cowork tracked-drift (reach it at the next parity pass).

## 2.40.2 — 2026-07-17

**Bugfix — `/prospect`, `/retrospect`, `/foundational-review`, `/readiness-audit` now resolve every log path from the configured `knowledge_folder`, never a phantom `~/knowledge/`.** Two long-standing defects in the log-writing / pattern-library-reading instructions of these four skills: (1) a **phantom path literal** — the write target and related-detection glob resolved to a bare `~/knowledge/logs/…` tree *outside* the user's versioned knowledge repo, so prospect/retrospect logs silently accumulated unversioned (40 such logs were discovered and rescued into the real repo on 2026-07-17); (2) a **nonexistent config field** — the resolve instruction cited `knowledge_root`, a field that does not exist in `aria-knowledge.local.md`; the real field is `knowledge_folder`. The Step-0.5 surfacing code already resolved `knowledge_folder` correctly (`<knowledge_folder>/index.md`) — only the write/read instructions were wrong. **Fix:** every `~/knowledge/` path literal → `<knowledge_folder>/` and every `knowledge_root` field reference → `knowledge_folder`, mirroring the already-working Step-0.5 idiom verbatim — so a `/prospect` run now resolves its log to `<knowledge_folder>/logs/prospect/…` (e.g. `~/Projects/knowledge/logs/prospect/…`). Lazy-create + grandfathering behavior preserved; per-port config-file *locations* (`~/.claude/aria-knowledge.local.md`, `~/.gemini/antigravity/…`, `<knowledge_folder>/aria-config.md`) preserved — only the field *name* and path semantics corrected. **Applied identically across all 4 ports** (plugin-claude-code + plugin-antigravity + plugin-openai-codex + plugin-claude-cowork) since the bug was byte-faithful in every port per ADR-013; 20 files, 93/93 pure token swaps, zero structural change. The scope-widening from "prospect/retrospect Step 6" to also `/foundational-review` + `/readiness-audit` was caught by a whole-plugin residual sweep — those siblings carried the same dead-field bug in `<knowledge_root>` placeholder form (incl. an *independent* log-write at `foundational-review-chain.md`). **Release ceremony:** Claude-Code-canonical (bump + tag + GH release). Verified: zero `~/knowledge/` and zero `knowledge_root` remain anywhere in `plugin-*/skills/`; dry-check resolution lands in the versioned repo. Patch bump 2.40.1 → 2.40.2 (body-only bugfix — no frontmatter/description change, Gate B skill budget unaffected).

## 2.40.1 — 2026-07-16

**`/auto` now loads and applies the user's standing `user-rules.md` for the whole arc.** `/auto` was deeply wired to **Rule 35** (the plugin-managed decide-vs-ask *routing* policy) but had zero awareness of `user-rules.md` (the user's own *substantive* standing rules) — so an autonomous arc could run without consciously applying rules the user had already written down. New **Step 0.4 (Load the standing user rules)** resolves `knowledge_folder` from `~/.claude/aria-knowledge.local.md` (same resolution `/rules` uses), reads `{knowledge_folder}/rules/user-rules.md` if present, and holds each real rule as a **binding constraint applied wherever contextually relevant** across the arc — where a user rule speaks to the situation, it governs. **One carve-out:** a user rule does not govern where applying it would be actively detrimental or would contradict validated empirical proof whose violation carries critical impact — and even then the resolution is a **legitimate stop** (surface the rule + the opposing proof + the impact and let the user decide), never a silent override. A missing/sample-only file is treated as "no standing rules" and is never a stop. **Compose-not-duplicate:** `/auto` loads and applies; it never restates the rules' content or re-implements `/rules`. The arc contract (Step 0.5) gains a **"Standing rules loaded"** line so the applied rules are legible, and a Notes bullet distinguishes the two rule sources (Rule 35 = routing; user-rules.md = substance).

**`/audit style` card wording fix — "laws" → "Your Rules".** The shareable "Your Working Style" card (Step 5, Part B) used "law(s)" as its term for a passed rule, producing headings like "Work Laws" — inconsistent with the "rules" vocabulary used everywhere else in the skill (the receipts gate, the rules backlog, the disposition prompt) and with the sibling `/rules` skill's "Your Rules" framing. Renamed the three card headings to **Your Rules — Work / Design Taste / Writing Voice** and changed every remaining prose "law(s)" reference (Reasoning Type, Through-line, Corroboration, Blind spots, Evolution, Consistency, Anti-patterns) to "rule(s)" so the card's vocabulary is internally coherent. The anti-ditto-copy derivation procedure on element #1 (added in the v2.40.0 dogfood refinements) is preserved untouched.

**Both body-only edits — Gate B skill-discovery budget unaffected** (frontmatter descriptions unchanged). Patch bump 2.40.0 → 2.40.1 (wording + body-only, per the v2.39.1 precedent). **Ports:** Claude-Code-canonical only (`/auto` and `/audit style` both ship only in plugin-claude-code; codex/cursor/antigravity/cowork tracked-drift).

## 2.40.0 — 2026-07-14

**New `/audit` dispatcher + new `/audit style` log-mining sub-audit.** Ports two ditto ideas: revealed-preference mining (mine your own past session-log corpus for working-style rules you've already proven through action, not rules you're asked to invent) and a fail-closed dated-receipts gate (a candidate rule ships only with ≥2 distinct sessions of dated verbatim quotes — no receipts, no ship).

- **`/audit`** — a thin umbrella dispatcher over the audit family. Does no scanning itself; routes to the three sub-audits (`knowledge`, `config`, `style`) by argument or menu. `/audit knowledge|config|style|all` skips the menu.
- **`/audit style`** — mines `~/.claude/projects/{cwd-encoded}/*.jsonl` via Bash + a bundled `extract-user-prose.py` for revealed working-style rules (definition of done, rejection criteria, debugging approach, design taste, writing voice). Evidence-gated at every step: a candidate that can't show its receipts (≥2 dated verbatim-quote sessions) does not ship, no matter how plausible. Stages surviving candidates to the rules backlog for normal audit review. Opt-in.
- Both carry the standard ADR-094 Runtime Gate (Bash-availability fingerprint; Cowork-native variants are `/aria-cowork:audit` and `/aria-cowork:audit-style`).

**Ports:** Claude-Code-canonical only this round; codex/cursor/antigravity/cowork tracked-drift (both ideas reach them at the next parity pass). Minor bump (new-capability skill surface, per the v2.35.0/v2.37.0 precedent).

## 2.39.1 — 2026-07-03

**`/auto` Step 5 — dispatch-grain principle: once you fan out, one agent per shared-context cluster, not per item.** A body-only paragraph added to Step 5 ("Subagents & fan-out"), composing with (not overriding) Step 5's existing inline-first *whether*-to-delegate default — it governs the *grain* once delegating.

- The intuitive one-agent-per-item is usually the wrong default: it pays a **double cost** — redundant context re-loading (N agents re-derive the context their items share, spending the very context delegation meant to save) plus seam-blindness (a per-item agent can't see neighbor items → locally-reasonable, globally-wrong at the seams: divergent identifiers, missed cross-item constraints).
- **Default grain = one agent per cluster of items sharing a context** (file neighborhood / repo / doc / domain), keyed on *what they share*, not *how many*.
- Split to per-item **only** on one of three forces: **write-contention** (two agents can't edit one file set — serialize or split waves), **per-item auditability** (a clean per-task review gate a blended report would blur — code earns it, inline content usually doesn't), **context-ceiling** (cluster won't fit one agent's window with accuracy to spare).

Distilled from `knowledge/approaches/parallel-subagent-orchestration.md`'s "Default grain" thesis + a pointer in `mike-engineering-standards.md` §6. **Body-only edit — Gate B skill-discovery budget unaffected.** Patch bump 2.39.0 → 2.39.1 (body/framing-only, per the v2.38.1 precedent). **Ports:** Claude-Code-canonical only; codex/cursor/antigravity/cowork tracked-drift (Step 5 reaches them at next parity pass).

## 2.39.0 — 2026-06-30

**New `planning_paths` config key — the inverse of `critical_paths` for the Rule 22 hooks.** Lets a user declare path patterns that downgrade an Edit/Write to the abbreviated `[Rule 22 · Planning]` marker (a marker is still required — only the format is lighter), the mirror of `critical_paths` (which *upgrades* to full assessment). Both edit hooks also gain a built-in scaffold glob `*/.claude/skills/*/templates/*` so skill scaffold templates auto-downgrade without configuration.

- **`pre-edit-check.sh` + `post-edit-check.sh`** — parse `KT_PLANNING_PATHS` and downgrade matching paths to the abbreviated marker. **Protect always wins:** the planning loop runs after the critical-paths loop and the decision only honors planning when `IS_PROTECTED=false`, so a path that is both critical and planning correctly resolves to full assessment.
- **`config.sh`** — parses the new `planning_paths:` frontmatter key (no default — empty means rely on the built-in scaffold glob only).
- **Wiring** — surfaced in `/setup` (config-write template + validation + empty-sentinel check), documented in `CONFIG.md` + `QUICKSTART.md`; `/audit-config` Step 3b enumerates it automatically (parses `config.sh`).
- **Tests** — new `tests/test-r22-planning-paths.sh` (10 assertions: built-in scaffold glob, user knob, protect-wins, no over-match on deliverable templates, both hooks); full suite **55 passed, 0 failed**.

**Ports:** Claude-Code-canonical only (Bash hooks); codex/cursor/antigravity/cowork tracked-drift. Minor bump (new config-key capability every user inherits via `/setup` diff, per the v2.35.0 `autonomy`-key precedent).

## 2.38.1 — 2026-06-30

**Behavioral Foundation framing — strictness tiers + a genuine-ties tie-breaker.** Two additive paragraphs in `template/rules/working-rules.md`'s Behavioral Foundation; no new numbered rule, no renumber, rule count unchanged. Makes explicit what the ruleset already enforced implicitly.

- **Two strictness tiers.** Names the rigid-vs-default distinction the ruleset always carried but never stated: some rules are **gates** (don't adapt away under pressure — the verification/authorization rules, e.g. 20, 22, 33, 34, 35; surface a blocking gate, don't route around it); the rest are **defaults** (strong starting points, judgment applies, deviate-and-say-why). When unsure which, treat as a gate.
- **Tie-breaker for genuine ties.** When two options are of equal merit, prefer the one that preserves reversibility and an audit trail. Explicitly *not* a bias against irreversible choices — a clearly-correct irreversible option isn't a tie; it runs through Rule 35's authorization gate (surface it, get the go-ahead), not through this tie-breaker.

Distilled from `knowledge/approaches/portable-working-method.md` (the portable distillation of this ruleset). **Ports:** Claude-Code-canonical only; codex/cursor/antigravity/cowork stay tracked-drift (framing reaches them at the next template-sync parity pass). Pre-existing note: `plugin.json` description still reads "35 working rules" (actual 37 since v2.38.0) — unrelated stale count, left for a description-budget pass.

## 2.38.0 — 2026-06-29

**Two new universal working-rules + two strengthened — synced to Claude Code + Cowork.** Distilled from `knowledge/approaches/mike-engineering-standards.md` via a gap-analysis against the enforced ruleset; only principle-level, domain-agnostic items were universalized.

- **New Rule 36 — "a pass signal only counts if it can fail for the right reason."** Bind a gated conclusion to the load-bearing result, never a proxy (a pipeline's last command, a transport status code, an absent guard a negative-only test can't detect). A validated confirmation is only valid in its case context and isn't fully valid until its *failure* is equally understood + validated (both pass AND fail matching intended outcome); mechanical understanding of *why* it passes/fails is what makes validation generalize across contexts and variants. Composes with Rules 15 + 20.
- **New Rule 37 — "anything temporary names its own removal trigger up front."** First justify temporary-ness against a foundational alternative (Rule 18); then any temporary thing (code, doc, config, stub, deferral, flag, workaround) carries a documented context/trigger/condition/timing for removal at introduction, never a someday cleanup ticket. Contrast with Rule 6 (which protects content meant to last).
- **Strengthened Rule 15** — a guard test needs a positive case, not only a negative (a negative-only test is a false green; if you removed the guard the suite must go red). RED→GREEN per guard.
- **Strengthened Rule 21** — for a non-trivial/hard-to-reverse decision, record the full ADR shape: alternatives-with-rejection-rationale + consequences across positive/negative/neutral/deferred + the forward-looking downstream commitments the decision dictates. Scale the artifact to reversibility.

working-rules.md 35 → 37 rules. Template content (not SKILL frontmatter) — skill-discovery budget unaffected (17186/18944). Minor bump (new universal rules = capability surface every user inherits, per the v2.35.0 precedent). **Ports:** synced to plugin-claude-code + plugin-claude-cowork (coordinated cowork v1.5.0, which also closed a missing-Rule-35 drift); codex/cursor/antigravity tracked-drift (rules reach them via template sync at next parity pass).

## 2.37.1 — 2026-06-25

**New `/recap project` mode — lateral cross-project orientation.** Where `/recap`'s existing modes orient you *temporally* (this session, this repo's git), `project` mode orients you *laterally* — the current state of one project, or of the whole portfolio. A terminal-table analogue of the aria-atlas dashboard.

- **One verb, three breadths** (a trailing second arg selects breadth): `/recap project` → the current session's main project (Step-1 walk-up from cwd, no roster needed) · `/recap project <name>` → a named project (the `<name>:` tag in `projects_list`; unknown tag lists available tags, no fuzzy match) · `/recap project all` → roster glance across every `projects_list` entry.
- **Reuses canonical surfaces, adds no machinery:** the roster comes from `projects_list` read exactly as `/aria-assist` reads it (**read-only on `projects_list`**); per-project state comes from `SESSION.md` (`lastEvent` + next-session prompt) and `PROGRESS.md` (latest arc + open items); git rows (`log -1`, `status --short`) only when the dir is a git repo **and** Bash is available — **silently omitted otherwise** (a per-project version of the Runtime-Gate Bash check). All reads are tolerant — a missing/malformed file degrades to a blank/omitted row, never throws. No new config key, no new tool.
- **Two output shapes:** single-project = full orientation in the standard `What/Where/Status` table with an indented `↳` context sub-row per item (so "T0 completed" reads with what T0 *was*); roster = terse rows + one ~6-word in-flight fragment, recency-sorted, `+N more (older)` tail. Always prints the resolved project path (single) / roster total (all) per the honest-about-inference rule. Escalation offer (never auto-run): single → `/retrospect`, roster → `/aria-assist`.
- **Read-only preserved:** still `allowed-tools: Read, Glob, Grep, Bash` — Write/Edit excluded; the mode writes nothing.
- **All-modes refinement — self-descriptive `What` cells.** Any `What` cell that isn't understandable on its own (a bare artifact name like `group G`, `T0`, a flag/config key, a ticket ID) must carry a short detail clause (≤~8 words) so the row reads without prior context (`group G — 9 recap-mode contract assertions`, not `group G`); cells that already read plainly need no addition. Single-project mode does this via the `↳` sub-row; terse roster rows use the inline `— detail` form. Sharpens "Glance, not essay" (every row understandable at a glance) rather than fighting it.
- `recap-modes.sh` extended with a 9-assertion group G (breadth sub-modes + roster source + read-only-on-roster + repo-absent degradation + path-print transparency + escalation offer); 22 assertions green, full plugin suite 45 green, all 25 repros green.
- **Ports:** Claude-Code-canonical only — codex/cursor/antigravity/cowork stay tracked-drift (recap is Bash-native git + the SESSION.md/PROGRESS reads are Code-filesystem-default). **Local dogfood only — not tagged / GH-released / port-propagated** (same posture as 2.37.0). Built execute-mode via `/auto` (spec → /prospect [PROCEED, all 4 steps pre-validated] → plan → execute → gates).

## 2.37.0 — 2026-06-25

**New skill `/auto` — the entry point for an autonomous execution arc.** A single invocation drives the full gate chain (brainstorm→spec→/prospect→plan→/prospect→TDD→/retrospect) under the autonomous decision-routing posture, deciding objectively-validatable forks itself and stopping only on a genuine load-bearing fork or an ungranted approval.

- **Two modes:** `/auto [goal] [continue|stop]` (full arc; `continue` keeps finding new work after the planned queue for unattended/overnight runs, `stop` checkpoints + hands off — the default) and `/auto execute <plan|spec|linear-id>` (a plan exists — skip ideation).
- **Explicit override of the `autonomy` config (Option A):** `/auto` runs fully autonomously regardless of the standing `autonomy` posture (incl. `default`) and **never writes config** — the standing posture stays `/setup`'s exclusive job (one writer, no drift). The invocation *is* the grant. Named `/auto` for uniformity with Claude Code's "auto mode."
- **Compose-not-duplicate:** the decide-vs-ask *logic* stays in **Rule 35** (the skill instantiates the routing table, doesn't re-list it); the skill adds only the *operational* discipline Rule 35 doesn't enumerate. Builds on the v2.35.0 `autonomy` config + SessionStart directive.
- **Absorbs the prior paste-at-top-of-session mandate** (`knowledge/AUTONOMOUS-SESSION-TEMPLATE.md`, now a tombstone) as the single source of truth: pre-answered never-stops (knowledge placement, tool/permission approvals, backlog/deferral, Linear filing, commit cadence), verify-state-empirically, legitimate-stops, budget-binding (usage→cron / context→handoff; auto-/extract at 90% context), work-selection, subagent NEED-IT gate, optional resume-cron, never-force-push, verification-reality, knowledge-capture-as-you-go. Coverage verified by a mechanical claim-by-claim diff (43/43). Companion: a pre-authorized tool allowlist in `.claude/settings.local.json`.
- New repro `auto-modes.sh` (49 assertions: modes + no-keyword default + compose-not-duplicate + Rule-35 deferral + arc contract + stop-rule + never-stop list + budget-binding + work-selection + subagent gate + resume-cron + verification-reality); skill-reviewer Pass.
- **Ports:** **Claude-Code-canonical only this release** — codex/cursor/antigravity/cowork stay 2.36.0 tracked-drift (the Cowork variant needs a trimmed description vs its 9000-char summed cap). **Released for local dogfood; not yet tagged / GH-released / port-propagated** — a live `/auto` run is the gating acceptance per the session retrospect before public release.

## 2.36.0 — 2026-06-24

**Anti-over-build upgrade — simplification marker + opt-in over-build review lens.** Ports two patterns from the Ponytail project (github.com/DietrichGebert/ponytail, a YAGNI-for-agents tool) into ARIA's existing primitives — minimal footprint, no new skill, no new numbered rule.

- **Simplification marker (Rule 13 clause).** When an agent deliberately takes the simpler path on non-trivial logic, it now leaves an inline `aria:simplification — <what> | limitation: <gap> | upgrade: <path>` marker. Folded into existing Rule 13 (still 35 rules — the bias against rule-count growth holds); operationalizes Rule 21's "document decisions" for the specific decision *"I chose less."*
- **`overbuild-patterns.md` (new shared rules file).** A ladder (needed? → stdlib? → platform-native? → installed-dep? → one-line? → minimal-build) + 6 seed smells (`speculative-abstraction`, `dependency-for-a-oneliner`, `config-knob-nobody-asked-for`, `premature-generalization`, `framework-for-a-function`, `unmarked-simplification`). One source of truth all three lenses read; mirrors `retrospect-patterns.md`'s entry format and grows by accretion.
- **`--lens=overbuild` mode** on `/prospect` (forward, on a plan → SHRINK/KILL verdicts) and `/retrospect` (backward, on a diff → findings + marker-respect), plus an **over-build per-surface probe** in `/readiness-audit` (whole-repo sweep). **Opt-in** — bare invocations are unchanged. Every finding must cite the failed ladder rung + a concrete leaner alternative or it's suppressed; a hunk carrying a valid marker is reported "resolved (marked)", never flagged.
- New repro `test-overbuild.sh` (marker-grammar contract + per-skill lens-documented lint); 45 plugin tests green. Behavioral spot-check confirmed the retrospect lens flags a `dependency-for-a-oneliner` and respects a marked simplification.
- Built brainstorm→spec→prospect→plan→prospect→execute. The spec-prospect corrected the `/readiness-audit` integration (per-surface probe, not a "checklist dimension"); the plan-prospect produced a new canonical `prospect-patterns.md` pattern (`prose-deliverable-test-honesty`). **Ports:** propagated to all 5 (codex/antigravity/cowork/cursor); cowork's `/readiness-audit` adapted to its sequential no-subagent body; cursor compiled to `aria-commands.mdc`. PORT-LEDGER re-baselined; drift check clean.

## 2.35.2 — 2026-06-22

**Step 2f handles image clippings — `/audit-knowledge` stops silently skipping images.**

v2.35.1 made clippings graduate to `references/sources/` but scanned `.md` only — image clippings (`.png/.jpg/.jpeg/.gif/.webp`) were invisible (caught when `karpathy-kb-map.jpeg` had sat unprocessed in clippings since April, logged as "kept" across ~7 audits but mechanically unreadable).

- **Step 2f image sub-flow:** images are now scanned and, under Graduate, vision-read (model-native, no OCR) → transcribed to text → tier-decided per image (faithful-twin → `references/sources/`, distilled → top-level `references/`) → asset graduated → transcription mined into the six buckets → ledgered `graduated (image; transcribed → …)`. Decorative images graduate source-only.
- **Cost guard:** >5 images triggers a review-all / review-N / defer-rest prompt (vision reads are non-trivial).
- **Shared fix:** graduation's move rule now uses `git mv` only when the *specific file* is tracked (`git ls-files --error-unmatch`), else plain `mv` — corrects a v2.35.1 bug where `git mv` failed on untracked files (the FB-Instagram clipping hit it). Applies to `.md` and image graduation alike.
- New repro `tests/repros/image-extraction.sh`; suite count 23 → 24.
- **Ports:** Code-canonical. Cowork has no Step 2f (N/A); antigravity/codex normal sync. `/intake` image branch + bulk-dir image pickup deferred (recorded in the spec).

## 2.35.1 — 2026-06-21

**Clippings graduate to `references/` — `intake/clippings/` becomes a durable-source on-ramp.**

Previously `/audit-knowledge` Step 2f mined a clipping then *deleted* the source (ledger-clear). There was no path to preserve a clipping as a citable reference. This makes graduation the default: every processed clipping is preserved whole AND mined.

- **Step 2f (`plugin-claude-code/skills/audit-knowledge/SKILL.md`):** disposition menu is now **Graduate (default) / Skip**; the mine-and-discard path is removed. Graduate derives+confirms tags, `git mv`s the whole clipping to `references/sources/{file}.md`, mines all six buckets to the backlogs, and ledgers `disposition: graduated` (not deleted). No-minable-content clippings still graduate their source.
- **Two-tier `references/`:** top-level = curated fragments/notes; `references/sources/` = verbatim graduated clippings (raw artifacts). Documented in the template `references/README.md`.
- **`/index` (`plugin-claude-code/skills/index/SKILL.md`):** Step 1 now scans `references/` **recursively**, so `references/sources/` is indexed (without this, graduated sources would be invisible — confirmed via /prospect).
- New repro `tests/repros/clippings-graduate.sh`; suite count 22 → 23.
- **Corpus-schema (ADR-013 / ADR-014):** the `references/sources/` path + `graduated` ledger disposition are canonical corpus-wide now; this is a row-3 bidirectional feature. **Ports:** Code-canonical this round — Cowork has no clippings step (its Step 2 ends at 2d); porting it (and the missing 2e/2f) is deferred and must conform to this schema. antigravity/codex follow their normal sync.
- **Distribution note:** the template `references/README.md` change surfaces as a `/setup` diff for existing users; benign, not silent.

## 2.35.0 — 2026-06-21

**New Rule 35 (decision routing) + `autonomy` config posture — make the ask-vs-decide policy binding.**

The decision-routing policy (investigate-first; spend the human's decision budget only on what the agent can't resolve) previously lived only in scattered non-binding `feedback` memories, so it had to be hand-restated each session. This promotes it to the binding tiers.

- **Rule 35 (`template/rules/working-rules.md`, universal):** consolidates the calibration into one operative rule — the decision-budget economics (the human's attention is the scarce resource; agent speed/context is cheap) + the routing table (resolvable→investigate→act · objectively-validatable→decide+show · mechanical/already-decided→act · intent/preference/judgment-with-no-gainable-visibility→ask · ungranted-explicit-approval→ask) + sequential composition. The quality bar for a validatable decision is the existing Rules 13/14/18 (referenced, not duplicated). Always-on for every user; ships via `/setup`'s plugin-managed diff.
- **`autonomy` config key (`default` | `balanced` | `autonomous`, ship default `default`):** gates a scaled SessionStart directive in `session-start-check.sh`. `default` injects **nothing** (zero behavior change, zero context cost — the safe failure mode). `balanced` injects a light investigate-first directive. `autonomous` injects the full posture: decide objectively-validatable forks yourself (checked against Rules 13/14/18), quality gates as checks-not-stops, stop only on a no-visibility judgment call or ungranted explicit approval. Parsed by `config.sh` (so Step 7e self-validation recognizes it; the hook reads `$KT_AUTONOMY`). Surfaced in `/setup`.
- New repro `tests/repros/autonomy-posture.sh` (Rule 35 presence + default=no-injection + balanced/autonomous directive emission, driven via the picker-gating KT_CONFIG-stub technique); 22 repro suites green.
- **Distribution note:** editing the plugin-managed `working-rules.md` means every existing user sees a Rule 35 diff prompt on their next `/setup` — intended, benign, not silent. **Ports:** Rule 35 reaches all ports via the shared template; the SessionStart injection is Claude-Code-canonical.

## 2.34.0 — 2026-06-21

**New skill: `/recap` — read-only orientation.** A scannable `What / Where / Status` table of *what just happened*, to situate the user at a glance. The orient-side counterpart to `/handoff` (which packages state for the next reader) — `/recap` re-orients the *current* reader. Distinct from `/retrospect`: recap summarizes, never validates/judges (it may *offer* to escalate to `/retrospect`, never runs verdict work).

- **Five modes** dispatched by input: `/recap` (this session — conversation synthesis) · `/recap arc` (the last product arc — from the nearest `PROGRESS.md`'s most recent heading; states the inferred boundary) · `/recap commit [<hash>]` (`git show`) · `/recap push` (`git log @{push}..HEAD` — what I sent up) · `/recap pull` (`git log ORIG_HEAD..HEAD`, reflog fallback if stale — what came down to me; always prints the resolved range).
- **push vs pull** are surfaced as opposites: push = my commits sent up; pull = others' commits I merged.
- **Read-only by construction:** `allowed-tools: Read, Glob, Grep, Bash` — `Write`/`Edit` deliberately excluded so the runtime cannot write even if prose drifts. No logs, no files; the one pure-read skill in the orient/capture family.
- New repro `tests/repros/recap-modes.sh` (asserts 5 modes + pull resolution + the consistent table + the no-Write invariant); 21 repro suites green. **Ports:** Claude-Code-canonical (git modes are Bash-native); not added to other ports this round.

## 2.33.0 — 2026-06-21

**`/intake` consolidation — `/clip`, `/clip-thread`, `/extract-doc` retired into `/intake`; clippings review gap closed.**

- **One capture command.** `/intake` now dispatches by input shape: a single URL or text snippet **clips whole** to `intake/clippings/`; files/dirs/globs **bulk-scan** into the backlogs; `/intake extract <source>` **decomposes** a source (incl. a `~~docs`-MCP doc) into backlog entries; `/intake doc <source>` captures the 5-section reflection artifact; `/intake thread <id>` pulls a chat/email thread via `~~chat`/`~~email` MCP (and auto-detects a chat/email URL). Only `extract`/`doc`/`thread` need a keyword — sources with a detectable shape route automatically.
- **Behavior change:** a bare URL now CLIPS WHOLE (previously `/intake <url>` mined into backlogs). Mine a single URL via `/intake extract <url>`, or let `/audit-knowledge` decompose the clipping later.
- **Retired (archived per Rule 6, not deleted):** `/clip`, `/clip-thread`, `/extract-doc` moved to `skills/.archived/` with pointer headers; their trigger phrases are absorbed into `/intake`'s description so discovery survives. Bare-slash collision set drops 24 → 21.
- **`/audit-knowledge` Step 2f (Review Clippings) — NEW.** Audit never scanned `intake/clippings/`, so clipped items (and hand-dropped files) were never reviewed — `/clip`'s "reviewed at next audit" was a dead-end. Step 2f (modeled on the subagent-captures step) now scans clippings, routes extractable content to the backlogs, and ledger-clears processed clippings to `archive/audit-{date}/clippings/`.
- **MCP modes are Code-native** once the bundled `~~chat`/`~~docs` MCP is authenticated — `thread`/MCP-doc surface an authenticate prompt (not a Cowork redirect).
- New repro `tests/repros/intake-dispatch.sh` (grammar precedence + Step 2f presence + retirement + no-dangling-ref gate); 20 repro suites green. **Ports:** Claude-Code-canonical; the bare-slash removal must propagate to cowork/codex/cursor/antigravity at the next parity pass.

## 2.32.0 — 2026-06-21

**SESSION.md multi-session ledger + nested-workspace routing fix.** Two changes to the `SESSION.md` producer (Claude-Code-only; gated on `session_state`).

- **Multi-session ledger.** A project's `SESSION.md` now holds N sessions instead of last-writer-wins clobbering. The newest unconsumed handoff stays in the front-matter + `## Next session prompt` (atlas's single-active view, unchanged); prior sessions are demoted into a new `## Prior sessions` body section that the aria-atlas parser ignores by construction (it stops at the first `## ` after the prompt). **Keep-until-consumed:** a `/handoff` demotes the prior active entry and prunes any already-`consumed` entry; a resume (first-edit on the project) stamps the prior handoff `consumed`; `/wrapup` prunes consumed entries without adding one for itself. **Nothing unconsumed is silently lost.** New `lib-session-state.sh` helpers: `kt_ss_ledger_add` / `kt_ss_ledger_mark_consumed` / `kt_ss_ledger_prune` / `kt_ss_read_active_sid` (all temp-file+mv, fail-safe). The consume-stamp lives in `post-edit-check.sh` inside the existing once-per-(session,project) guard, so it fires once per resumed root, not per edit.
- **Age relevance prompt.** A saved resume prompt older than the new `session_stale_days` config key (default 7) triggers a "still relevant? [resume / archive / keep]" prompt at session start instead of being presented as live. Prompt-only — never auto-evicts (latched-state discipline). `archive` moves the entry under a `## Archived sessions` heading (also atlas-ignored).
- **Nested-workspace routing fix.** `kt_ss_find_root` previously only rejected a `$HOME`-direct-child container, so nested workspace-index roots (a directory that indexes child projects) wrongly received a `SESSION.md`. Now a root carrying an `aria_workspace_root: true` CLAUDE.md line or a `.aria-workspace-root` sentinel is skipped; the walk continues to the nearer real sub-project root. The wrapup/handoff Step 1 skill prose already used the equivalent semantic check — the hook and skill now agree.
- **Contract-safe by construction:** zero aria-atlas changes; existing session-contract fixtures untouched (only a new `handoff-multi-session.SESSION.md` fixture added). New repro sections I (routing), J (ledger), K (consume), L (atlas-isolation guard). 19 repro suites green.
- **Ports:** Claude-Code-canonical only; cowork/codex/cursor/antigravity tracked-drift (SESSION.md producer is Bash + Claude-Code-only, as since v2.22.0).

## 2.31.0 — 2026-06-17

**New skill: `/interview` — elicit knowledge through dialogue.** The existing capture family is all *harvest*-based — `/extract` reads the current conversation, `/intake` scans files/URLs, `/clip` saves a snippet, `/meeting-notes` folds a transcript. None of them draw out knowledge that lives only in your head. `/interview` fills that gap: it *asks you questions*, and the answers become the staged knowledge. Modeled on the `grill-with-docs` / `deep-interview` Socratic pattern.

- **Three modes** (`/interview <mode>`):
  - `project` — scope a new project/build (problem · users · scope-in/out · constraints · stack · success · risks) → `intake/projects/{date}-{slug}.md`
  - `knowledge` — get a topic out of your head into the KB (claim · basis · confidence · contested · connections · what-would-change-my-mind) → `intake/interviews/{date}-{slug}.md`
  - `deep-dive` — comprehensively extract the rationale behind an existing-but-undocumented system you built; questions are evidence-cited, clustered by leverage, and hunt negative space ("what did you deliberately NOT build?") → `intake/interviews/{date}-{slug}.md`
- **Cadence chosen in-session** (not a flag): `socratic` (one question at a time, adaptive) or `battery` (research-then-present a full clustered question set you answer at once). The skill recommends a cadence and accepts an override.
- **`deep-dive` requires a basis** (`--ground=<path|glob|url>[,...]`) — an explicit early-return gate stops it from asking questions until you point it at code, a doc, a plan, a project, a data file, or a URL. The gate *is* deep-dive's identity; without a basis it would just be `knowledge` mode.
- **Stages for manual review**, never auto-promotes. `/audit-knowledge` scans a fixed set (the four backlogs + `intake/ideas/`) and does not sweep `intake/projects|interviews/` — so `/interview` output follows the `/meeting-notes` model: you promote it later by hand or via `/extract`.
- **Process:** brainstormed → spec → `/prospect` (PROCEED-WITH-CHANGES) → plan → `/prospect` (PROCEED) → executed. The pre-mortems caught a falsified spec claim (the `/audit-knowledge` review path) and prevented an unnecessary second file (banks are ~10 lines; the skill is 148 lines total, single-file).
- **Skill-budget Gate B:** summed skill-discovery surface 15,846 B (budget 18,944) — 3,098 B headroom.
- **Ports:** Claude-Code-canonical only; cowork/codex/cursor/antigravity stay tracked-drift (re-sync in a coordinated parity pass).

## 2.30.1 — 2026-06-15

**Skill-discovery surface trim (~480 tok / ~11%), zero capability loss.** Continues the v2.30.0-codex.0 alias-skill removal: the per-session skill-discovery fixed cost had grown to ~4,364 tok (largest fixed cost, driven by v2.29.0's two review skills). This trims it back to ~3,884 tok by relocating non-dispatch bytes out of frontmatter `description:` fields — the descriptions exist for natural-language dispatch; documentation belongs in the skill body (read only when the skill fires, off the per-session surface).

- **Tier 1 — ADR-094 parenthetical (24 skills):** shortened the repeated `(Claude Code variant — bare-slash canonical when both ports loaded; see ADR-094.)` (~84 B each) to `(Code port — ADR-094.)` (~22 B). The cross-port ownership rule is *enforced by the Runtime Gate in each skill body* (verified present 24/24), not by the description text — so no enforcement is lost. `aria-assist` keeps its scheduler-specific variant (carries dispatch-relevant info).
- **Tier 2 — mechanism-narration (2 skills):** compressed the internal `→` pipeline narration in `/readiness-audit` and `/foundational-review` descriptions to one-clause summaries; the full pipelines remain documented in each skill's body (verified). Kept all dispatch-critical content: intent, sibling-contrast clauses, and the complete Triggers lists.
- **Verified:** skill-discovery surface 17,458 → 15,537 B (~4,364 → ~3,884 tok); `release.sh` Gate B passes (15,537 ≤ 18,944 budget). Pre-mortemed via `/prospect` (PROCEED-WITH-CHANGES; the one guard — body-pipeline-coverage before trimming Tier 2 descriptions — was verified before execution).
- **Ports:** Claude-Code-canonical only; cowork/codex/cursor/antigravity stay tracked-drift (re-sync in a coordinated parity pass).
- **Docs:** `docs/value-analysis.md` cost surface refreshed to the post-trim figure.

## 2.30.0-codex.0 — 2026-06-11

**Codex parity pass for the v2.29/v2.30 review-and-release surfaces.** The OpenAI Codex port now tracks canonical `plugin-claude-code` v2.30.0 where Codex has an equivalent runtime surface.

- **Add:** `/foundational-review` and `/readiness-audit` to `plugin-openai-codex/skills/`, with ADR-094 Claude/Cowork runtime gates stripped and the canonical process doc bundled at `skills/foundational-review/foundational-review-chain.md`.
- **Keep explicit non-equivalents:** `/statusline` remains absent because Codex has no plugin statusline/usage-percentage payload. `/aria-assist` and the `pm-*` scheduler scripts remain absent because this Codex plugin surface has no bundled launchd/headless scheduler equivalent yet.
- **Release path:** `release-codex.sh` now runs the port-drift report gate like the canonical release path and removes an existing zip before rebuild so removed files cannot linger in an appended archive.
- **Drift checker:** `check-port-drift.sh` normalizes `-codex.N` and `-cursor.N` prerelease suffixes when comparing a port version against its canonical parity target, avoiding false `lag` rows for parity-aligned port releases.
- **Tests:** Codex port suite expanded to assert the review skills ship, ADR-094 gates do not leak, `/aria-assist` remains documented as non-equivalent, and statusline remains documented as non-equivalent. Focused `port-drift-check.sh` repro covers prerelease suffix normalization.
- **Build:** `./release-codex.sh` produced `aria-knowledge-codex-2.30.0.zip` plus stable alias `aria-knowledge-codex.zip` (149 files, tests excluded).
- **Remove the alias skills across all ports** (`/knowledge-audit`, `/config-audit`, `/share-audit` — pure aliases of `/audit-knowledge` / `/audit-config` / `/audit-share`). They charged every session's skill-discovery surface for zero capability. The slash-forms still route — folded into each canonical audit skill's description trigger list (`Also invoked as '/knowledge-audit'.`) — so muscle memory is preserved; only the separate skill dirs are gone. Canonical surface 17,979 → 17,458 B; cowork summed descriptions → 8,489 (under the 8,500 warn). Antigravity + cursor regenerated from canonical; codex folded in-port. Same version numbers (folded into this release, no bump).

## Cursor port 2.35.2-cursor.0 — 2026-06-22

**Cursor parity pass for canonical v2.35.2.** Brings `plugin-cursor-template/` to equivalent skill + hook coverage with `plugin-claude-code` v2.35.2 where Cursor has an equivalent runtime surface.

- **Add:** `/interview`, `/recap` compiled into `aria-commands.mdc`.
- **Consolidate:** retired `/clip`, `/clip-thread`, `/extract-doc` — folded into `/intake` (modes `clip`, `thread`, `extract`, `doc`).
- **Sync:** `/audit-knowledge` Step 2f clippings graduation + image extraction sub-flow; `/index` recursive `references/` scan; Rule 35 + `autonomy` config + SessionStart directive.
- **Sync:** SESSION.md multi-session ledger (`lib-session-state.sh`), workspace-root routing, `session_stale_days` resume/archive prompt; handoff consume-stamp in `post-edit-check.sh`.
- **Sync:** hook scripts + `knowledge/` template rsync @ v2.35.2 (`references/` tier, `working-rules.md` Rule 35).
- **Keep explicit non-equivalents:** `/statusline`, `pm-*`, PreCompact transcript hooks, Rule 22 `permissionDecision: deny`, v2.30 deny-rate circuit breaker (Cursor advisory enforcement only).
- **Build:** `./release-cursor.sh` → `aria-knowledge-cursor-2.35.2.zip` + stable alias `aria-knowledge-cursor.zip` (not run this pass).

## Cursor port 2.30.0-cursor.0 — 2026-06-11

**Cursor parity pass for canonical v2.30.0.** Brings `plugin-cursor-template/` to equivalent skill + hook coverage with `plugin-claude-code` v2.30.0 where Cursor has an equivalent runtime surface.

- **Add:** `/foundational-review`, `/readiness-audit` compiled into `aria-commands.mdc`; bundled process doc at `knowledge/approaches/foundational-review-chain.md`.
- **Add:** `/wrapup snap` + `/handoff snap` (snap runs Cursor-native `/snapshot` task-boundary capture instead of `/extract`).
- **Add:** `session_start_project_picker` + `projects_labels` config keys + SessionStart project menu in `session-start-check.sh`; path-boundary fix in `kt_project_for_path`.
- **Sync:** hook scripts from canonical (excluding Code-only: PreCompact, statusline, pm-*, deny circuit breaker); `knowledge/` template rsync @ v2.30.0.
- **Keep explicit non-equivalents:** `/statusline`, Rule 22 `permissionDecision: deny`, v2.30 deny-rate circuit breaker (Cursor advisory enforcement only).
- **Build:** `./release-cursor.sh` → `aria-knowledge-cursor-2.30.0.zip` + stable alias `aria-knowledge-cursor.zip` (95 files).

## 2.30.0 — 2026-06-11

**Structural consolidation — self-enforcing gates replace prose-and-vigilance at the three points where failure had already recurred.** A foundational review found the two highest-stakes surfaces (Rule 22 enforcement; the five-port distribution) governed by hand-vigilance rather than mechanical checks. This release adds the structure, with no user-visible change except a degraded-mode warning banner.

- **Add: deny-rate circuit breaker in `pre-edit-check.sh`.** Converts the "confident-no deny loop" failure class (a transcript-format change that parses cleanly but shifts semantics → `no` → deny → editor deadlock; the Opus 4.7 split-message and Fable 5 dropped-text incidents) from fail-closed deadlock into self-healing fail-open. A per-session counter (`${TMPDIR}/aria-r22-denies-<session_id>`; falls back to the transcript basename; disabled if neither resolves — never a shared cross-session counter) trips after **3 consecutive denials with zero intervening compliant edits**. While tripped, edits are **allowed with a loud `systemMessage`** (the same fail-open-LOUD philosophy as the existing "unknown" branch — enforcement is never lost silently). A single compliant edit deletes the counter and restores blocking enforcement. Model-agnostic — supersedes per-model parser patches.
- **Add: release gates in `release.sh`** (parity with `release-codex.sh`, which already gated). **Gate A** runs `tests/run.sh` + `plugin-claude-code/tests/run.sh` and aborts on any failure. **Gate B** sums the frontmatter-`description:` bytes across `skills/*/SKILL.md` (the always-on per-session discovery cost) against `ARIA_SKILL_BUDGET` (default **18944**; aborts with the total + 3 largest on a breach; raise the default deliberately in the commit that adds a skill). **Gate C** runs the port-drift checker, report-only this release (TODO v2.31.0: make fatal). Also **fixes** a latent bug — the canonical zip shipped `plugin-claude-code/tests/` (no exclusion + `zip -rX` appending onto a stale archive); adds `--exclude='tests/'`, a verify step asserting zero `tests/` entries, and a clean rebuild (`rm` before zip).
- **Add: machine-readable port-parity ledger.** `PORT-LEDGER.json` (repo root) records per-port `{version, parity_target, last_parity_pass, sla, surfaces:{path:sha256}}` for the five ports; `bin/check-port-drift.sh` recomputes surface hashes and reports `ok`/`drifted`/`missing`/`within-SLA` plus the antigravity `version.txt`-vs-`plugin.json` version-pair trap (modes: default table, `--quiet`, `--update <port|all>`). Replaces the CLAUDE.md footer's prose "tracked-drift" narration with a mechanical check. `sla` ships `undeclared` (SLA values are a separate gated decision); drift on an undeclared port is shown but tolerated so the check does not flag pre-existing version lag.
- **Tests:** two new repro suites (`r22-circuit-breaker.sh`, `port-drift-check.sh`); the two existing hook repros isolate `TMPDIR` per run so the breaker counter can't accumulate across runs; a stale statusline-session-start fixture fixed (19 repro suites + 35 plugin tests green). `docs/release-validation.md` gains a Release gates section.
- **Ports:** Claude-Code-canonical only; cowork/codex/cursor/antigravity tracked-drift (now recorded in `PORT-LEDGER.json` rather than prose). No port re-sync this release.

## 2.29.0 — 2026-06-11

**Two new review skills — `/foundational-review` + `/readiness-audit` — productizing the foundational review chain.** A decision-anchored foundational review genre (distinct from code review, retrospective, and plain audit) plus its recurring surface-audit sibling. Both mirror `/prospect`'s structure and **transclude a single canonical process doc** rather than forking its content into the SKILL bodies.

- **Add: `/foundational-review <scope-root> [--decision "..."] [--extend]`** — verdict-led foundational review (sections A–F + named premises + irreversibility inventory) → design spec (D-decisions + gates) → cold-executable plan (owner routing, default executor) → composed `/prospect` with amendments applied **in place** → commit + paste-ready executor kickoff. **Requires a named irreversible decision** (freeze / format-or-spec tag / public flip / major re-scope) — with none, it redirects to `/prospect` or `/readiness-audit` rather than running. Bakes in: the reviewer-model effort ladder, the coupling-mechanism grouping heuristic for multi-repo families, a pairing check (run the audit first on ship/freeze/flip), and a pre-commit failure-mode self-check. `--extend` adds the system-design assessment + waves roadmap chain.
- **Add: `/readiness-audit <scope-root> [--for "<event>"]`** — "is it clean/legal/consistent to ship for THIS event?" Parallel per-surface exploration → **controller re-verification of every load-bearing agent claim** with a correction trail → tiered (Tier 0/High/Medium/Low) findings each with a verified Evidence cell → conceptual observations → phased remediation (findings are **not** a shipping list) → end-to-end verification recipe → gates via `AskUserQuestion`. **Read-only probes only**, with a mandatory artifact `git diff --stat` check before staging. No decision anchor required.
- **Add:** plugin-bundled canonical process doc at `skills/foundational-review/foundational-review-chain.md` (genericized, public-clean). Both skills read it at Step 1, **preferring a user's richer copy at `<knowledge_root>/approaches/foundational-review-chain.md`** when present, else the bundled copy — so a fresh install is self-contained (no broken reference) and a user's promoted version still wins.
- **Docs:** `/help` command table + Model Recommendations row; README prose + capability table.
- **Ports:** Claude-Code-canonical only. The cowork/codex/cursor/antigravity ports are tracked-drift for a later parity pass (the cowork port's 9000-char summed-description cap is full — a cowork variant needs a coordinated trim pass).

## 2.28.1 — 2026-06-10

**Statusline shows the reasoning-effort level after the model name.** The `/effort` setting (low/medium/high/xhigh/max) now renders as a compact letter suffix on the model segment — e.g. `Opus 4.8 (1M) H` at `/effort high`. Verified the Claude Code statusline JSON exposes `.effort.level` (reflects live mid-session `/effort` changes; absent when the model has no effort parameter).

- **Add:** `statusline-meter.sh` parses `.effort.level` (jq tier) and maps it to `L` · `M` · `H` · `XH` · `MX` (max→`MX` to avoid colliding with medium's `M`), appended after the model name in the model-colored segment. No suffix renders when `.effort.level` is absent.
- **Correctness:** the suffix is display-only — `$model` stays bare so the state-snapshot (`{model:…}` consumed by the usage-inject + SessionStart readers) records the raw model name, not the effort-suffixed one.
- **Docs:** `/statusline` skill example now shows `Fable 5 H` + a bullet documenting the `L/M/H/XH/MX` mapping; demo payload gains an `effort` field. Script header documents the new consumed field.
- **Install:** re-run `/statusline` to refresh the installed copy (`~/.claude/aria-statusline-meter.sh`) — the running status line uses that mirror, not the repo source.
- **Ports:** Claude-Code-only (the status line is a Code feature; antigravity/codex/cursor/cowork don't ship the meter).

## 2.28.0 — 2026-06-10

**`snap` mode for `/wrapup` + `/handoff` — defer knowledge synthesis when context is high.** A new mode that runs the full silent close-out/handoff (summary, PROGRESS, CLAUDE.md, memory, commit — plus the next-session opener for `/handoff`) but archives the raw transcript via `/snapshot` for later extraction **instead of** running `/extract` now. `/extract` is the expensive, compaction-risky step; when context is near-full, snap preserves the transcript cheaply (a bash file copy) so a later `/extract` or the next `/audit-knowledge` digest pass can synthesize knowledge when context isn't a constraint. Definitionally minimal: **`snap` ≡ `auto` + one swap** (`/extract` → `/snapshot`); it inherits all of auto's silent/implicit-yes behavior and overrides exactly the capture step.

- **Add:** `/wrapup snap` — third mode (peer to default + `auto`). Parses in Step 0; every per-step auto-conditional now reads `If mode = auto (or snap)`; Step 8 (renamed "Capture Session Knowledge") branches snap→`/snapshot`, auto→`/extract`. Runtime gate and Rules updated; closing report notes the deferred capture.
- **Add:** `/handoff snap` — fourth mode (peer to default + `auto` + `brief`). Parses in Step 0; Step 4 review + Step 5 apply now include snap alongside auto; Step 6 (renamed "Capture Session Knowledge") branches snap→`/snapshot`, auto→`/extract`. The next-session opener is still the headline artifact (snap is NOT brief — it produces the full package + opener + commit). Checklist + report + Rules updated.
- **Invariant:** snap **defers, never drops** capture — the snapshot always runs (no skip path, same as auto's "extract always runs" rule). snap is otherwise byte-for-byte auto behavior (silent, local commit only, never push). `/snapshot` requires Bash, which the existing Step-0 runtime gate already guarantees.
- **Docs:** `/help` table advertises `/wrapup [auto|snap]` and `/handoff [auto|brief|snap]`.
- **Ports:** Claude-Code-canonical only. The cowork/codex/cursor/antigravity `/wrapup`+`/handoff` are tracked-drift for a later parity pass (cowork's snap would call its 3-path `/snapshot`).

## 2.27.2 — 2026-06-10

**Fix the Fable-5 guidance: difficulty is the trigger, not context size.** The v2.27.1 notes justified reaching for Fable 5 partly via "the 1M window" — but Opus 4.8 *also* has a 1M context window, so window size is not a Fable-vs-Opus differentiator and the framing would mis-route large-but-tractable work to a 2×-cost model. Re-anchored both notes on raw capability/judgment.

- **Docs:** `/handoff` skill — the Fable rubric note now triggers on extreme *difficulty* (novel architecture, gnarly cross-system debugging, high-asymmetric-failure-cost reasoning), explicitly states Fable and Opus share the same 1M window, and keeps large-but-tractable tasks on `Opus`.
- **Docs:** `/help` skill — the Fable note now leads with capability/judgment (not context), and reframes the `/codemap create` "large-context variant preferred" qualifier as legacy (any current top-tier model, Opus 4.8 included, already carries 1M).
- **Ports:** Claude-Code-canonical only (same scope as 2.27.1).

## 2.27.1 — 2026-06-10

**Fable 5 readiness — model-tier prose updated for the new tier above Opus.** Anthropic's Fable 5 (`claude-fable-5`, displayed "Fable 5", 1M-token context) is the first capability tier *inserted* above Opus since ARIA's model-recommendation prose was written. The plugin's runtime is already model-agnostic (the statusline meter reads `model.display_name` dynamically; usage/context hooks are percentage-based), so this is a docs-only pass with no code changes.

- **Docs:** `/handoff` skill — added `Fable` to the de-version family list (both copies) and the effort-ladder support clause; added one advisory note that `Fable · xhigh` replaces the top row's `Opus · xhigh` when the hardest first action also needs the 1M window (large-repo `/codemap`, multi-doc synthesis). Rubric rows unchanged; `Opus · high` stays the uncertainty fallback.
- **Docs:** `/help` skill — added a note after the Model Recommendations table positioning Fable as the step-up top tier (and noting the "large-context variant preferred" `/codemap create` qualifier is moot on Fable's 1M window). Table rows unchanged.
- **Docs:** `/statusline` skill — refreshed the example output + test payload from `Opus 4.8` to `Fable 5` (cosmetic; the meter script is dynamic and untouched).
- **Ports:** Claude-Code-canonical only. The `plugin-antigravity` skill mirror (handoff/help/statusline) is tracked-drift for a later parity pass; codex/cursor/cowork carry no model tables.

## 2.27.0 — 2026-06-10

**ARIA Assist morning-run schedule surfaces in aria-atlas (read-only) + a global status overlay.** The `/aria-assist` launchd schedule now writes a small global `.aria-assist.json` overlay next to the digests, which aria-atlas reads to render a read-only "Morning run" card (ON/OFF · time · last-run). Enable/disable stays on the aria side (`pm-schedule.sh` via `/setup`); atlas never shells to `launchctl` — preserving its standalone portability.

- **Add:** `apm_write_assist_status` (+ `apm_assist_status_path`) in `pm-lib.sh` — `jq` deep-merge writer for `<pm_digest_dir>/.aria-assist.json` (create-if-absent, preserves sibling sections).
- **Add:** `pm-schedule.sh` writes the `schedule` section on install (`enabled:true` + time + label) and flips `enabled:false` on `--uninstall` (file retained so atlas can show OFF).
- **Add:** `pm-morning-run.sh` records a `lastRun` section (timestamp, result, digest date, summary) after each run.
- **Fix:** `pm-schedule.sh` install crashed at any hour ≥ 08 (`printf '%d'` treated a leading-zero hour like `08` as invalid octal); now base-10 coerced via `$((10#$HOUR))`. Latent because the shipped default `07:30` parses as valid octal.
- **Fix:** removed the `/wrapup` token from the `/handoff` skill description so typing `/wrapup` no longer surfaces `/handoff` in the slash-command picker.
- **Test:** revived the `pm-*` repro harness into `plugin-claude-code/tests/` (it had shipped untested since v2.25.0) — 35 assertions green, incl. the new overlay cases.
- **Docs:** `/setup` schedule step notes the aria-atlas surfacing. The aria-atlas reader/endpoint/card live in the aria-atlas repo.
- **Ports:** Claude-Code-canonical only (the schedule is Bash + macOS launchd); other ports tracked-drift.

## 2.26.0 — 2026-06-06

**Opt-in, non-blocking SessionStart project picker.** Multi-project users (a parent dir like `~/Projects` holding sibling project folders) can have ARIA suggest a project menu at session start, generated from `projects_list` — replacing hand-written `settings.local.json` SessionStart hooks that duplicated and drifted from the configured roster.

- **Add:** two config fields, both gated by existing `projects_enabled`: `session_start_project_picker` (bool, default `false`) and `projects_labels` (optional `tag:Label` display map; empty ⇒ bare-tag menu).
- **Add:** `kt_project_menu` helper in `config.sh` (pure function: `projects_list` + `projects_labels` → menu string).
- **Add:** gated, **non-blocking** picker block in `session-start-check.sh` — suggests `'Which project today? …'` only when the opening message doesn't already name a project/task AND CWD isn't already inside a configured project (that case stays `auto_load_project_context`'s). On selection, reads the project's `CLAUDE.md`/`PROGRESS.md`. Never blocks.
- **Add:** `/setup` questions for both fields (project tier); `CONFIG.md` + README documentation; ADR-100.
- **Path resolution:** inline `pm_projects_root` read (default `~/Projects`), the same key ARIA Assist uses; a canonical `KT_PROJECTS_ROOT` unification is deferred to its own coordinated ADR (backlogged).
- **Migration:** after enabling, remove any custom SessionStart project-prompt hook from `.claude/settings.local.json` (ARIA does not edit personal settings).
- **Ports:** Claude-Code-canonical only; other ports inherit the inert config keys safely (named-key parse ignores unknowns) — hook-block port-out is tracked-drift.

## 2.25.2 — 2026-06-06

**Superpowers is now a recommended companion, surfaced in `/setup`.** ARIA is the knowledge + edit-discipline layer; [Superpowers](https://github.com/obra/superpowers) is the complementary process-discipline layer (brainstorming, `writing-plans`, `executing-plans`, TDD, subagent-driven development). They interlock into a full plan → `/prospect` → build → `/retrospect` loop, and ARIA already stores plans/specs in the `docs/superpowers/{plans,specs}/` convention.

- **Add:** `/setup` **Step 5c** — detects whether Superpowers is installed (same idiom as the explanatory-output-style check), recommends it if absent with the verified install command (`/plugin install superpowers@claude-plugins-official`), and reports the outcome in the Step 8 summary. **Strongly recommended but optional** — ARIA never depends on Superpowers and no skill is gated on it.
- **Add:** README "Works Well With Superpowers" section describing the interlock.
- **Ports:** Claude-Code-canonical only; other ports tracked-drift (separate parity pass).

## 2.25.1 — 2026-06-06

**SessionStart token trim — ~11% smaller injection, zero enforcement/behavior change.** The SessionStart guidance block had grown to ~1,270 tokens as features shipped; this trims it to ~1,120 with no loss of any rule.

- **Change:** the **TASK BUDGET** guidance emitted *both* the "usage snapshot exists → read it" and the "no snapshot → watch for strain" branches every session, but only one is ever true — and the two read as self-contradictory. The hook now gates on whether the (account-keyed, sticky) status-line snapshot exists and emits only the applicable branch; the UUID-bearing path is stated once instead of twice, and the staleness/scope rules (re-read fresh; 5h/7d stale past `resets_at`; `context_pct` unknown on `session_id` mismatch or null) are preserved verbatim-in-meaning but tightened. ~588 B saved on this segment.
- **Change:** the **CODEMAP Found** report now shows full staleness detail only for stale / possibly-stale / unknown-date maps and collapses current maps to a `+N current: name, name` tail (current maps need no action). Preserves the "read its CODEMAP Directory section first" instruction.
- **Untouched:** the RULE 22 ORDERING enforcement block, the PreToolUse deny mechanism, and all INSIGHT CAPTURE / MEMORY PATHWAY / ARIA ACTIVE CONTEXT / SESSION STATE guidance.
- **Ports:** Claude-Code-canonical only; codex/cursor/antigravity SessionStart equivalents tracked-drift (separate sync pass).

## 2.25.0 — 2026-06-06

**ARIA Assist — morning product-management review across your portfolio (`/aria-assist`).** Incorporates the standalone aria-pm assistant into the plugin as a generic, publishable skill + `pm-*` bin scripts.

- **Add:** `/aria-assist` skill (`generate` / `review` modes). `generate` (headless-safe) reads a deterministic facts scan, deep-reviews **ACTIVE** projects (state · next action · ideas · proposed operator actions), applies logged light-writes, and writes a dated digest. `review` (interactive) walks the digest and executes approved proposals. A bare `/aria-assist` auto-decides via `pm-mode.sh`.
- **Add:** `bin/pm-{lib,collect,notify,mode,morning-run,schedule}.sh` (POSIX sh). `pm-collect.sh` scans the **`projects_list`** roster (the full portfolio = the scan universe) and tier-classifies each project from git/PROGRESS recency + `SESSION.md` state into `facts.json` (`~/.claude/aria-pm-facts.json`); the tier filter narrows deep review to ACTIVE ones.
- **Add:** settings via new **`pm_*` keys** in `~/.claude/aria-knowledge.local.md`, read by a local `pm_cfg` helper (the shared `config.sh` is unchanged): `pm_active_max_days`, `pm_warm_max_days`, `pm_dormant_nudge_days`, `pm_light_writes`, `pm_idea_count`, `pm_digest_dir`, `pm_notify_desktop`, `pm_notify_imessage`, `pm_imessage_handle`, `pm_schedule_time`.
- **Add:** per-project **`PM-REVIEW.md`** producer output (ACTIVE projects only) — an atlas-readable sibling of `SESSION.md` (consumed read-only by aria-atlas; contract `aria-atlas/docs/TEMPLATE_PMREVIEW.md`).
- **Add:** optional `/setup` step + `bin/pm-schedule.sh` to install a macOS launchd morning job (`com.aria.morning`). **Claude Code / macOS only** — other ports run `/aria-assist generate|review` manually (no scheduler). Desktop banner is the always-works notifier; iMessage is best-effort (one-time Automation grant).
- **Authority model preserved:** light-writes (IDEAS-BACKLOG appends) are logged under "Auto-applied this run" and checkpoint-before-write (named-path commit, never `git add -A`); operator actions are only ever *proposed* in `generate` and execute in `review` after approval; never touches application code; won't propose acting on an `in-progress` (live) project.
- **Ports:** Claude-Code-canonical this release; codex/cursor/antigravity/cowork manual-only variants tracked-drift (separate sync pass).

## 2.24.3 — 2026-06-05

**Runtime-aware statusline account resolution + staleness/scope guards (ADR-099).** Fixes false/cross-account usage alerts when Claude Code runs **hosted inside Claude Desktop**.

- **Fix:** the meter, the `UserPromptSubmit` inject hook, and the SessionStart TASK BUDGET reader resolved the account from `~/.claude.json` — the *CLI* credential store, which is wrong under Desktop hosting (it reports the CLI login, not the session account). They now share `kt_resolve_account` (in `config.sh`, byte-mirrored into the standalone-copied meter), which keys the per-user account from runtime signals (`$PATH` `local-agent-mode-sessions` → `claude-code-sessions/<acct>/` lookup) under Desktop, and falls back to `~/.claude.json` for the CLI (v2.24.2 behavior preserved). Graceful-degrades (suppress) when Desktop-hosted but unresolvable.
- **Fix:** the inject hook no longer alerts on a 5h/7d figure whose window already reset (`now > resets_at`); `context_pct` (per-session) is trusted only for the matching `session_id` and a non-null (non-post-`/compact`) measurement.
- **Fix:** the SessionStart TASK BUDGET guidance now tells the agent to re-read the snapshot fresh and apply the same staleness/scope rules (closes the resume-after-hours stale-read + the context confabulation).
- **Add:** `refreshInterval: 30` in the `/statusline` wiring keeps 5h/7d values current during idle (no token cost, no extra alerts).
- Snapshot schema gains `runtime`, `session_id`, `seven_day_resets_at`; the account-email status-line segment renders only on the CLI runtime.
- **Ports:** statusline scripts ship only in `plugin-claude-code` (+ `plugin-antigravity`, which targets `~/.gemini/antigravity.json` and has no Claude-Desktop hosting → exempt). codex/cursor/cowork don't ship these scripts.

## Cursor port 2.24.2-cursor.0 — 2026-06-04

**Version alignment** — tracks `plugin-claude-code` v2.24.2. Canonical delta is **statusline-only** (per-account usage snapshot + email segment; Claude Code CLI). No Cursor port code or `.mdc` resync required. Release artifact: `aria-knowledge-cursor-2.24.2.zip` via `./release-cursor.sh`.

## Cursor port 2.24.1-cursor.0 — 2026-06-04

**Cursor port parity pass** — brings `plugin-cursor-template/` to equivalent coverage with `plugin-claude-code` v2.24.1. Release artifact: `aria-knowledge-cursor-2.24.1.zip` via `./release-cursor.sh`.

### Added — hooks (Cursor-native mappings)

- `afterFileEdit` → `post-plan-prospect-check.sh` (auto-prospect on plan writes; config `auto_prospect`)
- `afterShellExecution` → `post-push-retrospect-check.sh` (auto-retrospect on `git push`; config `auto_retrospect`)
- `subagentStart` → `subagent-start-selfreport.sh` (weaker than Claude — parent `agentMessage` only)
- `subagentStop` → `subagent-stop-capture.sh` (archive to `intake/subagent-captures/`)

### Added — scripts + config keys

- `lib-session-state.sh` + SESSION.md in-progress piggyback in `post-edit-check.sh` (gated on `session_state`)
- Config keys: `session_state`, `subagent_capture*`, `auto_prospect`, `auto_retrospect`, `retrospect_*`, `usage_alert_threshold` (default `off` in Cursor — no statusline)

### Changed

- **`port-skills-to-mdc.py` rewritten** — full-regenerates `aria-commands.mdc`, `aria-audit.mdc`, `aria-context.mdc`, and `aria-rule-22.mdc` from canonical v2.24.1 (preserves Cursor-native `/snapshot` + audit Step 2d + Rule 22 advisory hooks)
- Skill parity restored: `/index` ephemeral-tag exclusion, `/extract` Step 2.5 subagent sweep, `/wrapup`+`/handoff` SESSION.md + multi-root disambiguation, `/setup` reads `scripts/aria/VERSION`, Step 5b statusline skipped
- `post-edit-check.sh`: SESSION ledger key falls back to transcript-path hash when `sessionId` absent
- `knowledge/` template lockstep sync from `plugin-claude-code/template/`
- Planning-path globs extended to `docs/superpowers/{plans,specs}/`
- `session-start-check.sh`: reads `scripts/aria/VERSION`, SESSION STATE resume directive, stale in-progress ledger sweep

### Intentional Cursor gaps (no native equivalent)

- `/statusline` + `usage-threshold-inject` — Claude Code CLI status line only
- Rule 22 `permissionDecision: deny` — advisory edit-intent marker only
- `PreCompact`/`PostCompact` transcript archival — use `stop` → `task-boundary-captures/` instead
- `SubagentStart` additionalContext into subagent — Cursor hook surface is weaker
- `/handoff` model+effort recommendation line — Claude Code model selection concept

## v2.24.2 — 2026-06-04

- **`/statusline` meter — per-account usage state + account email label (Claude Code only):**
  - **Why:** Running two Claude accounts on one machine (e.g. Desktop on one, CLI `/login`-switched to another) shared a single `~/.claude/aria-statusline-state.json`. Last-writer-wins meant the `usage-threshold-inject` hook could read the *other* account's usage and fire a false "5-hour at 100%" alert in a session that was actually fine. The meter also gave no way to tell which account a status-line window belonged to.
  - **What:** (1) The meter now writes its snapshot to a **per-account** file, `~/.claude/aria-statusline-state-<accountUuid>.json`, keyed by `oauthAccount.accountUuid` read from `~/.claude.json` (which updates on every `/login` switch). `usage-threshold-inject.sh` and the SessionStart TASK BUDGET guidance resolve the same key, so each session only ever reads its own account's usage — the false cross-account alert is gone. (2) The meter appends the full **account email** as the last status-line segment (`… │ you@example.com`), placed last so a width-truncated line clips only the email, never the usage. Both degrade cleanly: API-key users (no `oauthAccount`) fall back to a `default` key and render no email.
  - **Why `~/.claude.json`, not `claude auth status`:** the status-line payload carries no account field (verified against the docs); a file read avoids spawning the Node CLI on every render.
  - **Tests:** `tests/repros/statusline-usage.sh` → 35 cases (per-account write, account-correct inject incl. the cross-account false-alert repro, email-segment render, no-`oauthAccount` degrade).
  - **Ports:** **all four ports synced to v2.24.2 parity this release.** The statusline feature is Claude Code-only (no status bar in the other runtimes) and rides dormant where a port mirrors all skills. plugin-antigravity (2.20.2 → 2.24.2) and plugin-openai-codex (2.20.2 → 2.24.2-codex.0) take a full multi-version catch-up (subagent capture, SESSION.md, auto-prospect/retrospect — all port-tested green); plugin-cursor-template → 2.24.2-cursor.0 (version alignment — see its own entry); plugin-claude-cowork → v1.1.5 (skills-only: `/index` ephemeral-tag exclusion + `/wrapup` picker fix; statusline + hook features N/A).

## v2.24.1 — 2026-06-04

- **`/statusline` meter — model label trim + am/pm reset clocks (Claude Code only):**
  - **Why:** Two readability papercuts in the v2.24.0 meter. The model label rendered the full `Opus 4.8 (1M context)` — the ` context` word is redundant in a width-constrained status line. And the 7-day window showed only a bare percentage (`7d 12%`) with no reset time, while the 5-hour window's reset rendered in 24-hour `↺07:00` form.
  - **What:** (1) The model label trims a trailing ` context)` suffix → `Opus 4.8 (1M)`. (2) Both reset clocks now render in 12-hour am/pm form, dropping `:00` on the hour: `↺7am`, `↺1:30pm` (5h was 24-hour `↺07:00`). (3) The 7-day window now shows its reset as **weekday + time** (`7d 12% ↺Fri 1pm`), reading the newly-consumed `rate_limits.seven_day.resets_at` field — the weekday is the decision-relevant dimension for a days-away window, where the 5-hour window stays time-only. Graceful degrade preserved: a window present without `resets_at` still renders its percentage with no reset suffix.
  - **Portability:** am/pm formatting is normalized in-script (drop leading zero, drop `:00`, lowercase meridiem) because no BSD/GNU `date` format specifier produces it directly; `reset_clock` (time) is the single formatter and `reset_when` (weekday + time) reuses it. Verified under both `sh` and strict `dash`.
  - **Tests:** `tests/repros/statusline-usage.sh` grows to 26 cases (model trim, 5h/7d am/pm, on-the-hour `:00`-drop, off-the-hour minutes, no-`resets_at` degrade), TZ-pinned for determinism. Also fixes a latent harness bug surfaced by the new cases — `strip_ansi` used a `\033` literal that BSD sed (macOS) treats as inert, so ANSI was never actually stripped there (older assertions passed only because their needles were ANSI-free substrings); the ESC byte is now injected at runtime.
  - **Ports:** tracked drift — the status line is a Claude Code-only surface. Not ported.

## v2.24.0 — 2026-06-04

- **`/statusline` — CLI status-line meter (Claude Code only, opt-in):**
  - **Why:** No at-a-glance context-window or plan-usage readout existed in the CLI. `/context` and `/usage` are on-demand commands; a persistent meter answers "how full is context?" and "how much of my 5-hour window is left?" without typing.
  - **What:** New `bin/statusline-meter.sh` renders `model │ context-bar % │ 5h % ↺reset │ 7d %` from the Claude Code status-line JSON (`context_window.used_percentage`, `rate_limits.{five_hour,seven_day}.used_percentage`), with green/yellow/red thresholds. New `/statusline [on|off|status]` skill copies the script to `~/.claude/aria-statusline-meter.sh` (stable across plugin updates) and merges a `statusLine` block into `~/.claude/settings.json` (existing keys preserved, backup at `settings.json.aria-bak`, JSON validated post-write). `/help` + `CONFIG.md` updated.
  - **Agent awareness (the session's Claude can know its own usage):** the meter also persists a snapshot to `~/.claude/aria-statusline-state.json` on each render — the only path by which the agent can see context/5h/7d, since no hook payload carries it. Default is **on-demand**: the SessionStart TASK BUDGET guardrail now tells Claude to read the snapshot when judging budget / before `/handoff`/`/wrapup`/compaction (was previously "Claude can't see usage"). Additive **threshold alert**: new `bin/usage-threshold-inject.sh` (`UserPromptSubmit` hook) injects a warning when context/5h/7d crosses `usage_alert_threshold` (new config key, default 80, `off` disables), band-gated (once per 5-pt band, escalates, rearms on drop) so it never spams. The hook is a silent no-op until the meter is installed.
  - **Setup integration:** `/setup` gains Step 5b (offer to install/refresh the meter, delegating to `/statusline`) and surfaces `usage_alert_threshold` in Advanced Options + the config template + Step 7b round-trip.
  - **Constraint:** a plugin manifest cannot register a main `statusLine` (only `agent`/`subagentStatusLine` are plugin-defaultable), so this is a one-time opt-in command, not automatic. jq-preferred with a graceful model-only degrade; 5h/7d render only on Pro/Max sessions after the first response.
  - **Tests:** `tests/repros/statusline-usage.sh` (17 cases — meter render/degrade/rounding, snapshot write, threshold-inject fire/silence/band-gating/off/no-snapshot).
  - **Ports:** tracked drift — the status line is a Claude Code-only surface (Cowork is skills-only; Codex/Cursor/Antigravity are other runtimes). Not ported.

## v2.23.0 — 2026-06-04

- **Deterministic `SESSION.md` `in-progress` marking via first-edit piggyback (Claude Code only, gated on `session_state`):**
  - **Why:** v2.22.0 marked `in-progress` by emitting a soft SessionStart instruction for Claude to execute once the project resolved. It proved unreliable — Claude routinely prioritized the user's task and skipped the write, so atlas never showed "in session" (the `handoff`/`wrapup` states worked because they come from explicit skill runs).
  - **What:** new `bin/lib-session-state.sh` (`kt_ss_find_root` + idempotent, body-preserving `kt_ss_mark_inprogress`) is now invoked from the existing `post-edit-check.sh` (PostToolUse:Edit|Write) **after** the scope-check response. It derives the project from the **edited file path** (works even when cwd is the `~/Projects` root) and writes `lastEvent: in-progress` itself. Guarded **once per (session, project)** via a `/tmp/aria-session-inprogress-<key>` ledger (key = `session_id`, falling back to a `transcript_path` hash), so there is **no per-edit rewrite/churn** and **no added context output**. The write preserves `currentFocus`/`nextAction`/`by` and the entire body (including any `## Next session prompt`), refreshes `at`/`branch`/`headCommit`, and ensures `SESSION.md` is gitignored.
  - **SessionStart change:** `session-start-check.sh` keeps the resume-offer half of the SESSION STATE directive (it must run before the first turn) and **drops** the now-redundant in-progress-write instruction. Stale ledgers swept (>1 day) alongside `aria-active-*`.
  - **Two guards (found via live dogfooding before release):** (1) the hook **skips when the edited file is itself a `SESSION.md`** — otherwise it would clobber `/handoff` and `/wrapup`'s own writes, flipping their `handoff`/`wrapup` state back to `in-progress`. (2) `kt_ss_find_root` **rejects the projects container** (a direct child of `$HOME` whose `CLAUDE.md` is the master index, e.g. `~/Projects`) — otherwise a loose file resolves the root as a "project" and writes a spurious root `SESSION.md`.
  - **Read-only sessions** (no edits) are not marked in-progress by design — the board shows the manifest base status. Other 4 ports: tracked drift (cowork is skills-only, no PostToolUse).
  - New tests: `tests/repros/session-state.sh` (15 cases — root resolution, container-reject, fresh create, refresh-preserve-body, idempotency, gitignore).

## v2.22.3 — 2026-06-04

- **`/index` Step 4 — ephemeral-tag exclusion (Claude Code canonical):**
  - **Why:** Step 4 promoted ANY freeform tag at ≥`freeform_promotion_threshold` files (default 3) to Known Tags. Session/phase/plan stamps (`s82`×8, `s75`×6, `s60`/`s86`/`s88`/`s111`, `phase-3`, `p-23`) recur across files so they hit the threshold, but they are not durable concepts — they surfaced repeatedly as "NEEDS-MIKE" noise in the 2026-06-03 `/audit-knowledge` 70th/71st-pass `/index --deep` runs.
  - **What:** Step 4 now drops candidates matching ephemeral patterns before applying the threshold — `^s\d+$` (session stamps), `^p-?\d+$` (work-item ids), `^phase-?\d+$`, `^plan-\d+[a-z]?$`, plus a literal denylist (`future-session-plan`, `soft-launch`). Patterns empirically grounded against the live corpus: no `s3`/AWS-S3 collision exists and 1-digit session stamps (`s4`/`s5`/`s6`) are real, so `^s\d+$` (not `\d{2,}`) is correct.
  - **Safety:** suppresses AUTO-promotion only — not a hard ban. The skipped set is emitted as a one-line note (visible, not silent) so a genuine concept caught by a pattern can be hand-added to Known Tags (a Known tag never re-enters the freeform pool). No config field added (Rule 13 — the hand-add override + documented list cover it).
  - **Ports:** tracked drift — `plugin-openai-codex`, `plugin-claude-cowork`, `plugin-antigravity` (`skills/index/SKILL.md`) and `plugin-cursor-template` (`.cursor/rules/aria-context.mdc`) NOT re-synced this change (quality-of-life index tweak, not a correctness fix). Re-sync on the next port-parity pass.

## v2.22.2 — 2026-06-02

- **Auto-prospect & auto-retrospect hooks (Claude Code only, opt-in, default off):**
  - `post-plan-prospect-check.sh` (PostToolUse:Write) — when `auto_prospect` is `nudge`/`run`, a plan written to `docs/plans/` or `docs/superpowers/plans/` offers/runs `/prospect file <path>`. `docs/specs/` excluded.
  - `post-push-retrospect-check.sh` (PostToolUse:Bash) — when `auto_retrospect` is `nudge`/`run`, a `git push` of ≥`retrospect_min_commits` commits to a `retrospect_branches` branch offers/runs `/retrospect range <old>..<new>`. Parses the range from `tool_response.stderr`; skips force-pushes, no-ops, below-threshold, and off-branch pushes.
  - New config keys: `auto_prospect`, `auto_retrospect`, `retrospect_min_commits`, `retrospect_branches`. Surfaced in `/setup`.
  - Other 4 ports: tracked drift (not re-synced).

## v2.22.1 — 2026-06-01

**SESSION.md producer — dogfood fixes (Claude Code only).** Two defects caught by running `/wrapup auto` against the installed v2.22.0:

- **Project resolution at a multi-project root.** `/wrapup` Step 1 (and `/handoff` via inheritance) now disambiguates: when cwd resolves to a workspace/multi-project root (e.g. `~/Projects`), it infers the active project from session context (files edited, repos committed, project named) instead of writing `SESSION.md` at the projects-root. Mirrors the SessionStart re-entry instruction's "which project" signal.
- **`SESSION.md` is gitignored, never committed.** The producer (`/wrapup` Step 6.5, `/handoff` 3f, the SessionStart instruction) now appends `SESSION.md` to the project's `.gitignore` (if a git repo and not already ignored) and never stages it — it's ephemeral per-session state read from disk by atlas; PROGRESS.md remains the durable narrative. Avoids multi-session churn/conflicts.

## v2.22.0 — 2026-06-01

**SESSION.md producer (Claude Code only).** Per-project `SESSION.md` current-state snapshot across the session lifecycle, gated by a new `session_state` config key (default **off**, surfaced in `/setup`).

### Added

- **`/wrapup`** writes a `wrapup`-state `SESSION.md` (Step 6.5) — blank next-session prompt.
- **`/handoff`** writes a `handoff`-state `SESSION.md` (draft 3f) — the next-session opener embedded **verbatim** in the `## Next session prompt` block (single source: same opener as the closing report).
- **`bin/session-start-check.sh`** injects a flag-gated SESSION RE-ENTRY instruction: after the project resolves, offers resume from a saved prompt (auto-resume when the project utterance includes `handoff`), then **light-touch-marks** `in-progress` (refreshes the header, preserves prior body).
- New `session_state` config key in `bin/config.sh` (default `false`, validated `true`/`false`); `/setup` surfaces it (Advanced Options bullet + Step 7 template + Step 7b round-trip; Step 7e auto-covers it via config.sh derivation).
- Contract: `aria-atlas/docs/TEMPLATE_SESSION.md` — three lifecycle states (`in-progress` / `wrapup` / `handoff`). Consumer: **aria-atlas** (read-only; never writes the file).

### Scope

- **plugin-claude-code only.** Codex / Cursor / Cowork / Antigravity ports NOT re-synced — tracked drift (the read-side is a SessionStart hook; per-runtime support unverified, Cowork is skills-only).
- The live-session JSON registry (`aria-atlas-sessions.json`) is intentionally **not** implemented (removed from aria-atlas; SESSION.md is now the single session-status source).

## v2.21.0 — 2026-05-31

**Subagent knowledge capture.** Knowledge generated inside subagent execution was being lost — only a subagent's final message returns to the parent, so its full transcript (discoveries, dead-ends, decisions) was discarded. This release captures it, under the standard capture → govern → promote model.

### Added — A-side: `SubagentStop` transcript archive (plugin-claude-code)

- New `bin/subagent-stop-capture.sh` (registered on `SubagentStop`) copies a finishing subagent's **own** transcript (`agent_transcript_path`, not the parent's `transcript_path`) into a new `intake/subagent-captures/` folder, gated to configured heavyweight `agent_type`s.
- **Sticky retention:** captures are body-preserved until an extraction processes them — never cleared on sight (distinct from pre-compact snapshots). `/audit-knowledge` gains a Step 2e (digest/detailed/skip, no bare-clear); `/extract` gains a Step 2.5 sweep that folds pending captures into its buckets and ledger-clears the processed ones.
- `/setup` creates/repairs `intake/subagent-captures/`; `template/intake/subagent-captures/.gitkeep` ships.

### Added — B-side: `SubagentStart` self-report (plugin-claude-code)

- New `bin/subagent-start-selfreport.sh` (registered on `SubagentStart`) injects a "surface durable findings before returning" instruction into configured routine `agent_type`s (default `Explore`), so their findings ride back in the return message for the parent's `/extract`. Validated empirically (2026-05-31) that `SubagentStart` `additionalContext` reaches the subagent's own context.

### Added — config keys

- `subagent_capture` (master toggle, default `true`, also gated by `auto_capture`), `subagent_capture_types` (archive set), `subagent_selfreport_types` (self-report set).

### Fixed

- `/wrapup` description no longer contains the word "handoff" (it referenced `/handoff` as the alternative). The skill picker matches on description, so typing `/aria-knowledge:handoff` surfaced `/wrapup` first. Reworded to keep the "not for passoff" anti-trigger without naming the skill.

### Scope

- plugin-claude-code only this release. Codex / Cursor / Antigravity ports deferred (each runtime's `SubagentStart`/`SubagentStop` support must be verified first).

## v2.20.4 — 2026-05-30

**`/handoff` next-session opener now recommends a model + effort.** The current session — which has the most context about what comes next — emits a one-line posture recommendation for the next session.

### Added — `Suggested next session:` line in the opener (plugin-claude-code)

- `skills/handoff/SKILL.md` Step 3e: the next-session opener template gains a `Suggested next session: {model · effort}` line (with a one-line rationale) directly under the `Resume …` line. Applies to **default + auto modes only** — brief mode (coworker prose, no resume mechanics) is unchanged.
- A rubric maps the next session's hardest first action → model + effort (`Opus · xhigh` for novel/ambiguous/high-stakes work down to `Sonnet · medium` for mechanical execution and `Haiku` for trivial lookups; `opusplan` when planning is the hard part).
- **De-versioned:** the line names only the model family (`Opus`/`Sonnet`/`Haiku`) — a bare family name denotes the latest version, so the rubric never goes stale on a model release (consistent with v2.20.3's de-versioning of shipped model references).
- The line is advisory (user selects via `/model` + `/effort`); it does not auto-set the model. Because Step 8 already echoes the full opener, the line reaches both the user (in the report) and the next Claude instance (on paste) with no second render site.
- Rules section documents the always-on invariant.

### Scope

- **Claude Code only.** Effort/model selection is a Claude Code concept that does not map cleanly to every runtime. The cursor / codex / antigravity / cowork ports are **not** re-synced in this release — a tracked follow-up, consistent with the v2.20.3 scoping precedent.

## v2.20.3 / cowork v1.1.4 — 2026-05-29

**Opus 4.8 readiness.** Hardens Rule 22 enforcement for the current model generation and de-versions stale model references that shipped to users.

### Changed — Rule 22 PreToolUse hook (plugin-claude-code)

- **Loud fail-open** (`bin/pre-edit-check.sh`): when the compliance detector can't evaluate an edit (`unknown` — a transcript/schema/runtime failure, which the model cannot reach by reasoning), the hook still allows the edit (no v2.10.5-style deadlock) but now emits a visible warning `systemMessage` so enforcement is never lost *silently*. Determinate marker-absent — including a marker placed only in a thinking block — still denies.
- **Planning-path fix** (`bin/pre-edit-check.sh`): the planning-path glob now recognizes `docs/superpowers/{plans,specs}`, so plan/spec docs get the abbreviated `[Rule 22 · Planning]` variant instead of being misclassified as full-impact edits.

### Added — regression guards

- `tests/repros/4-8-thinking-and-failopen.sh` + fixtures: lock the marker-must-be-visible-text deny contract, the loud fail-open, and the planning-path classification, so a future model/harness change fails a test instead of bricking the editor.

### Changed — de-versioned stale model references

- `/help` Model Recommendations table: capability tiers (Highest-capability Opus / Sonnet mid-tier) replace pinned "Opus 4.6 (1M context)" / "Sonnet 4.6"; exclusion reworded to "below Sonnet-equivalent capability."
- SessionStart MEMORY PATHWAY injected message + two present-tense comments: model-agnostic wording instead of "enhanced in 4.7."
- `working-rules.md` (both ports): the Rule "Why:" clause de-versioned to "modern Claude models'." Historical Origin / 4.7 references intentionally preserved (they document why the code is shaped as it is).

### Pending follow-up

- Downstream ports (cursor / codex / antigravity) mirror the canonical `/help` table, `working-rules.md`, and (codex/antigravity) the hook scripts. They are **not** re-synced in this release — scoped intentionally to Claude Code + Cowork. Re-sync via `port-skills-to-mdc.py` + `release-cursor.sh`, `release-codex.sh`, and `plugin-antigravity/build.sh` is a tracked follow-up.

## Cursor port 2.20.2-cursor.0 — 2026-05-27

**Cursor port parity pass** — brings `plugin-cursor-template/` to equivalent coverage with `plugin-claude-code` v2.20.2. Independent version file: `plugin-cursor-template/scripts/aria/VERSION`. Release artifact: `aria-knowledge-cursor-2.20.2.zip` via `./release-cursor.sh`. No changes to the canonical Claude Code plugin in this pass.

### Added — maintainer re-sync tooling

- `plugin-cursor-template/scripts/port-skills-to-mdc.py` — compiles canonical `SKILL.md` bodies into `.cursor/rules/aria-commands.mdc`; strips ADR-094 Runtime Gate blocks; adapts paths for Cursor (`AGENTS.md`, `.cursor/aria-knowledge.local.md`, Cursor Settings → MCP); idempotent upsert for MCP skill sections.

### Added — five MCP skills in Cursor `.mdc`

Compiled into `aria-commands.mdc` (Cursor-adapted, no per-skill Runtime Gates):

- `/clip-thread`, `/extract-doc`, `/meeting-notes`, `/digest`, `/sync-decisions`

### Added — `/intake doc` mode in Cursor

Doc-mode steps D1–D6 from canonical `intake/SKILL.md` now present in `aria-commands.mdc`.

### Changed — v2.20.2 wrapup/handoff invariants mirrored

- `/wrapup`: Wrapup Checklist, Session Wrapup Complete, ALWAYS invoke `/extract` in auto mode (no judgment-skip).
- `/handoff`: ALWAYS invoke `/extract` in default + auto (brief mode carveout preserved).

### Changed — `/extract` project detection prose

Longest-matching `projects_list` path wins (aligned with `scripts/aria/config.sh` v2.19.2 fix).

### Changed — docs

- `plugin-cursor-template/PORTING.md` — sync status @ 2.20.2, maintainer workflow.
- `plugin-cursor-template/AGENTS.md`, `QUICKSTART.md` — command table + session-end behavior.
- `CLAUDE.md` — Cursor Port section + updated project structure and workflow.
- `README.md` — Cursor install blurb + ports table version note.

### Intentional Cursor divergences (unchanged platform limits)

- No ADR-094 per-skill Runtime Gates (preamble-only note).
- Advisory Rule 22 via edit-intent marker (no transcript deny).
- No bundled `.mcp.json` — MCP via Cursor Settings.
- `task-boundary-captures/` via `stop` hook instead of PreCompact transcripts.

## v2.20.2 — 2026-05-25

**Patch release — two latent wrapup/handoff spec bugs surfaced post-v2.20.1.** Coordinated with aria-cowork v1.1.3 + antigravity rebuild. No new skills, no schema changes, no MCP changes. Pure content fixes in `/wrapup` + `/handoff` skill bodies. Both bugs were latent since v2.19.0 (2026-05-19 intent split) — invisible across every auto-mode wrapup/handoff session for 6 days until Mike named them at the v2.20.1 release wrapup.

### Fixed — `/wrapup` closing report uses correct heading + checklist

Bug 1: `plugin-claude-code/skills/wrapup/SKILL.md` Step 7 + Step 9 carried "Handoff" labels from pre-v2.19.0 when `/wrapup` was the only end-of-session skill (and "handoff" was the natural closing-report label). The v2.19.0 intent split made `/handoff` distinct from `/wrapup`; the skill names became precise but the internal template strings inside the wrapup body stayed pre-split. Result: every `/wrapup auto` since v2.19.0 has emitted `## Handoff Checklist` and `## Session Handoff Complete` — confusing labels at the moment when distinct intent matters most.

Fixed:
- `## Step 7: Verify Handoff Readiness` → `## Step 7: Verify Wrapup Readiness`
- `## Handoff Checklist` → `## Wrapup Checklist` (inside the rendered output template)
- `## Session Handoff Complete` → `## Session Wrapup Complete` (closing-report heading)
- Added clarifying paragraph below Step 9 contrasting the two skills' closing headings explicitly

Mirror applied to `plugin-claude-cowork/skills/wrapup/SKILL.md` (cowork's intent split shipped in v1.1.0, same date as aria-knowledge v2.19.0 — same labeling drift).

### Fixed — `/extract` always runs under auto mode (no judgment-skip)

Bug 2: `plugin-claude-code/skills/wrapup/SKILL.md` Step 8 used procedural language `**If mode = auto:** invoke the /extract skill without prompting.` — read literally, this is correct, but a model running auto-mode through Step 8 could rationalize skipping (e.g., "session was short, nothing new to extract") because the spec didn't explicitly forbid that judgment surface. Same shape in `plugin-claude-code/skills/handoff/SKILL.md` Step 6: `Invoke /extract programmatically...` permitted similar rationalization. Result: across multiple recent auto-mode sessions, `/extract` was occasionally skipped — losing session knowledge irrecoverably, which is the exact failure mode ARIA is built to prevent.

Fixed with imperative + anti-rationalization phrasing:
- Wrapup Step 8 auto-mode now reads: `ALWAYS invoke the /extract skill. No judgment-skip allowed — even if the session feels short, conversational, or seems to have nothing new to extract, run /extract anyway.` Plus explicit "extract always runs" rule + post-yes auto-run rule for gated mode.
- Handoff Step 6 rewritten with the same `ALWAYS invoke` + anti-rationalization clause covering default + auto. Brief-mode carveout note preserved (brief mode never reaches Step 6).

Mirror applied to cowork wrapup Step 8 + cowork handoff Step 6 (using `/aria-cowork:extract` namespaced form). Same auto-mode invariant established across both ports + both skills.

### Auto-mode invariants — design pattern named

ADR-094 §Part 3 (shipped v2.19.1 / revised v2.20.1) carved a single explicit exception to auto-mode's "implicit-yes" rule: the runtime-mismatch gate must always prompt. v2.20.2 ships the inverse exception: `/extract` under auto mode is always-invoked, no judgment-skip permitted. Both are instances of a shared pattern: **auto-mode invariants** — surfaces where auto's default behavior is overridden in a specific direction (always run / always ask / always skip) to protect a load-bearing semantic. Document each invariant explicitly so the model can't rationalize around it. Worth promoting to a working-rule or approach doc at a future audit.

### Antigravity rebuild

`plugin-antigravity/` rebuilt from canonical via `build.sh`. v2.20.1's strip rules (trailing parenthetical + entire Runtime Gate body section) continue to apply unchanged; v2.20.2's Step 7+8+9 + Step 6 fixes propagate cleanly to antigravity skills.

### Coordinated release pairing

- **aria-cowork v1.1.3** (released 2026-05-25 same day) — companion release; mirror fixes shipped to cowork's `/wrapup` + `/handoff`. See cowork CHANGELOG v1.1.3 entry.
- **Cursor port 2.20.2-cursor.0** (released 2026-05-27) — mirror of wrapup/handoff invariants + full v2.18 MCP skill surface in compiled `.mdc`. See Cursor port changelog entry above.

## v2.20.1 — 2026-05-25

**Patch release — bare-slash gate UX revision (ADR-094 §Part 1/2/3 revision).** Coordinated with aria-cowork v1.1.2. No new skills, no schema changes. The 24 colliding dual-port skills get a UX refresh of the description format + Runtime Gate question + on-yes mechanism per the 2026-05-24 ADR-094 revision. Closes 4 carry-forward items from the 2026-05-24 maintenance idea file.

### Changed — description format (Strategy 1 trailing parenthetical)

The leading `**Bare-slash canonical (Claude Code).**` boilerplate (~60-80 words of ADR-094 narrative) is stripped from each Code-side skill description. Port-identification moved to a compact trailing parenthetical:

- Code-side: `(Claude Code variant — bare-slash canonical when both ports loaded; see ADR-094.)`
- Cowork-side: `(Cowork variant — namespaced-only.)` (short form, see Cowork SKILL_CAP note below).

Skill purpose now leads in every UI surface (`/help`, Claude Desktop plugin browser). Description-level model routing signal preserved by trailing port-id — the model reads the full description field; only UI truncation hides the parenthetical from human browsing.

Also closes a real Item 4 audit gap on the Cowork side: ADR-094 §Part 1 specified a `Namespaced-only` clause + `Do NOT match bare /X` anti-trigger that v2.19.1 implementation didn't carry on cowork descriptions (0/24). v2.20.1 restores both surfaces: the description-level "namespaced-only" routing signal in the trailing parenthetical, plus the verbose ADR-094 narrative + explicit "Do NOT match bare /X" anti-trigger in each skill's Runtime Gate body preamble.

**Cowork SKILL_CAP constraint:** aria-cowork's release.sh enforces a 9000-char hard cap on summed SKILL.md description chars (empirical install-fail at 9233, documented v0.2.1 + v1.0.0). The long-form trailing parenthetical used on the Code side would push cowork to ~10335 chars (over cap). Cowork uses the short form `(Cowork variant — namespaced-only.)` to stay under cap; the verbose ADR-094 reference + "Do NOT match bare /X" anti-trigger live in the Runtime Gate body preamble where no cap applies.

### Changed — Runtime Gate question inverted + Skill-tool auto-redirect on yes

`## Runtime Gate (per ADR-094)` body section in each colliding skill gets three updates:

1. **Canonical resolution preamble** — opens with `**Canonical resolution:** This is the [Code/Cowork] variant. ...` paragraph re-stating cross-port routing (replaces the leading-clause narrative that previously lived in `description:`).
2. **Question inverted** — `Proceed with the [variant] anyway? (y/n)` → `**Use /[correct-variant] instead?** (y/n)`. Default-yes is now "fix it for me" instead of "proceed with wrong port".
3. **Skill-tool auto-redirect on yes** — on `y`, the skill uses Claude's `Skill` tool to invoke the correct-port variant with the same arguments the user originally provided. Auto-redirect runs the correct skill to completion; wrong-port skill exits without executing.

The `n` path preserves the opt-in-anyway escape; no-response is fail-closed exit.

### Changed — auto-mode friction analysis (§Part 3)

ADR-094 §Part 3's "auto-mode is NOT exempt from the runtime gate" principle is preserved unchanged. The friction analysis is updated to reflect that auto-redirect on `y` lowers the gate's cost from "manually re-invoke" to "~1 keystroke" — the gate still catches accidental wrong-variant invocations under `auto`, but the safety check is now near-zero cost in the common case.

### Added — ADR-094 Revision history + Validated By

ADR-094 (`knowledge/projects/aria/decisions/094-bare-slash-canonical-owner-and-dual-runtime-gate.md`) gains a Revision history section documenting the three surface changes and a populated Validated By section with two entries: 2026-05-23 initial implementation + 2026-05-25 revision/closure session. Skill-tool chaining empirical behavior is flagged as the residual unknown pending runtime spot-test (see Validated By).

### Docs sync

- `README.md` — added `Last reviewed: 2026-05-25` footer.
- `plugin-claude-code/README.md` — added `Last reviewed: 2026-05-25` footer.
- `plugin-claude-cowork/README.md` — bumped Status block from v1.0.0 → v1.1.1 (later → v1.1.2 in this release); added "What's new in v1.1.1 / v1.1.0 / v1.0.1" sections above the existing v1.0.0 section; added footer.
- `plugin-claude-cowork/CONNECTORS.md` — 2 stale `v0.4.0` references (pre-1.0 codename) bumped to current.

### Coverage

- 48 SKILL.md files changed (24 dual-port skills × 2 ports including 2 alias pairs).
- 44/44 canonical-resolution preambles (22 non-alias × 2 ports).
- 44/44 inverted-question gates.
- 44/44 Skill-tool auto-redirect mentions.
- 48/48 trailing parentheticals.
- 0 boilerplate residue, 0 old "Proceed ... anyway" question residue.

### Empirical unknown

Whether a SKILL.md body's instruction to use the `Skill` tool to invoke another port's skill chains cleanly at runtime is not documented by Anthropic. If host plugin-loaders don't honor in-skill Skill-tool invocation across plugin boundaries, the auto-redirect on `y` silently fails to chain — the gate still works as a notification (user re-types the namespaced command). Risk is contained: worst case is a revert to the original "proceed anyway" UX. Documented as the residual unknown in ADR-094's Validated By.

## v2.20.0 — 2026-05-24

**Antigravity port parity pass.** Primary-source verification against `antigravity.google/docs/*` clippings closed all v2.19.2 Known Drift items + restored 3 behavioral parities lost in the initial port:

- **PreInvocation hook** restores automatic session-start, Rule 22 scope-check feedback to agent, and transcriptPath caching for skills
- **Overlay pattern** at `overlays/skills/` ships port-specific bodies for `/snapshot`, `/audit-knowledge`, `/audit-config` (canonical bodies depend on Claude-Code-specific filesystem layouts)
- **version.txt sidecar** since Antigravity plugin.json schema has no version field
- **Workflows surface** ships 10 thin-shim workflows for true slash-command invocation
- **Plugin-bundled rules** at `plugin-antigravity/rules/` exposes ARIA rules via Antigravity's Always-On rule activation

7 v2.20 arc commits (Phases A–E) + 2 v2.21 follow-up commits (workflows + rules).

Canonical Claude Code plugin: no behavioral changes; version bumped synchronously for release coordination.

### Repository consolidation

`aria-cowork` (previously `mikeprasad/aria-cowork`, last standalone release v1.1.1) is now `plugin-claude-cowork/` inside `mikeprasad/aria-knowledge`. Full git history preserved via subtree import. The aria-cowork repo is archived with a redirect README pointing here. Renames applied across all ports:

- `plugin/` → `plugin-claude-code/`
- `plugin-codex/` → `plugin-openai-codex/`
- `cursor-template/` → `plugin-cursor-template/`
- aria-cowork repo → consolidated into `plugin-claude-cowork/` via git subtree (full history preserved)

5 active ports in this repo, all sharing the canonical `~/Projects/knowledge/` schema.

## [2.19.2] - 2026-05-24

**Patch release — `kt_project_for_path` longest-match-wins fix.** No new skills, no schema changes. Fixes a silent mis-tag bug for nested sub-project configs.

### Fixed — `kt_project_for_path` no longer shadows nested sub-projects

`bin/config.sh:kt_project_for_path` previously iterated `KT_PROJECTS_LIST` with first-match-wins substring matching — so for nested configs like `aria:aria,aria-core:aria/aria-core`, any CWD inside `aria/aria-core/` would mechanically match the `aria:aria` entry first and return `aria` (the workspace), shadowing the `aria-core` sub-project tag. The bug was masked when the markdown-driven `/extract` skill ran, because the skill body inferred project from conversation context — but any bash-driven consumer (hooks, audit-config, automation scripts) would mis-tag.

Fix: walk the entire list and return the tag whose configured path is the **longest** substring match of CWD. Backward-compatible — flat single-project configs are unaffected (only one entry ever matches → it's also the longest by definition).

**Files:**
- `plugin-claude-code/bin/config.sh` — Claude port
- `plugin-openai-codex/bin/config.sh` — Codex port
- `plugin-cursor-template/scripts/aria/config.sh` — Cursor port

All 3 ports' `kt_project_for_path` function bodies remain byte-identical post-fix (verified via `diff`).

### Reproducer (closed)

Reported via `/extract` 2026-05-24 — `[insights-backlog.md]` and `[intake/ideas/2026-05-24-cross-projects-list-longest-prefix-or-path-anchored-matching.md]`.

## [2.19.1] - 2026-05-23

**Patch release — bare-slash namespace ownership + dual runtime gate (ADR-094).** No new skills, no schema changes. 24 colliding skill names between aria-knowledge and aria-cowork now have deterministic routing when both plugins are loaded in the same session (most common in Claude Desktop).

### Changed — bare-slash canonical owner clarified

When both aria-knowledge and aria-cowork are loaded, bare slash commands (`/handoff`, `/wrapup`, `/extract`, etc.) now deterministically resolve to **aria-knowledge** (the canonical Code-side variant). The 24 affected SKILL.md descriptions in `plugin-claude-code/skills/` get a prepended canonical-owner clause asserting bare-slash ownership. For the Cowork variant, users invoke the namespaced form (`/aria-cowork:handoff`, etc.) — which remains available everywhere.

### Added — Runtime Gate section per skill

Each of the 24 colliding skills carries a new `## Runtime Gate (per ADR-094)` section in its body. The gate fires at invocation time and checks tool availability (Bash presence) as the runtime fingerprint:

- If a Code-canonical variant is invoked from a non-Code runtime (no Bash, e.g., Cowork) → surface a notification suggesting the Cowork-variant invocation. User confirms before proceeding.
- Each gate is **informational, not blocking** — the user might legitimately be using both runtimes.
- **Gate applies even when invoked under `auto` semantics** — auto mode's "implicit-yes on all gates" rule is suspended for the runtime-mismatch check per ADR-094 §Part 3. Other auto-mode gates remain bypassed.

### Coordinated with aria-cowork v1.1.1

Same-day coordinated patch pair. aria-cowork v1.1.1 ships the inverse-direction edits — its 24 colliding skill descriptions get a namespaced-only clause + removal of bare-slash triggers + a Cowork-side Runtime Gate (which fires when Bash IS present, suggesting the Code-canonical invocation).

### Codex + Cursor ports

Plugin-codex port mirrors the aria-knowledge SKILL.md edits byte-faithfully (ADR-087 — Codex is an independent runtime with shared schema). Cursor port adds a single ADR-094 namespace-policy cross-reference at the top of `aria-commands.mdc` rather than 24 per-skill sections, preserving the cursor port's "proportionate compression" philosophy (ADR-092).

### Compatibility

- **No breaking changes.** Existing namespaced invocations (`/aria-knowledge:X`, `/aria-cowork:X`) continue to work everywhere unchanged.
- **User-visible change for Cowork-only users (no aria-knowledge installed):** bare `/handoff` etc. no longer matches aria-cowork's variant in that configuration — must use the namespaced form. Documented in README.

### Full ADR

See ADR 094 — Bare-slash canonical owner + dual runtime gate for sibling plugins (`{knowledge_folder}/projects/aria/decisions/094-bare-slash-canonical-owner-and-dual-runtime-gate.md`) for the full reasoning, alternatives considered, and per-skill ownership matrix.

## [2.19.0] - 2026-05-19

**Minor release — `/wrapup` vs `/handoff` intent split clarified; `/wrapup auto` mode added.** No new skills, no template changes, no MCP changes, no schema additions. Two existing skills (`/wrapup`, `/handoff`) get a behavioral and documentation refactor that makes their distinct purposes unambiguous, plus `/wrapup` gains an `auto` mode mirroring `/handoff auto`. Cursor port catches up on the pre-existing `/handoff brief` mode drift in the same release.

### Changed — `/wrapup` and `/handoff` skill descriptions reframed by intent

Previously the two skills overlapped: both covered "end-of-session" with `/handoff` framed as "/wrapup + opener." Users couldn't tell from the descriptions which to use, and the auto-invocation triggers competed. The refactor splits them by **audience**, not posture:

- **`/wrapup`** is now the "I'm done, no passoff" skill — close out cleanly, no next-session opener emitted. Title in body changed from "Session Handoff" to "Session Close-Out" to reinforce the intent.
- **`/handoff`** is now the "passoff package" skill — for future-you in a new session (typically when context is high and you need to restart) or for a coworker (via `brief` mode). The paste-ready next-session opener is the **headline artifact**, always emitted in default + auto modes regardless of whether other surfaces changed.

Same surfaces touched (PROGRESS / CLAUDE / memory / git commit / `/extract`); different framing and different headline output. Description trigger phrases extended with passoff-explicit phrases ("context is full, restart this", "pass off to next session") and done-explicit phrases ("I'm done", "close out", "saying goodbye") to improve auto-invocation accuracy.

The canonical `/handoff` body intro was also tightened: removed the "Same end-of-session coverage as /wrapup" framing that read as superset; replaced with passoff-led framing that names the next-session opener as the headline artifact.

### Added — `/wrapup auto` mode

Mirrors `/handoff auto`: implicit-yes on all per-step gates (session summary, PROGRESS, CLAUDE.md, memory, commit, `/extract`), runs silently, emits final report only. Invoke as `/wrapup auto`. Use when the session is short and unambiguous, or when a combined-go signal (`yes to all`, `yes to all with extract`) has already been given.

`argument-hint` extended from `""` to `"[auto]"`. The Step 0 mode parse follows the same `gated`/`auto` pattern `/handoff` already uses, so the two skills' auto modes feel identical at the user level. Local commit only — auto mode never pushes (existing rule preserved + reinforced in the wiring).

### Added — `/handoff brief` mode in cursor port

The cursor port's `.cursor/rules/aria-commands.mdc` was pre-existing-drifted on `/handoff brief` — it documented Two modes when canonical had shipped Three modes since v2.17.0. v2.19.0 catches the cursor port up: brief bullet added to the modes list, Step 0 parse extended to recognize `brief`, new Step 2B section added at proportionate compression matching the rest of the cursor port. AGENTS.md naming preserved throughout.

### Compatibility

- **No breaking changes.** Existing `/wrapup` invocations (no arg) continue to behave exactly as before — gated, per-step prompts. `auto` is opt-in via the explicit argument.
- **No new dependencies.**
- **`/handoff brief` schema unchanged** Code-side (shipped v2.17.0; cursor port is only catching up to existing canonical behavior).
- **No skill template changes.** Knowledge folder schema unaffected.

### Coordinated release pairing

- **aria-cowork v1.1.0** ships the same intent split + `/wrapup auto` mode Cowork-side. Per ADR-013, aria-knowledge remains the schema source-of-truth; cowork-side descriptions diverge (much shorter — 415/527 chars vs unconstrained Code-side) to satisfy Cowork's aggregate-bytes cap, but the behavior split and mode shape are byte-aligned.

### Surface area touched

- `plugin-claude-code/skills/wrapup/SKILL.md` + `plugin-openai-codex/skills/wrapup/SKILL.md` (byte-identical) — frontmatter description rewritten, `argument-hint` set, Step 0 + 6 gates + Rules section updated for mode-conditional behavior.
- `plugin-claude-code/skills/handoff/SKILL.md` + `plugin-openai-codex/skills/handoff/SKILL.md` (byte-identical) — frontmatter description rewritten + body intro tightened (passoff-led framing).
- `plugin-cursor-template/.cursor/rules/aria-commands.mdc` — `/wrapup` and `/handoff` sections updated for parity (AGENTS.md naming preserved); brief mode added.
- `plugin-claude-code/.claude-plugin/plugin.json` + `plugin-openai-codex/.codex-plugin/plugin.json` + `.claude-plugin/marketplace.json` — version bumps.

## [2.18.1] - 2026-05-19

**Patch release — `.mcp.json` directory-entry-name fix + companion prose alignment.** No skill changes; no schema changes. Surface area touched: `.mcp.json` (both `plugin/` and `plugin-openai-codex/` ports) + prose mentions across CHANGELOG, 4 SKILL.md files in each port. Coordinated with aria-cowork v1.0.0 release (2026-05-19) which fixed the same underlying bug Cowork-side, where it manifested as install failure.

### Fixed — `.mcp.json` `google_docs` → `google docs`

Both `plugin-claude-code/.mcp.json` and `plugin-openai-codex/.mcp.json` declared `"google_docs"` (underscore) with an empty `url` for the Google Docs MCP server. The canonical Cowork directory-entry name uses a space: `"google docs"`. Per the Cowork plugin-customizer schema reference (`cowork-plugin-management/skills/cowork-plugin-customizer/references/mcp-servers.md`), servers with empty `url` must match a directory entry name *exactly* to validate — the underscore form silently fails Cowork's server-side validator. **Invisible bug Code-side** (Code's MCP client doesn't validate against Cowork's directory) but parity-preserving for ADR-013's byte-faithful intent against the Cowork sibling. Fix applied to both ports; prose mentions of `google_docs` across SKILL.md frontmatter enum docs + CHANGELOG swept to `google docs` for internal consistency with the new manifest key.

### Companion: aria-cowork v1.0.0 fix arc (informational)

aria-cowork v1.0.0 hit the same `google_docs` bug PLUS a second undocumented Cowork constraint — an aggregate-bytes cap (~9 KiB, working answer 9,216 = 9 KiB) on the summed `description` fields across all `skills/*/SKILL.md`. v1.0.0's 6 new MCP-consuming skills tipped the aggregate from v0.3.0's 7,645 chars to 10,404 chars, tripping the cap. **aria-knowledge is unaffected by the description cap** because Code-side installs don't run Cowork's server-side validator, but the cap is documented in `~/Projects/knowledge/guides/claude/cowork-plugin-validation.md` "Key Constraint 2" with the full empirical bisection trail (Probes A-K, ~2.5 hours). ADR-013 now lists "SKILL.md description length" as the 4th axis of cowork-side allowed divergence from aria-knowledge — manifest-level, not per-skill body, and only applies Cowork-side.

### Compatibility

- **No breaking changes.** Existing v2.18.0 installs upgrade in-place. No skill bodies modified; no template changes; no schema additions.
- **No new dependencies.**
- **MCP runtime behavior unchanged.** The `google_docs` → `google docs` rename only affects how Cowork's directory lookup matches the entry; Code-side MCP clients treat both forms as opaque server names.

### Coordinated release pairing

- **aria-cowork v1.0.0** (released 2026-05-19) — companion release. Same `.mcp.json` fix Cowork-side, plus the description-length sanitization noted above. aria-cowork-side this was a blocker (install failed); aria-knowledge-side this is purely parity hygiene.

## [2.18.0] - 2026-05-18

**First MCP-consuming release. 5 new cross-tool skills + `.mcp.json` + `CONNECTORS.md` + 2 new architectural ADRs.** aria-knowledge gains a category of capability it didn't previously have — pulling from connected MCP servers (Slack, Notion, Linear, Gmail, etc.) and writing structured artifacts back into the knowledge folder. 5 new skills (clip-thread, extract-doc, meeting-notes, digest, sync-decisions) consume 4 `~~category` placeholders (chat / email / project tracker / docs) via the `~~` customization-marker convention from `cowork-plugin-management`. Minor bump because this is a structural-shift-by-addition: the manifest's new `.mcp.json` declaration is additive (existing installs without `.mcp.json` continue to work), but a whole external-integration surface arrives. Bidirectional flow continues — aria-cowork v1.0.0 ships shortly with 5/5 of these skills imported byte-faithfully + 1 cowork-only `daily-audit` skill per ADR-014.

### Added — `/clip-thread` skill

New skill at `plugin-claude-code/skills/clip-thread/SKILL.md`. Captures a chat or email thread from a connected `~~chat` (slack, ms365) or `~~email` (gmail, ms365) MCP into `intake/clippings/{YYYY-MM-DD}-{slug}.md`. Source-type detection by URL pattern (Slack archives, Teams message links, Gmail thread IDs, MS365 message IDs). 50-message cap with truncation notice. Per-message structure preserves author + timestamp + body + reactions/attachments-noted. Reaction section left empty as user-fill slot (matches `/intake doc` precedent from v2.17.0).

### Added — `/extract-doc` skill

New skill at `plugin-claude-code/skills/extract-doc/SKILL.md`. Pulls insights from a single Notion / Confluence / Google Doc / Box / Egnyte page via `~~docs` MCP. **Differs from `/intake doc`** (v2.17.0): `/intake doc` captures one structured artifact per doc; `/extract-doc` decomposes a doc into N intake-backlog entries for audit routing. 5 standard intake categories (insight / decision / extraction / idea / reference). 20KB extraction cap with truncation notice. Default fewer-but-stronger ranking discipline.

### Added — `/meeting-notes` skill

New skill at `plugin-claude-code/skills/meeting-notes/SKILL.md`. Folds a meeting transcript into `intake/meetings/{YYYY-MM-DD}-{slug}.md` with structured participants / topics / action items / decisions / open questions sections + raw transcript preserved verbatim. **Unique among Phase 2 skills:** offers a **paste fallback** when no `~~docs` MCP is connected (Granola exports, hand-typed notes, transcript paste-from-clipboard). The only skill in v2.18.0 that doesn't hard-stop on missing MCP. New `intake/meetings/` lazy-created subfolder convention.

### Added — `/digest` skill

New skill at `plugin-claude-code/skills/digest/SKILL.md`. Cross-tool rollup synthesizing what's pending / what shipped / what's blocked across `~~chat` + `~~email` + `~~project tracker` + `~~docs`. The composite-MCP skill — probes all 4 categories and degrades gracefully when partial connection (surfaces gap callouts in output). Time window args: `--week` (default), `--month`, `--quarter`, `--since YYYY-MM-DD [--until YYYY-MM-DD]`. Output to `intake/digests/{YYYY-MM-DD}.md` (lazy-created subfolder). Inspired by Anthropic's productivity plugin `update --comprehensive` mode, adapted for ARIA's intake-then-audit model.

### Added — `/sync-decisions` skill

New skill at `plugin-claude-code/skills/sync-decisions/SKILL.md`. **First WRITE-side skill in ARIA.** Mirrors approved decisions from `{knowledge_folder}/decisions/` out to a `~~docs` MCP destination (Notion page, Confluence space, Google Doc, Box/Egnyte file). Embeds the 4-step Rule 22 advisory preamble per ADR-016 with explicit per-decision go-gate (`Ready to write? (yes / no / edit)`). The only path to batch is the literal phrase `yes to all` per ADR-016's batch carve-out. Logs every sync attempt (success / skip / fail) to `logs/sync-decisions.md`. Adds new `synced_to_~~docs:` frontmatter field on synced decision files for sync-state tracking.

### Added — `plugin-claude-code/.mcp.json`

First time aria-knowledge ships an `.mcp.json` manifest. Declares 12 MCP servers across 4 categories — mirrors Anthropic's published `productivity/.mcp.json` shape:

| Category | MCPs declared |
|---|---|
| Chat | slack, ms365 |
| Email | gmail (placeholder URL), ms365 |
| Project tracker | linear, asana, atlassian, monday, clickup, notion |
| Docs | notion, atlassian, box, egnyte, google docs (placeholder URL) |

Slack ships with Anthropic's published OAuth config (clientId `1601185624273.8899143856786`, callbackPort 3118) — mirrored from productivity's manifest. Gmail + google docs ship with empty URLs (placeholder declarations per productivity's pattern, pending public MCP server availability).

### Added — `plugin-claude-code/CONNECTORS.md`

First time aria-knowledge ships a `CONNECTORS.md`. Documents the `~~category` marker convention per the canonical guidance from `cowork-plugin-management/skills/cowork-plugin-customizer/SKILL.md`. Four categories (chat / email / project tracker / docs) — a focused subset of productivity's 6 (we don't have calendar or office-suite skills). Per-skill MCP-usage table shows which `~~category` each new skill consumes + the fallback behavior. "What this plugin does NOT integrate with" section preempts confusion about calendar / office-suite / code-hosting omissions.

### Added — ADR-015 + ADR-016 (in `~/Projects/knowledge/projects/aria-cowork/decisions/`)

Two new ADRs lock the v2.18.0 design decisions:

- **ADR-015 — Capability-Probe Pattern (Prose-Only, No API).** Locks the `~~category` probe convention verified against productivity plugin reference: prose-only, no helper script, Claude's runtime tool list IS the probe, SKILL.md handles missing-MCP via explicit fallback prose. Composes with ADR-004 (no hooks in cowork) — Layer-1 + Layer-3 only.
- **ADR-016 — Rule 22 Advisory Preamble for External-Write Skills.** Locks the 4-step preamble + explicit `Ready to write? (yes / no / edit)` go-gate that all WRITE-side skills MUST embed. Applies to `sync-decisions` in v2.18.0; pattern is durable for future write-side skills. Composes with ADR-004 + v0.2.5 "Principles transfer, enforcement doesn't" framing.

Both ADRs include a **Stability and revision triggers** section acknowledging that the patterns derive from Anthropic-published Cowork plugins as of 2026-05-18 and may revise as future Anthropic releases ship new capability surfaces (formal capability-probe APIs, Cowork hook surface for MCP write tools, etc.).

### Schema impact

| Surface | Change | Compatibility |
|---|---|---|
| `plugin-claude-code/.mcp.json` | New file declaring 12 MCP servers | Additive — installs without `.mcp.json` continue to work (existing skills don't probe MCPs) |
| `plugin-claude-code/CONNECTORS.md` | New companion doc explaining `~~` markers | Additive — documentation only |
| `intake/clippings/` | Existing folder, new content shape (`<date>-<slug>.md` with thread structure) | Additive — `/clip-thread` writes alongside `/clip` outputs; no shape conflict |
| `intake/meetings/` | New subfolder, lazy-created | Additive — created on first `/meeting-notes` invocation |
| `intake/digests/` | New subfolder, lazy-created | Additive — created on first `/digest` invocation |
| `logs/sync-decisions.md` | New artifact, lazy-created | Additive — created on first `/sync-decisions` invocation |
| `synced_to_~~docs:` frontmatter field on decision files | New optional field | Additive — decisions without the field still work; `/audit-knowledge` ignores the field for routing |

### Cross-plugin parity (bidirectional flow continuing per ADR-014)

5/5 new skills are bidirectional per ADR-014 (`{knowledge_folder}/projects/aria-cowork/decisions/014-bidirectional-feature-flow.md`) row 3 — the cross-tool workflow problem exists in both Code and Cowork surfaces. Per ADR-013 (schema-source-of-truth), aria-knowledge ships first; aria-cowork v1.0.0 imports the 5 SKILL.md bodies byte-faithfully with only the Step 0 config-resolution path diverging per ADR-013's "input-discovery diverges per-surface; output-schema converges per-corpus" principle.

aria-cowork v1.0.0 also adds 1 cowork-only skill (`daily-audit` — first-message audit substitute since Cowork has no SessionStart hook per ADR-004). That skill does NOT ship in aria-knowledge.

Output schema is byte-identical across plugins per ADR-013. Both plugins write to the same shared `intake/clippings/`, `intake/meetings/`, `intake/digests/`, `logs/sync-decisions.md` paths in the user's `~/Projects/knowledge/` (or configured) folder.

### Files changed

- New: `plugin-claude-code/.mcp.json` (~50 lines, 12 MCP server declarations)
- New: `plugin-claude-code/CONNECTORS.md` (~80 lines, ~~category convention reference)
- New: `plugin-claude-code/skills/clip-thread/SKILL.md` (~155 lines)
- New: `plugin-claude-code/skills/extract-doc/SKILL.md` (~145 lines)
- New: `plugin-claude-code/skills/meeting-notes/SKILL.md` (~170 lines)
- New: `plugin-claude-code/skills/digest/SKILL.md` (~180 lines)
- New: `plugin-claude-code/skills/sync-decisions/SKILL.md` (~200 lines, Rule 22 preamble embedded)
- Modified: `plugin-claude-code/.claude-plugin/plugin.json` (version bump 2.17.0 → 2.18.0)
- Modified: `README.md` (skill list additions in Capture + Promote sections, MCP integration mention in Install)
- Modified: `CLAUDE.md` (Sibling Plugin section refreshed for v0.3.0 → v1.0.0 SHIPPED on disk; originally drafted as v0.4.0 + bumped to v1.0.0 mid-build per ADR-006 stability claim)
- Cross-knowledge: `~/Projects/knowledge/projects/aria-cowork/decisions/015-capability-probe-pattern.md` + `016-rule-22-advisory-preamble-for-external-writes.md` (new ADRs)

### Compatibility

- **No breaking changes.** Existing skills work unchanged. New skills are opt-in by invocation; no auto-fire hooks reference the new skills.
- **No new required config.** Existing `aria-knowledge.local.md` works unchanged. Future `default_sync_target:` field is optional (consumed only by `/sync-decisions`).
- **No new dependencies.** Pure markdown + the MCP runtime that Code already provides. `.mcp.json` is read by Code's MCP client; aria-knowledge doesn't build or host any MCP server itself.
- **Graceful degradation built-in.** If no MCPs are connected, all 5 new skills output a clear fallback notice and stop. `/meeting-notes` additionally offers a paste-fallback path.
- **MCP-consuming is opt-in.** Users who don't want any of the 5 new skills can ignore them; no behavior changes to the existing 23 skills.
- **Cowork sibling release coming:** aria-cowork v1.0.0 ships shortly with 5/5 bidirectional ports + the cowork-only `/daily-audit`.

### Known limitations

- **Slack OAuth clientId** is mirrored from productivity plugin's public manifest. May "just work" if Anthropic's Slack OAuth app covers third-party plugins; may require aria-knowledge to register its own Slack OAuth app if reality differs. Capability probe per ADR-015 will surface "No `~~chat` MCP connected" if Slack auth fails — degraded but not broken.
- **`gmail` and `google docs` MCPs ship with empty URLs** (placeholders, per productivity plugin's pattern). Will be populated when Anthropic's hosted Google MCPs go public. Patchable in v2.18.1 if/when that lands.
- **Probe semantics may evolve.** ADR-015 + ADR-016 explicitly note that future Anthropic releases (formal capability-probe API, Cowork MCP-aware PreToolUse hook) would trigger revision.

## [2.17.0] - 2026-05-18

**Two new mode flags on existing skills: `/handoff brief` + `/intake doc`.** Both originate as cross-plugin parity items from aria-cowork's v0.3.0 design discussion — this release implements them in aria-knowledge first (per the schema-source-of-truth principle), so aria-cowork's v0.3.0 port can import the templates byte-identical. Minor bump because of the new `intake/docs/` subfolder convention + new `intake-doc` frontmatter type — additive schema, no breaking changes.

### Added — `/handoff brief` mode

New mode flag on the existing `/handoff` skill: `/handoff brief` produces a copy/paste coworker brief (Hey [coworker]-style prose, 80-150 words, capped at 200) instead of the default mode's next-session opener. Different artifact, different audience — brief mode is for handing off to a person, not to a future session.

- **No side effects.** Unlike default and `auto` modes, `brief` skips PROGRESS.md / CLAUDE.md / memory / commit / `/extract` entirely. The brief is the only artifact.
- **`[coworker]` is a literal placeholder.** Users fill the recipient name at paste time — supports "send to multiple people" use cases without forcing an upfront prompt.
- **Sections:** "What happened" / "Key decisions" / "What's next" / "Where to pick up" (last line omitted if no concrete artifact reference applies).
- **Tone:** warm-but-professional default. No `casual` / `formal` variants in v2.17.0 (deferred unless demand emerges).
- **Users who want both:** run `/handoff brief` first, then `/handoff` (or `/handoff auto`) for the state-updating pass. Two invocations, two artifacts.

### Added — `/intake doc` mode

New mode flag on the existing `/intake` skill: `/intake doc <url-or-title-or-path>` captures a single doc with a structured 5-section body (claims / worth keeping / contested / action / reaction) instead of bulk scanning multiple sources.

- **New subfolder convention:** `{knowledge_folder}/intake/docs/{YYYY-MM-DD}-{slug}.md`. Lazy-created on first doc-mode capture (not bootstrapped on `/setup`).
- **New frontmatter type:** `type: intake-doc` plus `source_url` (optional), `source_title`, `source_author` (optional), `captured_at`, `read_at` (separate from `captured_at` so users can capture notes days after reading), `tags`, `semantic-hints`.
- **Body sections (D3 step):**
  - **What the doc claims** — central thesis or key argument in your own words
  - **Worth keeping** — durable insights / quotes / data points (2-6 bullets typical)
  - **Contested or unclear** — populated if scan surfaced debatable claims; omitted otherwise
  - **Action implied** — populated if doc suggests a decision or next step; omitted otherwise
  - **My reaction** — left as user-fill placeholder (the user's voice, not Claude's)
- **Source types accepted:** URL (WebFetch), file path (Read), or title-only (user fills body manually — valid use case for "notes while reading something offline").
- **Slug generation:** lowercased, hyphenated, max ~60 chars from source title. Collision handling: append `-2`, `-3` etc. if `{date}-{slug}.md` already exists.
- **Preview before write (D4 step):** populated entry shown for user confirmation; per-section `edit` directives allowed.

### Added — `plugin-claude-code/template/intake/intake-doc.md`

New plugin-managed template defining the 5-section body structure. Read by `/intake doc` Step D3 when populating new doc-mode captures. Single new file (~42 lines).

### Changed — `plugin-claude-code/skills/handoff/SKILL.md`

- Frontmatter `argument-hint`: `[auto]` → `[auto|brief]`; `description` updated to introduce three modes
- Step 0 mode parser: added `brief` branch; error message updated to mention all three modes
- New Step 2B (Brief Output): runs only when `mode = brief`; emits the prose brief via the locked template; exits without running Steps 3-8
- Rules section: scoped existing rules (e.g., "always emit next-session opener" qualified to default + auto only); added 3 brief-mode-specific rules (no side effects, literal placeholder, 200-word cap)

### Changed — `plugin-claude-code/skills/intake/SKILL.md`

- Frontmatter `argument-hint`: `<path|directory|glob|url> [path2] [path3]` → `[doc <url-or-title>] | <path|directory|glob|url> [path2] [path3]`; `description` updated to introduce both modes
- Step 0 renamed to "Resolve Config + Mode Detection"; doc-mode branch added at end of Step 0
- New Doc Mode Steps section (D1-D6) inserted before existing Step 1; runs to completion + exits when `mode = doc`
- Rules section: scoped existing rules to bulk vs doc mode; added 4 doc-mode-specific rules (reaction-is-user-voice, lazy subfolder creation, slug collisions, title-only captures valid)

### Changed — `plugin-claude-code/skills/help/SKILL.md`

- Existing `/handoff` row updated: `[auto]` → `[auto|brief]` with brief mode description appended
- New `/intake doc [url or title]` row added below existing `/intake` row, naming the 5-section body and `intake/docs/` destination

### Schema impact

| Surface | Change | Compatibility |
|---|---|---|
| `intake/docs/` subfolder | New, lazy-created on first doc-mode capture | Additive — no impact on existing intake folders |
| `type: intake-doc` frontmatter value | New value | Additive — `/audit-knowledge` routes intake-doc files through same disposition flow as other intake entries |
| `source_url` / `source_title` / `source_author` / `read_at` frontmatter fields | New optional fields on doc-mode captures | Additive — no impact on other knowledge file types |

### Cross-plugin parity (bidirectional flow precedent)

Both modes originated in aria-cowork's v0.3.0 design discussion as B2 + B5 candidates. This release is the **first instance of cowork→aria-knowledge feature flow** — features conceived in cowork's context, designed cross-plugin, shipped in aria-knowledge first (schema source-of-truth) so aria-cowork's port can import the resulting templates byte-identical. Pattern documented in aria-cowork ADR 014.

The plugin-openai-codex/ port mirrors the same skill body + template changes per the Codex Port Workflow ("keep durable knowledge template/schema changes in sync with `plugin/` — Claude remains the schema standard").

### Files changed

- New: `plugin-claude-code/template/intake/intake-doc.md` (42 lines)
- Modified: `plugin-claude-code/skills/handoff/SKILL.md` (195 → 260 lines, +65)
- Modified: `plugin-claude-code/skills/intake/SKILL.md` (177 → 271 lines, +94)
- Modified: `plugin-claude-code/skills/help/SKILL.md` (59 → 60 lines, +1)
- Modified: `plugin-claude-code/.claude-plugin/plugin.json` (version bump 2.16.1 → 2.17.0)
- Modified: `CLAUDE.md` (bidirectional flow note added per aria-cowork ADR 014)
- Mirrored: same changes in `plugin-openai-codex/skills/{handoff,intake,help}/SKILL.md` + `plugin-openai-codex/template/intake/intake-doc.md`

### Compatibility

- **No breaking changes.** Existing `/handoff` and `/intake` invocations work exactly as before. New modes are additive flags.
- **No new config schema.** Existing `aria-knowledge.local.md` works unchanged.
- **No new dependencies.** Pure markdown + WebFetch (already in /intake's `allowed-tools`).
- **Cowork sibling release coming:** aria-cowork v0.3.0 will land shortly with the doc-mode + brief-mode ports plus a much larger parity catch-up arc.

## [2.16.1] - 2026-05-14

**Full session-lifecycle CODEMAP/STITCH awareness.** Completes v2.16.0's surfacing story — passive `/context` surfacing (v2.16.0) + proactive trigger-based loading (v2.16.1). 6 trigger sites + 4 companion surfaces share the same primitive and config flag. Patch bump — no new schema, no new dependencies; reuses the existing `active_knowledge_surfacing` flag for atomic toggling.

### Added — Trigger-based CODEMAP + STITCH loading (6 sites)

- **New shared lib** `plugin-claude-code/bin/lib-tracked-artifacts.sh` — boundary-detected CODEMAP directory load (~600-1200 tokens) + full STITCH load (~4K tokens) when multi-repo. Reuses the existing `/tmp/aria-active-{session_id}` ledger from v2.15.0 for cross-trigger dedup.
- **T-1 `bash-cd-check.sh`** (PreToolUse:Bash with cd) — surfaces tracked artifacts on first cd into a configured project per session, alongside knowledge-file surfacing. Restructured to compute-both-then-decide pattern.
- **T-2 `session-start-check.sh`** (SessionStart) — surfaces tracked artifacts when `$PWD` substring-matches a `projects_list` entry. Complementary to the existing multi-project CODEMAP staleness reporter; non-interfering.
- **T-3 `task-context-check.sh`** (TaskCreated) — surfaces tracked artifacts for the project containing `$PWD` at subagent-spawn time, giving subagents structural context.
- **T-4 `post-compact-check.sh`** (PostCompact) — auto-covered via the shared ledger; tracked-artifact paths recorded by T-1/T-2/T-3 are re-surfaced after compaction with zero code changes.
- **T-5 `/prospect` Step 0.5** — extended with Step 11 detecting the plan's project (`--group=<tag>` → Linear prefix → plan-path match) and loading CODEMAP directory + STITCH.
- **T-6 `/retrospect` Step 0.5** — extended with Step 11 detecting the analyzed range's project via `git diff --name-only` majority-file-path match against `projects_list`.

### Added — Companion surfaces (S-3, S-4, S-7)

- **`/audit-config` Step 5a** — cadence-based tracked-artifact staleness audit. Classifies CODEMAP/STITCH into Critical (refusal zone, >2× threshold) / Should Fix (>threshold) / Low Priority (missing) / Healthy. Feeds existing 4-tier findings table without schema change.
- **`/stats` Step 3b + presentation** — cross-project dashboard view of CODEMAP + STITCH freshness across all `projects_list` entries. New "Cross-Project Tracked Artifacts" section in Step 6 template. Pairs with cwd-focused Step 3a (kept as-is).
- **`/handoff` + `/wrapup` Step 7 checklists** — added "Tracked artifacts" line to handoff-readiness checklist. Visibility-only; doesn't block at session end.

### Config flag scope expansion

- **`active_knowledge_surfacing`** (existing, default `true`) now ALSO gates CODEMAP/STITCH loading at all 6 trigger sites + skips companion surfacing when `false`. Single atomic toggle for the entire proactive-surfacing capability — no new flag bloat.
- **`/setup`** Advanced Options help text updated to describe the expanded scope.
- **`CONFIG.md`** consumers table row updated.

### Load model

- **CODEMAP**: directory section only (boundary-detected via `awk '/^## [0-9]+\.|^---$/ && NR>5'`; fallback `limit=50`). ~600-1200 tokens per project; never the full 1790-line CODEMAP.
- **STITCH**: full file (~4K tokens; typical 188-200 lines). Loads only when `STITCH.md` exists (multi-repo signal).
- **Staleness thresholds** (from v2.16.0): `codemap_staleness_threshold_days` (14), `stitch_staleness_threshold_days` (30). Grossly-stale (>2× threshold) refuses to load with warning.
- **User-facing output**: every load fires `[aria] Loaded {artifact} for {project} ({N days fresh|STALE|REFUSED})` notification. No silent context injection.

### Files

- **New:** `plugin-claude-code/bin/lib-tracked-artifacts.sh` (~180 LOC).
- **Modified:** 3 hooks (`bash-cd-check.sh`, `session-start-check.sh`, `task-context-check.sh`), 6 skills (`/prospect`, `/retrospect`, `/audit-config`, `/stats`, `/handoff`, `/wrapup`, `/setup`), 1 docs (`CONFIG.md`).

### Compatibility

- **No breaking changes.** All v2.16.1 behavior gated by `active_knowledge_surfacing: true` (existing default-on flag); passive-mode users see no new behavior.
- **No new dependencies.** Pure markdown + sh extensions.
- **No new config schema.** Reuses v2.16.0's `codemap_staleness_threshold_days` + `stitch_staleness_threshold_days`.
- **`pre-explore-codemap-check.sh`** (PreToolUse:Glob|Grep) **deliberately not extended** in v2.16.1 — existing CODEMAP nudge surface kept independent for scope discipline; v2.16.2+ enhancement candidate.

## [2.16.0] - 2026-05-13

**Five additive items: staleness gap close, vocabulary primitives, ecosystem doc.** Closes the CODEMAP/STITCH surfacing gap in `/context`; introduces two new optional frontmatter primitives (`semantic-hints` + tag aliases via `aliases.md`); refactors staleness logic into a shared block; adds the ARIA family section to the README. Minor bump — no breaking changes; existing knowledge folders work unchanged.

### Added

- **`/context` surfaces CODEMAP and STITCH artifacts** for queried projects with staleness markers (`[STALE — run /codemap update]`, etc.). Project-tag-gated; topic-only queries unaffected. (P-1, ADR 081)
- **`semantic-hints:` optional frontmatter field** — list of free-form phrases that match query tokens via substring (case-insensitive, hyphen-normalized). Indexed under new `## Semantic Hints Index` section of `index.md`. (P-4)
- **Tag aliases via `aliases.md`** — user-edited synonym map (`` `rn` → `react-native` ``). `/context` resolves alias queries to canonical tags before matching. Validates chains + collisions at `/index` time with user-actionable error messages. (P-13)
- **Shared staleness-marker block** in `/context` Step 5 — pure state-computation primitive (age + stale marker). Consumed by Pending Ideas and Tracked Artifacts. (P-2, ADR 082)
- **"ARIA family" section** in README documenting sibling projects and license posture. aria-cowork mentioned conceptually (public release planned); aria-hypergraph held out per privacy. (P-16)
- **`/stats` semantic-hints coverage line** — adoption signal showing `N of M files (P%)` declaring hints.

### Config

- New optional keys in `~/.claude/aria-knowledge.local.md` (defaults baked into `bin/config.sh` for graceful degradation when absent):
  - `codemap_staleness_threshold_days: 14` — CODEMAP age before flagged stale
  - `stitch_staleness_threshold_days: 30` — STITCH age before flagged stale (slower decay because cross-repo contracts change less often)

### Templates

- **New user-owned template:** `aliases.md` — bootstrapped on first `/setup`, never overwritten, never diffed.

### Skills affected

`/context` (5 changes: shared block, Pending Ideas refactor, Tracked Artifacts surfacing, semantic-hints matching, alias Step 2.5 + display), `/index` (3 changes: hints parse, aliases Step 2b + Step 9 annotation), `/ask` (2 changes: hints + alias resolution at Step 2), `/setup` (5 changes: 4 declarative-list updates + new template bootstrap), `/stats` (2 changes: extraction + output template).

### Compatibility

- **No breaking changes.** Files without `semantic-hints:` or aliases.md behave identically to v2.15.x. Existing knowledge folders work without modification.
- **Byte-identical refactor guarantee** for Pending Ideas rendering — verified via pre/post capture-diff at implementation time.
- **Graceful degradation** for missing config keys: `bin/config.sh` defaults apply silently if `codemap_staleness_threshold_days` / `stitch_staleness_threshold_days` are absent from existing configs.

## [2.15.2] - 2026-05-13

**Three quality-of-life arcs bundled.** Generalizes v2.15.1's archive-don't-delete rule to all known deletion call-sites; structural fix for Rule 22 marker enforcement under tool-call-interleaved transcripts; defense-in-depth against `/setup` discipline failures. Patch bump — no new features, only safety + correctness fixes.

### Arc 1 — Comprehensive delete-call-site audit

Generalizes v2.15.1's archive-don't-delete rule beyond `/audit-knowledge` Phase 2c2's ideas-routing. Investigation grep across all `plugin-claude-code/skills/*/SKILL.md` + `plugin-claude-code/bin/*.sh` classified each deletion site as compliant / needs-ledger / needs-archive / out-of-scope.

- **`/audit-knowledge` Step 2d (pre-compact snapshots)** — Clear / Approved / Rejected branches no longer `rm` snapshot files. Apply the **ledger-clear pattern**: write `{knowledge_folder}/archive/audit-{date}/pre-compact-captures/REMOVED.md` with frontmatter (`audit_date`, `removed_count`, `canonical_source_pattern`) + per-snapshot list (filename + session-id + capture-timestamp + canonical-jsonl-pointer), then remove snapshot bodies. Bodies are *derived copies* of Claude Code's per-session transcript log; canonical preservation lives at `~/.claude/projects/{cwd-encoded}/{session-id}.jsonl` until Claude Code rotates the log. Ledger pattern chosen over full archive because snapshots are large (100KB-1MB each) and the canonical source exists elsewhere.
- **`/audit-knowledge` Step 5e (cross-project pattern Remove)** — doc clarification: this is already verify-no-loss-compliant (source moves to cross-project file with `originally_at:` frontmatter providing audit trail). Added `(v2.15.2 note: ...)` inline comment so the compliance is explicit for future readers. No behavior change.
- **`/backlog clear`** — destructive "remove entries" replaced with **archive-then-remove pattern**: matching entries are copied to `{knowledge_folder}/archive/backlog-cleared-{type}-{YYYY-MM-DD-HHmmss}.md` with frontmatter metadata (`archived_at`, `source_backlog`, `cleared_through_date`, `entry_count`, `reason: /backlog clear user-invoked`) before removal from the live backlog. Full archive (not ledger) because backlog entries are user-authored content with no canonical source elsewhere. Skill's `allowed-tools` extended to include `Write` (was `Read, Edit, Grep`).
- **User-override clause for all three never-delete sites** — Step 2c2 (ideas, inherited from v2.15.1), Step 2d (snapshots, new), `/backlog clear` (new) all gain an explicit-user-override escape hatch. If the user explicitly approves or asks for a deletion that skips archive/ledger (phrases like *"delete without archiving"*, *"really delete this"*, *"skip the archive"*), the destructive operation is permitted. Default safety floor remains archive-on-disk; override is one-off per invocation (does not flip default for subsequent files); requires surfacing what would have been preserved before confirming. Legitimate use cases: sensitive content the user doesn't want traceable, archive-growth aversion, test/spam entries that don't deserve archive space.
- Out-of-scope sites (no spec change): all `rm` calls in `bin/*.sh` operate on temp files (`/tmp/aria-match-*`) or ephemeral runtime state (`active-batch.json`); descriptive "delete"/"remove" mentions in handoff/codemap/wrapup/snapshot are session-summary fields, not deletion calls.

### Arc 2 — Marker-window structural fix (`bin/pre-edit-check.sh`)

Rule 22's marker-detection walker in `pre-edit-check.sh` stopped at any `type: "user"` message going backward through the transcript. But Claude Code encodes tool_results as `type: "user"` messages too — so a `[Rule 22]` marker emitted in an assistant text block, followed by a Bash/Read tool call, followed by an Edit/Write, hit the tool_result boundary and the marker became invisible. Result: false-deny on the Edit/Write, requiring re-emit of the marker.

The fix: distinguish actual user prompts from tool_results via a conservative `all()` heuristic — if the user-typed message's content blocks are ALL `tool_result` blocks, walk past (it's a tool result, not a real user message); if any non-tool_result content exists, treat as a real user turn boundary. 6-line addition to the Python walker.

**Risk profile**: low. Heuristic uses `all()` so any mixed-content message stops the walker (conservative — avoids false-allow). Fail-open behavior preserved on any parse error. Worst case under future Claude Code transcript-format changes: hook denies, same workaround as today (re-emit marker).

### Arc 3 — `/setup` discipline hardening (3 sub-items, defense-in-depth)

- **3a — `/setup` Step 7e (Self-Validation Audit)** — after Step 7b's round-trip verification, enumerate known fields from `bin/config.sh`'s grep patterns, scan user's config for each, surface missing-fields list with defaults, prompt `(y/n/select)` to add. Catches the failure mode where `/setup` Step 6's Advanced Options bundle silently skipped surfacing a new field (the `active_knowledge_surfacing` gap that surfaced this arc).
- **3b — `/audit-config` Step 3b (Missing-Known-Fields Cascade)** — same check as 3a but runs at config-audit cadence (default 14 days). Catches gaps that escaped `/setup`'s self-validation — defense-in-depth at audit cadence. Reports missing fields under **Should Fix** with field name + default value + recommended action.
- **3c — [NEW]-detection observability** — before showing Step 6's Advanced Options bundle, emit a transcript-visible one-liner naming the detection result: flagged-N-keys / none / fresh-install-skipped. Makes the [NEW]-detection step observable so users can verify it ran instead of silently skipping.

### Changed — `bin/pre-edit-check.sh`

Python walker: 6-line addition distinguishing tool_results from actual user prompts.

### Changed — `plugin-claude-code/skills/audit-knowledge/SKILL.md`

Step 2d (Clear / Approved / Rejected) — ledger-clear pattern. Step 5e Remove — doc-only clarification. New ### Ledger schema subsection at end of Step 2d.

### Changed — `plugin-claude-code/skills/backlog/SKILL.md`

Step 4 (Clear) — archive-then-remove pattern. `allowed-tools` frontmatter: `Read, Edit, Grep` → `Read, Edit, Write, Grep`.

### Changed — `plugin-claude-code/skills/setup/SKILL.md`

Step 6 Advanced Options — [NEW]-detection observability emit-summary paragraph added after the existing detection-mechanism sentence. New Step 7e (Self-Validation Audit) inserted between Step 7d and Step 8.

### Changed — `plugin-claude-code/skills/audit-config/SKILL.md`

New Step 3b (Missing-Known-Fields Cascade) inserted between Step 3a and Step 4.

### Out of scope (deferred)

- Backfill of historical destructive audits (e.g., the 2026-05-13 parallel-session incident from v2.15.1's Origin) is handled per-incident by the operator.
- Pre-compact snapshot retention TTL (when Claude Code rotates jsonl) is not addressed — users who need belt-and-suspenders retention can set up their own backup tooling for `~/.claude/projects/`.

### Origin

Three independent threads converged in this release:

1. **Comprehensive delete-call-site audit** — v2.15.1 fixed ideas-routing but left other deletion sites under the old "git history will preserve it" assumption. A grep across the plugin surfaced two more sites needing the new rule (Step 2d snapshots, `/backlog clear`) plus one already-compliant site needing only doc clarification (Step 5e). User asked: "lets do all of them in the same release."
2. **Marker-window discovery** — encountered live during v2.15.1's session: writing the retrospect log triggered a false-deny because the `[Rule 22]` marker became invisible past an intervening Bash call. Documented as a novel failure mode in `logs/retrospect/2026-05-13-session-active-knowledge-surfacing-v2150.md` §9 row 6.
3. **`/setup` discipline failure** — user's parallel `/setup` run on v2.15.1-installed plugin did NOT surface the new `active_knowledge_surfacing` field as `[NEW]` in the Advanced Options bundle, despite v2.15.1's setup SKILL.md correctly containing the bullet. Diagnosis: Step 6's [NEW] detection is a soft instruction to Claude, not hook-enforced; the wizard skipped it. v2.15.2's defense-in-depth approach (Step 7e + Step 3b + observability) ensures detection failures are caught at three different moments.

## [2.15.1] - 2026-05-13

**`/audit-knowledge` Phase 2c2 — never delete; archive instead.** Closes a destructive failure mode in the ideas-routing flow: prior versions assumed `git log --all -- intake/ideas/` would recover idea bodies after Phase 2c2 deletion, but that assumption silently fails for any idea file created since the last git commit (untracked files have no history). Patch bump because the change is a safety fix on existing behavior, not a new feature surface.

### Changed — `plugin-claude-code/skills/audit-knowledge/SKILL.md` Step 2c2

Three coordinated edits replace "delete after routing" with "move-or-archive, never delete":

1. **Disposition list rewritten** — Accept / Reject / Reclassify no longer delete the idea file. Accept moves to destination (full-body preservation) OR to `archive/audit-{date}/` (summary-only destinations, with `demoted-to:` frontmatter). Reject moves to archive with `dismissal-reason:` frontmatter. Reclassify moves to archive with `reclassified-to:` frontmatter. Defer unchanged (no-op).
2. **Verify-no-loss check added** — before any Accept disposition's move-to-destination is executed, the audit inventories the original idea's substantive content ({Why, Motivation, Implementation, Source}) against the planned destination's coverage. Three outcomes: full coverage → move to destination; insufficient coverage → archive alongside; partial coverage → surface options to user. Edits/revisions during move are explicitly permitted — the rule is "no useful substantive content is lost," not "body byte-identical."
3. **Archive-folder canonical-preservation semantics + MANIFEST.md spec** — `archive/audit-{date}/` is the new canonical preservation surface; git tracking no longer assumed. Per-audit `MANIFEST.md` captures the cohort (touched, moved, archived-by-reason) as a human-readable counterpart to the audit log.
4. **Bundle row updated** — source idea files in a bundle disposition move to archive with `bundled-into:` frontmatter (not deleted). Verify-no-loss runs on the merged file's destination, not per-source individually.

### Why this matters (non-git users)

Prior versions effectively required users to commit `intake/ideas/` before every `/audit-knowledge` run. Users who don't keep their knowledge folder under git (a valid configuration) had no preservation guarantee — Phase 2c2's delete was destructive without recourse. v2.15.1 makes archive-on-disk the universal preservation surface, with non-git knowledge folders first-class.

### Out of scope (deferred to future patch)

- `/audit-knowledge` Step 2d (pre-compact captures) and other deletion points in other skills are NOT yet rewritten under the new rule. They use separate semantics (transcript snapshots are auto-generated, larger, and their substance is the conversation — already persisted in Claude Code's own transcript log). A v2.15.x audit of all delete-call-sites across the plugin is queued for follow-up.
- Backfill of historical destructive audits (e.g., the 2026-05-13 parallel-session incident that surfaced this bug) is handled per-incident by the operator, not by this skill's spec.

### Origin

A parallel `/audit-knowledge` session on 2026-05-13 deleted 36 idea files whose bodies were never in git history (untracked working-tree files). The user surfaced the destructive damage mid-session; recovery surfaces (Trash, APFS snapshots, Time Machine, VS Code local history) were all exhausted, confirming the bodies were permanently lost. Three iterations of design discussion converged on: never delete; verify substantive coverage before claiming move-preservation is sufficient; archive on insufficient coverage. The shape of the spec change captures all three: dispositions move-or-archive, Accept gates through verify-no-loss, archive folder is the universal preservation surface.

## [2.15.0] - 2026-05-13

**Active Knowledge Surfacing.** New `active_knowledge_surfacing: true` config field (default `true` per D4 of the design discussion) that promotes ARIA's apply pillar from passive (hook suggests `/context`, user types it) to active (hook + skill instructs Claude to autonomously Read matched files, then summarize what loaded before answering). Four hook trigger sites (SessionStart, TaskCreated, PreToolUse:Bash with cd-pattern matching, PostCompact) plus two skill trigger sites (`/prospect` and `/retrospect` via new Step 0.5). Honors a session-scoped dedup ledger at `/tmp/aria-active-{session_id}` so files surfaced by one trigger aren't re-Read by another within the same session. Cleared on SessionStart per the fresh-per-session decision; cross-session continuity comes from PostCompact's re-surface block, not from a persistent ledger. Minor bump (not patch) because the default-true posture is a posture flip, not just an additive knob — existing users upgrading to 2.15.0 will see autonomous Read calls on first session-start.

### Added — `bin/lib-index-match.sh`

New shared shell helper exporting `kt_index_match`, `kt_match_cleanup`, `kt_match_filter_ledger`, and `kt_match_record_ledger`. Refactored out of the inline matcher previously living in `task-context-check.sh` (lines 55-99 of v2.14.4). Single source of truth for the tokenize → match → file-collection → ledger pipeline; called by 3 of the 4 hooks (TaskCreated, Bash-cd, PostCompact reads but doesn't re-match). The two skills do Claude-driven matching via Read on `index.md` rather than shelling out, because skills run inside Claude where `${CLAUDE_PLUGIN_ROOT}` isn't reachable. Preserves the existing ≥2-tag-match threshold and 5-file emission cap as policy constants — changing them is a deliberate cross-cutting decision, not a per-caller knob.

### Added — `bin/bash-cd-check.sh`

New PreToolUse:Bash hook. Parses `cd <path>` from the command string (including compound commands like `cd foo && bar`), resolves relative + `~`-prefixed paths against `$PWD`/`$HOME`, derives a query from the destination path's last 2 basenames (e.g., `cd web/web-app` → query `"web web-app"`), and surfaces matched knowledge files. Per-project-per-session cooldown via `/tmp/aria-bashcd-{session_id}-{project_key}` so repeated cd into the same project doesn't re-prompt. Never blocks the cd — emits `additionalContext` only.

### Added — `Step 0.5: Active Knowledge Surfacing` in `/prospect` and `/retrospect`

Both skills gain an identically-shaped Step 0.5 between Step 0 (Inputs & Mode Detection) and Step 1 (Anchor Block). 10-substep Claude-driven algorithm: query-build (from skill arguments) → Read `index.md` → tokenize → match → threshold gate → collect → ledger filter (best-effort via `ls -t /tmp/aria-active-*`) → Read top-5 → 3-line summarize block → carry-forward into Steps 2 and 3.5. The /retrospect variant adds a `prefer logs/retrospect/` priority hint in substep 8 — past retros on overlapping tags are the loop-closure case (retrospect output becomes the next prospect's input on the same topic, after `/index` promotes them to the tag index).

### Changed — `bin/config.sh`

Adds parse + default (`true`) + validation case for `active_knowledge_surfacing`. Mirrors the `auto_capture` shape exactly (3 contiguous lines in each of the three blocks). Invalid values fall back to `true` (active mode is the secure default per D4).

### Changed — `bin/task-context-check.sh`

Inline matcher removed; delegates to `kt_index_match` via the new shared helper. Cooldown, threshold, and emission cap behavior preserved byte-identical to v2.14.4. Active mode branches: filters previously-surfaced paths via the session ledger, swaps "Run /context" wording for an active-Read instruction, records emitted paths to the ledger after a successful surfacing. Passive mode (when the flag is `false`) preserves the v2.14.4 message verbatim.

### Changed — `bin/session-start-check.sh`

Adds a janitor pass clearing stale `aria-active-*` ledgers older than 24h at session start. The knowledge-surfacing block now branches on the flag: active mode emits a 6-step prescriptive algorithm for Claude to execute after the first user task statement (Read index.md → tokenize → match ≥2 known tags → Read top-5 → summarize 1-2 sentences); passive mode preserves the v2.14.4 "suggest `/context`" wording verbatim.

### Changed — `bin/post-compact-check.sh`

Existing pre-compact snapshot detection preserved. New parallel block reads the active-surfacing ledger and emits a re-surface reminder after compaction wipes context. Both blocks coalesce into a single `additionalContext` emission since each hook fires one JSON output. Active-mode-gated; passive mode skips Block 2 entirely.

### Changed — `.claude-plugin/plugin.json`

Registers `PreToolUse:Bash` matcher pointing to `bash-cd-check.sh` (5s timeout, same as the other PreToolUse entries). Existing `PreToolUse: Edit|Write` and `PreToolUse: Glob|Grep` entries untouched.

### Changed — `/setup` wizard

Adds Step 6 Advanced Options bullet for `active_knowledge_surfacing` (named all six trigger sites + ledger path + thresholds inline). Adds Step 7 YAML template line. Adds Step 7b round-trip validation row. Existing users running `/setup` after upgrade will see the field marked `[NEW]` per the existing new-key detection behavior.

### Changed — `CONFIG.md`

New row in the hook-parsed-fields table positioned between `auto_capture` and `critical_paths`. "Read by" column enumerates all six consumers (4 hooks + 2 skills).

### Origin

Design discussion 2026-05-13: user invoked `aria/aria-knowledge` skill context and asked how indexed knowledge gets auto-surfaced, then requested a setup toggle to switch between passive ("suggest `/context`") and active ("autonomously Read matches") modes. Decisions locked through a 4-question form (Active-Read semantic; SessionStart + TaskCreated + Bash:cd + PostCompact trigger surface; single boolean field; default true) plus an addition for skill insertion on /prospect and /retrospect. Step 0.5 placement chosen over Step 0 inline so the conditional active block stays audit-visible separate from each skill's unconditional Inputs step. Implementation followed a 3-checkpoint plan with `[Rule 22]` markers per edit; final retrospect runs after this changelog lands.

## [2.14.4] - 2026-05-12

**New `/handoff` express-handoff skill + `/audit-config` release-state cascade checks.** Closes two ideas filed during the 2026-05-09 wrapup and the 2026-05-11 cascade-traced pipeline-adoption arc. Together they form a prospective↔retrospective release-discipline loop: `/handoff` writes the post-release version-stamp and adoption-state docs (and emits a paste-ready next-session opener); the next `/audit-config` mechanically catches any surfaces that didn't get touched. Patch bump per `feedback_aria_versioning_patch_for_new_skill`: new isolated skill + additive extension to an existing skill, no schema or contract change.

### Added — `/handoff` skill (`plugin-claude-code/skills/handoff/SKILL.md`)

Express end-of-session handoff. Same coverage as `/wrapup` (review session work → update PROGRESS.md / CLAUDE.md / memory → commit → run `/extract` → verify continuity) compressed into a single combined-go review. Two modes:

- **Default (`/handoff`)** — Generates ALL drafts (session synthesis, PROGRESS entry, CLAUDE.md edits, memory updates, commit message, next-session opener) into one scroll, asks once for combined-go (`yes` / `edit {section}` / `skip {section}` / `abort`), then applies atomically. Preserves the verification pass with the lowest interruption cost.
- **`auto` (`/handoff auto`)** — Implicit-yes on all gates. Runs silently. Applies all drafts without confirmation. Emits final report only. For short, unambiguous sessions.

Always emits a paste-ready **next-session opener** as the headline artifact, even when no other surfaces changed — a fenced block with project marker + read list + "where we left off" + open threads + first action, formatted to drop directly into the next session.

`/wrapup` stays the interactive default for ambiguous sessions; `/handoff` is the express lane. Both call `/extract` (already non-interactive by design); neither ever pushes to git.

### Changed — `/audit-config` skill (`plugin-claude-code/skills/audit-config/SKILL.md`)

Two new check categories added to Step 3 + a dedicated Step 3a documenting the detection patterns:

- **Version-stamp ripple (Step 3a.1)** — After a plugin/package release, version references typically touch 5+ surfaces (manifest, project CLAUDE.md, parent container CLAUDE.md, project memory file description + body + version-row, MEMORY.md index entry). Detection: for each manifest's canonical version, grep CLAUDE.md / memory files for older semver strings near a project-name mention, flag any surface where the stated version is older than the manifest's.
- **Adoption-state cascade (Step 3a.2)** — When a binary config value flips (e.g., enabled flag, placeholder folder becomes a built artifact), N referenced docs may still describe the prior state. Detection: pattern table of phrases (`"currently disabled"`, `"NOT YET BUILT"`, `"(placeholder)"`, `"pipeline built but not yet adopted"`, `"deferred to v{X.Y.Z}+"` where X.Y.Z is now in the past) cross-checked against the underlying flag/manifest/artifact state.

Both check classes report under **Should Fix** (not **Critical**) because they're pattern-based heuristics — false positives possible. Surface + contradicting phrase + underlying state are presented for user judgment.

"What This Audit Catches" table extended with a **Release-state cascade** row covering both shapes.

### Changed — `/help` skill (`plugin-claude-code/skills/help/SKILL.md`)

`/handoff [auto]` added to the commands table directly after `/wrapup`, and to the "Sonnet 4.6, medium effort" row in Model Recommendations alongside `/wrapup` (same complexity class: structured work with prescribed output).

### Origin

Two ideas filed during prior sessions converged in this release:
- 2026-05-09 wrapup insight (PROGRESS.md Phase F): post-aria-cowork-v0.2.5 release surfaced a 5-surface version-stamp ripple shape; idea filed to extend `/audit-config` with a version-stamp drift check.
- 2026-05-11 idea file (`intake/ideas/2026-05-11-cross-audit-config-adoption-state-cascade-check.md`): the ariaknowledge.com pipeline-adoption arc traced an 11-surface cascade from a single `0`→`1` flag flip; idea filed to extend `/audit-config` with adoption-state cascade detection.

Both share structural shape (one source-of-truth change → N downstream surfaces drift), so they bundled cleanly into one `/audit-config` extension. The /handoff skill provides the writer side of the same loop — emit the version-stamp + adoption-state updates at release time, let /audit-config verify them later.

## [2.14.3] - 2026-05-08

**Cull-pass refinement of 7 working rules — closes ADR 069's S4 deferral.** Applied Karpathy's litmus test (*"Would removing this rule cause Claude to make a mistake it couldn't recover from?"*) to all 34 working rules across a live-review session. **Zero retirements, zero MERGEs, zero file-class changes** — every flagged candidate became KEEP, REFINE, or KEEP+REFINE after deeper read surfaced scope-mismatch concerns and accuracy gaps yesterday's analogical reasoning had missed. Patch bump per `feedback_aria_versioning_patch_for_new_skill`: in-place content refinements without semver-meaningful behavior change. The cull-pass-became-refinement-pass outcome is a more honest result than the original DEMOTE-heavy plan would have shipped.

### Changed — Rule 4 retitled and rewritten for accuracy (`template/rules/working-rules.md`)

**Title:** "Prefer CLIs over MCP servers" → "**Choose the lower-token option per operation**"

**Body:** Replaced misleading blanket claim ("CLIs reduce token overhead, unless...") with operationally accurate guidance naming the cases where each form wins. CLI is leaner for simple stdout-friendly Unix operations (file listing, grep, git log); MCP is leaner for structured queries (Linear, Supabase, browser state, API/auth) because it returns only the fields requested. Rule 4 now asks the operational question (*"which form returns sparser output for THIS task?"*) rather than encoding a wrong default.

**Why:** the original blanket was 2024-era intuition that's only directionally true for some operations and false for others (structured-data MCP queries are routinely cheaper than equivalent CLI). Rule numbers preserve per Rule 14 policy — readers expecting Rule 4 still find Rule 4, with sharpened content.

### Changed — Rule 8 expanded with broad-scope clause + Origin (`template/rules/working-rules.md`)

Rule 8's body adds a paragraph naming its broad scope (applies to design / exploration / debugging / advice — not just before edits) and an Origin section. The motivating concern: yesterday's plan flagged Rule 8 as a MERGE candidate into Rule 22 Step 2, but Rule 22 hooks fire only on Edit/Write while Rule 8 should apply whenever reasoning starts. The scope-mismatch would have been lost in a merge. The refinement makes the broad scope and the Rule-22-Step-2 composition explicit so future merge-temptation has documented counter-evidence.

### Changed — Rule 16 example list extended (`template/rules/working-rules.md`)

Added a language-agnostic naming example (`fetchUserOrders` over `getUO`) alongside the existing React hook-naming example (`useRequireAuth` over `useAuthGuard`). Recognition for non-JS readers; ~5 words added; original example preserved.

### Changed — Rule 19 retitled and refined for capture-stage clarity (`template/rules/working-rules.md`)

**Title:** "When something fails, learn from it" → "**When something fails, capture the learning**"

**Body:** Original "Failures are data, not just problems" reframe leads. Added paragraph naming the *capture* stage explicitly — applies to test failures, deploy failures, design didn't meet need, hypothesis contradicted, tool call surprised. Names the staging discipline ("capture into extraction-backlog or insights-backlog; do NOT promote into rules at this stage"). Reciprocal composition pointer to Rule 23.

### Changed — Rule 23 retitled and refined for rule-poisoning gate (`template/rules/working-rules.md`)

**Title:** "Review learnings before saving" → "**Review captured learnings before saving them as rules**"

**Body:** Original sentence preserved. Added "Why this gate exists" section naming the load-bearing concern: saved rules become enforced via `/rules` lookups, Rule 22 hooks, and CLAUDE.md context; a wrong rule, once saved, propagates its error across all future sessions until detected and revoked. The review step is the check against rule-poisoning. Reciprocal composition pointer to Rule 19.

The Rule 19 ↔ Rule 23 pairing now explicitly forms the lifecycle: failure → capture (Rule 19) → review (Rule 23) → save.

### Changed — Rule 27 expanded to structural parallel with Rule 33 (`template/rules/working-rules.md`)

Rule 27 gains three sub-sections that mirror Rule 33's existing structure:

1. **Triggers — when this rule fires** — recognizable failure shapes (API error mismatch, version mismatch, deprecation warning, previously-working call now fails)
2. **Routing order** — 5 prioritized verification sources (discovery endpoints → release notes → status page → registry → ask user)
3. **Composes with Rule 33** — reciprocal pointer (Rule 33 already had "Composes with Rule 27"; the asymmetry is now closed)

Original body preserved verbatim; Origin preserved at end. Rule 27 (retrospective verification) and Rule 33 (prospective verification) now read as visibly paired halves of the same external-verification discipline.

### Changed — Rule 29 gains composition pointer to Rule 28 (`template/rules/working-rules.md`)

Inserted a 2-sentence composition note between the minimization tips and the Origin section: Rule 29 specializes Rule 28's "write only as much as needed" discipline to the visual-testing case where tool-cost asymmetry is highest. The pointer surfaces Rule 29 as a worked-example of broader output discipline rather than a standalone tool-cost concern.

### Origin — Karpathy 4-line article review, S4 deferral closes

Surfaced from a 2026-05-06 → 2026-05-08 design conversation walking the 6 cull candidates yesterday's plan flagged. Two patterns fired retrospectively on the original plan's analogical reasoning:

- **`judgment-confused-with-evidence`** — Rules 4 and 29 were flagged as DEMOTE on "tool-specific narrow scope" reasoning that didn't survive deeper read (both turned out to be universal AI-coding cost guidance, not Mike-specific tooling preference)
- **`pattern-matched-from-memory`** — Rule 29's DEMOTE flag was pattern-matched from Rule 4's flag without examining whether the rules served different audiences

The live review surfaced two new analytical lenses worth carrying forward:
- **The universal-vs-personal axis** — DEMOTE-to-user-rules.md is appropriate for personal preferences; harmful for universal cost guidance
- **The scope-mismatch concern** — MERGE proposals frequently collapse rules with different firing conditions (Rule 8's broad reasoning scope vs Rule 22's Edit/Write hook scope; Rule 19's capture stage vs Rule 23's governance stage)

### Considered and rejected

- **DEMOTE Rule 4 / Rule 29 to user-rules.md** — both turned out to be universal cost guidance; demoting harms users who don't read migration notes. Refined in place instead.
- **MERGE Rule 8 → Rule 22 Step 2** — would lose Rule 8's broad-reasoning scope (applies to design / exploration / debugging / advice; Rule 22 hooks fire only on Edit/Write). Hooks were source-traced as parsing markers not framework body, so the merge was *technically* feasible but *semantically* lossy.
- **MERGE Rule 19 → Rule 23 (or vice versa)** — would lose either the "failures are data" reframe (Rule 19) or the broader rule-candidate review scope (Rule 23, which covers non-failure-derived learnings too). Kept paired with reciprocal composition pointers.
- **MERGE Rule 27 → Rule 33** — would lose the timing distinction (Rule 27 retrospective, Rule 33 prospective). Both rules cover stale third-party information but fire on different triggers. Kept paired.
- **Patch (v2.14.3) vs Minor (v2.15.0)** — v2.15.0 was originally targeted assuming retirements/structural shift. With zero retirements and only content refinements, patch is more honest. No semver-meaningful behavior change.

### Self-binding observation

The cull-pass-became-refinement-pass outcome (zero retirements out of 6 candidates) suggests the 34 working rules are leaner than the Karpathy article's "Configuration Paradox" framing assumed for ARIA's context. v2.14.0's Behavioral Foundation preamble already absorbed the four-line discipline as the entry point; the 34 below it earned their keep when each was tested against operational use. Future cull passes should default to KEEP-or-REFINE; only flag for retirement when a rule is demonstrably never load-bearing across multiple sessions.

### Preserved

- All 34 rule numbers preserved per Rule 14 policy
- All hook-enforced rules unchanged in structure (Rule 22, 25, 26)
- Behavioral Foundation preamble (v2.14.0) and `user-examples.md` tier (v2.14.2) unchanged
- Rule 33's "Composes with Rule 27" reference (already correct) unchanged — reciprocity now achieved by Rule 27's new pointer
- All `/rules`, `/index`, `/audit-knowledge`, `/setup`, `/prospect`, `/retrospect` skill behavior unchanged

---

## [2.14.2] - 2026-05-07

**New `rules/user-examples.md` — user-owned file for per-rule before/after examples + `/rules N` skill extension to surface matching examples automatically.** Closes ADR 069's S5 deferral (the "should ARIA ship per-rule examples?" question) with a user-owned single-file design that honors the principle *examples are inherently user-specific* — generic examples drift back into being the rule itself or a separate canonical pattern; project-specific examples ship as foreign content to other users. Patch bump per `feedback_aria_versioning_patch_for_new_skill`: skill extension + new user-owned file is patch-scoped (smaller than a new skill). Plugin ships zero example content; `user-examples.md` is created once on `/setup` from a stub template, then never diffed.

### Added — `rules/user-examples.md` user-owned template (`plugin-claude-code/template/rules/user-examples.md`)

A new user-owned file alongside `user-rules.md` for project-specific before/after examples illustrating the rules in `working-rules.md`. Mirrors the user-rules.md voice — friendly intro, "examples are user-specific" framing, naming convention, format guidance, skeleton template clearly labeled for replacement.

**Format:**
- Required: `## Rule N — {short title}` heading + `### Before` + `### After` sub-sections
- Optional: `**Calibrated against:** {project / commit / date / incident}`, `### Why this example`, inline citations

**Ownership:** user-owned (created once on `/setup`, never overwritten or diffed). Same class as `LOCAL.md`, `rules/user-rules.md`, directory README stubs.

### Added — `/rules` skill extension (`plugin-claude-code/skills/rules/SKILL.md`)

Step 3 (Lookup by Identifier) extended with an "Examples lookup" sub-section:

After returning a rule's body, the skill now also reads `{knowledge_folder}/rules/user-examples.md` (if it exists) and searches for a heading matching `## Rule N`. Matching example bodies are appended to the output as a separate section. Multiple examples for the same rule are returned in document order, separated by `---`. If `user-examples.md` doesn't exist or has no matching heading, the example section is omitted silently — no warning for the normal "no examples authored yet" state.

Discovery is automatic: no forward-link maintenance in `working-rules.md` required.

### Added — Documentation surface updates

- `plugin-claude-code/skills/setup/SKILL.md` — `rules/user-examples.md` added to Expected files list (line 55), User-owned files list (line 57), User-owned bullet in first-setup educational note (line 66), and "Never diff" list (line 107). Same set of integration surfaces as `rules/user-rules.md` since the file class is identical.
- `plugin-claude-code/template/OVERVIEW.md` — User-owned files paragraph (line 201) updated with `rules/user-examples.md` and v2.14.2 origin annotation.
- `plugin-claude-code/template/README.md` — `rules/` tree listing gained `user-examples.md` between `user-rules.md` and `change-decision-framework.md`, grouping user-owned files together visually.

### Origin — Karpathy 4-line article review (S5 deferral closes)

Surfaced from a 2026-05-07 design conversation that revisited the originally-recommended Option B (plugin-managed stub with forward-links from `working-rules.md`). Two underweighted concerns invalidated B's trajectory:

1. **Cost to non-users** — plugin-managed stub means recurring diff prompts during `/setup` for users who never author examples (compounds over time)
2. **Examples are inherently user-specific** — Mike's articulated principle: a "universal Rule N example" drifts back toward being the rule itself OR a new canonical pattern; examples earn their illustrative value by being grounded in *specific context* (file paths, commits, project conventions)

Refined Option H (user-owned file + `/rules` extension, zero shipped examples) emerged from synthesizing two alternative designs Mike proposed:
- **Ship-and-freeze with seeds** (no diffs after install, didactic seeds bake at install time)
- **Working/user split** (mirrors rules-split, automatic `/rules` discovery)

The hybrid keeps the no-diff property of the first (user-owned) and the automatic-discovery property of the second (skill extension), while *removing* the seed authoring (which would have violated the user-specific principle).

### Considered and rejected

- **Option B — plugin-managed stub + forward-link convention.** Recurring diff-prompt cost; manual forward-link discipline; speculative demand without empirical motivation.
- **Option F — single file shipped with seeds, becomes user-owned post-install.** Seeds violate user-specific principle (either project-specific = foreign to most users, or generic = should be in the rule itself); bake-time risk.
- **Option G — working-examples.md / user-examples.md split mirroring `working-rules.md` / `user-rules.md`.** Doubles file count; inflates example importance to rule-tier parity; ongoing curation burden on plugin author.
- **Option H-original — user-owned file + 2–3 seed examples + `/rules` extension.** Seeds violate user-specific principle (same as F).
- **Inline `**Example:**` subsections under each rule in `working-rules.md`.** File balloons; behavioral foundation gets buried; re-introduces the Configuration Paradox v2.14.0 was designed to fight.

See ADR 070 (`~/Projects/knowledge/projects/aria/decisions/070-rules-examples-user-owned-tier-decision.md`) for the full alternatives evaluation and consumer-distinction rationale (`detection-mediated tiers = plugin-curated; illustration-only tier = user-authored`).

### Self-binding constraint

ADR 070 records: **no further additions to `rules/` (working-, user-, or otherwise) without an ADR.** Current rule-tier files (`working-rules.md`, `user-rules.md`, `user-examples.md`, `change-decision-framework.md`, `enforcement-mechanisms.md`, `retrospect-patterns.md`, `prospect-patterns.md`) are sufficient for the rule-tier consumer model.

### Preserved

All 34 rules and the Behavioral Foundation preamble (v2.14.0) unchanged. Rule 20's two-half structure preserved verbatim. /retrospect, /prospect, /index, /audit-knowledge, /audit-config, /setup, all hooks: behavior unchanged for users who never author examples. Empty `user-examples.md` is the expected fresh-install state.

---

## [2.14.1] - 2026-05-06

**New /prospect skill (forward-looking pre-mortems on plans before execution) + active Evidence-Sourcing Pass on both /prospect and /retrospect + new release/deployment scopes for /retrospect with hybrid detection cascade + structured-frontmatter persistent log under `~/knowledge/logs/{prospect,retrospect}/` + /index discoverability for review reports.** /prospect is the forward-looking counterpart to /retrospect — runs a 10-section pre-mortem on a plan before any code is written, with the same per-step validation discipline /retrospect applies after a fix ships. Both skills now run a synchronous Evidence-Sourcing Pass (new procedural Step 3.5) that autonomously sources accessible evidence (codebase reads, public docs, MCP queries) and surfaces user-input asks for anything that requires judgment — converting unsupported assumptions to ✅/❌ before the report finalizes. Patch bump per `feedback_aria_versioning_patch_for_new_skill`: additive new skill + extension to existing skills + index scan extension; no breaking changes.

### Added — /prospect skill (`plugin-claude-code/skills/prospect/SKILL.md`)

Forward-looking pre-mortem on a plan or approach that has been *created but not yet executed*. Mirror of /retrospect's shape so the same review muscle works in both directions. Six positional scopes plus a no-args default:

| Scope | Plan source |
|---|---|
| `plan` (default) | Current conversation's articulated plan — TodoWrite + recent assistant plan + in-session plan files |
| `session` | Synonym for `plan` |
| `todos` | Just the active TodoWrite list |
| `file <path>` | Explicit plan markdown file |
| `linear <id>` | Linear ticket Technical Intake |
| `branch <name>` | Uncommitted/unpushed local branch changes |

Backward-compat flag forms (`--plan`, `--linear`, `--branch`, `--todos`, `--session`) accepted indefinitely. Modifier flags: `--linear-post` (post verdict to detected Linear tickets), `--no-source` (skip Step 3.5).

Produces a 10-section markdown report with anchor / plan-specificity gate / per-step verdict / failure-mode pattern check / cross-step tally / frame check / diagnosis confidence / action verdict / process pre-mortem / pre-execution evidence ask. Per-step actions: PROCEED / SHRINK / SPLIT / DEFER / KILL / DEFER-PENDING-DESIGN. Risk-status taxonomy mirrors /retrospect's validation taxonomy in forward form: ✅ Pre-validated / ⚠ Theory-driven / ❌ Falsified / ❓ Unsupported / 🚫 Unverifiable-yet.

Hard rule: a step's Action cannot be PROCEED unless post-Step-3.5 Risk? is ✅ Pre-validated, OR ⚠ Theory-driven WITH explicit "Acceptable risk because: …" appended. The theory-driven carve-out exists because every plan is theory-driven by definition (you're imagining, not measuring) — the carve-out forces the planner to *name the risk* rather than block all forward motion.

### Added — Evidence-Sourcing Pass on both skills (`plugin-claude-code/skills/{prospect,retrospect}/SKILL.md`)

New procedural Step 3.5 inserted between Step 3 (Enumerate) and Step 4 (Render Report). For each candidate with non-✅ preliminary status, Step 3.5 generates the *single most decisive question* whose answer would upgrade the verdict to ✅ or ❌, categorizes the answer source as AUTO-SOURCEABLE / USER-INPUT / MIXED, then either sources autonomously or surfaces a structured ask to the user.

**Auto-source tools** (allowed-tools extended with `WebFetch` + `WebSearch`):
- Codebase: Read, Grep, Glob — for file content, references, structure
- Version control: `git log`, `git diff`, `git show`, `git blame`
- Public web: WebFetch (specific URL — library docs, official spec) and WebSearch (when URL is unknown). Per Rule 33, prefer official sources; per Rule 27, verify identifiers/versions are still current.
- Local probes: `curl`, `gh`, log-tail, file-existence checks
- MCP queries that don't require new credentials and that the user has already authorized in this session

**User-input ask format** (codified inline, respecting 7 prior feedback rules — `ask_with_inline_context`, `numbered_options`, `neutral_option_framing`, `per_question_explicit_pick`, `per_item_review_cadence`, `hold_gate_steps`, `terse_numeric_answers`): one ask at a time, citations inline, four numbered options with the fourth always being "Skip — leave at <preliminary status>; will DEFER in §4.10". Synchronous barrier — the skill holds for response. "Skip" defaults to DEFER per `feedback_no_self_fabricated_go_signals` (the skill never invents a decision the user didn't make).

**Constraints** (apply to both skills): two corroborating sources required for ✅ upgrade (single source upgrades only to ⚠ Theory-driven with sub-tag `single-source-inferred`); one contradicting authoritative source falsifies to ❌; no credential reads without explicit per-session permission (per `feedback_ask_before_credentials`); no destructive probes (read-only commands only); time-box ~5 tool-call rounds per question.

**Skip path:** `--no-source` flag skips the entire pass for quick structural reviews. When skipped, all preliminary statuses pass through unchanged and §4.10 lists every gap as `SKIPPED-BY--no-source`.

/retrospect's Step 3.5 has *two* sub-passes (vs /prospect's single pass) — bundle-marker first (resolves 🤷 by sourcing the deployed bundle and grepping for the in-bundle marker), then outcome (resolves ⚠/❓/🚫 by sourcing post-deploy logs/repros). Bundle-marker pass feeds §4.2's emit value; outcome pass feeds §4.3's emit value.

### Added — `release` and `deployment` scopes for /retrospect (`plugin-claude-code/skills/retrospect/SKILL.md`)

Two new positional scopes joining the existing `commit`, `range`, `pr`, `session` set:

- **`release`** — `git describe --tags --abbrev=0` to find the most recent semver tag, then `git log <tag>..HEAD`. If no tags, fall back to auto-range with a warning.
- **`deployment`** — hybrid detection cascade (4 steps): (1) `gh release view --json publishedAt,tagName`, (2) `git tag --sort=-creatordate | head -1` matching `v?\d+\.\d+\.\d+`, (3) last commit on `origin/main` (or `origin/master`), (4) prompt user. First success wins. Print the resolved marker source in §4.1 Anchor so the user can verify what the skill thought "deployment" meant.

Designed to cover the union of CS (semver tags), SS (Bitbucket pipelines without GH releases), and builder repos (semver) deploy conventions without per-project config.

### Added — RESHIP-AND-VERIFY action for /retrospect (`plugin-claude-code/skills/retrospect/SKILL.md`)

New action introduced when §4.2 emits ❌ Not-in-bundle (Step 3.5.1 positively confirmed the fix did NOT ship, e.g., bundle returned 200 but the marker grep was empty, OR the deploy log shows a failed/superseded job). The fix's code is correct — it just didn't ship. §4.8 emits a project-appropriate re-deploy command (from `aria-config.md`'s `projects_list[<tag>]` if present, otherwise prompt user) plus a directive: "After re-deploy, re-run `/retrospect deployment` to confirm the bundle now contains the fix and validate outcome." Closes the loop between failed-deploy detection and re-validation.

### Changed — Positional scope syntax for /prospect and /retrospect

First positional argument is now the **scope keyword**; subsequent positional arguments are scope-specific. Existing flag forms (`--range`, `--pr`, `--session`, `--commit`, `--plan`, `--linear`, `--branch`, `--todos`) remain accepted indefinitely as backward-compat aliases. Both `/retrospect range a..b` and `/retrospect --range a..b` resolve identically. Argument-hint frontmatter updated to `[<scope>] [<scope-arg>] [--linear-post] [--no-source]`.

### Changed — `--linear` renamed to `--linear-post` on /retrospect (no alias)

For consistency with /prospect's existing `--linear-post` flag. The verb form makes the side-effect explicit (the flag triggers a POST to Linear, doesn't just consult it). Per Mike's pick, no `--linear` alias — old invocations break, but the rename is documented in plugin.json description and Step 0 mode table.

### Changed — Persistent log filename + structured YAML frontmatter

Reports persist to `~/knowledge/logs/prospect/<YYYY-MM-DD>-<scope>-<slug>.md` and `~/knowledge/logs/retrospect/<YYYY-MM-DD>-<scope>-<slug>.md` (existing files under the older `<YYYY-MM-DD>-<slug>.md` pattern are grandfathered — no rename).

Each report is now prepended with structured YAML frontmatter (Q1.1=2 schema):

```yaml
---
type: prospect | retrospect
date: <YYYY-MM-DD>
scope: <scope keyword>
goal: <one-line>
tickets: [<LINEAR-123>, ...]
steps_count | fixes_count: <N>
sourcing_pass: <flat block for prospect; nested bundle_marker + outcome blocks for retrospect>
patterns_hit: [...]
overall_verdict (prospect): PROCEED | PROCEED-WITH-CHANGES | HOLD | KILL
overall_outcome (retrospect): closed | partial | unresolved | mixed
related: [<paths to overlapping prior runs>]
tags: [<type>, <scope>, <project-tag-if-detected>, <pattern-tag-if-applicable>]
---
```

`related:` auto-detection (Q1.2=1, ticket-based): before writing, glob `~/knowledge/logs/{prospect,retrospect}/*.md` for files whose frontmatter `tickets:` overlaps with the current report's tickets. Cap at 10 most-recent overlaps. Bidirectional discoverability — yesterday's retrospect surfaces in today's prospect's `related:` and vice versa.

`overall_outcome` derivation (retrospect): `closed` if every fix's post-Step-3.5 Validated? is ✅; `unresolved` if any fix is ❌ Invalidated or ❌ Not-in-bundle; `partial` if any fix is ⚠ partial AND none are ❌; `mixed` for any other combination.

### Added — Reviews tier scan + Review Index in `/index` (`plugin-claude-code/skills/index/SKILL.md`)

Q1.3=1 (review reports discoverable via /context). Step 1's "Do NOT scan: ... logs/" rule replaced with a more precise carve-out: top-level `logs/*.md` (audit logs, hook debug log) remain excluded, but `logs/prospect/` and `logs/retrospect/` ARE scanned via a new "Reviews tier scan" sub-step. Review files are stored with `source: "review"` and pull retrospect/prospect-specific frontmatter (`type`, `scope`, `tickets`) alongside standard tags.

Step 9's `index.md` schema gets a new `## Review Index` section between `## Team-Shared Tag Index` and `## Stale Files`, with two subsections (Retrospects, Prospects), descending-by-date sort, compact one-line entries showing date / scope / goal (truncated) / tickets / overall_outcome|overall_verdict.

### Considered and deferred — Step 8 / 8c filter for review files (option C)

Considered applying a high-signal triple-gate filter (ticket-ID match / pattern-hit match / explicit citation) to /index Step 8 (Cross-Reference Pass) for review files, plus a skip-with-mention-exception for Step 8c (Skill Connection Discovery). Motivation: review files have rich tag sets that match many things shallowly via the existing ≥2-tag heuristic, producing dozens of low-signal Y/N suggestions per /index run; reviews are CONSUMERS of knowledge, not SOURCES that other files should link back to. Three options were proposed (A: high-signal triple-gate + direction asymmetry + Step 8c skip; B: skip Step 8 + Step 8c entirely; C: defer with documentation).

**Mike's pick: C.** Deferred because pattern depth is not yet known — until /index runs against several real review files in active /context queries, the actual signal-to-noise of the existing heuristic is theoretical. Better to ship the review-tier scan now, observe noise on real runs, refine filtering based on observed cases. Full design captured in `aria/IDEAS-BACKLOG.md` (2026-05-06 entry — `/index Step 8 + 8c filter for review files`) including implementation sketch and composes-with pointers to existing entries (the 2026-05-05 "/index focused-session cross-reference-only mode" and the 2026-04-30 "25th-Pass /index Run Findings").

### Preserved

All 34 working rules unchanged. Behavioral Foundation preamble from v2.14.0 unchanged. retrospect-patterns.md from v2.13.9 unchanged. /retrospect's existing 10-section report structure preserved verbatim (no section renumbering, no removals); the additions are: Step 3.5 procedural step inserted between Step 3 and Step 4, and §4.2/§4.3/§4.5/§4.7/§4.8/§4.10/Step 8 bodies extended to integrate Step 3.5 findings without breaking the section count.

### Origin — applying /retrospect's discipline to forward-looking work

The /prospect design surfaced from a 2026-05-06 session question: "we have /retrospect for shipped work, but the same per-fix validation discipline applies to plans before they ship — what if every step in a plan got the same scrutiny *before* code lands?" The answer was a mirror skill with parallel structure: same 10 sections, same validation taxonomy (in forward form), same hard rule (with a theory-driven carve-out for the obvious case that all plans are theory-driven). The Evidence-Sourcing Pass was added to *both* skills in the same pass to close the gap between "name the missing evidence" and "actively try to gather it" — a refinement Mike requested after seeing /prospect ship without it.

---

## [2.14.0] - 2026-05-06

**Behavioral Foundation preamble + Rule 20 reframed for upfront-criteria leverage + Evidence-and-limits section in README.** Distills the 34 working rules into four behavioral principles aligned with [Andrej Karpathy's January 2026 diagnosis](https://x.com/karpathy/status/2015883857489522876) and the [4-line CLAUDE.md repo](https://github.com/forrestchang/andrej-karpathy-skills) it inspired. Positions the 4-line foundation as a load-bearing entry point with the 34 rules as the operationalized expansion. Minor bump because the preamble is a user-visible structural addition above all 34 rules.

### Added — Behavioral Foundation preamble (`template/rules/working-rules.md`)

A new section between "How to Use This Document" and "Coding Rules" introduces four behavioral principles distilling what the 34 rules collectively enforce:

1. **Don't assume — surface tradeoffs.** *(Rules 5, 7, 9, 10)*
2. **Simplest solution wins — nothing speculative.** *(Rules 13, 14, 18)*
3. **Touch only what you must.** *(Rules 22, 25, 26)*
4. **Define success criteria upfront, loop until verified.** *(Rule 20)*

Each principle cross-references the rules below that operationalize it. Includes a "Why both layers exist" paragraph naming the conditions that justify expansion past four lines: (a) work spans multiple sessions and needs persistent discipline, (b) failures have asymmetric cost and need explicit gating, or (c) team coordination requires shared, named conventions. The volume past four is justified by the operational context, not added for its own sake.

### Changed — Rule 20 reframed for leverage + discipline (`template/rules/working-rules.md`)

Rule 20 retitled from "Always validate before assuming completion" to "Define success criteria upfront, validate before assuming completion." The original verify-before-done discipline is preserved verbatim as the second half. A new first half introduces the leverage framing: strong, verifiable criteria let Claude loop independently; weak criteria ("make it work", "fix the bug") require constant clarification. Concrete transformations included:

- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Refactor X" → "Ensure tests pass before and after"

A "Why both halves matter" paragraph names the distinction: verify-before-done is *discipline* (catches failure after the work), define-criteria-first is *leverage* (prevents most failure by giving the agent a verifiable target to loop against). Composes-with pointers to Rule 22 Step 6 and Rule 24 added.

### Added — Evidence and limits section (`README.md`)

A new section between "Philosophy" and "ARIA vs Other Memory Architectures" honestly names the calibration shape: real-failure data from the plugin author's projects, not controlled study; the 5-instance close-out cycle on 2026-05-05 as the strongest single calibration; no before/after benchmarks across the broader developer population. References the Karpathy 4-line repo as a peer with the same evidence shape ("strong resonance, no controlled study") and notes ARIA now ships those 4 principles as the Behavioral Foundation preamble. Includes "Where ARIA is most likely to help" and "Where ARIA may be overkill" lists to set expectations.

### Origin — applying the Karpathy 4-line article to ARIA

Surfaced from a 2026-05-06 review of [Yanli Liu's "The 4 Lines Every CLAUDE.md Needs"](https://levelup.gitconnected.com/the-4-lines-every-claude-md-needs-2717a46866f6) and the underlying `forrestchang/andrej-karpathy-skills` repo. The article's diagnosis — that behavioral constraints outperform feature checklists past a certain rule-count threshold — is partially a critique of ARIA-shaped systems. v2.14.0's response: keep the 34 rules (justified by ARIA's operational scope), add the 4-line foundation as the entry point, and acknowledge the evidence limit honestly. The four principles are not a replacement; they're the elevator-pitch summary of what the rules already enforce.

### Considered and deferred — `rules-examples.md` plugin-managed tier (S5)

Considered shipping a new plugin-managed file `template/rules/rules-examples.md` with before/after code walkthroughs per rule (modeled on [the Karpathy repo's EXAMPLES.md](https://github.com/forrestchang/andrej-karpathy-skills/blob/main/EXAMPLES.md)). Deferred because (1) per v2.13.7's "Considered and rejected — full approach file in plugin source" precedent, adding a new tier of shipped content is an ADR-class decision, not a routine release, (2) the integration cost is non-trivial — README.md tree, OVERVIEW.md managed-files list, setup SKILL.md (3 places) all require updates, and (3) the design intent question ("does ARIA ship per-rule examples, and at what tier — plugin-managed, user-curated like `approaches/`, or mixed?") deserves explicit deliberation. Recorded as a candidate for an ADR + future release.

### Considered and deferred — aria-cowork tool-portability framing (S6)

Considered adding a "principles transfer, phrasing doesn't" section to aria-cowork's README acknowledging the article's tool-portability point and the design challenge of generalizing aria-knowledge's enforcement layer (Code-only) to Cowork's skills-only surface. Deferred because aria-cowork is a sibling plugin with its own release cycle (v0.2.4 BUILT 2026-05-05); the framing edit belongs in aria-cowork's source, not aria-knowledge's. Recorded for the next aria-cowork release.

### Considered and deferred — litmus-test cull pass on 34 rules (S4)

Considered running Karpathy's litmus test ("Would removing this cause Claude to make a mistake it couldn't recover from?") on each of the 34 working rules to identify candidates for removal, demotion to user-side, or merging into adjacent rules. Deferred per user direction to a separate review session — the cull is judgment-heavy and shouldn't be bundled into a release that introduces new structure.

### Preserved

All 34 rules unchanged in body content and numbering. Rule 20's title evolved (refinement allowed per the file's stated rule-evolution policy) but the original "validate before assuming completion" sentence is preserved verbatim as the second half of the reframed rule. Retrospect-patterns.md from v2.13.9 unchanged.

---

## [2.13.9] - 2026-05-06

**Two new canonical retrospect patterns: `fix-without-call-site-audit` and `new-artifact-without-consumer-trace`.** Decomposes the broader completion-claim-without-trace family that v2.13.8 opened — covers two distinct sub-shapes surfaced by a five-instance real-use cycle, each with independent calibration data and distinct counter-disciplines. Pure additive content; no plugin behavior, schema, or skill changes.

### Added — Two canonical retrospect patterns (`template/rules/retrospect-patterns.md`)

- **`fix-without-call-site-audit`** — fixing a function-contract bug at one call site without auditing all sibling call sites of the same function for the identical gap. Detection cues cover commit-message framing ("fix at X" naming the symptom rather than the function), recurrence at sibling call sites within hours, and missing "audited all callers" language. Counter-discipline: grep all call sites of the function before claiming complete; document why any unpatched sibling is exempt. Calibrated against four sequential call-site instances in one 2026-05-05 close-out cycle — the strongest single-session calibration in the canonical library.

- **`new-artifact-without-consumer-trace`** — creating a new artifact (blueprint, route, skill, handler, template) consumed by a static enumerator (registry, manifest, dispatch table, type union) and claiming end-to-end completeness without verifying or updating the enumerator. Detection cues include the new file matching a plural-file shape, completion-claim language ("will work end-to-end", "auto-mirrors", "deployed") elided of consumer naming, and the consumer being reachable by a single grep that wasn't run. Counter-discipline: identify the consumer, grep for analogous entries, name the consumer explicitly in the completion claim. Inverse of the call-site discipline above: where `fix-without-call-site-audit` covers existing-function → multiple-callers, this pattern covers new-artifact → existing-enumerator. Calibrated against a new-artifact-vs-registry instance from the same 2026-05-05 close-out cycle.

### Origin — Sub-shape decomposition

Both patterns were surfaced by the same 2026-05-05 close-out cycle. The cycle produced five instances of completion-claim failure: four sharing the call-site-audit shape and one sharing the consumer-trace shape. Decomposition into two pattern entries (rather than one umbrella) preserves each calibration: 4x for `fix-without-call-site-audit`, 1x for `new-artifact-without-consumer-trace` — both at or above the bake level v2.13.8 shipped at.

### Layering map across four same-week releases

| Version | Layer | Surface |
|---|---|---|
| v2.13.6 | Rule text | "Architectural claims about existing systems" trigger added to Rule 34 |
| v2.13.7 | Layer 3 enforcement | Recognition cues + required `[Rule 34]` marker format |
| v2.13.8 | Retrospective × 1 | `architectural-claim-without-source-trace` (negative-existence claims about existing systems) |
| v2.13.9 | Retrospective × 2 | `fix-without-call-site-audit` + `new-artifact-without-consumer-trace` (two distinct completion-claim sub-shapes) |

The three v2.13.x retrospective patterns now cover three distinct completion-claim sub-shapes: "X doesn't enforce Y" (v2.13.8), "fixed at site X" omitting siblings (v2.13.9), and "X will work" omitting consumers (v2.13.9). Each has independent calibration data and distinct counter-disciplines.

### Considered and rejected — single umbrella pattern

Considered shipping one umbrella pattern (`completion-claim-without-trace`) covering both sub-shapes. Rejected because the 4x and 1x calibrations point to genuinely different counter-disciplines (audit call sites vs. grep registry consumers) — an umbrella would dilute both. Each canonical pattern in the library targets a specific counter-discipline, and merging the two would break that convention.

### Considered and deferred — artifact-shape hook gate

Considered shipping an artifact-shape gate in `pre-edit-check.sh` that fires on `Write` of new files matching registered globs in a per-project artifact-shape registry, emitting an advisory line ("creating artifact X matches shape Y; consumer is Z; have you grepped?"). Deferred because (1) one calibration instance for the consumer-trace shape is insufficient bake to lock the gate's storage location, severity (advisory vs. ack-required), and registry schema, (2) source-trace work required (read `pre-edit-check.sh`, current `aria-knowledge.local.md` schema, `enforcement-mechanisms.md` Layer 2/3 boundary criteria) is non-trivial and shouldn't be combined with content additions, and (3) the call-site-audit sub-shape is a poor fit for hook enforcement since it operates over edit-history not file-paths. Recorded as plan-of-record for v2.14.x pending usage data on (a) `new-artifact-without-consumer-trace` retrospective hit rate, (b) registry-shape diversity across projects, and (c) whether the canonical pattern alone closes the gap or hook enforcement is required.

### Preserved

All template content from v2.13.8 unchanged. `retrospect-patterns.md` is purely additive — the 10 prior canonical entries (`diagnose-from-shape-not-path`, `fix-bundling`, `bundle-unverification`, `speculative-iteration`, `judgment-confused-with-evidence`, `phrase-tell-consistent-with-evidence`, `pattern-matched-from-memory`, `pushback-as-cue`, `user-not-recruited`, `architectural-claim-without-source-trace`) are byte-identical to v2.13.8.

---

## [2.13.8] - 2026-05-05

**New canonical retrospect pattern: `architectural-claim-without-source-trace`.** Adds the failure-mode detection counterpart to v2.13.7's prospective Rule 34 layering. Where v2.13.7 added recognition cues + required marker format to catch the trigger *before* claiming, v2.13.8 adds the post-incident pattern that `/retrospect` runs detect when the trigger fired but wasn't caught — closing the prospective-plus-retrospective discipline pair against the same recognition gap.

### Added — Canonical retrospect pattern (`template/rules/retrospect-patterns.md`)

- **`architectural-claim-without-source-trace`** — new canonical pattern entry following the existing pattern-library format. Detection cues cover both code-side (architectural-substitution proposals before source-trace) and docs-side (stale "STILL OPEN" tracker entries written without source-trace) instances of the same recognition gap. The pattern's *Why it's a problem* names negative-existence claims ("X is not enforced") as the highest-confidence wrong-claim shape — *exactly* the claim that requires a source-trace because the cost of being wrong is shipping work that duplicates existing infrastructure or replaces working code. Counter-discipline cross-references Rule 34, framing the rule-text as the prospective catch and the pattern as the retrospective catch.
- First identified in a real-use retrospective on 2026-05-05 — same incident lineage as v2.13.6's Rule 34 trigger expansion and v2.13.7's enforcement layering. v2.13.8 closes the third leg.

### Origin — Layering map across three same-day releases

| Version | Layer | Surface |
|---|---|---|
| v2.13.6 | Rule text | "Architectural claims about existing systems" trigger added to Rule 34 (working-rules.md) |
| v2.13.7 | Layer 3 enforcement | Recognition cues + required `[Rule 34]` marker format + self-check questions (working-rules.md + change-decision-framework.md) |
| v2.13.8 | Retrospective detection | `/retrospect` pattern entry for post-incident bundle scans (retrospect-patterns.md) |

The three releases form a complete prospective-plus-retrospective discipline pair against the architectural-claims recognition gap. Rule 34 catches the trigger before the architectural turn happens; the new pattern catches the failure shape when `/retrospect` runs on a bundle where the trigger fired uncaught.

### Preserved

All template content from v2.13.7 unchanged. `retrospect-patterns.md` is purely additive — the 9 prior canonical entries (`diagnose-from-shape-not-path`, `fix-bundling`, `bundle-unverification`, `speculative-iteration`, `judgment-confused-with-evidence`, `phrase-tell-consistent-with-evidence`, `pattern-matched-from-memory`, `pushback-as-cue`, `user-not-recruited`) are byte-identical to v2.13.7.

---

## [2.13.7] - 2026-05-05

**Rule 34 enforcement layered up to soft Layer 3 (non-hook), plus restoration of `rules/retrospect-patterns.md` references in two user-facing template docs that were inadvertently dropped in v2.13.6.** Adds recognition cues, layer-trace methodology, required `[Rule 34]` marker format, self-check questions, and a CODEMAP-gap conditional clause to Rule 34's enforcement surface — without crossing to Layer 2 (hook). Closes the prevention-work item filed 2026-05-05 from a nav-architecture audit.

### Added — Rule 34 enforcement layered to Layer 3 (`template/rules/`)

Per `enforcement-mechanisms.md`, Rule 34 previously sat at Layer 1 (rule text + honor-system marker). The S62 nav-architecture audit (2026-05-04) provided calibration data: ~6 turns of architectural recommendation produced from a single-file render-layer read, when the actual rule was already implemented in a 20-day-old commit at the data-loader layer. **Recognition was the failure mode, not absence of rule text.** This release adds non-hook catches at Layer 3 — required output format that forces visible reasoning — without yet crossing to Layer 2 (hook prompt). Mirrors Rule 22's evolution arc: text first, format spec second, hooks once usage data clarifies trigger surface.

- **`template/rules/working-rules.md`** — under Rule 34's trigger list, added a **"Recognition cues"** sub-section listing two phrase-pattern categories that signal architectural-claims trigger risk:
  - *Positive architectural framing* — "the right model" / "the wrong model" / "architectural endpoint" / "the data flow should" / "this changes how [system] works" / "via substitution" / "substitution model" / "append model" / "should be [substituting / appending / merging]"
  - *Negative existence claims* (highest-confidence wrong-claim shape) — "doesn't enforce" / "isn't implemented" / "isn't handled" / "no [rule / check / validation] for this" / "this should be enforced but isn't" / "X is missing from [layer]"

  Phrase fragments give Claude concrete recognition cues, lowering threshold for the gate to fire. Single words like "append" or "merge" appear in routine code talk and are too noisy alone, so the gate is on phrase-fragments only.

  Also added a **"CODEMAP-gap conditional"** clause: if the project has a CODEMAP and the trigger fires for an area whose CODEMAP doesn't surface the rule-enforcement layer, file a gap before claiming. **Conditional on CODEMAP existence** — does not force CODEMAP creation as a Rule 34 prerequisite. If the project doesn't use CODEMAPs, the layer-trace methodology still applies; the gap-filing requirement doesn't.

- **`template/rules/change-decision-framework.md`** — under "Plan-Level Application (Rule 34)":
  - Added **"Layer-trace methodology (architectural-claims trigger)"** sub-section with the 5-step trace that populates Step 2 (Intake) and Step 6 (Validate) of the 7-step framework when the architectural-claims trigger fires: CODEMAP-first → cross-layer grep across data/transform/render/export/type/validator → `git blame` recent commits → simulate data flow with current state → only then claim.
  - Expanded the terse "Marker:" paragraph into a full **"Required marker format"** specification with a concrete 7-step body example. Per the 2026-05-02 design decision pinning the marker name (`[Rule 34]`, not `[Plan · Rule 22]`), the block mirrors Rule 22's per-edit marker structure but covers the whole plan, with framework body identical to Rule 22 High Impact format (Identify / Intake / Criteria / Solutions / Rank / Validate / Execute). Each labeled field is a recognition checkpoint; skipping a field means the framework step it represents was skipped at plan-formation time.
  - Added **"Self-check before claiming"** sub-section with 4 forcing-function questions targeting the highest-value recognition gaps (have I read the layer that actually contains the rule's enforcement; recent commits; CODEMAP coverage; cross-layer grep for negative-existence claims).
  - Updated **"Enforcement state"** paragraph to reflect Layer 3 status. Self-audit of transcripts for missing `[Rule 34]` blocks where they should appear is named as the calibration data feeding the eventual Layer 2 hook decision.

### Origin — Rule 34 enforcement layering

Surfaced from a nav-architecture conversation (2026-05-04): ~6 turns of architectural recommendation about a "missing" append model when the append model was already implemented in the loader, committed 2026-04-15 (20 days before the conversation). User explicit pushback ("review and validate") triggered the audit that surfaced the gap. The S62 retrospective produced a validated approach (`audit-before-architecture-claims.md`, user-side) and queued plugin-source prevention work as an extraction-backlog item dated 2026-05-05. This release closes that loop. The phrase-pattern categories and methodology shipped in plugin source are abstracted from that approach; concrete project-specific examples, file references, and memory cross-refs stay user-side.

### Considered and rejected — full approach file in plugin source

Considered shipping `template/approaches/audit-before-architecture-claims.md` as a new tier of plugin-managed content. Rejected because (1) plugin design intent (per `setup` SKILL.md) treats `approaches/` as user-curated content with only the README skeleton shipped, (2) the approach was validated 2026-05-05 with one example session — insufficient bake time across diverse projects to generalize, (3) project-specific examples (commit hashes, file paths, memory cross-refs) are what make it concrete; sanitizing for general use weakens it, and (4) shipping one approach establishes a precedent requiring a generalizability principle for which others ship — better filed as an ADR-class decision than a routine patch. The Layer 3 mechanism shipping here closes most of the gap the approach addresses without changing plugin source's content model.

### Fixed — `template/README.md` rules/ tree

The `rules/` directory tree in the README's "Structure" section now lists `retrospect-patterns.md` alongside the other four rules-tier files. Previously the file shipped at `plugin-claude-code/template/rules/retrospect-patterns.md` and was referenced by `/retrospect` and `/setup`, but the user-facing tree omitted it — making it undiscoverable to anyone reading the template README to understand what's in their knowledge folder.

### Fixed — `template/OVERVIEW.md` plugin-managed files paragraph

The "Plugin-Managed vs User-Owned Files" section's managed-files list now includes `rules/retrospect-patterns.md` between `rules/enforcement-mechanisms.md` and `projects/README.md`. This brings OVERVIEW.md in sync with `plugin-claude-code/skills/setup/SKILL.md` (lines 65 and 105), which already listed the file as plugin-managed and in the `/setup` diff loop — the contradiction has now been resolved.

### Origin — README/OVERVIEW docs regression

Surfaced during a `/setup` diff session on a v2.13.6-installed knowledge folder where the user noticed both files were listed as "user ahead, plugin regressed." Cross-checked against the file's actual presence in `plugin-claude-code/template/rules/` (still shipped) and against `setup/SKILL.md` (still authoritative on managed-file status). Both were correct; the documentation surface was the only point of drift. This patch restores the documentation invariant.

## [2.13.6] - 2026-05-05

**Documentation patch — surface aria-cowork as a sibling plugin, cross-reference the new Cowork plugin-authoring guide, and refine Rule 34's trigger list with an architectural-claims trigger surfaced by a real failure mode.** Pure CLAUDE.md + template/rules/ additions; no plugin behavior, schema, or skill changes.

### Added — Rule 34 trigger refinement in `template/rules/`

A new trigger added to Rule 34's plan-level review list: **"Architectural claims about existing systems"** — asserting how a system's data flow, rendering model, or rule-enforcement layer currently works *or doesn't work*. Single-layer reads frequently produce wrong claims when transformations live upstream; the claim becomes a load-bearing premise for downstream proposals.

- **`template/rules/working-rules.md`** — added the trigger bullet to Rule 34's trigger list, between "Asymmetric failure cost" and the "Out of scope" sub-section.
- **`template/rules/change-decision-framework.md`** — added the matching "or claims about existing systems" qualifier to the parenthetical trigger summary at the start of "Plan-Level Application (Rule 34)" so the summary stays in sync with the authoritative list.

**Origin:** A multi-turn conversation produced ~6 turns of architectural recommendation about an existing nav-construction layer, based on a single-file render-layer read. The actual rule was already implemented at the data-loader layer, in a commit predating the conversation by 20 days. Audit found this only after explicit pushback. The "currently works or doesn't work" qualifier specifically catches the highest-confidence wrong-claim shape — claims that an existing rule *isn't* enforced when it actually is, where the proposed fix duplicates already-existing logic.

**Cross-plugin parity:** aria-cowork v0.2.4 mirrors this template change in the same patch window — both plugins ship the same Rule 34 trigger list per the cross-plugin compatibility note in their CLAUDE.mds.

### Added — `CLAUDE.md` updates

- **New "Sibling Plugin (aria-cowork)" section** between the intro and Project Structure. Names the sibling repo (`mikeprasad/aria-cowork`, public, at `~/Projects/aria/aria-cowork/`), notes the shared `~/Projects/knowledge/` folder + additive-only `aria-config.md` schema (per aria-cowork's ADR-002), flags shared-surface edit caution (cross-plugin compatibility on field names, template/rules/ content, working-rules.md numbering), summarizes the 10-of-23 skills port + 5 explicit Code-only exclusions per aria-cowork's ADR-005, and forward-points to `knowledge/guides/claude/cowork-plugin-validation.md`.
- **New cross-project knowledge bullet**: `knowledge/guides/claude/cowork-plugin-validation.md` added to the Knowledge Repository list alongside the existing Code-side `plugin-development.md`. The Cowork guide captures durable findings from the aria-cowork v0.2.0 → v0.2.1 description-length-cap diagnostic — relevant to anyone coordinating with aria-cowork or shipping a Cowork-side plugin.

### Considered and rejected — `captured_via: aria-knowledge` field backport

aria-cowork v0.1.0–v0.2.3 wrote `captured_via: aria-cowork` to `/ask` and `/clip` frontmatter. Backporting a symmetric `captured_via: aria-knowledge` was considered for cross-surface provenance audit. **Rejected** per Rules 13 + 18 (simplest solution wins; foundational design over patching) — per-doc metadata accumulates unbounded cost across 100s of captured docs over months for a hypothetical-only consumer. aria-cowork v0.2.4 also removes the field on the same reasoning, restoring symmetry rather than breaking it. Better alternatives if surface-provenance becomes a real audit need: centralized `logs/capture-log.md` event log, time-correlation against existing surface session logs, or discretionary `tags: [surface:cowork]` on specific captures.

### Preserved

- All skill behavior unchanged.
- All hook configurations unchanged.
- aria-config.md schema unchanged.
- License + repository + keywords + homepage in plugin.json unchanged.
- All template content outside Rule 34 trigger list unchanged.

---

## [2.13.5] - 2026-05-03

Patch release adding the `/retrospect` skill — a structured retrospective tool for shipped commit ranges with per-fix validation enforcement, simpler-alternative discipline, re-diagnosis when fixes failed, and a growing failure-mode pattern library.

### Added — `/retrospect` skill in `plugin-claude-code/skills/retrospect/SKILL.md`

A new slash command that runs a 10-section retrospective on a shipped commit range, single commit, PR, or current session. The skill enforces a validation discipline: no fix is marked effective without explicit, named evidence (log event, reproduction-then-fix-verified, production instrumentation, or deployed-state check). Unvalidated fixes are flagged 🤷 Bundle-unverified or ❓ Unvalidated and cannot reach a KEEP action. Failed/partial fixes feed back into a re-diagnosis section that names surviving hypotheses and the specific instrumentation needed to discriminate between them — converting failed releases into evidence for the next attempt rather than another speculative fix.

The skill also runs a **failure-mode pattern check** against `rules/retrospect-patterns.md` (canonical) and `projects/<proj>/retrospect-patterns.md` (project-specific when applicable). Pattern hits surface named process failure modes (e.g., `diagnose-from-shape-not-path`, `bundle-unverification`, `speculative-iteration`, `phrase-tell-consistent-with-evidence`) so that recurring discipline gaps are visible across retrospectives. Novel patterns identified during a retrospective can be added to either library on user approval.

### Added — Canonical pattern library at `plugin-claude-code/template/rules/retrospect-patterns.md`

Seeded with 9 canonical, project-agnostic failure-mode patterns derived from real retrospective evidence. Each entry includes detection cues, why-it's-a-problem, counter-discipline, and a references list. The file is registered as plugin-managed in `plugin-claude-code/skills/setup/SKILL.md` — user-added patterns appear as diff prompts on plugin upgrades, never silently overwritten.

### Added — Plugin-managed registration in `plugin-claude-code/skills/setup/SKILL.md`

`rules/retrospect-patterns.md` added to both the educational plugin-managed file list and the diff-loop file list, so `/setup` recognizes the new template.

### Added — `/retrospect` listing in `plugin-claude-code/skills/help/SKILL.md` and `README.md`

Discoverability via `/help` and the public-facing skill catalog.

### Why this skill now

After shipping releases that produced multi-fix bundles where some fixes were necessary, some addressed misdiagnosed causes, and some over-engineered working code paths, the failure mode was clear: without a structured retrospective, the next instinct after a partial release is another speculative fix, repeating the loop. The `/retrospect` skill makes a structured retrospective the default response to a failed/partial release and treats post-deploy reality (not pre-merge code review) as the primary source of truth. Validation enforcement is the keystone — no fix is marked "shipped" without named evidence — and the failure-mode pattern library makes process learnings reusable across projects rather than re-discovered each retrospective.

### Soft-suggest trigger

The skill instructions include Claude-side judgment for offering `/retrospect` (never auto-executing) when the user's message contains regression cues ("still broken," "didn't fix," "review what you did," sharing test logs that show failure) and the current session has shipped recent fixes. Hook-based auto-trigger is deferred to v2 pending real-world calibration of which release events deserve auto-prompting.

### Out of scope (v1)

- Cross-change pattern *interpretation* (raw counts only)
- Automated pattern cue matching (judgment-based in v1)
- Auto-trigger on git push events
- Linear ticket auto-creation for FOLLOWUP-TICKET actions (drafts only in v1)
- Multi-bundle/series retrospectives

### Upgrade notes

- **Reinstall recommended** to pick up the new skill, the seeded canonical pattern library, and the setup registration.
- **No config migration** — no new hooks, no new top-level config keys. (A future `retrospect:` block in `~/.claude/aria-knowledge.local.md` will configure default destinations; v1 uses fixed defaults.)
- **No existing skill behavior changed** — `/retrospect` is purely additive.

## [2.13.4] - 2026-05-02

Patch release adding **Rule 34: Validate the plan with Rule 22's framework before executing** to the working-rules template, plus supporting cross-references in `change-decision-framework.md` and `enforcement-mechanisms.md`. Rule 33's plan-level counterpart — extends the same framework discipline from per-edit to per-plan scope.

### Added — Rule 34 in `plugin-claude-code/template/rules/working-rules.md`

Plan-formation discipline rule directing that any qualifying plan be validated with Rule 22's full 7-step framework *before* execution begins. The goal: validate that this is the right plan based on (a) what we know now, (b) what's accessible to know, and (c) the actual goal. A plan can pass per-edit Rule 22 on every edit and still fail systemically if any framework step — Identify, Intake, Criteria, Solutions, Rank, Validate, Execute — was skipped or shortcut at plan-formation time.

**Triggers (plan-level review required):** new features, external surfaces (composes with Rule 33), architecture/structural changes, re-implementations/rewrites/migrations, unfamiliar-domain plans, asymmetric failure cost (irreversible operations, shared state, public-repo content).

**Out of scope:** localized bug fixes, doc-only changes within existing structure, single-edit operations, routine maintenance.

**Marker:** Claude emits a `[Rule 34]` block before the first qualifying edit, formatted the same as Rule 22's per-edit marker but covering the whole plan. Per-edit `[Rule 22]` markers continue to fire after; in-scope edits can briefly reference the plan instead of re-deriving the framework.

### Added — Plan-Level Application section in `change-decision-framework.md`

Documents that Rule 22's framework runs at two scopes: per-edit (hook-enforced via `PreToolUse`/`PostToolUse` on Edit/Write) and per-plan (currently discipline-enforced via Rule 34's `[Rule 34]` marker). Includes plan-level application of all 7 framework steps and clarifies the relationship to ARIA's existing batch-manifest mechanism — batch manifests reduce ceremony *during* execution within a declared scope; Rule 34 validates plan *quality before* execution starts. Distinct axes, complementary in practice.

### Added — Rule 34 enforcement note in `enforcement-mechanisms.md`

Brief paragraph noting Rule 34 currently uses Layer 1 only (CLAUDE.md text + discipline-emitted marker). Hook enforcement deferred pending real-world calibration of trigger heuristics — matches Rule 22's own evolution arc (text first, hooks added once usage data clarified the trigger surface).

### Why this rule now

Same scraping-API origin as Rule 33: an integration was planned, executed cleanly per per-edit Rule 22, and failed on every call due to assumptions that the freely-accessible documentation would have corrected. Rule 33 patches the third-party-API-specific case at the call layer; Rule 34 patches the general plan-formation case at the framework layer. Both Rule 27's model-ID-rename origin and Rule 33's scraping-API origin fit Rule 34's trigger set retroactively, which validated the rule's design before shipping.

### Dogfood note

This release applied Rule 34 to its own creation. The original 8-surface plan (working-rules.md + plugin.json + marketplace.json + CHANGELOG + CLAUDE.md + 2 README refs + Projects/CLAUDE.md) was expanded to 10 surfaces after plan-level intake surfaced two real dependents — `change-decision-framework.md` (cross-reference target of Rule 34's wording) and `enforcement-mechanisms.md` (Rule 34's enforcement state belongs alongside Rule 22's). Without the plan-level review, Rule 34 would have shipped with a silent cross-reference inconsistency to a doc that's per-edit-only. The rule earned its keep on its first run.

### Upgrade notes

- **Reinstall recommended** to pick up Rule 34 in `working-rules.md`, the new section in `change-decision-framework.md`, and the enforcement-mechanisms note. Existing rules 1-33 are unchanged.
- **No config migration.** No new fields, no new hooks (yet), no skill changes.
- **Rule numbering preserved.** Rule numbers remain permanent IDs per the file's "How to Use" directive.

### Maintainer notes

- README.md and CLAUDE.md rule-count references updated from "33 rules" to "34 rules".
- Hook implementation deferred — trigger heuristics need real-world data before mechanism design. Discipline-only ship matches Rule 22's text-first evolution arc.
- Per `feedback_aria_versioning_patch_for_new_skill`: a single isolated rule addition is a patch bump.

## [2.13.3] - 2026-05-02

Patch release adding **Rule 33: Verify third-party surfaces against current docs before use** to the working-rules template. Single isolated rule addition; no skill, hook, or behavior changes.

### Added — Rule 33 in `plugin-claude-code/template/rules/working-rules.md`

Proactive doc-check rule directing that any third-party API, SDK, library, CLI, or external tool surface be verified against current documentation before the call is written. Defines *current* as fetched-or-read-this-session (not training memory, not analogy, not cached belief). Provides four objective triggers (first-use, version-volatile surfaces, silent-failure-prone calls, project-version-differs-from-training-version), a five-step routing order (local docs → `context7` → official docs → `--help` → ask the user), an explicit out-of-scope clause for language standard library, and a Rule 7 escape hatch when docs are inaccessible.

Composes with **Rule 27** as its proactive counterpart: Rule 27 verifies external identifiers after a failure; Rule 33 verifies before the call.

### Why this rule now

A new scraping API integration in another session produced multiple runtime errors — payload shape, auth, pagination — every one of which was resolved by reading the API documentation after the fact. Reading the docs before writing the integration would have prevented all of them. The rule names this failure mode (trained-knowledge drift + unfamiliar surfaces produce calls that look correct, pass review, and fail at runtime) and routes around it deterministically.

### Upgrade notes

- **Reinstall recommended** to pick up the new rule in `working-rules.md`. Existing rules 1-32 are unchanged.
- **No config migration.** No new fields, no new hooks, no skill changes.
- **Rule numbering preserved.** Rule numbers remain permanent IDs per the file's "How to Use" directive.

### Maintainer notes

- README.md and CLAUDE.md rule-count references updated from "31 rules" to "33 rules" (the count had been stale since Rule 32 added in v2.10.6; v2.13.3 corrects both the previous drift and the current addition).
- Per `feedback_aria_versioning_patch_for_new_skill`: a single isolated rule addition is a patch bump, not a minor.

## [2.13.2] - 2026-04-29

Documentation patch release. Adds three Tier-2 docs (public on the GitHub repo, NOT shipped in the plugin zip) that surface positioning, cross-pollination tracking, and release-validation discipline. **No plugin behavior changes** — `plugin/` is unchanged from v2.13.1, so users running v2.13.1 do not need to reinstall.

### Added — `docs/non-goals.md`

Explicit statement of what aria-knowledge does NOT aim to do, separated into permanently out of scope vs deferred. Helps prospective users self-select before installing, especially given the existence of adjacent execution-first plugins. Includes a pointer to [aria-ex1](https://github.com/nrek/aria-ex1) for users whose fit is execution scaffolding without the personal-knowledge-management surface.

### Added — `docs/related-repo-delta-ledger.md`

Append-only ledger of notable changes from related Claude Code plugin repos (currently aria-ex1), classified IMPORT / OPTIONAL / REJECT / N/A per change. Tracks both directions of cross-pollination — changes adopted from related repos AND changes that originated in aria-knowledge and were adopted downstream. Auditable record of design relationships across versions.

### Added — `docs/release-validation.md`

Pre-release checklist walking each skill, hook, and release-artifact step across eight phases (setup, exploration, capture, audit, lookup, hooks, distill, release artifacts). Catches regressions that `tests/run.sh` doesn't surface — drifted skill prose, renamed commands, broken `/setup` flows on existing config. Codifies the two-commit release pattern (source changes commit → `release.sh` → release artifacts commit → push).

### Why these now

aria-knowledge cross-pollinates with [aria-ex1](https://github.com/nrek/aria-ex1) (a leaner fork). Until v2.13.2 the relationship was implicit; the three new docs make it auditable, help users choose between adjacent plugins, and capture release-validation discipline that's been informal until now. All three docs adopt patterns observed in aria-ex1 v0.1.1 with content fully written from aria-knowledge's perspective.

### Upgrade notes

- **No reinstall required** for users on v2.13.1 — the plugin zip's contents are unchanged.
- **For new installs**, the v2.13.2 zip is functionally identical to v2.13.1's; the version bump exists to give the documentation additions a release reference.
- **Maintainers:** consult `docs/release-validation.md` before tagging the next release. Consult `docs/related-repo-delta-ledger.md` when reviewing changes from aria-ex1 (or future related repos) for adoption.

## [2.13.1] - 2026-04-29

Patch release fixing two real spec gaps surfaced during the first `/audit-share` run on a non-trivial knowledge folder. Both issues caused the v2.13.0 audit-share to silently produce zero shareable candidates on data that should have produced 15+. No config migration; no new fields; backward-compatible with v2.13.0 setups.

### Fixed — Path-derived tag detection (`/audit-share` Step 2)

The v2.13.0 spec required a frontmatter `project:` field for tag detection — but ARIA's actual data model uses `tags:` arrays plus path location under `projects/<tag>/`. `/index` Phase 4 (since v2.8.0) already recognized this via Decision #9 (path-derived tag union); `/audit-share` Step 2 just hadn't picked up the convention.

`/audit-share` Step 2 now derives project tag(s) from three sources, unioned (matches `/index` exactly):
- **Path-derived:** files under `{knowledge_folder}/projects/<tag>/` carry `<tag>` implicitly.
- **Frontmatter `project:` field** if present (multi-value comma-split).
- **Frontmatter `tags:` array:** any tag matching a project in `projects_shared_knowledge` triggers a share recommendation.

Multi-tag files (e.g., a file tagged `[architecture, cs, ss]` with `cs,ss` enabled) generate one share recommendation per matching project — independent destinations per share. This is cross-PROJECT-GROUP relevance, not cross-sub-repo within one group, so it doesn't trigger `cross/` treatment.

### Fixed — Multi-repo destination resolution (`/audit-share` Step 5, `/index` Phase 5, `/setup` folder detection)

The v2.13.0 spec wrote files to `<project-root>/_project-knowledge/` and ran `git add` from that path — assuming `<project-root>` is always a git repo. But `projects_list` paths often resolve to **container directories** that hold multiple sub-repos (e.g., a project group whose sub-repos are `<project-root>/<backend-sub-repo>/`, `<project-root>/<web-sub-repo>/`, `<project-root>/<mobile-sub-repo>/`). When the container isn't a git repo, the v2.13.0 `git add` step silently no-ops; files land in untracked container directories.

`projects_groups` already documents the role:sub-repo mapping per project tag (since v2.9.0, parsed by `/distill` and `/stitch`). v2.13.1 makes `/audit-share`, `/index`, and `/setup` all consult `projects_groups[tag]` when resolving destinations:

- **`/audit-share` Step 2.3 target-path resolution** — single-repo path unchanged. Multi-repo path runs a **role-detection heuristic** on file content + tags (keyword scoring against `backend`, `web`, `mobile`, plus any custom roles): single dominant role → that sub-repo's `_project-knowledge/`; multiple roles or tied scores → **primary sub-repo** (first declared role) `_project-knowledge/cross/`. User can `modify N` in the batch summary to override the recommendation.
- **`/audit-share` Step 5.8 `git add`** — now uses `git -C <sub-repo-root> add ...` to make the working tree explicit; protects against the silent-no-op trap where `git add` from a non-repo container exits cleanly without staging.
- **`/audit-share` Step 7 IDEAS-BACKLOG migration** — multi-repo migration target is `<project-root>/<primary-sub-repo>/_project-knowledge/IDEAS-BACKLOG.md` (always primary, since IDEAS-BACKLOG entries are project-wide queue items, not per-role). Filesystem `mv` from the container, then `git -C <primary-sub-repo-root> add` to stage.
- **`/audit-share` Step 5.5 public-repo flag** — visibility detection scoped per sub-repo (was per-container).
- **`/index` Phase 5** — single-repo scan unchanged. Multi-repo scan iterates `projects_groups[tag]` role:sub-repo pairs and scans each sub-repo's `_project-knowledge/`. The path stored for each entry is absolute-from-home so `/context` can render it correctly; the `project:` annotation is the parent project tag (not the sub-repo name) so cross-sub-repo discovery within a group still groups by project.
- **`/setup` existing-folder detection** — same single-vs-multi branch; multi-repo projects probe each sub-repo independently.

### Why fold these patches together

Both fixes are corrections to the same narrow surface (where do we read from / write to for the team-shared tier) that v2.13.0 shipped with overly narrow assumptions. They share the same `projects_groups[tag]` lookup and the same single-vs-multi-repo branch shape, so fixing them in one release keeps the spec internally consistent across audit-share / /index / /setup.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` (or unzip the v2.13.1 release zip into that directory).
- **Run `/setup` after upgrade** to record `last_setup_version: 2.13.1`. No config field changes from v2.13.0 — `projects_shared_knowledge` (comma-separated tag list) and `author_tag` (string) are unchanged in shape.
- **Backward-compatible with v2.13.0 configs.** Single-repo project setups continue to work identically. Multi-repo project setups (those with `projects_groups[tag]`) now actually function — previously they would silently produce zero shareable candidates and zero indexable team-shared files.

## [2.13.0] - 2026-04-28

Minor release. Adds a third knowledge tier — **Shared Knowledge** — that lets developers promote selected personal knowledge into per-repo `_project-knowledge/` folders so teammates working in the same code repo can find and read it. The personal knowledge tier (`~/Projects/knowledge/`) and project knowledge tier (`projects/{tag}/`) are unchanged; the new tier composes with both. Fully opt-in and **per-project**: the `projects_shared_knowledge` config field is a comma-separated tag list (e.g., `cs,ss`) — empty/missing means feature disabled, populated means enabled for those specific projects only. Most users have many repos but only a few with teams to share with; this avoids accidentally exposing solo projects to a non-existent team-share workflow.

The release also renames the `/audit-knowledge` Accept submenu disposition from `plan` to `backlog` (with corresponding rename of the destination file `PLAN.md` → `IDEAS-BACKLOG.md`) — the `plan` term was overloaded with implementation-plan semantics elsewhere (`docs/plans/`, `superpowers:writing-plans`) and consistently produced confusion about what the destination was for.

### New — `audit-share` skill (alias `share-audit`)

The batch-review surface for promoting personal knowledge to team-shared. Walks `~/Projects/knowledge/insights/`, `decisions/`, `approaches/`, `rules/`, plus IDEAS-BACKLOG.md entries, and recommends a destination per item:

- **Repo-scoped** items (matching a project tag in `projects_list`) → `<project-root>/_project-knowledge/{YYYY-MM-DD}-{author}-{slug}.md`
- **Cross-cutting** items (`project: cross`) → `<project-root>/_project-knowledge/cross/{YYYY-MM-DD}-{author}-{slug}.md` in a user-selected repo
- **Skip** items (no project tag, or types out of scope — `feedback`, `references`)

Presents a numbered batch summary grouped by recommended action; user picks `all`, specific numbers, `modify N` to change action/destination/slug, or `skip`. Public-repo targets get a sanitization warn-prompt before each write. Files are `git add`-ed but not committed — user reviews staged changes and commits through their normal flow.

Frontmatter back-pointers maintain provenance both directions: personal copies gain a `shared:` array entry pointing at where each share landed; team copies carry `origin:`, `shared_by:`, and `shared_at:` fields naming the source.

### New — `_project-knowledge/` folder convention

Each project repo where the user has shared knowledge gains a conventional folder:

```
<project-root>/
└── _project-knowledge/
    ├── README.md                           (auto-created on first share — convention explainer for non-ARIA teammates)
    ├── IDEAS-BACKLOG.md                    (idea queue moves here when feature enabled)
    ├── {YYYY-MM-DD}-{author}-{slug}.md     (repo-scoped knowledge)
    └── cross/                              (cross-cutting items)
        ├── IDEAS-BACKLOG.md
        └── {YYYY-MM-DD}-{author}-{slug}.md
```

Folder name `_project-knowledge/` — leading underscore sorts to top of repo listings; NOT hidden; tool-agnostic so non-ARIA teammates can read/write the markdown directly.

### New — `/index` Phase 5 + `/context` "Team-shared" grouping

Read-side aggregation — no STITCH integration needed:

- `/index` gains a new scan phase that walks each project's `_project-knowledge/` folder and adds entries to a new `## Team-Shared Tag Index` section in `index.md`. Path-derived metadata (`project: <tag>`, `scope: repo|cross`) is preserved as annotation.
- `/context` reads the new section in Step 4c and groups results in Step 5 as **Team-shared → Project-specific → Cross-project** (continuous numbering across all three).

Tag-based discovery works seamlessly — a query like `/context api` surfaces team-shared `api` files alongside personal/project results. No new STITCH file format; no new query syntax.

### New — `/setup` integration

After Project Setup completes, `/setup` asks two follow-up questions when projects tier is enabled:

1. *"Which projects do you want to enable shared knowledge for?"* — sets `projects_shared_knowledge` to a comma-separated tag list (or empty for disabled); each tag must already exist in `projects_list`
2. *"Author tag for shared-knowledge filenames?"* — sets `author_tag: <string>` (falls back to deriving from `git config user.name`)

Followed by an offer to invoke `/audit-share` inline as the cold-start sweep.

The CLAUDE.md reference offer (a 5-line "Team-Shared Knowledge" section pointing teammates at the convention) lives inside `/audit-share` Step 6.5 rather than at setup time. It fires the first time `audit-share` actually writes to a repo's `_project-knowledge/` folder — at that moment the folder + README exist (no aspirational forward reference), the user has just made an active sharing decision, and the prompt can carry per-repo confirmation with git-tracked detection and three warning tiers (public remote / private remote / unknown). Default is `N` regardless of tier; idempotency check skips the prompt on subsequent shares to repos that already have the reference.

For multi-repo projects (those with a `projects_groups` entry), Step 6.5b runs after the sub-repo offer to additionally surface the **container's** CLAUDE.md with a group-aware text variant. The container variant references each sub-repo's `_project-knowledge/` folder by name rather than describing a non-existent `<container>/_project-knowledge/`. Same per-file confirmation, default-N posture, and three-tier warning system as 6.5a. A session-level cache prevents re-prompting when subsequent shares hit sibling sub-repos within the same `audit-share` invocation; idempotency at the file level (existing-heading probe) prevents duplicate appends across runs.

### Changed — `/audit-knowledge` Accept submenu disposition `plan` → `backlog`

The previous `plan` disposition wrote to `plans/{slug}.md` (or `PLAN.md`) with `## Goal`/`## Why` headers — overloading the `plan` term with execution-plan semantics that already had separate homes (`docs/plans/`, `superpowers:writing-plans` output). Renamed to `backlog` with destination `IDEAS-BACKLOG.md` at the project-root path; treats the destination as a queue (dated entries) rather than a sequenced execution doc.

When the project's tag appears in `projects_shared_knowledge`, the destination shifts to `<project-root>/_project-knowledge/IDEAS-BACKLOG.md` (team-visible); migration of existing project-root `IDEAS-BACKLOG.md` files happens on first `/audit-share` invocation. Projects whose tags are NOT in `projects_shared_knowledge` keep IDEAS-BACKLOG.md at the project root (personal-tier behavior unchanged).

16 surfaces across 7 files updated for terminology consistency: `audit-knowledge/SKILL.md`, `template/intake/ideas/README.md`, `template/OVERVIEW.md`, `template/README.md`, `QUICKSTART.md`, `extract/SKILL.md`, `audit-config/SKILL.md`. The previous `audit-config` Step 5 PLAN.md alignment check (now obsolete under queue semantics) replaced with an IDEAS-BACKLOG.md presence check.

### Changed — `/setup` Step 8 summary surfaces shared-knowledge status

Adds one bullet to the post-setup confirmation: *"Shared knowledge: enabled (author_tag: {tag}) | disabled (opt-in via re-run /setup)"*.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` (or unzip the v2.13.0 release zip into that directory).
- **Run `/setup` after upgrade** to record `last_setup_version: 2.13.0` and (optionally) opt into the new Shared Knowledge tier. The two new config fields (`projects_shared_knowledge`, `author_tag`) are introduced as `[NEW]` markers in the advanced-options bundle on re-run.
- **Backward-compatible defaults.** `projects_shared_knowledge` defaults to empty (feature disabled, no projects enabled); existing users who don't opt in see no behavior change. A legacy literal `true` from any pre-publish v2.13.0 stub is treated the same as empty and triggers `/setup` to populate the list properly on next run. The `plan → backlog` disposition rename is also backward-compatible — the new disposition keyword `backlog` is recognized; users with existing IDEAS-BACKLOG.md files at project-root continue to work.
- **No config migration required.** Existing configs (with or without `projects_groups`, with or without project tier enabled) work unchanged.

## [2.12.2] - 2026-04-26

Patch release. Closes a long-standing documentation gap around `projects_groups`, the multi-line YAML field consumed by `/distill` and `/stitch` for multi-repo group mapping. Until now the field was documented only inline in the two consuming skills' shared-block, with no single-page schema reference and no `/setup` awareness — users running `/setup` got no signal that the field existed in their config, and users hand-editing `~/.claude/aria-knowledge.local.md` had no canonical place to look for the schema. v2.12.2 adds a dedicated `CONFIG.md` reference covering all 18 frontmatter fields plus the skill-only tier, and extends `/setup` with read-only awareness so re-runs surface existing groups and link to the schema.

### New — `plugin/CONFIG.md` configuration schema reference

A single-page reference documenting every field in `~/.claude/aria-knowledge.local.md`:

- **Two parser tiers** — explicit framing of the hook-parsed (column-1, grep+sed-safe) versus skill-only (multi-line YAML, parsed by Claude in skill context) split per ADR 028. Helps users understand why some fields fit the `/setup` advanced-options bundle and others don't.
- **Hook-parsed table** — all 18 single-line fields with type, default, and which hook or skill reads them.
- **Skill-only schema** — `projects_groups` block structure with standard role names (`backend`, `web`, `mobile`), custom-role conventions, and the optional `stitch_path` sub-field per ADR 034.
- **Format rules and hand-editing checklist** — the same parser invariants that have been embedded in the `/setup` SKILL Step 7 formatting block, surfaced here for users who edit the config directly without running `/setup`.

Cross-linked from `QUICKSTART.md`, `setup` SKILL Step 6, and the `<!-- shared-block: group-loader -->` opening line in both `distill` and `stitch` SKILL.md.

### Changed — `/setup` awareness for skill-only fields

Four touch-points in `setup` SKILL extended to surface `projects_groups` without trying to flatten or interactively edit it:

- **Step 1** — when an existing config is detected, also detect the `projects_groups` block and report current group count alongside the standard "already configured" announcement. Uses an awk pattern bounded by the closing frontmatter delimiter so it can't escape the block.
- **Step 6** — new "Skill-only fields (read-only awareness)" subsection below the advanced-options bundle. Restates the current group count if Step 1 detected it, or describes how `/distill --group=<tag>` and `/stitch create <tag>` auto-populate the field via their existing bootstrap (ADR 032). Explicit that `/setup` never writes new entries here.
- **Step 7** — two new formatting rules: skill-only multi-line YAML blocks must sit at the end of the frontmatter (after every column-1 hook-parsed key), and the block must be preserved verbatim in update mode (no reformatting, no reordering, no sub-entry stripping).
- **Step 7b** — three structural validation checks for `projects_groups`: block placement (must be last), indentation shape (2-space tag, 4-space role), and tag cross-check against `projects_list` (warn, do not fail — staging tags before path-mapping is a legitimate pattern).

### Changed — `distill` and `stitch` shared-block cite `CONFIG.md`

The opening line of the `<!-- shared-block: group-loader -->` block in both `distill/SKILL.md` and `stitch/SKILL.md` now references `CONFIG.md` "Skill-only fields" as the canonical schema reference, including the optional `stitch_path` sub-field and custom-role conventions. The shared-block remains the operational specification (what the skill does at runtime); `CONFIG.md` is the schema reference (what valid input looks like).

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` (or unzip the v2.12.2 release zip into that directory).
- **Run `/setup` after upgrade** to record `last_setup_version: 2.12.2` and surface the new Step 1 group-count detection if you have `projects_groups` configured.
- **No breaking changes.** `projects_groups` schema is unchanged from prior versions; the auto-propose bootstrap in `/distill` and `/stitch` continues to work identically. No new config keys; no existing config keys changed shape; no skill behaviors changed beyond `setup` awareness.
- **No config migration required.** Existing configs (with or without `projects_groups`) work unchanged.

## [2.12.1] - 2026-04-26

Patch release. Closes a version-awareness gap: existing users who upgrade ARIA between 30-day setup-cadence windows currently see no prompt to re-run `/setup`, so template diffs and any new config keys land silently until either the cadence fires or the user notices independently. v2.12.1 adds an immediate version-mismatch prompt at session start and surfaces the running ARIA version inside `/setup` itself so users always know which version configured their knowledge folder.

### New — `last_setup_version` config field

`/setup` now records the plugin version active at the time of the run as a YAML frontmatter field in `~/.claude/aria-knowledge.local.md`:

```yaml
last_setup_version: 2.12.1
```

Read at Step 1 from `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json` via the same grep+sed pattern as every other config field (no jq dependency added). Written at Step 7 alongside the other config keys. Verified at Step 7b for semver shape and round-trip match against the Step 1 capture. Format rules: bare digits-and-dots, no `v` prefix, no quotes — matches the parser invariant for the rest of the frontmatter.

### New — version-mismatch prompt at session start

`bin/session-start-check.sh` now compares the installed plugin version against `last_setup_version` from config. When they differ:

> *"ARIA was updated (last /setup ran on v{old}, plugin is now v{new}). Run /setup to apply template diffs and surface any new config keys?"*

Three guards keep the prompt silent in non-upgrade cases: installed version must be parseable from `plugin.json`, `last_setup_version` must be present in config (so fresh installs and pre-2.12.1 users don't trigger), and the two strings must differ. The existing 30-day cadence prompt becomes the fallback — it only fires when the version-mismatch prompt did not, so users never see two competing update prompts in one session.

### Changed — `/setup` displays the ARIA version

Three surfaces in `setup` SKILL now show the version:

- **Step 1 announcement:** *"aria-knowledge v{version} is already configured"* (existing config) or *"Let's set up aria-knowledge v{version}"* (fresh install). When the recorded `last_setup_version` differs from the installed version, an additional line surfaces: *"Plugin upgraded from v{X} → v{Y} since last setup. Diff prompts and any new config keys will surface in the steps below."*
- **Step 8 summary:** the `Setup complete!` header becomes `Setup complete for ARIA v{version}.` so users see what they configured.
- **Step 7 frontmatter write:** `last_setup_version` is recorded so the next session-start hook has the data it needs to detect the next upgrade.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` (or unzip the v2.12.1 release zip into that directory).
- **Run `/setup` once after upgrade.** This populates `last_setup_version` in your config so the next plugin upgrade triggers the new prompt. Until then, existing v2.12.0 users still see the time-based cadence prompt as before — the version-mismatch prompt is silent without `last_setup_version` in config.
- **No breaking changes.** The session-start hook's existing 30-day cadence check is preserved as a fallback for users who haven't yet recorded `last_setup_version`. No existing config keys changed shape; no existing skills changed behavior beyond `setup`.
- **No config migration required.** Existing configs work unchanged. The new key is added on the next `/setup` run.

## [2.12.0] - 2026-04-26

Minor release. Expands the idea-disposition vocabulary in `/audit-knowledge` from a single Accept verb (which previously only meant "copy to external tracker") to a seven-destination submenu: `tracker | roadmap | todo | adr | plan | bundle | rule`. Adds a new `intake/rules-backlog.md` artifact to receive the `rule` path. Adds a `ticketing_plugins` config key so the audit can hint at user-installed ticket-drafting plugins per project tag without coupling ARIA to any specific plugin name. Adds detection probes that surface `roadmap` / `todo` only when the relevant file exists at the project root or under `docs/`. Adds bundle auto-clustering when the audit detects 2+ ideas sharing project tag and ≥2 significant title words. No behavior changes for existing knowledge backlogs (insights/decisions/extraction); existing single-Accept disposition still works as `Accept → tracker` (the new default).

### Why this matters

The single-Accept-to-tracker model assumed every actionable idea belonged in an external issue tracker. In practice many ideas are too small for tickets (TODO line), too coarse for tickets (roadmap entry), too principled for tickets (working-rule), or actually decisions in disguise (ADR candidate). The new submenu lets each idea route to the surface that fits its weight, while preserving the routes-out-not-promotes invariant — `adr` and `rule` paths land in their respective backlogs for normal audit-cycle review, not directly in `decisions/` or `rules/`.

### New — Accept submenu in `/audit-knowledge`

Step 2c2 expanded with the seven-destination spec. Step 6 Pending Ideas presentation now uses a two-step prompt (top-level Accept/Reject/Defer/Reclassify; Accept submenu computed per idea). Submenu items are conditional:

- `tracker | adr | plan | rule` — always available.
- `roadmap` — only if `ROADMAP.md` exists at the idea's project root (closest ancestor with `.git/` or `CLAUDE.md`) or under that root's `docs/`.
- `todo` — same probe pattern for `TODO.md`.
- `bundle` — only when the audit detects a cluster (same project tag + ≥2 shared significant title words across 2+ pending ideas).

Routing behavior per destination is documented in the SKILL Step 2c2 table and mirrored in `intake/ideas/README.md`.

### New — `intake/rules-backlog.md` artifact

Mirrors the shape of `decisions-backlog.md` but for rule candidates — observations or proposals about *how to work* (rather than *what is*). Populated three ways: via the `Accept → rule` path during idea audits, via `/extract` when conversation surfaces a repeating discipline, or by manual append. Reviewed in `/audit-knowledge` Step 2c3 with three valid promotion targets — all inside the user memory directory or `{knowledge_folder}` (ARIA never writes to project source):

- **User memory** — write `feedback_*.md` under the active project's `~/.claude/projects/{cwd-encoded}/memory/` directory (matches existing feedback-memory pattern).
- **Cross-project ARIA rule** — append to `{knowledge_folder}/rules/user-rules.md` (user-owned counterpart to plugin-managed `working-rules.md`).
- **Project-tier working rule** (projects tier only) — append to `{knowledge_folder}/projects/{tag}/rules/working-rules.md`. Setup's Step 7c scaffolds the parent `rules/` subdirectory under each configured project so this destination is always available when the projects tier is enabled.

Rejected entries clear from the backlog. The new file is registered in `setup` SKILL Step 3 expected-files list and Step 4 never-diff list (user-owned).

### New — `ticketing_plugins` config key

User-declared registry mapping project tags to ticket-drafting plugin commands (e.g., `proj-a:foo-ticket,proj-b:bar-ticket`). Format mirrors `projects_list` so the existing pure-grep/sed config parser handles it without `bin/config.sh` changes. When set, `/audit-knowledge` prints a one-line hint during `Accept → tracker` disposition (e.g., *"Use `/foo-ticket` to draft this as a ticket"*) for ideas whose project matches a mapped tag. Hint only — never auto-invokes the other plugin's skill (preserves consent and avoids cross-plugin coupling). Empty default; users who don't use a ticketing plugin or prefer manual tracker copy-paste leave it empty.

`setup` SKILL extended at four surfaces: Step 6 Advanced Options (now always shown — see "Advanced Options now unconditional" below), Step 7 frontmatter write, Step 7 formatting rules, and Step 7b round-trip + empty-sentinel verification. The advanced-options bullet for `ticketing_plugins` carries inline validation rules (each pair has exactly one `:`, tags reject `:`/`,`, plugin commands strip leading `/` with a warning). Step 8 summary line confirms the disposition (configured count or empty default). Plugin tags follow the same `:`/`,` exclusion as `projects_list`; plugin-command values must be bare command names without leading `/` (the audit prepends the slash when printing the hint).

### Changed — `/stats` and `/backlog` now read four backlogs

Both skills updated to include `intake/rules-backlog.md` alongside insights/decisions/extraction:

- `/stats` Intake section gains a `Pending rules: N` line.
- `/backlog` overview emits a Rules row; `/backlog rules` opens the detail view; `/backlog clear rules YYYY-MM-DD` clears entries by date.
- `/audit-knowledge` Step 1 backlog-count loop includes rules-backlog so the entry-count trigger threshold (default 20) accounts for rule candidates too.

Audit-log fields in Step 8 now break out per-destination counts (`accepted: A1 tracker / A2 roadmap / ... / A7 rule`) and add `R rules reviewed` to the Counts line. Zero-valued sub-counts are omitted to keep entries readable.

### Changed — `ideas_staleness_threshold_days` default lowered 21 → 7

Pending ideas under the staleness threshold auto-defer (no per-entry prompt) per Step 6's existing rule. At the 21-day default, modest-volume idea capture from `/extract` could silently accumulate for three weeks before any forced engagement, and high-volume capture (the migration brought 188 entries onto a single user's machine in this release) compounds that. Lowering the default to 7 days aligns staleness pressure with the existing knowledge audit cadence (`audit_cadence_knowledge: 7` default) — every safety-net audit cycle now finds at least one tier of ideas eligible for forced disposition. Trade-off: fresh ideas captured today get nagged within a week. For users who prefer the old behavior, set `ideas_staleness_threshold_days: 21` (or any other integer) in `~/.claude/aria-knowledge.local.md`.

Surfaces touched: `setup` SKILL Step 6 advanced-options prompt + Step 7 frontmatter default; `audit-knowledge` SKILL Step 2c2 + Step 6 default-mentions; `context` SKILL `KT_IDEAS_STALENESS_DAYS` default and fallback; `intake/ideas/README.md` staleness paragraph. Existing user configs retain whatever value they had — the source default change only affects new installs that use empty advanced-options answers.

### Changed — Advanced Options now unconditional + new-key highlighting

`setup` SKILL Step 6 Advanced Options previously rendered only when the user explicitly asked for it OR re-ran setup with an existing config. Fresh installs that didn't ask got the entire bundle silently (defaults applied without surfacing what was tunable). With the bundle now containing settings whose right values depend on user landscape — `ticketing_plugins`, `critical_paths`, `ideas_staleness_threshold_days` — silent defaults misfire often enough that the gate was costing users more than it saved.

**New behavior:** the Advanced Options bundle is shown on every `/setup` run, fresh or re-run. New users see what's tunable up front; returning users get a chance to surface and adjust values they didn't configure initially. Auto-mode users still get the bundle and can press enter to accept defaults — the difference is that the no-op is now an explicit choice rather than a silent skip.

**New-key highlighting (re-runs only):** before rendering the bundle, `setup` runs `grep -q '^{key}:'` against the existing config for each Advanced Option key. Any key missing from the user's config (an upgrade case where a plugin update added the key) gets a `[NEW]` annotation in the bundle and a one-line preamble note: *"Some settings are new since your last `/setup` run — `[NEW]` markers below indicate keys added by plugin updates that aren't yet in your config. Consider whether to set them now."* Fresh installs skip the comparison since there's no prior config — bundle just renders defaults.

**Step 6b removed.** The original v2.12.0 design added Step 6b as a focused y/n for `ticketing_plugins` to escape the gate. With the gate gone, Step 6b became redundant — the always-on bundle subsumes its purpose. Its missing-key detection and inline validation rules survived; they now live in the always-on Advanced Options bundle directly. No regression for `ticketing_plugins` setup: upgraders still see it flagged `[NEW]` and can populate it from the bundle.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` to pick up the SKILL changes, the new template artifact, and the version bump.
- **Run `/setup` to land `intake/rules-backlog.md`** in your knowledge folder. Existing folders won't get the file automatically — `/setup` adds missing files in update mode without overwriting anything else. Until then, `/audit-knowledge` will report the missing file with a "run /setup to repair" note.
- **`ticketing_plugins` surfaced via the always-on Advanced Options bundle.** Every `/setup` run (fresh install or re-run) shows the bundle; on re-runs, keys missing from the existing config are flagged `[NEW]` so upgraders see what the plugin update added. To set a value: type the comma-separated mapping (e.g., `proj-a:foo-ticket,proj-b:bar-ticket`) when prompted, or press enter to keep the current value/default. Plugin commands are bare names (no leading `/`); leading `/` is stripped automatically with a warning.
- **No behavior change for existing dispositions.** A user choosing `Accept` and not picking a submenu destination receives a follow-up prompt — there's no implicit default. Older `Accept → tracker` muscle memory still works since it remains an explicit option.
- **Public-repo discipline preserved.** No project-specific plugin names ship in templates, SKILLs, or the manifest. Examples in docs use generic placeholders (`proj-a:foo-ticket`).
- **Backward compatible audit-log entries.** Pre-2.12.0 entries kept the old four-option Ideas-disposition shape (`A accepted → tracker, B rejected, C deferred, D reclassified`); these remain valid and don't need rewriting. New entries use the seven-destination breakdown.

## [2.11.2] - 2026-04-24

Patch release. Adds `/snapshot`, an on-demand equivalent of the pre-compact transcript capture hook. Until now the only way to archive a raw session transcript was to wait for Claude Code's PreCompact event — a useful safety net, but not a control the user can reach for mid-session before switching context or kicking off a risky operation. `/snapshot` closes that gap by reusing the hook's archival contract under explicit user invocation.

### New — `/snapshot` skill

`plugin-claude-code/skills/snapshot/SKILL.md` registers the command. The skill is a thin wrapper: it delegates to `bin/save-transcript.sh` and relays the output verbatim. Description triggers include `/snapshot`, "snapshot the session", "save this conversation", "archive this session", and explicitly contrasts with `/extract` (knowledge synthesis) and `/clip` (URL or snippet capture) so the LLM routes cleanly between the three. `allowed-tools: Bash`.

Also registered in `/help`: row added to the commands table and to the Sonnet-low-effort row of the model-recommendations table. `/snapshot` is mechanical (bash-script-driven), so Sonnet is the right default — no judgment lift from a larger model.

### New — `bin/save-transcript.sh` helper

Mirrors the archival logic of `pre-compact-check.sh` with three differences driven by the on-demand context:

- **Bypasses `KT_AUTO_CAPTURE`.** The config key's name scopes it to hook-driven auto capture; explicit `/snapshot` always runs. Honoring the gate would silently refuse an explicit command, which is worse UX than violating the (auto-scoped) flag.
- **Discovers the transcript instead of receiving it.** The hook gets `session_id` and `transcript_path` via stdin JSON. A skill-invoked shell has neither. The script finds the current session's transcript by picking the most recently modified `*.jsonl` under `~/.claude/projects` using fractional-second mtime (`stat -f "%Fm"`), which disambiguates concurrent Claude Code windows that `ls -t`'s second granularity cannot.
- **Writes to the same captures directory.** Snapshots land in `intake/pre-compact-captures/{YYYY-MM-DD}_{sid8}.md` — same filename convention and same folder as the hook, so `/extract` and audit review pick them up without change.

Same-session repeats overwrite (matches hook behavior — filename is determined by date + session-id-short).

### Changed — SessionStart hook surfaces codemap staleness

`bin/session-start-check.sh` now annotates each `CODEMAP.md` found under cwd with age, git-activity count, and staleness classification (current / possibly stale / stale) — previously it only listed the paths. Classification mirrors `/audit-knowledge` Step 5d exactly:

- **Stale** — `>30 days` since last update AND `>0` files changed
- **Possibly stale** — `>14 days` since last update AND `>20` files changed
- **Current** — otherwise

Header parse looks for `> Last updated: YYYY-MM-DD | …`; falls back to file mtime when the header is missing. Activity count runs `git log --name-only --since="$CM_DATE"` from the codemap's directory — multi-repo parent folders (where the parent dir isn't itself a git repo) report 0 files changed, matching the same limitation as `/audit-knowledge` Step 5d. Guarded on `command -v git` so the hook degrades gracefully when git isn't installed. Head-5 cap on codemap count preserved. Bash-side cost is well under the hook's 10s timeout.

The goal is cheap visibility: users now see staleness classifications at session start without having to run a full `/audit-knowledge`. The audit remains the canonical classifier — session-start just mirrors its logic so the two surfaces agree.

### Changed — `/stats` dashboard adds Codemap Status section

`skills/stats/SKILL.md` gains a new Step 3a that globs for `CODEMAP.md` files under cwd (depth 0-2), parses the `Last updated` header, and reports date + days-since per codemap. The new `### Codemap Status` section renders between `### Audit Status` and `### Index Health` in the dashboard output. Frontmatter description updated to include "codemap dates" in the metric list.

Presentation-only: `/stats` reports the raw date; classification and git-activity checks remain with `/audit-knowledge` Step 5d. This keeps `/stats`'s read-only posture and its "fast — just counting and date parsing, no heavy analysis" rule intact — no Bash added to allowed-tools.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` to pick up the new skill, helper script, and hook changes.
- **No config migration.** No hook contract changes. No behavior changes for existing skills beyond the additive surfaces.
- **macOS-only.** Three BSD-specific constructs: `stat -f "%Fm"` (save-transcript.sh fractional mtime), `stat -f "%Sm" -t "%Y-%m-%d"` (session-start codemap mtime fallback), and `date -j -f "%Y-%m-%d"` (session-start epoch math). A Linux port would need `stat -c "%.Y"`, `date -r $(stat -c %Y …) +%Y-%m-%d`, and `date -d "$date" +%s` respectively. Matches the rest of the shipped hooks.
- **Concurrent-session disclaimer (snapshot).** If two or more Claude Code windows are active on the same machine, `/snapshot` picks the most-recently-written transcript, which is usually but not always the invoking window. The source path is shown in the output so users can verify at a glance.
- **Multi-repo codemap limitation (session-start).** Codemaps at the root of a parent folder that contains sub-repos but isn't itself a git repo report 0 files changed — `git log` runs from the codemap's directory and returns empty for non-git paths. Classification will read as "current" regardless of sub-repo activity. Same limitation as `/audit-knowledge` Step 5d today; a future enhancement could recurse into sub-repos.

## [2.11.1] - 2026-04-24

Patch release. Reduces Rule 22 compliance-block verbosity under Claude Opus 4.7 without weakening the forcing function. Driven by observation that 4.7 fills open-ended slot placeholders more expansively than 4.5/4.6 did, multiplied by ARIA's per-edit emission frequency. No hook, regex, doctrine, or enforcement-mechanism changes — the shift is entirely in the template examples and in a single template slot that was duplicating work the pre-edit block already performed.

### Changed — Post-Edit PASS templates collapse to secondary-status clause

Both tiers (High Impact and Low Impact) now use `[Rule 22 · Scope] PASS — [secondary status: none / what was reviewed]` as the pass-format template. Previously the placeholder was `[what was done + why it passes, including secondary status]` — which invited Claude to restate the plan that the pre-edit block had already established. The revised slot keeps the Q5 secondary-impact check visible (which is the post-edit hook's primary discipline) while dropping the "what was done" restatement. This is the biggest per-session saver because post-edit PASS fires on the majority of successful edits. The `pass with secondary` and `fail` templates are unchanged.

### Changed — 10 examples tightened to one-clause grain

All 10 worked examples in `rules/change-decision-framework.md` rewritten to one-clause slot fills. Slot structure, marker format, and decision sequence are unchanged — only the prose inside each slot is compressed. 4.7 length-matches example grain aggressively, so tightening the examples is the lowest-risk behavioral lever: no doctrine added, no placeholder syntax changed, no hook logic touched. Worked examples affected: High pre-edit pass/flag, High post-edit pass/pass-with-secondary/fail, Low pre-edit pass/flag, Low post-edit pass/pass-with-secondary/fail.

### Mechanism preserved

- Marker regex `\[Rule 22(\s·\s[^\]]+)?\]` unchanged — legacy longer blocks from in-flight sessions still validate.
- Slot structure (Change/Intake/Criteria/Solutions/Rank/Validate/Execute for High; Change/Solutions/Execute for Low) unchanged.
- Ordering discipline, Rationalizations-that-do-not-apply doctrine, batch-manifest variants, Planning variant, Reference-Based Builds — all unchanged.
- Post-edit 5-question scope check unchanged; the compressed PASS template surfaces Q5's result inline rather than restating Q1-Q4.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` to pick up the framework-doc changes.
- **Template diff on `/setup`:** `rules/change-decision-framework.md` has example-grain changes and two template-slot changes. Accept to adopt the tighter grain; decline to keep your customized local copy.
- **No config migration.** No hook changes. No behavior changes beyond what Claude emits in Rule 22 blocks.
- **Backward compatible:** older sessions mid-way through longer emissions continue to pass the marker regex unchanged.

## [2.11.0] - 2026-04-21

Minor release. Splits the ideas backlog from a single `intake/ideas-backlog.md` file to per-file storage under `intake/ideas/`. Driven by three observed pain points in the single-file design: (a) `ideas-backlog.md` crossed the Read tool's 25k-token context limit (~1200 lines in production), forcing offset/limit workarounds during audits; (b) "Pattern 21" drift between audit passes — entries logically cleared but physically still in place — was a recurring hygiene burden that only existed because of single-file semantics; (c) HTML-comment cleared-history markers accrued metadata in the content layer that already lived in `logs/knowledge-audit-log.md`. This release moves ideas to one markdown file per idea with YAML frontmatter, glob-driven reads, and delete-on-disposition semantics. Single-file format is retained for `insights-backlog.md`, `decisions-backlog.md`, and `extraction-backlog.md` — those backlogs stay under the threshold because they're cleared every 3-day audit cycle.

### New — `intake/ideas/` directory with per-file storage

Ideas now live as individual markdown files under `intake/ideas/` with the naming pattern `{YYYY-MM-DD}-{project}-{slug}.md`. Each file has YAML frontmatter (`date`, `project`, `type`, `title`) followed by the body (`**Proposal:**`, `**Motivation:**`, `**Source:**`). Filename collisions are handled by appending `-2`, `-3`, etc. The new `template/intake/ideas/README.md` documents the format, disposition flow (Accept/Reject/Defer/Reclassify with file-delete semantics), and migration path from pre-2.11 installations.

### Changed — `/extract` writes new files instead of appending

Step 4's "Ideas" section now writes one file per idea to `intake/ideas/` with frontmatter-first format. Step 1's timestamp-detection uses the date prefix of the most recent `*.md` file in the directory; Step 3's dedup loop globs `intake/ideas/*.md`. Step 5's summary line updated from "appended to ideas-backlog.md" to "written to intake/ideas/". If a legacy `ideas-backlog.md` is detected alongside the new directory, Step 5 surfaces a one-line migration pointer (but never attempts the migration from within `/extract` — that's `/setup`'s job).

### Changed — `/audit-knowledge` globs the directory

Step 2c2 "Review Ideas Directory" replaces "Review Ideas Backlog": globs `intake/ideas/*.md`, reads frontmatter for staleness computation (falls back to filename date prefix if frontmatter is missing), and surfaces Accept/Reject/Reclassify as file-delete operations. Git history becomes the audit trail — disposition notes still go to `knowledge-audit-log.md`, but the HTML-comment cleared-history pattern in the content file is retired. Legacy-file detection added: if `intake/ideas-backlog.md` exists alongside `intake/ideas/`, surface a "Legacy Ideas Backlog" finding in Step 6 with a migration pointer.

### Changed — `/context` reads frontmatter for project-scoped ideas

The "Pending Ideas surfacing" block in Step 5 now globs `intake/ideas/*.md` and filters by the frontmatter `project:` field rather than parsing entry headers from a single file. Staleness uses frontmatter `date:` with filename-prefix fallback. Multi-project entries (`project: aria,cross`) appear under each matching project query. Legacy-file detection surfaces a one-line informational note.

### New — `/setup` Step 3b: Legacy `ideas-backlog.md` Detection

Inserted between Step 3 (structure validation) and Step 4 (file diffing). Counts active entries in any legacy `ideas-backlog.md` and prompts the user with three options: migrate now (runs `bin/migrate-ideas-backlog.sh`), skip for this run (prompts again next time), or never migrate (writes a `.legacy-skipped` sentinel that suppresses future prompts). Empty legacy files are handled separately (offer to delete). This is the catch-net that ensures upgrading users see the migration path on their first post-upgrade `/setup` without an active prompt on every `/extract`.

### New — `bin/migrate-ideas-backlog.sh` one-shot migration script

Takes an optional knowledge-folder argument (falls back to config lookup). Parses `intake/ideas-backlog.md`, strips HTML comment blocks (cleared-history markers — information already lives in `logs/knowledge-audit-log.md`), splits on `^### YYYY-MM-DD — ` headers, emits one file per entry with generated frontmatter. Title extracted from header; `type` extracted from `**Type:**` body line (normalized to one of `feature|bug|design|refactor|workflow`, defaults to `feature` on missing/unparseable). Filename collisions resolved with `-2`, `-3`, ... up to 99. On success, renames the original to `ideas-backlog.md.pre-2.11-migration` (preserves rollback). Bash wrapper around embedded python3 heredoc, matching the `pre-edit-check.sh` pattern.

### Changed — template and doc updates

- `template/README.md` tree diagram: `ideas-backlog.md` line replaced with `ideas/` directory line.
- `template/OVERVIEW.md`: three references updated — the "Ideas Backlog" flow description (with migration pointer), the user-owned files paragraph, and the Batch Manifests future-consumer mention.
- `template/rules/user-rules.md`: "What Belongs Here vs ideas-backlog.md" section heading, feature-proposal bullet, and auto-routing paragraph all updated to reference `intake/ideas/`.
- `template/rules/change-decision-framework.md`: "If a rationalization seems novel" paragraph updated to file new escape-hatch requests in `intake/ideas/`.
- `template/intake/ideas-backlog.md` deleted from the shipped template; `template/intake/ideas/README.md` added.
- `bin/session-start-check.sh`: comment at line 82 updated to reference `intake/ideas/` terminology; shell logic unchanged (ideas were already excluded from the audit-eligible count).

### Retained — single-file format for other backlogs

`insights-backlog.md`, `decisions-backlog.md`, and `extraction-backlog.md` remain single-file. These are promotion-eligible and cleared on every 3-day audit cycle, so they stay under the size threshold where single-file semantics are fine. Only `ideas-backlog.md` had the retention profile (longest shelf life + largest entries + external-tracker destination rather than in-tree promotion) that crossed the threshold. If any of the other backlogs cross the threshold later, the same per-file split is available as a precedent.

### Fixed — `/help` commands table now lists `/codemap` and `/wrapup`

Both skills were referenced in the Model Recommendations table below but absent from the Commands table — an internal inconsistency within `/help`'s own output. Added `/codemap [mode]` grouped with the other mapping skills (`/distill`, `/stitch`) and `/wrapup` immediately before `/help` as the session-end meta. No behavior change; reference-doc sync only.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` to pick up the skill and template changes.
- **Migration:** run `bash ${CLAUDE_PLUGIN_ROOT}/bin/migrate-ideas-backlog.sh` or re-run `/setup` (Step 3b will prompt). Migration preserves the original file as `ideas-backlog.md.pre-2.11-migration` — nothing is deleted.
- **Template diffs on `/setup`:** the plugin-managed template files (`README.md`, `OVERVIEW.md`, `rules/change-decision-framework.md`) have minor wording updates for the new terminology. Accept to take the v2.11 language; decline to keep customized local copies.
- **User-owned additions:** `intake/ideas/README.md` is classified user-owned (consistent with other directory README stubs) and will not diff on future `/setup` runs. Customize freely.
- **No action needed if your backlog was empty:** fresh installs create `intake/ideas/` directly; no legacy file to migrate.

## [2.10.6] - 2026-04-20

Patch release. Resolves a structural deadlock introduced in v2.10.5 under Claude Opus 4.7: the PreToolUse compliance scanner assumed text and tool_use blocks co-locate in a single assistant message, but 4.7's harness splits them into separate messages, causing every Edit/Write to deny. Diagnosed in a 2026-04-20 session via statistical tally of 51 assistant messages (zero text+tool_use co-location). v2.10.6 replaces same-message scan with turn-scoped walk-back bounded by the previous Edit/Write tool_use or user message — preserves per-edit marker requirement, aligns implementation with the framework doc's "same assistant turn" language. Also bundles four supporting fixes, a new rule (32), and the first test infrastructure for hook contracts.

### Changed â `plugin-claude-code/bin/pre-edit-check.sh` turn-scoped scanner

The embedded python scanner now walks backward through assistant messages, collecting text blocks until encountering either a previous Edit/Write tool_use (which caps the walk and clears collected blocks from before that cap) or a user message (turn boundary). The walk also handles a prior Edit/Write in the target tool_use's own message by resetting the collection mid-message. Marker regex unchanged; fail-open paths unchanged; deny REASON wording updated to clarify "text output (not thinking)" and "between the previous Edit/Write (if any) and this one" — closing the thinking-block loophole and making the per-edit scope explicit. Verified via three test fixtures (see `tests/`).

### Changed â `plugin-claude-code/bin/session-start-check.sh` accuracy + guardrails

The RULE 22 ORDERING text at line 192 previously claimed "the PreToolUse hook cannot enforce this; discipline is Claude-side." v2.10.5's `permissionDecision: deny` mechanism made that statement false, and under 4.7's literal reading the contradiction was an active compliance hazard. Rewritten to accurately describe the deny behavior, the per-edit scope ("between the previous Edit/Write and this one"), and four common rationalizations (added "too trivial" to the existing three). Also adds two new guardrails: **TASK BUDGET** (prompts Claude to surface strain symptoms — cut-short responses, deep sessions, compaction warnings — to the user for decision, since Claude Code's UI exposes actual usage to the user but not to the model; explicitly forbids self-defeating `/extract` during strain since the raw transcript persists via PreCompact anyway) and **MEMORY PATHWAY** (routes 4.7's enhanced file-system memory through ARIA's `/clip`, `/extract`, `/intake`, `/audit-knowledge` flow so the knowledge tree stays curated rather than fragmenting into ad-hoc notes).

### Changed â `plugin-claude-code/bin/post-edit-check.sh` prose trimmed

Non-planning-path `additionalContext` reduced from ~580 to ~515 characters. All five verification questions (scope held, nothing extra touched, no unnecessary rewrites, matches decision, secondary impact) preserved. All three output formats (PASS, PASS CONDITIONAL, FAIL) preserved with full markers. Only redundant prose removed. Saves ~65 chars per edit; scales favorably under 4.7's 1.0â1.35Ã tokenizer inflation.

### Changed â `plugin-claude-code/bin/task-context-check.sh` case normalization

Index tag extraction now pipes through `tr '[:upper:]' '[:lower:]'` so mixed-case tags in `index.md` (e.g., `### TypeScript`, `### React`) match against task words (which were already lowercased). Prior to this fix, any mixed-case tag was silently never-matched, suppressing context suggestions. Single-pipeline change; no other behavior affected.

### New â Rule 32: Halt on direct contradiction with a written directive

Added to `plugin-claude-code/template/rules/working-rules.md` (and mirrored in `knowledge/rules/working-rules.md` for this install). If a user request directly contradicts a written directive (rule in `rules/working-rules.md`, instruction in the currently-invoked skill's prompt, or recorded decision under `decisions/` or `projects/{tag}/decisions/`), halt before any tool call, name the contradiction verbatim, and ask for explicit override. Trigger is literal textual contradiction only â perceived expectations and inferred intent don't trigger (handled by Rule 7); scope-creep concerns remain governed by Rule 22. Motivated by 4.7's literal instruction-following: silent resolution of a contradiction masks a disagreement the user may not know exists.

### New â `tests/` directory with hook regression protection

First-ever test infrastructure for ARIA hook contracts. Three fixtures under `tests/fixtures/` capture the 4.7 split-message transcript shape in three scenarios (compliant, non-compliant, second-edit-without-fresh-marker). A repro script at `tests/repros/4-7-split-message.sh` invokes `pre-edit-check.sh` with each fixture and asserts the expected allow/deny outcome. A minimal runner at `tests/run.sh` executes all repros and reports pass/fail. The absence of this infrastructure was identified as the root cause of the v2.10.5 regression (mechanism-shift release without replay validation); future hook changes should add or update fixtures as appropriate.

### Retracted â v2.10.5 "self-recovers within one retry" claim

The v2.10.5 CHANGELOG stated that Claude "self-recovers within one retry" when the deny fires on a missing marker. That claim did not hold under 4.7 â the split-message architecture made every retry produce the same deny outcome, creating an unbounded deny loop. v2.10.6's turn-scoped scan makes the original self-recovery semantic work as intended. The claim is retracted in this release rather than silently corrected, so users reviewing the version history understand why the bug presented differently than the v2.10.5 notes suggested.

### Explicitly rejected â softening LOW-impact post-edit scope check

An external analysis suggested that 4.7's native self-verification makes the post-edit scope check redundant for LOW-impact edits and recommended dropping the required output on that path. This was considered and rejected. Native self-verification is internal reasoning; Rule 22's scope check is an external audit artifact â a grep-able, user-reviewable compliance record. Dropping the LOW-path output would eliminate the audit trail for ~80%+ of edits, defeating Rule 24's process-steps-define-done semantics. The token savings pursued in v2.10.6 come from trimming redundant prose (`post-edit-check.sh` above), not from dropping enforcement surface. Decision captured as ADR 039 at `knowledge/projects/aria/decisions/039-preserve-post-edit-scope-check.md`.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` to pick up the hook changes. Sessions running the pre-v2.10.6 hook continue to deadlock under 4.7 until reinstalled.
- **Template diffs on `/setup`:** `plugin-claude-code/template/rules/working-rules.md` has a new Rule 32. `/setup` will present a diff prompt on next run. Accept to take Rule 32; decline to keep your customized local copy (and note that Rule 32 applies regardless of which version of the doc is loaded when the user opts to adopt it).
- **Regression protection:** run `sh tests/run.sh` at `Projects/aria/` to verify the hook scanner behavior on the 4.7 split-message shape. All three cases should pass.
- **Related references:** `knowledge/projects/aria/references/opus-4-7-aria-compatibility.md` documents the verified 4.7 behaviors this release is designed around and serves as the canonical ARIAâ4.7 design reference.
- **Deferred to v2.11.x:** `config.sh` sed batching (CPU, not 4.7-specific), usage-monitor hook (automatic token-usage observation via transcript sum), post-edit scope-check structural enforcement (Scenario E gap), Bash-write detection (Scenario C gap).

## [2.10.5] - 2026-04-20

Patch release. Replaces instructional Rule 22 enforcement with compliance-detecting mechanism. The v2.10.1 PreToolUse hook emitted "output retroactively AND prospectively" as an unconditional directive because the hook text claimed the platform gave hooks "no preventive authority." This claim was incorrect — PreToolUse hooks can return `permissionDecision: "deny"` to block the tool call. Under Claude 4.7's literal reading of ambiguous instructions, the "AND" clause was applied unconditionally, causing duplicate block emission per edit (one prospective above, one retroactive after, one prospective for next). Diagnosed in a live 4.7 session on 2026-04-20 after ~15 edits accrued ~3-6k wasted tokens. This release makes the retroactive path unreachable by construction: the PreToolUse hook now parses the current assistant turn's transcript, looks for a `[Rule 22]` marker, and denies with recovery instructions if absent. There is no code path in which compliance is satisfied after the edit lands, so the instruction ambiguity that drove duplication no longer exists.

### Changed — `plugin-claude-code/bin/pre-edit-check.sh` rewrite

Full rewrite. Preserves all v2.10.x path-classification logic (planning path, protected basenames, knowledge-folder conditional protection, critical paths, batch-manifest layers 3a/3b/3c/4/5). Adds compliance detection: parses `transcript_path` for the assistant message containing the current `tool_use_id`, scans text blocks preceding the tool_use for regex `\[Rule 22(\s·\s[^\]]+)?\]`. On match, exits silently (no `additionalContext` emission — compliant path is now zero-noise). On miss, emits `permissionDecision: "deny"` with a concise recovery message naming the expected format for the matched variant (planning / batch / full). Fail-open on every detector error path: unreadable transcript, malformed JSONL, missing `tool_use_id`, or python exception all fall through to allow rather than block.

### Changed — `plugin-claude-code/bin/post-edit-check.sh` scope marker

Scope-check output format updated to `[Rule 22 · Scope] PASS — ...`, `[Rule 22 · Scope] PASS CONDITIONAL — ...`, `[Rule 22 · Scope] FAIL — ...` (planning branch: `[Rule 22 · Scope] OK — planning doc.`). Marker is symmetric with pre-edit compliance blocks — same regex, same readability. Hook logic (path classification, protection detection) unchanged.

### Changed — `plugin-claude-code/template/rules/change-decision-framework.md` harmonization

Three classes of edit: (1) "Ordering (required)" opening paragraphs rewritten — the "hook has no preventive authority" claim is replaced with the accurate v2.10.5 mechanism description including marker format + `permissionDecision: "deny"` behavior; (2) "The hook can only be satisfied retroactively" rationalization subsection marked historical — retained per Rule 6 archive principle (the rationalization was real in v2.10.1–v2.10.4 sessions; naming it preserves institutional memory for future instruction-design patches); (3) marker convention note added to "Required Output Formats" section; all format templates and examples (Impact headers + Scope pass/fail lines) prefixed with `[Rule 22]` / `[Rule 22 · Scope]` so doc and hook teach the same format.

### New — marker convention

Every Rule 22 compliance block starts with `[Rule 22]` or `[Rule 22 · <variant>]` on its header line:

- `[Rule 22] Low Impact — ...` (full low-impact block)
- `[Rule 22] High Impact — ...` (full high-impact 7-step block)
- `[Rule 22 · Planning] <file>` (planning-path abbreviated)
- `[Rule 22 · Batch N/M] <file> per declared scope.` (batch-manifest compressed)
- `[Rule 22 · Scope] PASS | PASS CONDITIONAL | FAIL — ...` (post-edit scope check)

The marker serves two purposes: (1) unambiguously signals the block as a compliance artifact so the hook's detector has zero false positives / negatives in prose that mentions Rule 22; (2) gives readers a greppable anchor when auditing sessions for compliance history.

### Resolved from v2.10.4 deferrals

The v2.10.4 CHANGELOG deferred "Rule 22 hook text strengthening (v2.11.x candidate)" pending observed drift. Drift emerged in a 2026-04-20 session where 4.7 emitted the retroactive block unconditionally. The structural fix shipping here supersedes the instruction-wording strengthening originally sketched in `knowledge/intake/ideas-backlog.md` — rather than reinforcing language in the instruction, the mechanism is changed so the ambiguous instruction is no longer reachable. That ideas-backlog entry can be closed on next `/audit-knowledge`.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` to pick up the hook rewrite. Sessions running the pre-v2.10.5 hook continue to behave as before (retroactive-AND-prospective instruction fires, duplicate blocks possible); only reinstalled sessions get the deny-on-miss mechanism.
- **No config migration:** no new fields in `~/.claude/aria-knowledge.local.md`. Existing configs continue to work unchanged.
- **First-edit teaching moment for Claude-in-flight:** immediately after reinstall, the first Edit/Write in any session will be denied if Claude hasn't yet emitted a `[Rule 22]` marker. The deny message includes the expected format template; Claude self-recovers within one retry. No user action required.
- **Template diff on `/setup`:** `plugin-claude-code/template/rules/change-decision-framework.md` changed; `/setup` will present a diff prompt on next run. Accept to take the v2.10.5 teaching content; decline to keep a customized local copy (and note that the marker convention applies regardless of which version of the doc is loaded — enforcement is hook-side, not doc-side).
- **Examples now use the marker:** if you had copied an older example block as a snippet or template, update the first line to include `[Rule 22]` before re-using it.

## [2.10.4] - 2026-04-18

Patch release. Applies Opus 4.7 best-practices guidance to ARIA's bulk-scan and bulk-output skills. Two distinct changes landed: (1) explicit parallel-Read directives in skills that read multiple files per step — 4.7's less-eager tool use would otherwise serialize these under the new defaults, doubling per-step I/O latency and token consumption; (2) top-level output policy guards + per-section zero-state rules in skills producing structured reports — 4.7's adaptive response-length behavior would otherwise silently collapse empty sections that are actually informational signals ("0 integrity issues detected" confirms the audit ran the check). All edits are skill-markdown directives; no behavior/schema/hook/API changes. No config migration required.

### Changed — Parallel-Read directives in bulk-scan skills (Change 1)

Added explicit "issue Read calls in a single parallel tool-use block" guidance to steps that read multiple files of the same kind for the same purpose. Under 4.6 defaults the model tended to parallelize implicitly; under 4.7's less-eager tool use, these serialize unless told. Scope kept strictly within-step to protect each skill's cross-step sequencing and user-approval checkpoints.

- `plugin-claude-code/skills/audit-knowledge/SKILL.md` — Step 3 (memory files), Step 4 (plan files), Step 5 (knowledge-folder dedup — feeds 5b/5c without re-reads), Step 5b ("do not re-read" reinforcement at the highest-risk re-read site)
- `plugin-claude-code/skills/audit-config/SKILL.md` — Step 3 (CLAUDE.md scan), Step 4 (knowledge-folder verify), Step 5 (PROGRESS.md scan)
- `plugin-claude-code/skills/intake/SKILL.md` — Step 2 (source-file reads, with explicit URL/WebFetch exception), Step 4 (dedup reads)

### Changed — Output policy guards in bulk-output skills (Change 2)

Added top-level "emit every section defined below" directives to skills producing structured comprehensive reports, plus per-section zero-state rules where empty-state behavior was previously ambiguous. Guards against 4.7 adaptively collapsing dashboards into prose or silently omitting zero-finding sections that carry informational signal. The pattern that emerged: **top-level output policy directive placed between the "Output in this format:" / "Present ... in this format:" opener and the fenced code-block template.**

- `plugin-claude-code/skills/audit-knowledge/SKILL.md` — Step 6 top-level output policy directive + per-section zero-state rules for four previously-ambiguous subsections (Pending Insights, Pending Decisions, Category C Items, Cross-Reference Findings). Four other subsections already had explicit conditional-on-feature-presence omission rules and were left unchanged.
- `plugin-claude-code/skills/audit-config/SKILL.md` — Step 6 top-level output policy directive only (existing `[list items or "None"]` template was already prescriptive per-section; gap was the whole-report-is-None collapse case).
- `plugin-claude-code/skills/stats/SKILL.md` — Step 6 top-level output policy directive only (existing dashboard template was already prescriptive; gap was potential misreading of Rules section's "Fast — just counting and date parsing, no heavy analysis" as "keep output short" rather than as an implementation-effort directive).

### Declined / Deferred — Intentional no-change decisions

Per-skill Change 1 and Change 2 assessments identified 5 skills where no edit was warranted, with rationale documented for durable scope-memory:

- **`/codemap` Change 1 (declined)** — Step 4's "process one feature at a time to manage context" is a deliberate sequentialization discipline. A parallel-Read directive would pressure the model against the explicit serialization instruction. Step 2 indexing uses Grep/Glob rather than Read, so parallelism has low payoff anyway.
- **`/stitch` Change 1 (deferred)** — the relevant read logic lives in the `group-loader` shared-block, which is duplicated verbatim in `/distill`. Editing one copy without the other triggers `/audit-knowledge` Step 5b3 shared-block drift detection. Modest gain (2–4 CODEMAPs per load) doesn't justify the coordinated-edit ceremony. Revisit when the shared block is touched for other reasons.
- **`/backlog` Change 2 (no-edit)** — content-proportional by design across all three modes (overview dashboard, detail view, interactive clear flow). No structured comprehensive output to guard.
- **`/context` Change 2 (no-edit)** — adaptive-by-design. Skill purpose is targeted retrieval with deliberate section omission; has 6 existing explicit omission rules throughout Step 5. Adding an emit-all directive would actively fight the skill's intent.
- **`/codemap` Change 2 (no-edit)** — already rigorously guarded. Every user-facing output has forcing confirmation prompts or explicit format templates; CODEMAP.md section content has explicit required elements per feature.

Full scope records with per-skill revisit triggers captured in `knowledge/intake/ideas-backlog.md` (2026-04-18 entries: "Change 1 propagation scope" and "Change 2 sweep").

### Deferred — Rule 22 hook text strengthening (v2.11.x candidate)

Considered and deferred: reinforcing language in `plugin-claude-code/bin/pre-edit-check.sh` rejecting "extensive prose reasoning = compliant" readings under 4.7's adaptive thinking. The framework mechanism is correct (adaptive thinking expands *quantity* of reasoning, not *shape* — Rule 22's slots force the shape). Current hook text fires cleanly in real sessions; no observed drift tied to 4.7. **Revisit after 2-3 weeks of 4.7 usage if drift emerges** where the block "technically fires" but named slots are under-addressed. Candidate phrasing captured in `knowledge/intake/ideas-backlog.md` (2026-04-18 entry: "Strengthen Rule 22 hook text against 4.7 adaptive-thinking drift").

### Shared-pattern opportunity — not acted on

The top-level output policy directive across `/audit-knowledge`, `/audit-config`, and `/stats` is near-identical. Could become a shared-block like `group-loader` in `/distill` and `/stitch`. **Deferred** — 3 instances is near the shared-block amortization threshold but not clearly over it. Revisit if a 4th skill needs the same directive.

### No migration required

All edits are additive skill-markdown directives. No schema change, no hook change, no config change, no API change. Existing sessions pick up new behavior on next skill invocation. Reinstall `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` per usual; no config migration needed.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` to pick up the skill changes.
- **No template diff on `/setup`:** the edits are skill-internal; `plugin-claude-code/template/` is unchanged.
- **No Rule 22 hook change:** the v2.10.3 hook text is unchanged. The v2.11.x candidate strengthening (captured in `ideas-backlog.md`) is future work.
- **Empty-state output verification:** next run of `/audit-knowledge`, `/audit-config`, or `/stats` on a clean baseline should emit zero-state lines/counts explicitly — if you see collapsed or prose-style summaries instead, the skill didn't reload.

## [2.10.3] - 2026-04-18

Patch release. Replaces the day-only `/audit-knowledge` trigger with activity-driven OR-logic and tiered messaging. The prior 3-day cadence mis-fired in both directions — prompting on empty backlogs during low-activity weeks, and staying silent through high-activity days where backlogs had already crossed the reviewable ceiling. This release makes backlog-entry count the primary trigger and keeps elapsed-days as a safety net for silent-drift periods. No breaking changes: existing configs keep working; the new field takes its default (20) when absent.

### Added — `audit_trigger_threshold` config field (default 20)

New YAML frontmatter key in `~/.claude/aria-knowledge.local.md` counted via `^### ` headers across `intake/insights-backlog.md`, `intake/decisions-backlog.md`, and `intake/extraction-backlog.md`. `ideas-backlog.md` is deliberately excluded — ideas route out rather than promoting, so counting them would conflate staging with action. Parsing and numeric-validation plumbed through `plugin-claude-code/bin/config.sh` alongside existing cadence fields.

### Changed — Tiered SessionStart prompt messaging

`plugin-claude-code/bin/session-start-check.sh` now composes one of three prompt tiers based on backlog size (tier boundaries derived from `audit_trigger_threshold` via fixed `+15` / `+30` offsets):

- `count ≥ threshold` → *"Knowledge audit suggested — N entries ready for review."*
- `count ≥ threshold + 15` → *"Knowledge audit recommended — N entries, near one-pass ceiling."*
- `count ≥ threshold + 30` → *"Knowledge audit overdue — N entries, plan for multi-pass."*

If both entry-count and elapsed-days triggers fire, the entry-tier message wins and the day-count is appended as context. Every prompt embeds a `(trigger: count=N threshold=T days=D)` hint — both for user clarity and for greppable post-ship tuning. The day-only prompt (fired when count tier doesn't trigger but cadence has) is reformatted to *"Knowledge audit due — N days since last audit. (trigger: days=N threshold=C; backlog=M) Run /audit-knowledge?"* — same firing conditions as before, with the trigger hint appended so the audit log can capture it.

### Changed — `audit_cadence_knowledge` default 3 → 7 days

Bumped throughout: `plugin-claude-code/bin/config.sh` default + fallback, `plugin-claude-code/skills/setup/SKILL.md` prompt prose + Step 7 config template, `plugin/QUICKSTART.md` documented default. Rationale: once activity-count is the primary signal, the day-based check becomes the safety net for "did anything drift silently while I wasn't writing" — weekly cadence matches that intent better than the original 3 days, which was calibrated for day-only triggering.

### Added — `Trigger:` subfield in audit-log entries

`plugin-claude-code/skills/audit-knowledge/SKILL.md` Step 8 audit-log template (both promoted-items and empty-audit variants) now records `Trigger: count=N threshold=T days=D cadence=C — (which fired)`. This makes trigger distribution greppable across audits, enabling data-driven tuning once 3-4 entries accumulate. Applied to both promoted and yield-zero audits — the yield-zero cases are the most important tuning signal since they indicate the threshold fired but nothing promoted.

### Skill updates

`plugin-claude-code/skills/audit-knowledge/SKILL.md` Step 0 reads `audit_trigger_threshold`; Step 1 computes current backlog count and enumerates tier-message semantics so user-invoked runs see the same state as hook-triggered prompts.

### No migration required

Existing configs lacking `audit_trigger_threshold` automatically use the default (20). Existing configs with `audit_cadence_knowledge: 3` continue working unchanged; only the default for fresh installs changes. No schema breakage, no hook-timing change, no API change.

## [2.10.2] - 2026-04-18

Patch release. Strengthens v2.10.1's Rule 22 ordering discipline after a real-session failure mode was observed: an in-flight session continued across a plugin reinstall produced ~dozens of retroactive Rule 22 assessments, then (when challenged) proposed to "skip the block for this review" as an escape hatch the framework does not offer. Root causes: (1) the v2.10.1 hook message put the retroactive recovery clause first and the prospective-next-edit requirement second — the second half got skimmed; (2) SessionStart injection only fires at session start, so continued sessions across plugin updates don't receive the preventive layer; (3) no doctrine named and rejected the specific rationalizations Claude was inventing. v2.10.2 addresses (1) and (3) directly, and partially mitigates (2) via the stronger hook text. No config migration or API changes.

### Changed — Hook message leads with prospective requirement, names escape hatches inline

`plugin-claude-code/bin/pre-edit-check.sh` MAIN_MSG reworded. The message now opens with:

> "REQUIRED: your NEXT Edit/Write must be preceded (in the same assistant turn, ABOVE the tool call) by the Low/High Impact block."

— making the prospective requirement load-bearing text a skim-reader cannot miss. The retroactive-recovery clause is secondary. The message then explicitly names four rationalizations observed in the wild ("conversation already covered it," "docs-only / in-review / discuss-then-edit cadence," "only way to satisfy the hook is retroactively," "skipping for this session is a plugin-config option") and rejects each inline. HIGH/LOW format specs unchanged.

### Added — "Rationalizations that do not apply" section in doctrine

New `## Rationalizations that do not apply` section in `plugin-claude-code/template/rules/change-decision-framework.md`, placed between the v2.10.1 `## Ordering (required)` section and `## Required Output Formats`. Names and rejects the four escape hatches with framework-semantic reasoning (not just "don't do it"):

- **"Conversation already established the reasoning"** — conversation surfaces decisions; the block surfaces ranked alternatives and scope checks. Skipping drops the alternative-ranking.
- **"Hook can only be satisfied retroactively"** — reading only half the AND clause; retroactive is recovery, not method.
- **"Docs-only / in-review / routine edit"** — the framework is about decision discipline, not edit content. Tier is determined by stakes; exemption is not an option.
- **"Skipping is a plugin-config the user can make"** — no such config exists. The correct response to ceremony cost is shorter LOW blocks or a batch manifest, not skipping.

Plus a catch-all subsection for novel rationalizations: file as an `ideas-backlog.md` entry, not adopted mid-session.

### Changed — SessionStart reminder references the new doctrine section

`plugin-claude-code/bin/session-start-check.sh` RULE 22 ORDERING reminder updated to cite both `"Ordering (required)"` and `"Rationalizations that do not apply"` sections, and to name three of the specific invalid arguments inline as quick-reference against skim-reading. Length increase ~50 tokens per session-start; acceptable cost for closing the doctrine cross-reference.

### Observed failure this patch addresses

For maintainers auditing whether the fix matches the observed failure:

- **Session:** pre-v2.10.1 session continued across plugin reinstall (new hook message loaded; SessionStart context stale)
- **Failure pattern:** ~30 Rule 22 assessments output retroactively across a single-file review pass; when challenged, Claude cited the hook text as justification ("the only way to satisfy it is retroactively")
- **Proposed escape:** "Skip the blocks for the rest of this review — we've already established the reasoning conversationally"
- **Why v2.10.2 catches it:** the new hook message leads with the prospective requirement (so skim-reading catches it); the doctrine explicitly rejects the "conversation already covered it" argument; the SessionStart text names invalid-argument examples a model might reach for

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/`. No config migration needed.
- **Template diff on next `/setup`:** `rules/change-decision-framework.md` gains the new `## Rationalizations that do not apply` section. Accept to receive the canonical doctrine.
- **Continued sessions across this reinstall:** SessionStart injection still only fires on fresh sessions. Sessions already in progress at reinstall time will get the new MAIN_MSG per-edit but not the new SessionStart text until restart. The v2.10.2 hook message change is strong enough to compensate; if you see the failure mode recur, restart the session to pick up the new SessionStart injection.
- **Longer-term fix for the continued-session gap:** filed as a v2.11.x candidate — the Layer 4 verification hook in `ideas-backlog.md` would detect the failure mode mechanically rather than relying on doctrinal text.

## [2.10.1] - 2026-04-18

Patch release. Fixes a coordination gap between v2.10.0's batch-manifest mechanism and the knowledge-folder protection layer that prevented `/audit-knowledge` — v2.10.0's sole motivating use case — from receiving the compression v2.10.0 was designed to deliver. Also clarifies Rule 22 ordering discipline across three enforcement layers (doctrine, SessionStart injection, hook message) to close a long-standing gap where the pre-edit assessment was being output retroactively (after the tool call) instead of prospectively (above it). Behavior is unchanged for non-manifest sessions, for declared-high ops, for structural-signal paths, and for protected basenames (`CLAUDE.md`, `working-rules.md`, `plugin.json`, etc.). No config migration or user-visible API changes.

### Fixed — Knowledge-folder protection now respects batch-manifest declarations (ADR 035)

In v2.10.0, `pre-edit-check.sh` marked every file inside `KT_KNOWLEDGE_FOLDER` as `IS_PROTECTED=true` unconditionally, which pre-empted the layer 3a compression check. Since `/audit-knowledge`'s entire workload lives inside the knowledge folder, ADR 021's compression never activated for the workload that motivated it.

v2.10.1 reorders the hook so `SIGNALS` and `BATCH_MATCH` are computed before knowledge-folder protection, then gates knowledge-folder protection on batch state:

- **No manifest (or file not matched):** knowledge folder stays protected — full Rule 22 (unchanged from v2.10.0).
- **Declared-low + matched + no structural signals:** knowledge folder protection is lifted for this file only; layer 3a compression activates.
- **Declared-high + matched:** full Rule 22 with `BATCH DECLARED-HIGH` prefix (unchanged).
- **Declared-low + matched + signals fire:** full Rule 22 with `BATCH SIGNAL OVERRIDE` prefix (unchanged).
- **Protected basename (`CLAUDE.md`, `working-rules.md`, `plugin.json`, etc.):** full Rule 22 regardless of manifest — protected basenames are stricter than knowledge-folder blanket.
- **User `critical_paths` protection:** unchanged by this patch — critical paths represent explicit user intent to always scrutinize and are NOT overridden by batch manifest.

### Verified — Six-scenario hook regression matrix

This fix was validated against six enforcement scenarios before shipping:

1. **No manifest** → full Rule 22 ✓
2. **Declared-low + matched + no signals** → compressed directive ✓
3. **Declared-low + matched + signals fire** → `BATCH SIGNAL OVERRIDE` + full Rule 22 ✓
4. **Declared-high + matched** → `BATCH DECLARED-HIGH` + full Rule 22 ✓
5. **Protected basename (`plugin.json`) + declared-low matched** → full Rule 22 (protection wins) ✓
6. **Manifest active, file NOT matched** → full Rule 22 (scope-drift detection) ✓

Documented in ADR 035 as candidate test cases for future hook refactors.

### Changed — `pre-edit-check.sh` decision hierarchy comment updated

Header comment block in `plugin-claude-code/bin/pre-edit-check.sh` now documents the v2.10.1 conditional-protection semantics inline, with explicit `v2.10.1:` markers at the two logic sites for future maintainability.

### Clarified — Rule 22 ordering discipline (three-layer fix)

Prior versions had a latent gap: the PreToolUse hook fires alongside the tool result (not before the tool runs), so Claude was reading the CHANGE DECISION CHECK reminder AFTER each Edit/Write landed, then outputting the Low/High Impact block retroactively. The hook's wording ("Output this REQUIRED format before proceeding... STOP and do so before proceeding.") implied preventive behavior that Claude Code's tool lifecycle can't actually provide. v2.10.1 adds three coordinated layers so the ordering discipline shifts from hook-driven correction to Claude-side proactive output.

**Layer 1 — Doctrine:** New `## Ordering (required)` section in `plugin-claude-code/template/rules/change-decision-framework.md` states the rule explicitly, with WRONG/RIGHT examples and the reasoning that the hook is a safety net, not a primary mechanism. Plugin-managed file — users will see this as a `/setup` diff on next update.

**Layer 2 — SessionStart injection:** `plugin-claude-code/bin/session-start-check.sh` now emits a `RULE 22 ORDERING` reminder on every non-first-run session start, so the ordering rule is in Claude's foreground context before the first edit of the session, not after. This is the preventive layer — the only one that fires before any Edit/Write.

**Layer 3 — Hook message rewrite:** `plugin-claude-code/bin/pre-edit-check.sh` MAIN_MSG reworded. Removed the deceptive "before proceeding" / "STOP and do so before proceeding" phrasing (which implied preventive timing the hook doesn't have). Replaced with honest framing: the hook fires with the tool result, so if Claude is reading the message the edit has already landed. Dual-action recovery: output retroactively now AND put the next edit's block above the tool call. HIGH/LOW format specs preserved verbatim — only the framing around them changed. Batch-mode (BATCH_MSG) variant unchanged since its timing framing is already honest.

**Why three layers, not one:** the PreToolUse hook cannot technically prevent the ordering violation (it fires too late). Rewriting its wording alone would have improved honesty but not the failure rate. The SessionStart injection is the only preventive layer — without it, the doctrine and hook rewrite stay corrective. All three are complementary: doctrine is canonical reference, SessionStart puts the rule in foreground before first edit, hook rewrite is the per-edit safety net when discipline slips.

**Post-edit hook unchanged:** the POST-EDIT SCOPE CHECK fires after the edit by design (that's when scope verification makes sense), so its timing framing ("Output this REQUIRED format after edit") was already honest. No change needed.

### Upgrade notes

- **Reinstall required:** copy `plugin/` to `~/.claude/plugins/marketplaces/local-desktop-app-uploads/aria-knowledge/` as per `CLAUDE.md`. No config migration needed.
- **Template diff on next `/setup`:** the new Ordering section in `rules/change-decision-framework.md` is plugin-managed, so `/setup` will surface it as a diff prompt. Accept to receive the canonical ordering rule; if you've customized the file locally, the diff will let you merge selectively.
- **No CHANGELOG rollback needed for v2.10.0** — the v2.10.0 entry correctly describes the designed mechanism; v2.10.1 is the implementation correction that makes v2.10.0's design operational for its motivating case.

## [2.10.0] - 2026-04-17

Ceremony-reduction release. Implements ADR 021 Plan A's bundled Upgrades 1+2 — the batch-manifest mechanism that compresses Rule 22 ceremony for declared-mechanical bulk operations while preserving full CHANGE DECISION CHECK for high-impact edits. Requires `jq` on PATH (graceful degradation to full Rule 22 if jq missing). No breaking changes to existing skills; hook behavior is unchanged for edits with no active manifest.

### Added — Batch-manifest mechanism (core infrastructure)

Skills and manual plan-execution can declare an active batch by writing `~/.claude/active-batch.json`. The `pre-edit-check.sh` hook detects the manifest and, for matching low-impact ops with no structural signals and no protected-path conflict, emits a compressed directive ("BATCH OPERATION (N/M) — declared scope: ...") instead of the full CHANGE DECISION CHECK template. Out-of-scope edits, declared-high ops, signal-triggering files, and protected paths all continue to get full format.

**Manifest schema** (validated by `kt_batch_begin`):

```json
{
  "batch_id": "unique-identifier",
  "skill_name": "invoking-skill or 'manual-plan-execution'",
  "plan_summary": "one-line description",
  "started_at": "ISO-8601 UTC timestamp",
  "expected_operations": [
    {
      "file_path_pattern": "glob pattern",
      "operation_type": "create|update|delete",
      "impact": "high|low",
      "justification": "non-empty string"
    }
  ]
}
```

**New helpers in `plugin-claude-code/bin/config.sh`:**
- `kt_batch_begin SKILL_NAME PLAN_SUMMARY OPS_JSON` — validates the ops array (each op must have non-empty `file_path_pattern`, `impact` in {high, low}, and non-empty `justification`) and writes the manifest
- `kt_batch_end` — removes the active manifest (safe no-op if none exists)
- `kt_batch_find_match FILE_PATH` — used by the hook to check if an edit matches an expected op
- `kt_batch_clear_stale [MAX_AGE_SECONDS]` — removes stale manifests (default 30 minutes) to recover from crashed sessions

### Added — Safety floor (multi-layer defense)

The batch mechanism compresses ceremony only when every safety layer clears. Any layer firing degrades to full Rule 22:

1. **Protected paths always win** — `CLAUDE.md`, `working-rules.md`, `change-decision-framework.md`, `enforcement-mechanisms.md`, `settings.local.json`, `plugin.json`, the knowledge folder itself, and user `critical_paths` always get full assessment regardless of manifest declaration.
2. **Structural signal override** — if `kt_detect_signals` detects auth, migration, model, routing, or external-service signals on a declared-low op, the hook escalates to full Rule 22 with a `BATCH SIGNAL OVERRIDE` prefix. Signals are ground truth from the filesystem; cannot be self-declared away. This promotes `kt_detect_signals` from advisory-only (v2.9.0) to having override authority when a batch manifest is active.
3. **Declared-high fires full format** — `impact: high` in the manifest always gets the full CHANGE DECISION CHECK with a `BATCH DECLARED-HIGH` prefix.
4. **Scope-drift detection** — edits to files not matched by any manifest op get full Rule 22. The manifest is both compression signal and declared-scope boundary; the hook catches wandering automatically.
5. **Post-edit scope check unchanged** — `post-edit-check.sh` ceremony is not compressed; aggregate drift detection (many individually-small edits collectively constituting an architectural change) surfaces there.
6. **Justification validation** — manifest entries with empty or missing `justification` fall back to full Rule 22 for that op (enforces articulated intent).
7. **Stale-manifest auto-clear** — `session-start-check.sh` removes manifests older than 30 minutes so crashed sessions don't silently suppress Rule 22 on later unrelated edits.

### Added — Three-tier ceremony calibration

With v2.10.0 the framework has three ceremony tiers, each triggered by a file-based signal:

| Tier | Trigger | Output |
|------|---------|--------|
| Planning | Edit to `*/docs/plans/*` or `*/docs/specs/*` | Abbreviated ("Planning edit — [filename]") |
| Batch declared-low | Edit matches manifest op + impact:low + no signals + not protected | Compressed directive (single-line acknowledgment) |
| Default | Everything else (no batch; declared-high; signal override; scope drift; protected) | Full CHANGE DECISION CHECK |

All three tiers use file-based signals — post-compaction safe per ADR 006 because the hook re-derives the tier from filesystem state on every fire.

### Added — `/audit-knowledge` batch integration

`/audit-knowledge` gains Step 7a (after user-approved promotion plan, before executing promotions) that constructs and writes a batch manifest classifying each approved op as high/low impact. Step 8b (after audit log is updated) clears the manifest. The audit's 15-30 edits per pass was the primary cost center that motivated ADR 021; this integration delivers the compression value for exactly that case.

**Classification guidance documented in Step 7a:** stub-and-reference, backlog clears, log appends, and new `approaches/`/`guides/`/`references/` files are typically declared `low`; new `decisions/` ADRs, new/modified `rules/` entries, and cross-project consolidations that create new authoritative files are typically declared `high`. "When in doubt, declare high — full Rule 22 is always the safe choice."

### Added — Manual plan-execution use case (general-purpose mechanism)

The batch manifest is **skill-agnostic by design**. When Claude is executing a user-supplied multi-file plan (e.g., implementing `docs/plans/feature-x.md`), Claude can write the manifest itself using the same helpers — no skill wrapper required. Documented in the new OVERVIEW.md "Batch Manifests for Ceremony Reduction" section with example. This generalization makes the mechanism useful for any declared-scope multi-edit operation, not just built-in skills.

### Deferred to follow-up releases

- **`/wrapup` manifest integration** (v2.10.1 candidate) — typical wrapup edit volume (2-4 files) is below the ceremony-reduction value threshold; filed for future evaluation.
- **`/extract` manifest integration** (v2.10.1 candidate) — /extract's dynamic-scope capture pattern doesn't pre-declare cleanly; filed for future design work on loose-pattern manifests.
- **post-edit-check.sh manifest symmetry** (v2.10.x) — ideas-backlog entry for symmetric post-edit compression on declared-low ops.
- **Bash-write-matcher extension** (v2.10.x) — widen hook matcher to catch `cat >>`, `sed -i`, shell redirect patterns that currently bypass Rule 22 (filed as separate ideas-backlog entry from v2.9.0).

### Changed

- `plugin-claude-code/.claude-plugin/plugin.json` — version bumped to 2.10.0.
- `plugin-claude-code/bin/pre-edit-check.sh` — rewritten with safety-floor decision hierarchy (planning → protected → batch compression → full with contextual prefixes). Backward-compatible for all no-batch edits.
- `plugin-claude-code/bin/session-start-check.sh` — added `kt_batch_clear_stale 1800` early in the hook.
- `plugin-claude-code/template/OVERVIEW.md` — new "Batch Manifests for Ceremony Reduction" section (between "Plugin-Managed vs User-Owned Files" and "Design Principles").
- `plugin-claude-code/skills/audit-knowledge/SKILL.md` — added Step 7a (declare manifest) and Step 8b (clear manifest).

### Dependencies

- **Requires `jq` on PATH.** Install via `brew install jq` (macOS) or your package manager. Graceful degradation: if jq is missing, the hook falls back to full Rule 22 format for all edits — batch compression is lost but correctness is preserved.

### Related ADRs

- `knowledge/projects/aria/decisions/021-rule22-ceremony-plan-a.md` — updated to "Implemented in v2.10.0" with implementation notes (split-calibration field, signal-override promotion, justification validation).
- `knowledge/projects/aria/decisions/006-full-rule22-format-every-edit.md` — unchanged. Batch manifest is a narrow file-based exception structurally equivalent to the planning-path exception; ADR 006's core principle (no session-history-based self-judgment; file-based signals only) remains load-bearing.


---

For versions prior to v2.10.0, see [CHANGELOG.archive.md](CHANGELOG.archive.md).
