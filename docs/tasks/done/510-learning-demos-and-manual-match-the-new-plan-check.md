# Task 510: Plan state reads in folder words everywhere

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: 38
**From plan**: none
**Depends on**: 507
**Dependents**: 508
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-no-stale-refs.sh docs/tests/test-learning-demos.sh docs/tests/test-plan-lifecycle.sh
**Refined**: 0
**Reworked**: 0

## Problem

After task 507, plans read in the folder words (backlog, next, doing, blocked, review, done), but about thirty places in the manual, help, guides, demos, comments and changelog still teach the old plan-state words STARTED, LANDED, SIGNED OFF and "not started". A reader meeting both vocabularies has to translate, and the demos stop matching the real output. Plan state should read in folder words everywhere.

## Done when (automated)

- [x] STARTED, LANDED, SIGNED OFF and "not started" no longer appear as plan-state words in: `DOCUMENTATION.md` (glossary ~42-45, ~301-302, ~318, ~391), `docs/sprintbias/help/plan.md`, `help/status.md`, `help/promote.md` (~142, ~174) and `scripts/promote.sh`'s matching prints (~7, ~28, ~360, ~472-502, ~602), `help/crew.md` (~93), `help/chat.md` (~115), `help/newplan.md` (~28), `help/_registry` (plan ~30, promote ~38), `docs/sprintbias/guides/crew.md` (~126, ~156), `docs/sprintbias/ai/crew-setup.md` (~78), `scripts/crew.sh` (~242, ~382), `scripts/chat-folder.sh` (~277), `docs/guides/command-matrix.md`, the learning demos (`work.py`, `team-signoff.py`, `crew.py`, `status.py`), the human-test body in `lib.sh` (~3514), and the comments, case labels and count variables in `scripts/plan-check.sh` and `lib.sh` (`sprintbias_plan_state`). A grep assertion in `bash docs/tests/test-no-stale-refs.sh` runs case-sensitive, whole-word `STARTED|LANDED|SIGNED OFF` over the shipped surface (`docs/sprintbias/` scripts, help, guides, ai and learning `.py`, `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md`, the `.TEMPLATE-*` files) plus `docs/guides/command-matrix.md`, and a `not started` check over the listed files; it allows only the latch forms (`**Status:** STARTED`, the `DRAFT | READY | STARTED` / `DRAFT/READY/STARTED` record list, "latches STARTED", and a quoted `"STARTED"` compared against the latch), and the task-level words "landed", "signed off" and "not started" for a task or folder (`backlog/` = planned, not started; work.sh's launch-cap lines).
- [x] The **Status:** DRAFT / READY / STARTED latch is described only as plan start's record, never as a state vocabulary. Same grep assertion.
- [x] `DOCUMENTATION.md` gains one sentence separating a plan that reads blocked (needs repair) from a task in `blocked/` (cannot start yet); the `blocked/` folder row (~162, "spent its budget cap") and the plan pipeline's blocked-member lines (~265-267) agree with the person's P3 words (budget stop = doing, paused: the task sits in `blocked/` stamped budget while its plan reads `doing (… paused)`). Assertion in `bash docs/tests/test-no-stale-refs.sh`.
- [x] Parity guard: a real `status` and `plan check` run on the seeded board (`docs/tests/fixtures/plan-board/seed.sh`) and the demos share the plan words and line shapes, compared after stripping ANSI and `\r`. New assertion in `bash docs/tests/test-learning-demos.sh`.
- [x] `CHANGELOG.md`: the unshipped `## Unreleased` → `### Changed` bare-plan-check bullet is rewritten in place to the folder words; no counter-entry.
- [x] `clean.golden` is byte-identical, or updated with a one-line reason where a comment-only rename changes nothing visible (it should not). `bash docs/tests/test-plan-lifecycle.sh`.
- [x] `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass; `grep -nE 'ship\.sh|src/|CONTRIBUTING|this repo'` over every shipped file changed finds nothing; `bash docs/tests/run-all.sh` passes.

## Notes

- Decided (person, 2026-11-10): state words reuse the lifecycle folder words, no new vocabulary (P3).
- Decided: keep the task-level word "landed" (review/ with proof): it names a task event, not a plan state, and dependents read it.
- Decided: keep the **Status:** latch (six readers); stop presenting it as a state.
- Decided: one task, core lane: the promote.sh, lib.sh and plan-check.sh lines need core, and core's May touch now covers the help pages, manual sections and demo lines named here; demos reviews the wording against `docs/sprintbias/guides/doc-style.md` when the checker passes it.
- Decided: the grep covers the whole shipped surface, not only the listed files, because a pass of the shipped tree found more hits than the list named (crew.sh ~242/~382, chat-folder.sh ~277, `_registry` ~30/~38, lib.sh's human-test body ~3514). A per-file list would miss the next one.
- Decided: the old words are matched case-sensitive and whole-word, because lowercase "landed" / "signed off" are glossary task words and `GETSTARTED.md` and names like `LANDED_STAGES` must not trip it.
- Decided: rename the shell count variables (`LANDED`, `SIGNED`) in plan-check.sh and the Python `LANDED` tuple in edges.sh (e.g. `n_landed`, `LANDED_STAGES`) rather than allow-list them, because a whitelisted variable name blinds the grep to a real word on the same line.
- Decided: latch prints keep the latch word but say it is the record (plan-start.sh "Plan already STARTED" may stay as is, since the latch is what it reports), because the latch has six readers (plan 38 Decided).
- Decided: where 507 already moved a line (status_plans in sprint.sh ~581, crew.sh ~219, help/status.md, help/plan.md, the CHANGELOG bullet), this task checks it and changes nothing. The rule is that the line reads in folder words when this task lands, whoever wrote it.
- Decided: a task in `blocked/` stamped `budget` makes its plan read `doing (… paused)` and not `blocked`, because P3 says "Budget stop = doing (paused)" and that rule is narrower than "task in blocked/". The manual sentence says so. 507 builds the word; this task makes the prose match.
- Decided: `docs/guides/field-trial.md` ~62 (a dev guide, "Plan 67 … is LANDED") moves to the folder word too, as an optional same-pass edit; it ships nowhere, so the grep does not police it.
- Decided: the stale-word assertion matches whole words, case-sensitive (`\bSTARTED\b`, `\bLANDED\b`, `SIGNED OFF`, `not started`), so `GETSTARTED.md` and the task-level "landed" pass; the allowlist is the latch line (`**Status:** STARTED`, `DRAFT → READY → STARTED` as plan start's record), the latch value in code comparisons (`"$STATUS" != "STARTED"`), and the `backlog/` folder row "planned, not started" (a task folder, not a plan state), because those are records, not state words.
- Decided: shell count variables in plan-check.sh named after old states (`LANDED`, `SIGNED`) are renamed to folder words (e.g. `REVIEW`, `DONE`), because a grep with an identifier exception is harder to keep honest than a rename.
- Decided: a budget-stamped member in `blocked/` leaves its plan reading `doing (… paused)` (task 507 builds this); the manual's new sentence says so, because the person's P3 words name budget stop = doing (paused) while the task folder row stays true for the task.
- Decided: line numbers in Done when are hints (the manual has shifted ~10 lines since writing); the implementer matches by content.
- **Touching:** DOCUMENTATION.md, docs/sprintbias/scripts/chat-plan.sh, docs/sprintbias/scripts/plan-start.sh, docs/tests/fixtures/plan-board/seed.sh, docs/tests/fixtures/plan-board/clean.golden, docs/tests/test-plan-lifecycle.sh, docs/tests/test-status-feedback.sh, docs/tests/test-promote.sh, docs/tests/test-crew.sh, docs/tests/test-chat-folder.sh, docs/guides/field-trial.md, docs/sprintbias/help/plan.md, docs/sprintbias/help/status.md, docs/sprintbias/help/promote.md, docs/sprintbias/help/crew.md, docs/sprintbias/help/chat.md, docs/sprintbias/help/newplan.md, docs/sprintbias/help/_registry, docs/sprintbias/guides/crew.md, docs/sprintbias/ai/crew-setup.md, docs/guides/command-matrix.md, docs/sprintbias/scripts/promote.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/scripts/edges.sh, docs/sprintbias/lib.sh, docs/sprintbias/learning/work.py, docs/sprintbias/learning/team-signoff.py, docs/sprintbias/learning/crew.py, docs/sprintbias/learning/status.py, docs/tests/test-no-stale-refs.sh, docs/tests/test-learning-demos.sh, CHANGELOG.md

## References

docs/sprintbias/guides/doc-style.md
docs/tests/test-learning-demos.sh (work.py checklist parity pattern)
docs/plans/38-plan-check-and-status-one-story-fast-robust.md (## Decided: P3 words, latch kept, golden owned by 507)
docs/tasks/next/507-status-and-plan-check-share-one-plan-summary-line.md (builds the words, `plan-board/seed.sh` and `clean.golden`)
docs/sprintbias/scripts/work.sh ~1871-1970 (budget stop routes to blocked/ stamped budget)

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual and glossary: "landed", "Signed off", "plan states"), `docs/sprintbias/help/_registry` (command catalog; `validate --commands` keeps the four surfaces in step), `docs/guides/command-matrix.md` (maintainer command matrix), `docs/plans/38-plan-check-and-status-one-story-fast-robust.md` (the person's P3 state words), `docs/sprintbias/lib.sh` `sprintbias_plan_state` / `sprintbias_plan_summary` (the computed plan state, one source both views call), `CHANGELOG.md` (user-facing log)
**Standards:** `docs/sprintbias/guides/doc-style.md` → Terminal Cards (Status words in capitals apply to card stamps; plan words print lowercase as folder names, per 507's Decided) and Voice; `CLAUDE.md` → Guiding principles 3 (common language) and "Development rules stay in development files" (the shipped-file grep); `CONTRIBUTING.md` → Making a change step 3 (keep the surfaces in step) and step 4 (CHANGELOG)
**Terms:**
- **landed** — in `review/` with a `**Proof**:` line (its targeted tests passed); its dependents may start. **Signed off**: in `done/`.
- **plan states** — the plan file's `**Status:**` field is plan start's record, DRAFT → READY → STARTED (set once, never back). `status` and `plan check` compute the live state from the members' folders: not started → STARTED → LANDED (every member landed) → SIGNED OFF. Trust the computed state.
**Conflicts:**
- Glossary "plan states" (the old words) vs P3 → this task rewrites the entry: the latch stays as plan start's record, and the computed state reads in the folder words (backlog, next, doing, blocked, review, done).
- Manual `blocked/` row ("spent its budget cap") vs P3 "budget stop = doing (paused)" → both hold at different levels: the task sits in `blocked/` and its plan reads `doing (… paused)`. The new sentence says so (Decided above).
- Task text line numbers (~152, ~291, ~308, ~344, ~381) vs the current manual → the lines moved; Done when now names the current ones (~162, ~265-267, ~301-302, ~318, ~391).
- Task file list vs the shipped tree → the tree has more hits; the grep covers the shipped surface (Decided above).
- `docs/tests/fixtures/plan-board/seed.sh` and `clean.golden` do not exist yet → 507 builds both; **Depends on**: 507 already sequences it.
- Glossary has no "paused" term → reading: a `doing` plan whose open members no live session or run holds (507's note). Doc follow-up: add it to the rewritten "plan states" entry here, since this task owns that entry.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- Every listed file still carries the old words (grep over the shipped tree: DOCUMENTATION.md 43-45, 301-302, 318, 391; help/plan.md 66-188; help/status.md 17; help/promote.md 142, 174; promote.sh 7, 28, 360, 472-602; plan-check.sh 17-491; lib.sh 133, 3059, 3153-3173, 3514; all four demos), plus files not on the original list (crew.sh 219/242/382, chat-folder.sh 277, _registry 30/38, sprint.sh 581-582).
- `docs/tests/test-no-stale-refs.sh` has no plan-state assertion; `test-learning-demos.sh` has only the work.py checklist parity, no status / plan check parity.
- `docs/tests/fixtures/plan-board/` and `clean.golden` are missing (507 builds them).
- The CHANGELOG `## Unreleased` → `### Changed` bare-plan-check bullet still says `done`, `in review`, `incomplete`, `defined`, `draft`.

### Remaining work
- Rewrite each listed line in the folder words. Keep the latch only as plan start's record, and keep the task-level "landed" / "signed off".
- Rename the plan-check.sh count variables, lib.sh's state case labels and edges.sh's `LANDED` tuple.
- Add the manual's plan-blocked vs task-`blocked/` sentence and make the budget-stop lines agree.
- Add the grep assertion to `test-no-stale-refs.sh` and the status / plan check / demos parity assertion to `test-learning-demos.sh` (on the 507 seed, ANSI and `\r` stripped).
- Rewrite the CHANGELOG bullet in place, keep `clean.golden` byte-identical, and pass `validate --commands`, `validate --docs`, the shipped-file grep and `run-all.sh`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Plan state now reads in the folder words (backlog, next, doing, blocked, review, done) everywhere — `plan check <id>`'s Plan state line, promote's plan prints, the manual, help, guides, crew prompts and the four demos — with the `**Status:**` line described only as plan start's record, a budget stop reading `doing (… paused)` instead of blocked, a shipped-surface grep against the old words and a status / plan check / demo parity guard.

Tests run: `bash docs/tests/test-no-stale-refs.sh` (22 pass), `bash docs/tests/test-learning-demos.sh` (122 pass), `bash docs/tests/test-plan-lifecycle.sh`, `bash docs/tests/test-status-feedback.sh` (50 pass), `bash docs/tests/test-promote.sh` (189 pass), `bash docs/tests/test-crew.sh` (367 pass), `bash docs/tests/test-chat-folder.sh` (132 pass), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh` (53 of 53 scripts green).

### Decided
- Decided: `sprintbias_plan_state` returns the coarse folder words `done | review | open | backlog | empty` (`open` is split into next / doing / blocked by `sprintbias_plan_summary`), because callers that gate on it (promote, the report's Result) only need those four, and the summary stays the one place the fine word is computed.
- Decided: `plan check <id>`'s `Plan state:` line prints the summary's word and note (`doing (1 of 2 open, paused)`, `blocked (#100 run failed)`, `backlog (draft)`), through a new `SPRINTBIAS_PLAN_NOTE` global, because the drill-down must read the same as the bare line; this is the visible change that rewrote `clean.golden`.
- Decided: clean.golden was rewritten, not kept byte-identical: the report's 15 `Plan state:` lines now carry the folder word (507's doc follow-up named this), and plan 5's budget-stop member moved to `blocked/` (below).
- Decided: promote prints "Plan N reads review." / "Plan N reads done:" / "Plan N reads doing, not review." (the summary's word), because "reads" is the verb status and plan check already use for a computed state.
- Decided: renamed plan-check.sh's `LANDED`/`SIGNED` counts to `N_REVIEW`/`N_DONE` and edges.sh's tuple to `LANDED_STAGES`, and dropped plan-check.sh's now-unused `plan_status` helper and `STATUS` variable.
- Decided: the latch prints and comments in plan-start.sh, chat-folder.sh and chat-plan.sh were reworded to the allowed latch forms (`**Status:** STARTED`, "latches STARTED", "STARTED latch") rather than allow-listing whole files, so the grep stays a word check.
- Decided: the parity guard compares shapes (the summary line re-formatted with lib.sh's `printf 'plan %-4s %-8s %s'`, the report's `Plan state:` regex, promote's "Plan N reads <word>") rather than whole lines, because the demos tell a different story on different ids; the seeded board must print each shape for the check to pass. team-signoff.py's two-space replay margin is allowed.
- Decided: a budget stop's report line is `paused: budget stop: <reason>` with `./sprint.sh chat <id>`, because `work <id>` on a `blocked/` task only points at chat.

### Edges found
- budget stop read blocked: 507's `sprintbias_plan_causes` listed a `blocked/` task stamped `budget` as a blocked cause, so plan 38's P3 rule (budget stop = doing, paused) did not hold; the seed hid it by placing the budget member in `doing/`, where work.sh never puts it. Fixed in lib.sh (`_sprintbias_budget_stop`: not a cause, counts as moved) and plan-check.sh (a Why line for it); the seed now puts #51 in `blocked/`. A budget stop with an open question still reads blocked. Tests in test-plan-lifecycle.sh.
- coarse word leaked: `sprintbias_currency_block` (the judge/fixer CURRENCY prompt) printed `sprintbias_plan_state`'s internal coarse word, so a plan with work open read `Plan: 38 (open)`, not a folder word. Fixed in lib.sh: it prints the summary's word (`reads doing`, `reads blocked`). Test in test-plan-lifecycle.sh.
- grep blind spot: the stale-word assertion skipped `docs/sprintbias/cli/`, `shell/` and `config`, all shipped. Widened in test-no-stale-refs.sh (no hits today).
- plan-level "lands": help/plan.md's Next line said `promote plan:N` "once it lands", `plan done N` "once it is signed off" of the plan; now "once it reads review" / "once it reads done".
- status's task-level Blocked list still names a budget-stopped task with `chat <id>` under "needs an answer before it can start"; true at task level (the person decides cap or split), so left as is.

### Doc follow-ups
- `docs/plans/38-plan-check-and-status-one-story-fast-robust.md` — its Decided says 507 built the budget-stop-reads-paused rule; 510 built it (lib.sh `_sprintbias_budget_stop`).

### Files changed
DOCUMENTATION.md
CHANGELOG.md
docs/sprintbias/lib.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/scripts/chat-plan.sh
docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/scripts/edges.sh
docs/sprintbias/help/plan.md
docs/sprintbias/help/promote.md
docs/sprintbias/help/crew.md
docs/sprintbias/help/chat.md
docs/sprintbias/help/_registry
docs/sprintbias/guides/crew.md
docs/sprintbias/ai/crew-setup.md
docs/sprintbias/learning/work.py
docs/sprintbias/learning/team-signoff.py
docs/sprintbias/learning/crew.py
docs/sprintbias/learning/status.py
docs/guides/command-matrix.md
docs/guides/field-trial.md
docs/tests/fixtures/plan-board/seed.sh
docs/tests/fixtures/plan-board/clean.golden
docs/tests/test-no-stale-refs.sh
docs/tests/test-learning-demos.sh
docs/tests/test-plan-lifecycle.sh
docs/tests/test-status-feedback.sh
docs/tests/test-promote.sh
docs/tests/test-crew.sh
docs/tests/test-chat-folder.sh

**Breaker**: 14 cases tried · 3 fixed · 0 filed · $1.05

**Proof**: 2026-11-10 · bash docs/tests/test-no-stale-refs.sh · bash docs/tests/test-learning-demos.sh · bash docs/tests/test-plan-lifecycle.sh · bash docs/tests/run-all.sh · pass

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

       **Proof**: 2026-11-10 · <targeted test commands> · pass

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

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->

