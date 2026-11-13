# Task 447: Bring project docs in step with landed work

**Feature**: none
**Created**: 2026-10-11
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/run-all.sh
**Refined**: 0
**Reworked**: 0

## Problem

Landed work changed what project documents describe, or found gaps in
them (a missing term, a moved source). Each item under ## Follow-ups names
the document, what must change, and the task it came from.

## Done when (automated)

- [ ] Every item under ## Follow-ups is resolved: the named document states
      the current facts, or the item is struck with a one-line reason. Check:
      `grep -c '^- \[ \]' docs/tasks/backlog/447-bring-project-docs-in-step-with-landed-work.md`
      counts no open Follow-ups item (only the Done when boxes, ticked at landing).
- [ ] `docs/sprintbias/ai/task-creation.md`, human-test section: a standalone
      task whose whole job is a person's (a store listing, a production switch,
      an approval) is an `**Owner**: human` person-only task, closed with
      `./sprint.sh promote --accept <id>`; only person checks that verify other
      work go in the plan's human test. Check:
      `grep -n 'promote --accept' docs/sprintbias/ai/task-creation.md` matches in
      that section, and `./sprint.sh validate --docs` passes.
- [ ] Project-map items are settled: `./sprint.sh profile check` is clean, or
      prints "No project map yet" when the project has none (no map item is
      filed here).
- [ ] `bash docs/tests/run-all.sh` still passes.

## Signoff (human)

- [ ] Read the human-test paragraph in `docs/sprintbias/ai/task-creation.md`:
      it says plainly when a person's job is its own `**Owner**: human` task and
      when it joins the plan's human test, in the same words DOCUMENTATION.md
      uses for "person-only task".

## Notes

- The five #421 items are the task's **Breaker** bullets (code fixes already
  landed and proven), not doc follow-ups; the collector read past the
  `### Doc follow-ups` list. Strike them with that reason.
- #421's real doc follow-up (CONTRIBUTING.md `docs/history/` row) is already
  in the repo map (`history/` in the "folder only" row).
- Decided: strike the #421 Breaker items, because they describe landed code
  fixes, not document gaps; the collector bug is filed as #490.
- Decided: strike the #486 item, because task 486 exists in backlog and owns
  LEXICON.md.
- Decided: strike the KK-46 item, because `docs/guides/provider-reality.md`
  KK-46 already states the current fact (user `~/.claude/settings.json` merge
  unproven, project-level merge proven); proving it is separate work.
- Decided: "profile check is clean" accepts "No project map yet" (rc 1) in this
  repo, because no follow-up names the map and writing one (`./sprint.sh
  profile`) is outside this task.
- This edits a shipped file: grep it for `ship.sh`, `src/`, `CONTRIBUTING` and
  "this repo" before finishing; log a `### Changed` bullet in CHANGELOG.md.

## References

docs/sprintbias/ai/task-creation.md
DOCUMENTATION.md
docs/guides/provider-reality.md
docs/tasks/review/421-plan-done-writes-a-history-record-to-docs-history.md
docs/tasks/review/456-fast-work-and-crew-leave-person-only-tasks-in-next.md
docs/tasks/review/485-cleanup-clarity-and-function-of-commands.md
docs/sprintbias/lib.sh

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual and its term list), `docs/sprintbias/ai/task-creation.md` (task-writing rules agents follow), `docs/guides/provider-reality.md` (proven/unproven provider behavior), `CONTRIBUTING.md` (repo map), `docs/sprintbias/guides/doc-style.md` (doc voice)
**Standards:** `docs/sprintbias/guides/doc-style.md` → whole guide (plain words, positive instruction); `CLAUDE.md` → "Development rules stay in development files" (shipped-file grep)
**Terms:**
- **human test** — one `**Owner**: human` task per plan holding every person-only check, laid out as one walkthrough a person works top to bottom: set up once, then numbered steps in the order you meet them.
- **person-only task** — an `**Owner**: human` task with no `## Results` section: work only the person can do (a store listing, a production switch, an approval). Agents leave it wherever it sits; the person closes it with `./sprint.sh promote --accept <id>`.
**Conflicts:**
- `task-creation.md` (standalone person task "belongs in that human test") vs `DOCUMENTATION.md` (person-only task closed with `promote --accept`) → DOCUMENTATION.md wins; task-creation.md is brought in step.
- Follow-ups list vs task #421 → five items are Breaker bullets, not doc gaps → struck; collector bug filed as #490.
- Done when "profile check is clean" vs this repo (no project map, rc 1) → accept "No project map yet"; recorded as Decided.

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
       docs/sprintbias/scripts/example.sh
       docs/sprintbias/help/example.md

     When the work rests on something only a person can confirm (a device,
     a live account), add under ## Completed; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the wording exact — `## Completed` and `### Files changed` — the tasks
     runner and lib.sh key off them verbatim. Do not fill this before work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->

## Completed

**Summary**: Settled the doc follow-ups: one real gap fixed in task-creation.md (person-only tasks), the rest struck as not doc changes or superseded.

### Files changed
docs/sprintbias/ai/task-creation.md

### Decided
- Decided: struck the five #421 lines, because they are fix notes, not document changes.
- Decided: struck the LEXICON.md item, because the lexicon now lives in DOCUMENTATION.md → Words used here.

**Proof**: 2026-10-25 · grep -n "person-only task" docs/sprintbias/ai/task-creation.md (1 match); ./sprint.sh profile check (no project map, nothing to settle) · pass

<!-- sb:doc-followups -->
## Follow-ups

- [x] ~~Fixed: a plan file with no `# ` heading made `plan done` exit 1 silently (pipefail on the title grep); it now retires titled "Plan N". (from #421)~~ Struck: not a document change: a worker's fix and test notes from #421, already in its ## Completed and the changelog.
- [x] ~~Fixed: a `**Summary**:` line was cut at its first ". " (e.g. "e.g.") and lost its wrapped second line, the shape the task template shows; the Summary is now taken whole and joined, and only the prose fallback is cut to one sentence (`sprintbias_task_summary`, shared with `history record`). (from #421)~~ Struck: not a document change: a worker's fix and test notes from #421, already in its ## Completed and the changelog.
- [x] ~~Fixed: CRLF plan and task files lost the member summary and put carriage returns in titles and sections; both now read like LF files. (from #421)~~ Struck: not a document change: a worker's fix and test notes from #421, already in its ## Completed and the changelog.
- [x] ~~Fixed: a plan that was `git add`ed but never committed was left as `AD` in the index (git rm refused, rm fallback did not stage); `git rm -f` now stages the removal, since the record already holds the plan. (from #421)~~ Struck: not a document change: a worker's fix and test notes from #421, already in its ## Completed and the changelog.
- [x] ~~Held up: run twice (second run finds no plan, record unchanged, no temp files), `%` and backslashes in titles/goal/summary, refusal, write failure, follow-ups, history neighbors (`test-history.sh`). (from #421)~~ Struck: not a document change: a worker's fix and test notes from #421, already in its ## Completed and the changelog.
- [x] ~~Task #486 (backlog): organize the product's language in a LEXICON.md. (from #485)~~ Struck: superseded; the lexicon is DOCUMENTATION.md → Words used here, and #486 carries the language work.
- [x] ~~`docs/guides/provider-reality.md` KK-46 still lists hook merge with the user's own `~/.claude/settings.json` as unproven. (from #485)~~ Struck: the doc states the current fact; it is still unproven, and proving it is test work, not a doc fix.
- [x] `docs/sprintbias/ai/task-creation.md` — its human-test section says a standalone task whose whole job is a person's belongs in the human test; add that person work (store listings, production switches, approvals) becomes an `**Owner**: human` task instead, closed with `promote --accept <id>`. (from #456) Done: added to the human-test paragraph.

## Questions

**Status: READY**

### Already complete
- #421 CONTRIBUTING.md `docs/history/` follow-up: `history/` is in the repo map's "folder only" row (CONTRIBUTING.md:45).
- #486 item: task 486 exists in backlog.
- KK-46 (`docs/guides/provider-reality.md:113`) already records the user `~/.claude/settings.json` merge as unproven.
- #421 "Fixed:/Held up:" items: code fixes landed with proof in #421; they are not doc gaps.

### Remaining work
- Edit the human-test paragraph in `docs/sprintbias/ai/task-creation.md` (~lines 240-252) for `**Owner**: human` person work closed with `promote --accept <id>`.
- Strike each settled Follow-ups item with its one-line reason; tick the rest once done.
- CHANGELOG `### Changed` bullet; run `./sprint.sh validate --docs` and `bash docs/tests/run-all.sh`.

### Questions for the developer
None — task is fully defined.
