# Task 759: crew narrows to members with different powers

**Feature**: none
**Created**: 2026-12-02
**Plan**: 52
**From plan**: none
**Depends on**: 738
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0

## Problem

`work` now runs a plan's tasks in parallel with no setup. Crew was built for that job, and it still repeats it. Every agent that loads crew pays for about 1,000 lines of `crew.sh`, a long help page and a guide. Two ways to run a plan also confuse people and agents. Crew should cover only what `work` cannot: members with different powers (production access, a provider CLI, credentials) and sessions a person steers by hand.

## Done when (automated)

- [ ] `help/crew.md`, `guides/crew.md` and `DOCUMENTATION.md` say crew is for members with different powers or sessions a person steers. They send a plan of clear tasks to `work`. `bash docs/tests/test-docs.sh`
- [ ] Crew code and text that repeat `work`'s parallel scheduling are deleted. `## Completed` records the `crew.sh` line count before and after. `bash docs/tests/test-crew.sh`
- [ ] The commands that stay keep working: `crew`, `crew setup`, `crew add`, `crew <name> [id|plan:N]`, `crew up`. `bash docs/tests/test-commands.sh`
- [ ] `CHANGELOG.md` has a Changed bullet. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Consequence: crew is for members with different powers or sessions a person steers, was "several kinds of work at once" and "a big problem held in one plan", because `work` now runs a plan's tasks in parallel safely with no setup.
- Decided: narrow crew, not retire it, because `work` cannot split work by powers, such as one member holding production access.
- Decided: the lead role stays as the session that routes tasks to members with powers, and it drops the wave layout, because routing by powers is the job only crew does.
- Decided: this repo's own `docs/crew/` member files stay as they are, because they are our work, not the product.

## References

docs/sprintbias/scripts/crew.sh
docs/sprintbias/help/crew.md
docs/sprintbias/guides/crew.md
DOCUMENTATION.md

<!-- sb:hint  Related docs or files, one path per line. -->

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

<!-- sb:hint
AI: task-writing guidance is in docs/sprintbias/ai/task-creation.md
-->
