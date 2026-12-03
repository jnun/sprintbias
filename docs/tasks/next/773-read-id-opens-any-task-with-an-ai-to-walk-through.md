# Task 773: read <id> opens any task with an AI to walk through it and answer questions

**Feature**: none
**Created**: 2026-12-02
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-read.sh, docs/tests/test-commands.sh
**Refined**: 0
**Reworked**: 0

## Problem

A person who wants to understand a task (what it does, why, where it stands, what was decided, what is left) has no single way to ask. `status <id>` prints facts with no AI. `chat <id>` finds only tasks in backlog/, next/ and doing/, and it always runs its define-and-stress-test routine, which steers the AI toward changing the task. Nothing lets a person open a task in review/ or done/ with an AI, or simply ask about one. `./sprint.sh read 758` should find the task wherever it is and open an AI session that walks the person through it, answers their questions, and edits the task only when they ask.

## Done when (automated)

- [ ] `./sprint.sh read <id>` finds the task in any lifecycle folder (`SPRINTBIAS_STAGES`: backlog, next, doing, review, done) and opens one AI session on it. `bash docs/tests/test-read.sh`
- [ ] The session opens with a short walkthrough: where the task is and what it waits on (the facts `status <id>` gives), what it does and why, the calls already made (Decided and Consequence lines), what is proven and what is left, and the next command. Then it answers questions. `bash docs/tests/test-read.sh` (the prompt carries each part)
- [ ] The session edits only that task file, and only when the person asks; it never moves the file. `bash docs/tests/test-read.sh` (the prompt's tool and edit scope)
- [ ] `007` and `#7` read as 7, as `status <id>` takes them; an unknown id prints one line naming the folders searched and exits non-zero; a non-numeric argument prints the usage. `bash docs/tests/test-read.sh`
- [ ] Inside an AI session, `read <id>` prints the prompt for that session to carry out, as `chat` does. `bash docs/tests/test-read.sh`
- [ ] `chat <id>` on a task in review/ or done/ says where it is and names `./sprint.sh read <id>`, instead of "No task found". `bash docs/tests/test-chat.sh`
- [ ] `read` appears in `help/_registry` (look family), `help/read.md`, `DOCUMENTATION.md` and `docs/guides/command-matrix.md`; `CHANGELOG.md` has an Added bullet. `bash docs/tests/test-commands.sh`

## Signoff (human)

- [ ] Run `./sprint.sh read <id>` on a task in done/ and one in backlog/: the walkthrough tells you what you need without opening the file, and a follow-up question gets a straight answer.

## Notes

- Consequence: a new command, `read <id>`, opens any task with an AI to walk through it and answer questions, was none (`chat <id>` for tasks still being defined, `status <id>` for facts), because understanding a task and defining it are different jobs and the word "read" says which one this is.
- Decided: a new command rather than a mode of `chat`, because chat's routine is built to change the task; a reader that only edits on request needs its own short prompt, which also costs less context.
- Decided: tasks only for now; `read plan:N` and bugs can come later if people reach for them.
- Decided: edits on request are allowed in any folder, done/ included, limited to the task file, because the person asked; moves stay with `ship`, `work` and the other commands that own them.
- Decided: the same model tier as `chat`, so one setting covers both conversations.
- Decided: the shell runs `status-task.sh <id>` and puts its output in the prompt, so the walkthrough's where-it-stands facts come from the shell, not the AI re-deriving them.
- Filed 2026-12-02 at the person's request.

## References

docs/sprintbias/scripts/chat.sh
docs/sprintbias/lib.sh (sprintbias_find_task, SPRINTBIAS_STAGES)
docs/sprintbias/help/_registry
docs/guides/command-matrix.md

## Grounding

**Touching:** docs/sprintbias/scripts/read.sh, docs/sprintbias/help/read.md, docs/sprintbias/help/_registry, docs/sprintbias/scripts/chat.sh, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/test-read.sh, docs/tests/test-chat.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, sprint.sh, docs/sprintbias/scripts/status-task.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog: the new `read` row), `docs/guides/command-matrix.md` (surfaces cross-checked for a new command), `DOCUMENTATION.md` (manual: the command list), `CONTRIBUTING.md` (a new file under `docs/sprintbias/scripts/` ships via release.sh), `docs/guides/running-tests.md` (unit-script contract for test-read.sh)
**Standards:** `CONTRIBUTING.md` → ## Making a change, step 3 (a new command updates registry, help page, manual and matrix together); `CLAUDE.md` → ## Guiding principles (3. Name in common language; 4. Instruct positively) for the command word and the session prompt; `docs/sprintbias/guides/test.md` → ## Edge cases (each folder, unknown id, non-numeric argument, emit mode)
**Terms:**
- None.
**Conflicts:**
- `docs/guides/command-matrix.md` → ## Five act families puts conversation under `chat`; `read` is a look-family conversation → add `read` to the look family in the matrix and say in one line that it reads, and chat shapes.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/help/_registry` has no `read` row; `status <id>` (look family) prints facts with no AI.
- `sprintbias_find_task` (`docs/sprintbias/lib.sh:1779`) searches backlog/next/doing by default and takes a folder list; `SPRINTBIAS_STAGES` (`lib.sh:1799`) lists the five lifecycle folders, not blocked/.
- `chat.sh:170` prints "No task found … in backlog/, next/, or doing/" for a task in review/ or done/.

### Remaining work
- A `read` command (script, registry row, help page) that finds the task in any folder and opens or emits a short walkthrough-then-answer session scoped to editing that one file on request.
- `chat <id>` points to `read <id>` for a task in review/ or done/.
- Manual, command matrix and CHANGELOG in step; test-read.sh and a test-chat.sh case.

### Questions for the developer
None — task is fully defined.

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
