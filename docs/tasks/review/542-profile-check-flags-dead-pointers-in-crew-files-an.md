# Task 542: profile check flags dead pointers in crew files and policy docs

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: none
**Depends on**: 540
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: profile
**Tests**: docs/tests/test-profile.sh
**Refined**: 0
**Reworked**: 0

## Problem

Files that SprintBias generates keep their pointers after the target moves or
is never written. In heavymetal, all 10 crew files cited
`docs/sprintbias/project.md` (the map is `docs/project.md`), and 13 lines
cited `docs/guides/invariants.md`, which was never built. Agents read nothing
and nobody noticed. A dead pointer is a rule that silently stopped applying,
and a shell check finds it for free. Owner: jnun.

## Done when (automated)

- [ ] `profile check` (`sprintbias_profile_check`, lib.sh ~1374) reads the
  repo paths cited in `docs/crew/*.md` and in the docs the map's `## Policy`
  lines name (#540), and prints one line for those that do not exist:
  `▸ N pointer(s) lead nowhere: <first 4> — fix the file or refresh: ./sprint.sh profile`,
  each shown entry as `<path> (<file that cites it>)`. It then returns 1.
  `work` and `plan start` already run this check, so the line reaches every
  run. Proven by `bash docs/tests/test-profile.sh`, with cases for:
  - a dead path in a crew file (`docs/sprintbias/project.md` in
    ## Reads first), which is flagged and names the crew file;
  - a dead path inside a Policy doc (a `Check:` command naming a missing
    `docs/tests/` script), which is flagged;
  - a Policy line naming a missing doc, which is flagged once (by the map's
    existing missing-path line), never twice;
  - a path that exists, including an untracked new file and a folder written
    with a trailing `/`, which stays silent;
  - the forms crew files use, which resolve to the bare path before the
    check: a section suffix (`docs/plans/38-x.md (## Decided)`), an anchor
    (`CLAUDE.md#rules`), a line ref (`lib.sh:1374`), trailing `:`, `,`, `.`,
    `)`, backticks or none;
  - names relative to some other folder (`help/promote.md`,
    `test-crew.sh`), whose first segment is no folder at the project root,
    which are ignored;
  - placeholders (`<path>`, `[name]`, `{id}`, `...`, `path/to/x`, globs with
    `*`), URLs, paths inside fenced examples, the `.TEMPLATE-crew.md`
    file, and a path on a line that marks it `(new)`, which are ignored;
  - no `docs/crew/` folder, an empty one, and a map with no Policy section,
    which add nothing;
  - CRLF crew files, and the check run twice giving the same output.
- [ ] The check makes no AI call and adds under 1 second on this repo,
  measured in the test. On this repo's own crew files it prints no
  pointer line. `bash docs/tests/run-all.sh` passes. CHANGELOG.md gets one
  bullet under `## Unreleased` → `### Added`.

## Signoff (human)

- In a project with a stale crew file (heavymetal), run `./sprint.sh work`
  or `./sprint.sh profile check` and confirm the pointer line names the dead
  paths and the file to fix, in words you would act on.

## Notes

- Decided: the check lives in `profile check` and adds no new command,
  because that check already runs before `work` and `plan start`, and a new
  command would cost context.
- Decided: only crew files and policy docs are scanned, because those are the
  files agents are told to read. Widen the scan when a real miss shows up
  elsewhere.
- Decided: a token counts as a repo path when it holds a `/` and its first
  segment is a folder at the project root, because crew files cite bare
  paths (no backticks) and also name files relative to `docs/sprintbias/`
  (`help/promote.md`); this catches both heavymetal misses
  (`docs/sprintbias/project.md`, `docs/guides/invariants.md`) with no false
  alarm. A root file with no `/` (`CLAUDE.md`) is out of the content scan;
  the map check already covers it when a Policy line names it.
- Decided: a missing Policy doc is reported by the map's existing
  missing-path line (#540 makes Policy paths listed paths), and the new line
  covers the paths cited inside crew files and Policy docs, because one dead
  path should print once.
- Decided: a path on a line marked `(new)` is skipped, because a crew file's
  May touch may name a file its task is about to create.
- Decided: entries show the citing file, because profile does not rewrite
  crew or policy docs; the person or agent has to know which file to fix.
- Note: the doc follow-up tracker asks for a clean `profile check` (lib.sh
  ~1241); a dead crew pointer now keeps that unclean, which is intended.
- Note: `profile` (update mode) passes the check's output to the AI
  (profile.sh ~88); the pointer line reaches it too, harmlessly.

## References

docs/sprintbias/lib.sh (profile check ~1373-1455)
docs/crew/.TEMPLATE-crew.md
docs/tests/test-profile.sh

## Grounding

**Sources:** `docs/project.md` (project map: stack, structure, sources of truth), `docs/sprintbias/lib.sh` (`sprintbias_profile_check`, map format), `docs/crew/.TEMPLATE-crew.md` (crew file shape: Reads first / May touch as bare paths), `docs/sprintbias/guides/crew.md` (crew rules), `docs/guides/running-tests.md` (test contract), `docs/sprintbias/guides/doc-style.md` (message wording), `CHANGELOG.md` (user-facing log)
**Standards:** `docs/sprintbias/lib.sh` → `sprintbias_profile_check` header (one `▸` line per problem on stdout, return 1, ends with the fix command; first 4 shown then `…`, as the out-of-date line does), `docs/guides/running-tests.md` → unit-script contract (sandboxed mktemp project, `Results: N passed, M failed`).
**Terms:**
- None. The project has no glossary or lexicon yet (#486 writes LEXICON.md).
**Conflicts:**
- Task names the map's Policy section and Policy docs, which do not exist yet → #540 (next/) builds them; recorded in **Depends on**: 540. Until it lands, the crew-file half has no prerequisite.
- Task said "plus the Policy lines themselves" vs #540, which makes the map check report a missing Policy path → Decided: the map's existing line reports it, the new line does not repeat it (see Notes).
- Task said "paths cited" vs crew files, which cite bare paths, sections, line refs and folder-relative names, not backticked paths like the map → Decided: the root-folder rule in Notes, with each form a test case.
- The map check today flags folder-relative names in this repo's map (`ai/`, `help/` after `docs/sprintbias/`) as missing → same class, other code path; filed as #547, and this task's scan uses the root-folder rule so it does not repeat that defect.
- Task 450 (map path with an `#anchor` flagged as missing) shares the anchor form → this task strips anchors in its own scan; 450 fixes the map scan.
**Touching:** docs/sprintbias/lib.sh (sprintbias_profile_check, new sprintbias_dead_pointers), docs/tests/test-profile.sh, docs/project.md, CHANGELOG.md

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

       **Proof**: 2026-11-12 · <targeted test commands> · pass

     The **Proof** line means the task has landed: its tests passed and the
     tasks waiting on it may start. Leave it out while a test still fails.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings and **Proof** wording exact: the runner reads them
     word for word. Fill this in after work. -->

## Completed

**Summary**: `profile check` now scans crew files and the map's Policy docs for repo paths that do not exist and prints one line naming each dead path and the file that cites it.

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-profile.sh
docs/project.md
CHANGELOG.md

### Decided
- Decided: the scan lives in a new helper `sprintbias_dead_pointers` that `sprintbias_profile_check` calls before the stamp check, because the no-stamp branch returns early and the pointer line should still print.
- Decided: a Policy doc is scanned whole, not only its named section, because agents read the whole file.
- Decided: a `../` link resolves from the citing file's folder, because markdown links in policy docs are file-relative; this repo's `docs/guides/running-tests.md` uses them and the first cut flagged two live links.
- Decided: docs/project.md moves its **Invariants:** line to ## Policy **Build:** and adds **Test:** `docs/guides/running-tests.md`, because the refresh nudge fired on every run and the map is this lane; this covers the Invariants part of #552 (its 7 dead map paths stay with #552/#547).

### Edges found
- path forms: a `../` markdown link was read as a root path whose first segment `..` is a folder; now resolved from the citing file.
- round trips: a `../` link in a Policy doc at the project root (`CLAUDE.md`, as this repo's map names) resolved as `CLAUDE.md/../x` and was always flagged; a root file's folder is now `.`.
- round trips: `docs/x.md:12:5` (path:line:col, as compilers and grep emit) kept `:12` and was flagged; every trailing `:N` is now stripped.
- round trips: `docs/a.md,docs/b.md` with no space was read as one dead path; commas now split tokens.
- round trips: `@docs/x.md` (Claude's import form) was skipped, so a dead one went unseen; a leading `@` is now stripped.
- malformed: example paths inside `<!-- sb:hint … -->` comments (the crew template keeps them) were flagged; HTML comments, one-line or spanning lines, are now skipped like fenced examples.
- neighbors: the map's own listed-path check flagged `CLAUDE.md#invariants` as missing and never tracked a change to `CLAUDE.md` (known bug #450, same function); the anchor is now stripped before both.

### Tests run
- bash docs/tests/test-profile.sh (118 passed; Test 10d holds the #542 cases and the under-1s timing, 0.02s on this repo)
- ./sprint.sh validate --commands
- bash docs/tests/run-all.sh: test-profile.sh green; 4 suites failed outside this lane. test-human-test.sh passed on a re-run (flaky). test-manual-lean.sh: DOCUMENTATION.md is at 3,908 of 3,900 words from another member's edit (this task adds no manual text). test-edge-cases.sh (18) and test-work-parallel.sh (9) fail the same with `sprintbias_dead_pointers` disabled in an isolated copy, so they come from concurrent breaker/work changes (core's lane), not this scan.

**Breaker**: 17 cases tried · 6 fixed · 0 filed · $1.59

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-profile.sh:439)
- Run the targeted tests for the files you changed — pass (test-profile.sh, test-policy.sh, test-edge-cases.sh green)
- Each test sets up what it needs — pass (docs/tests/test-profile.sh:440, mktemp project, own git repo at :536)
- Fix each known bug in any code the change reaches — fail, fixed: #450 (docs/sprintbias/lib.sh:1940); #547 has no Done when and needs a design call (a root-folder rule in the map scan would hide a vanished `src/`), so it stays with its task
- Edge cases: the task's cases and their class — pass (docs/tests/test-profile.sh:446-492)
- Edge cases: round trips — fail, fixed (docs/sprintbias/lib.sh:1883, :1887, :1892; docs/tests/test-profile.sh:516-518)
- Edge cases: again and after — pass (docs/tests/test-profile.sh:483)
- Edge cases: empty, one, many, malformed — fail, fixed: sb:hint comments (docs/sprintbias/lib.sh:1870; docs/tests/test-profile.sh:521); empty/many pass (:446, :492)
- Edge cases: neighbors that read or write the same data — fail, fixed: #450 map anchors (docs/tests/test-profile.sh:545); scan under set -euo pipefail passes (:529)
- Failed twice with no Check: line (after #540/#543): known bugs → #574, round trips → #575, empty/one/many/malformed → #576, neighbors → #573 (already filed)

**Proof**: 2026-11-12 · bash docs/tests/test-profile.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-edge-cases.sh; ./sprint.sh validate --commands · pass

## Questions

**Status: READY**

### Already complete
- `sprintbias_profile_check` (lib.sh 1374-1455) checks the map's own listed paths (backticked tokens), Known edges length and staleness; `work.sh:1147` and `plan-start.sh:212` already call it, and `profile check` (profile.sh:61) prints it.
- None of the crew-file or policy-doc pointer scan exists: no reader of `docs/crew/*.md` in the check, and no `## Policy` section yet (#540).
- Checked: this repo's crew files under the root-folder rule have no dead paths, so the new line stays silent here; `profile check` takes ~0.6s today.

### Remaining work
- Add the crew-file and Policy-doc pointer scan to `sprintbias_profile_check` with the forms, skips and message above.
- Add the listed cases and a timing check to `docs/tests/test-profile.sh`.
- CHANGELOG.md bullet under `## Unreleased` → `### Added`.

### Questions for the developer
None — task is fully defined.

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
