# Project Profile

**Language:** Bash (3.2-safe, macOS + Linux) with Python 3 stdlib helpers (`docs/sprintbias/scripts/agents.py`, `docs/sprintbias/scripts/prettydoc.py`, learn demos in `docs/sprintbias/learning/`) and Markdown
**Framework:** None: plain shell CLI, no packages or build step; AI runs through the Claude Code / Grok Build profiles in `docs/sprintbias/cli/`
**Tests:** `docs/tests/` — test-*.sh bash suite (sandboxed mktemp project, stub AI CLI, ends `Results: N passed, M failed`); heavier smoke-*.sh run by the emit tier
**Style:** `docs/sprintbias/guides/doc-style.md` for docs; scripts run `set -euo pipefail` and stay bash 3.2 safe
**Error handling:** `set -euo pipefail` per script; `docs/sprintbias/lib.sh` is sourced and guards field reads against `set -e`; optional tools warn and fall back
**Patterns:** shared helpers in `docs/sprintbias/lib.sh`; folder = status, moved with move_file (git mv || mv); commands defined once in `docs/sprintbias/help/_registry`

## Code
**Structure:** `docs/sprintbias/` live framework (scripts/, ai/ prompts, help/, cli/, guides/, learning/ demos, shell/ prompt + tmux) · `sprint.sh` launcher · `src/` ship mirror filled by `ship.sh` · `setup.sh` / `install.sh` installer · `docs/tests/` suite · `docs/guides/` maintainer guides · `docs/tasks/`, `docs/plans/`, `docs/bugs/`, `docs/ideas/`, `docs/features/`, `docs/crew/`, `docs/history/` our own work (never ships)
**New code goes:** command scripts in `docs/sprintbias/scripts/`, helpers in `docs/sprintbias/lib.sh`, prompts in `docs/sprintbias/ai/`, help in `docs/sprintbias/help/`, tests as test-*.sh in `docs/tests/`; edit `src/` only for the AI pointer files

## Commands
**Run:** `./sprint.sh status`
**Test:** `bash docs/tests/run-all.sh` — the full suite (tier 1; `--emit` adds the smoke tier 2); set the same command as TEST_SUITE in `docs/sprintbias/config` (currently empty)
**Lint:** `./sprint.sh validate --commands` (tier 0; `--docs` for help flags)
**Build:** `./ship.sh` fills `src/` (`./ship.sh --dry-run` previews)

## Sources of truth
**Contributing:** `CONTRIBUTING.md` — repo map (what ships) and change steps
**Manual:** `DOCUMENTATION.md` — product manual for users' projects
**Tests:** `docs/guides/running-tests.md` — tiers 0–3 test ladder and unit-script contract; tier 3 live run in `docs/guides/dual-provider-smoke.md`
**Commands:** `docs/sprintbias/help/_registry` — command catalog; surfaces cross-checked in `docs/guides/command-matrix.md`
**Providers:** `docs/guides/provider-reality.md` — Claude/Grok behavior and proven unknowns
**Instructions:** `CLAUDE.md` — agent instructions the project owns

## Policy
**Build:** `CLAUDE.md` (## Human-owned actions) — rules every change keeps
**Test:** `docs/guides/running-tests.md` — how we prove work

## Environments
**Local:** no setup beyond bash, git, python3 and claude or grok; personal overrides in `docs/sprintbias/config.local` (gitignored)
**CI:** `.github/workflows/` — task↔issue and label↔status sync only; no test CI
**Deploy:** `./ship.sh` → `src/`, then a fresh-install check — human-owned (maintainer), as are commit, push and `./sprint.sh sync`

**Checked:** 2026-11-11 @ 591fc0e

## Known edges

- status line and Stop hook (`test-shell.sh`): tests clear `NO_COLOR`, `CLAUDE_CONFIG_DIR` and `GROK_HOME`; a session id must be a plain name (not `.`, `..`, `../x`); broken or non-finite status JSON, newlines and control characters in names drop out cleanly. (#395)
- status line install round trips (`test-shell.sh`): two installs leave one line and one hook per tool; Grok inline `ui = { ... }` TOML stays valid; empty Claude `hooks`/`Stop`/`statusLine` survive remove; a settings file one tool refuses never stops the other tool's setup. (#395)
- rules-checked parse (`test-rules-checked.sh`): em or ASCII dashes in a rule name, a dash inside evidence or a trailing note, and verdict-like words (`fail closed`, `pass-through`) all keep rule, verdict, evidence and the held fix id apart; `- Vague — passes mostly` is skipped. (#545, #564, #565)
- fence classes (`test-proof-loop.sh`): plain, indented, tilde and info-string fences; a two-backtick run is text; a real fence still hides proof, and the task index counts the same. (#554)
- test harness: a test that evals a lib.sh function without loading lib.sh hits unbound variables under `set -u` (test-work-parallel.sh). (#554)
- bash 3.2 parse: a case pattern inside $(...) breaks the substitution. (#562)
- deleted items in a change report: inline (`4. **Deleted** — x`) or bulleted beneath both print; none prints `none`. (#454)
- `_land_check_fail` sends `sprintbias_file_fix_task` output to /dev/null, so a project without `DOC_STATE.md` or the template sees only "could not file a fix task"; the task still lands in review/ a... (#541)
- promote rejects **Tests** paths outside `docs/tests/` (sent back with a Rework item) before any check line rewrite, so the pass rewrite only shows on tasks that actually close. (#541)
- path forms: a `../` markdown link resolves from its citing file, not the root. (#542)
- performance: a grep per hold lookup pushed plan check over its subprocess bound; keep hold lookups in bash. (#545)
- again and after: a gate stub that stamps READY without ## Grounding gets a second READY stamp on resume (test-person-only.sh). (#544)
- neighbors: a case wrapped onto indented lines under ### Edges found kept only its first line in ## Known edges (two #541 cases cut mid-sentence); lifting now joins it (`test-edge-cases.sh`). (#552)
- Round trips: a bulleted Policy line (`- **Build:** `docs/guides/build.md``) was ignored, so the prompt dropped the project's doc and profile check kept nudging; it now reads, as does a bulleted old... (#540)
- Malformed: a map naming the framework guide itself (`**Test:** `docs/sprintbias/guides/test.md``) made the prompt point at one file twice ("We test by X, then the project's X"); a framework guide i... (#540)
- Malformed: a section name with parentheses (`CLAUDE.md` (## Rules (core)) — …) was cut to "(## Rules (core)"; the section stays whole and the description after " — " is dropped (lib.sh:710-712). (#540)
- Round trips: a `./docs/guides/build.md` pointer printed with its `./`; the prefix is dropped (lib.sh:706). (#540)
- malformed: `- Logs — fail → #12 - failover logs still go to the vendor` parsed as rule "Logs — fail → #12" with no fix id, so #12 no longer held the task; now Logs, fail, #12, and held_fixes names it. (#565)
- malformed: `- Auth — pass (login.sh:12 - password hashed)` parsed as rule "Auth — pass (login.sh:12"; now Auth, pass, evidence intact. (#565)
- malformed (breaker): a near-contract verdict before a dashed note lost the verdict: `- Logs — fail - #12 - pass (later)` read as rule "Logs — fail - #12", pass, so #12 no longer held the task; the ... (#565)
- neighbors: a rule name holding verdict-like words (`Retry - fail closed`, `pass-through`) stays in the rule; `- Vague — passes mostly` is skipped; a bare `— pass` or `- fail` parses with empty evid... (#565)
- fence classes: plain, indented, tilde (backtick info allowed), backtick info string (text), two-backtick run (text), real fence still hides proof; the task index path counts the same proof. (#554)
- test harness: test-work-parallel.sh evals _declared_files without lib.sh, so the new variable was unbound (26 failures) until the test loaded it. (#554)
- round trips: a sent-back report fence (````) holding a cut-off, unclosed ``` block hid the proof under ## Completed; fixed, sb_fence matches the closer to the opener (docs/sprintbias/lib.sh). (#554)
- malformed: a ```bash line inside an open fence closed it, and a ``` line closed a ~~~ fence, so a proof line inside counted; fixed the same way. (#554)
- neighbors: the task index (CRLF) and ./sprint.sh status <id> read the same report fence; both now count the proof (docs/tests/test-proof-loop.sh). (#554)
- round trips: the Consequence named "a task whose `Check:` line", a line no task carries (`Check:` lives on policy rules); reworded to the rule's `Check:` command (plan 41:73) (#555)
- neighbors that read the same data: the line left out promote's hold (promote.sh moves nothing while a check fails), the part a person meets; added (#555)
- malformed: the task had no ### Files changed; added (#555)
- bash 3.2 parse: a case pattern inside $(...) breaks the substitution; grep of docs/sprintbias, sprint.sh and setup.sh finds no other instance. (#562)
- malformed: an unknown KIND (`sprintbias_break_run FILE LOG bogus`) made `policy="$(sprintbias_policy bogus)"` return 1, which killed a `set -e` caller before the breaker ran; it now adds no policy ... (#562)
- round trips: `bash -n` passes the broken form (heredoc substitutions parse only at run time), so the regression is pinned by building the real prompt under /bin/bash 3.2 for each KIND, plus a stati... (#562)
- doubled words after a join: none (test-manual-lean section 6). (#563)
- neighbors: the Owner trim dropped "the gate keeps person work out of `next/`" (gate-lib.sh leaves a READY Owner: human task in backlog/) with no other home in the manual; restored at DOCUMENTATION.... (#563)
- round trips: Owner's pointer to Words used here landed on a human-test entry that named only `--test-later`, not the normal `promote plan:N` close; restored at DOCUMENTATION.md:32. (#563)
- Format: a Deleted item written inline on the item line (`4. **Deleted** — x`) or as bullets beneath it both print; the next numbered item ends it. (#454)
- Empty: no Deleted item in the review prints `none`. (#454)
- Neighbors: `test-plan-think-report.sh` fixtures moved to `(step: …)`; the change report parser is unchanged and passes. (#454)
- Format (breaker, fixed): exec mode printed `none` for a Deleted item written as a `## 4. Deleted` heading, `4. **Deleted:**`, a bare `**Deleted**` label, plain `4. Deleted`, or a numbered list of d... (#454)
- Again and after (breaker, fixed): exec mode kept an earlier run's `docs/tmp/plan-think-<id>.md`, so an agent that stopped early passed the completion check and printed the old run's Deleted list; t... (#454)
- Round trips (breaker, fixed): the save-a-correction rule named only a plain `## Policy` line; it now covers each map form `sprintbias_policy_doc` reads (section form, an old map's **Invariants:** l... (#454)
- Neighbors: `promote --audit --move` closed tasks to done/ without running the checks; it now runs them first and moves nothing on a failure (promote.sh:898). (#541)
- Again and after: a task re-landing with a check still failing kept its old `**Checks:** failing — #N` line beside the new one; the old line now gives way (work.sh `_land_check_fail`). (#541)
- Malformed (CRLF): a task file with `## Completed\r` never got the `**Checks:**` line, though the run said it did; the heading now matches. (#541)
- Again and after: a `checks-fail-*` state file left by an interrupted run filed a fix task on a later run with no checks at all; it is now dropped. (#541)
- path forms: a `../` markdown link was read as a root path whose first segment `..` is a folder; now resolved from the citing file. (#542)
- round trips: a `../` link in a Policy doc at the project root (`CLAUDE.md`, as this repo's map names) resolved as `CLAUDE.md/../x` and was always flagged; a root file's folder is now `.`. (#542)
- round trips: `docs/x.md:12:5` (path:line:col, as compilers and grep emit) kept `:12` and was flagged; every trailing `:N` is now stripped. (#542)
- round trips: `docs/a.md,docs/b.md` with no space was read as one dead path; commas now split tokens. (#542)
- round trips: `@docs/x.md` (Claude's import form) was skipped, so a dead one went unseen; a leading `@` is now stripped. (#542)
- malformed: example paths inside `<!-- sb:hint … -->` comments (the crew template keeps them) were flagged; HTML comments, one-line or spanning lines, are now skipped like fenced examples. (#542)
- neighbors: the map's own listed-path check flagged `CLAUDE.md#invariants` as missing and never tracked a change to `CLAUDE.md` (known bug #450, same function); the anchor is now stripped before both. (#542)
- Neighbors: the flag scan read only `crew.sh` and only some of its lines, so a hook-dropping flag in any other script (`work.sh`, `gate-lib.sh`, ... all call `sprintbias_run`), in a plain `sprintbia... (#543)
- parse: em dash in the rule name, ASCII dash in the rule name before an em-dash verdict, several ASCII dashes before fail, fixed; held_fixes names the fix id in the em-dash case. (#564)
- malformed: two spaces (or a space and a tab) after the dash, as in `- Logs — fail → #12`, dropped the line, so held_fixes lost #12 and promote could close the task; runs of spaces now read as one (... (#564)
- malformed: extra spaces around the rule name (`- Logs — ...`) kept them in the rule text, so judged_fails missed the match on text; the rule is trimmed. (#564)
- malformed: `- Logs - pass - (a.sh:1)` kept "- (a.sh:1)" as evidence; a leading dash before the evidence is dropped. (#564)
- performance: a grep per hold lookup pushed plan check over its subprocess bound; replaced with a bash read. (#545)
- duplicate: the sign-off breaker run carried the audit line twice; dropped the extra. (#545)
- round trips: `- Logs – fail → #12` (en dash, as autocorrect and many agents write it) parsed to nothing, so #12 no longer held the task; the en dash now reads as the em dash. (#545)
- round trips: a bold or backticked verdict (`**fail** → #12`, `` `fail → #12` ``), a `*` bullet, a tab before the dash, and a `### Rules Checked` / `### Rules checked:` / `####` heading each dropped... (#545)
- many: `fail → #12, #13` held only #12, so promote could close the task while #13 was open; every id after the arrow now holds. (#545)
- malformed: `fail → 12` (no `#`) dropped the hold; it now reads as #12. (#545)
- neighbors: a `### Rules checked` example inside a fenced block in a task's notes was read as real verdicts and could hold the task; fenced blocks are skipped (shared `sb_fence`). (#545)
- neighbors: our map's ## Known edges had grown to 30 lines, so profile check still nudged for a prune; merged by class to 13, each naming the test that covers it, the #541 lines restored whole. (#552)
- Neighbors: ai/conversation.md, the method every chat reads, still recorded a self-settled call only as a Decided bullet; it now names the three triggers and the Consequence line (fixed, test-conseq... (#553)
- Again and after: a Rework item's Consequence copied by the executor into ## Completed printed twice in the end report; sprintbias_consequence_list now lists a repeated line once per file (fixed, `r... (#553)
- Empty, one, many, malformed (many): the baseline offer read task titles with `sed -n '1s/…/p'` over every task file; sed numbers lines across files, so only the first file's title counted and a bas... (#546)
- Empty, one, many, malformed (many): the open "Write the check for rule:" dedupe had the same sed bug, so an open check task behind another open task was missed and the breaker was told to file a du... (#546)
- Round trips: a CRLF baseline title is still found (test-policy.sh). (#546)
- again and after: a gate stub that stamps READY without ## Grounding got the new resume and appended a second READY stamp; fixed in the stub (test-person-only.sh). (#544)
- malformed: a task that quotes the ## Grounding format in a fenced block counted as grounded, so the gate skipped its resume; sprintbias_grounding_missing now skips fences (lib.sh), with tests in te... (#544)
- neighbors: sprintbias_grounding_conflicts read conflict bullets from a fenced example the same way; it now skips fences (lib.sh, test-profile.sh). (#544)
- neighbors: ./sprint.sh edges labelled the new "no line written" not-run lines as "crash or timeout"; the label and promote's help now name all three (edges.sh, help/promote.md, test-edge-cases.sh). (#544)
- round trips: the gate's resume prompt cited build.md ## Grounding without the build policy line, so the agent had no path to it; the resume now carries sprintbias_policy build (gate-lib.sh, test-po... (#544)
- Empty, one, many, malformed: the order check's grep pipelines ran under set -e + pipefail, so a renamed or missing bullet (or call) aborted test-promote-hold.sh with no FAIL line and no Results lin... (#556)
- Neighbors: `--audit --move` runs the Check: commands with no breaker, which "after the breaker" left out; the bullet now names it. (#556)
- docs/sprintbias/lib.sh:876: sprintbias_open_rule_checks only reads titles starting '[Ww]rite the check for rule: ', but create-task.sh:57 accepts the prefix in any case with any leading space and k... (#580)
