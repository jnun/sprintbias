# Task 668: ./sprint.sh work runs everything to sign-off, and polish fixes what it finds

**Feature**: none
**Created**: 2026-11-25
**Docs**: docs/sprintbias/guides/audit.md, docs/sprintbias/guides/build.md
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-pipeline.sh, docs/tests/test-work-landing.sh, docs/tests/test-promote.sh, docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0

## Problem

Getting work from a plan to sign-off takes many commands and many runs, and
each step that finds a problem files a task instead of fixing it. In plan 45:
the read-only audit filed 3 fix tasks that needed a second `work plan 45`
nobody started, and `promote plan:45`'s suite failure filed 7 identical fix
tasks (one per member whose files it touched), each holding its original. A
person has to drive `plan start`, `work`, `loop`, `polish` and `promote` by
hand and re-run them after every finding. The harness is biased toward
stopping; it should run forward until only the person's part is left.

## Done when (automated)

- [ ] Bare `./sprint.sh work` runs the whole pipeline and stops only for the
  person: resumes doing/, starts every READY plan (gate → next/), works all of
  next/, works again what became workable in the run (new members, unblocked
  tasks; at most 3 rounds), polishes each plan whose members all landed, and
  ends with a sign-off list: what is ready, what needs the person and why, with
  the exact commands (`bash docs/tests/test-work-pipeline.sh`, stub CLI, two
  plans and a no-plan task).
- [ ] Polish fixes by default. Per plan: full suite, then one fixing pass over
  suite failures, audit findings and the breaker, in lanes by the shared-file
  rule, then the suite again. Each fix re-runs the touched tests and is recorded
  as `- Decided: fixed <what>, because …` in the task it belongs to. A seeded
  bug is fixed with no task filed (`bash docs/tests/test-work-pipeline.sh`).
- [ ] A task is filed only for a person's step (access, credentials, hardware,
  a goal call) or a fix that still fails after 2 rounds, whose change is then
  reverted; one task per finding, never one per matching member, never a fix of
  a fix (`bash docs/tests/test-work-pipeline.sh`).
- [ ] `--safe` on `work` and `polish` analyzes and reports, changes no code and
  files tasks as before (`bash docs/tests/test-work-pipeline.sh`).
- [ ] Plan members get no AI audit while the plan runs; they land on proof and
  checks (`bash docs/tests/test-work-landing.sh`).
- [ ] `work N` and `work plan N` run the same pipeline on that scope.
- [ ] Bounded: at most 3 look-again rounds, 2 repair rounds per finding, a
  second CLI crash stops the run, `--hours N` caps wall clock
  (`bash docs/tests/test-work-pipeline.sh`).
- [ ] `promote plan:N` is sign-off only: it moves a plan whose polish is done and
  suite green to done/ and retires it, and runs no suite or breaker itself;
  `--accept` and `--reject` are unchanged (`bash docs/tests/test-promote.sh`).
- [ ] `loop` is removed from every surface (registry, help page, manual, command
  matrix, dispatch, script, tests); the polish sweep's reopen-to-next/, the
  deep-judge's file-to-backlog and the automatic "Write the check for rule"
  tasks are gone (`./sprint.sh validate --commands`).
- [ ] The full suite passes (`bash docs/tests/run-all.sh`).

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ]

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

- Decided: `loop` is removed outright, because `work` now does what it did (the person's call, 2026-11-25).
- Decided: `promote` keeps its name as the person's sign-off command.
- Decided: polish runs the fix at the end, when no worker is live, because concurrency was the only reason plan members got a read-only audit.
- Decided: `promote --reject` and human-test `- fail:` lines still file tasks, because a person asked for that work.
- Decided: this replaces #662 (a fix filed during a plan run joins that run); stage 4 covers it.
- Built directly, not through a `work` run, because a run would take the old path.

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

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

     Then prove it: ./sprint.sh proof <id> "<targeted test command>" runs the
     command and, on a pass, writes the **Proof** line last in ## Completed.
     That line means the task has landed: its tests passed and the tasks
     waiting on it may start.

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

     Keep the headings exact: the runner reads them word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->

## Completed

**Summary**: Bare `./sprint.sh work` now runs everything forward to the person's sign-off (resume, start READY plans, work next/, look again up to 3 rounds, polish, sign-off list), polish fixes what it finds in place and files only person steps or fixes still failing after 2 repair rounds, `promote plan:N` is sign-off only, and `loop`, `plan polish`, the polish sweep/deep-judge, `work --excellence`, the plan-member read-only audit and the automatic "Write the check for rule" tasks are gone.

### Files changed
docs/sprintbias/scripts/pipeline.sh
docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/work-emit.sh
docs/sprintbias/scripts/plan.sh
docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/scripts/create-task.sh
docs/sprintbias/scripts/proof.sh
docs/sprintbias/scripts/check-docs.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/_registry
docs/sprintbias/help/work.md
docs/sprintbias/help/polish.md
docs/sprintbias/help/promote.md
docs/sprintbias/help/plan.md
docs/sprintbias/help/config.md
docs/sprintbias/help/proof.md
docs/sprintbias/guides/crew.md
docs/sprintbias/learning/README.md
docs/sprintbias/learning/polish.py
docs/sprintbias/learning/work.py
docs/sprintbias/learning/team-signoff.py
sprint.sh
setup.sh
DOCUMENTATION.md
GETSTARTED.md
README.md
CHANGELOG.md
docs/guides/command-matrix.md
docs/guides/provider-reality.md
docs/tests/test-work-pipeline.sh
docs/tests/test-promote.sh
docs/tests/lib-promote.sh
docs/tests/test-promote-break.sh
docs/tests/test-polish-routing.sh
docs/tests/test-work-landing.sh
docs/tests/test-work-parallel.sh
docs/tests/lib-work-stub.sh
docs/tests/test-dep-work.sh
docs/tests/test-work-resume.sh
docs/tests/test-person-only.sh
docs/tests/test-edge-cases.sh
docs/tests/test-policy.sh
docs/tests/test-audit-code.sh
docs/tests/test-human-test.sh
docs/tests/test-session-handoff.sh
docs/tests/test-command-matrix-smoke.sh
docs/tests/test-rules-checked.sh
docs/tests/test-manual-lean.sh
docs/tests/test-grok-provider.sh
Deleted: docs/sprintbias/scripts/loop.sh, docs/sprintbias/help/loop.md, docs/sprintbias/learning/loop.py, docs/sprintbias/scripts/polish-judge.sh, docs/sprintbias/scripts/plan-polish.sh, docs/sprintbias/ai/refine.md, docs/sprintbias/ai/audit-excellence.md, docs/tests/test-loop.sh, docs/tests/test-plan-polish.sh, docs/tests/test-audit-excellence.sh, docs/tests/test-tasks-excellence.sh

### Decided
- Decided: the pipeline lives in a new pipeline.sh that `./sprint.sh work` dispatches to, because work.sh and lib.sh sit at their line caps; work.sh stays the queue runner.
- Decided: `count N`, `--dry-run` and emit mode go straight to work.sh (queue only), because a preview or a capped pass is not a run to sign-off, and in emit mode the agent session drives each prompt itself.
- Decided: `--no-break` skips the polish pass too (polish breaks and audits), so `work <id> --no-break` behaves as before: the task lands in review/ with its Proof line and no AI step follows (the dual-provider smoke depends on it).
- Decided: `--safe` on work only reaches the polish stage, because workers building tasks is the work itself; polish --safe changes no code and files one task per finding.
- Decided: `--hours N` is checked between stages and rounds, never mid-task, as loop did, because killing a task mid-flight strands a half-edited tree.
- Decided: "a second CLI crash stops the run" counts crash events across all rounds of one run; a task that stops short twice is held in doing/ and listed for the person.
- Decided: the polish pass, the suite helpers and the stamp live in polish-lib.sh, sourced by polish.sh, promote.sh and pipeline.sh; promote's old plan suite and break pass are deleted.
- Decided: a lane gets the suite failure when the failing lines name one of its tasks' files, else the first lane, so one failure is fixed once, never per member.
- Decided: the shell records each fix as "- Decided: fixed <what>, because <why>" from the lane's report after re-running the fix's test, because shell checks beat trusting the agent to write it.
- Decided: reverting a fix that still fails after 2 repair rounds restores the files the finding names (else its task's files) from a snapshot taken before the lanes ran (git stash create for tracked files, copies for untracked ones; a file new since then is removed).
- Decided: one task per finding: a suite failure the owning lane already filed, or filed by an earlier scope in the same polish run, is never filed again.
- Decided: a person's step is filed as one task with **Owner**: human, so agents leave it to the person and the sign-off list names it.
- Decided: polish stamps docs/tmp/polish-plan-N.pass with the code fingerprint (work-item folders and DOC_STATE.md left out); promote plan:N signs off only on a matching stamp and runs no suite or breaker; --fresh is gone with the suite it re-ran.
- Decided: bare polish covers each plan that reads review and is not polished on this code, plus the landed tasks in no plan with no **Polished**: line; each polished task gets a **Polished**: line and each plan a ## Polish section.
- Decided: in emit mode polish prints each lane's prompt and records the reports on the next `polish` run; there are no repair rounds or reverts there, so open findings are filed.
- Decided: the polish sweep, the excellence deep-judge (polish <id>, plan polish, work --excellence) and the plan-member read-only audit are deleted rather than turned into fixers, because the polish pass already audits, breaks and fixes; `polish <id>` now runs the pass on one task and `polish --code` keeps the fixer/verifier loop.
- Decided: the automatic "Write the check for rule" filing (breaker instruction, open-rule lookup, newtask de-dupe) is deleted with sb_rule_same, its only user.
- Decided: sprintbias_flaky_bug takes the failing output as its third argument and writes "(output not kept)" when there is none, because a caller reading the global SB_FAIL_TAIL after another rerun had reset it filed bug 11 with no output; the promote path that filed that bug is gone, and proof and polish pass the tail directly.
- Decided: inside the pipeline work.sh keeps its result line but not its own checklist and Next line, because the sign-off list says what is the person's.
- Decided: the `excellence` and `polish` model roles stay listed (unused) because removing them touches config, setup.sh and the provider tests; see Doc follow-ups.

### Doc follow-ups
- `docs/sprintbias/scripts/model.sh`, `docs/sprintbias/config`, `setup.sh` — the `excellence` and `polish` model roles are no longer read; a follow-up can retire them with their config keys.

**Proof**: 2026-11-27 · bash docs/tests/test-work-pipeline.sh · pass
