# Task 480: start ends with features and one smallest-win plan, ready to build

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: 477, 479, 481
**Dependents**: 482
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/ai/start.md, docs/sprintbias/scripts/start.sh, docs/tests/test-start.sh


## Problem

An outline is not a deliverable. The newcomer needs the session to finish with
the concept split into features, plus one small plan whose tasks are ready to
build and produce something they can see or use, fast. They also need a plain
summary of what they will get and an offer to build it now.

## Done when (automated)

- [ ] `ai/start.md`'s plan step creates one feature per big piece of the outline
  with `./sprint.sh newfeature "<name>"`, fills it from the outline in the
  owner-language template (task 481), and links it back to the idea file.
  When `newfeature` says the name is taken, the AI links the existing feature
  if it is the same piece, or picks a distinct name (`bash
  docs/tests/test-start.sh` greps the protocol).
- [ ] It names the smallest win: the least work that gives the person something
  to see or use. It files those tasks with `./sprint.sh newtask "<desc>"
  <feature>`, writes each with a tested Done when and leaves READY to the gate,
  and groups them with `./sprint.sh newplan "<name>" <ids>`. Everything else becomes backlog tasks
  under the features, outside the plan (`test-start.sh`).
- [ ] The protocol caps the first plan at three tasks and tells the AI to cut
  until the win fits, recording what it cut as `Decided:` in the plan
  (`test-start.sh`).
- [ ] In a project with no code and no `docs/project.md`, the protocol
  has the AI pick a simple stack for the win and record it as `Decided: X,
  because Y` in plain words in the plan's `## Decided`. It never asks the person
  to choose a framework (`test-start.sh`).
- [ ] The session ends with a short plain summary: what you'll get, in what
  order, and what you'll be asked to check (the plan's Signoff)
  (`test-start.sh` greps the protocol for the three parts).
- [ ] In a terminal, after the AI session exits, `start.sh` finds the plan the
  session created (new file in `docs/plans/` versus before) and asks
  `Build it now? [Y/n]`. Yes runs `./sprint.sh work plan <id>`, which starts
  the plan itself; no, or no new plan, prints the one `Next:` command
  (`test-start.sh`, stub CLI writes a plan, the test answers y and n and checks
  the command run). More than one new plan offers the highest-numbered one;
  with no TTY the question is skipped and the `Next:` line printed, so a
  scripted run never hangs (`test-start.sh`, stdin closed).
- [ ] In a chat (emit mode), `ai/start.md` has the agent ask the same question
  and, on yes, run `work plan <id>` itself, follow the gate prompt it prints,
  and run the `work plan <id>` it names again (`test-start.sh` greps the
  protocol for both runs).

## Signoff (human)

- [ ] After a session, the first plan is small enough that you'd expect to see
  something the same day, and the summary makes sense without knowing
  SprintBias.

## Notes

- Decided: "smallest win" means visible to the owner (a page, a working form, a
  script that does the one thing), not an internal step such as "set up the
  database".
- Decided: yes runs only `work plan <id>`, because `work.sh:612-624` starts a
  plan whose members sit in backlog/ through the same gate, dependency check and
  human test; `plan start` first is a redundant step.
- Decided: the protocol leaves READY to the gate, because READY is the gate's
  stamp (DOCUMENTATION, Words used here) and `work plan` runs the gate.
- Starting work from a chat session follows the existing rule: `chat plan` in
  fast mode may run `plan start` and `work`. Match that contract and keep commit,
  push and `done/` with the person.
- The plan's Signoff (human) collects what only the owner can judge, per the
  human-test-per-plan rule.
- Consequence: the person's yes to "Build it now?" starts the build, was none
  (sessions ended at "run plan start"), and it is the opt-in to build, in steady
  and fast mode alike, which narrows the fast-mode-only note above for `start`,
  because a newcomer does not know fast mode exists and the ask is explicit in
  the conversation. Commit, push and `done/` stay with the person.
- Decided: the terminal "Build it now?" lives in `start.sh` after the AI
  session ends, found by diffing `docs/plans/` before and after, because that is
  deterministic, stub-testable and never nests `work` inside the conversation.
  In a chat the agent asks the same question and runs `work plan <id>` on yes;
  it is the person's explicit opt-in, not a person-owned action under
  DOCUMENTATION rule 5.
- Decided: the first plan is capped at three tasks, because a hard number is
  checkable and three is enough for one visible page or form.
- Decided: in a chat, "yes" is two `work plan <id>` runs with the gate
  between, because in emit mode `work.sh:622-628` starts the plan, prints the
  gate prompt and exits with "Run the gate above, then re-run"; the protocol
  names that second run so the agent does not stop at the gate.

- Decided: a taken feature name links the existing feature when it is the
  same piece, else gets a distinct name, because `create-feature.sh:26-28`
  exits 1 on a collision and a re-run of `start` meets its own features.
- Decided: the protocol has the AI add a `## Decided` section to the new plan
  when it records the stack or a cut, and the plan template stays unchanged,
  because existing plans already carry the section (plan 36) and
  `ai/plan-why.md` reads it.

## References

docs/sprintbias/scripts/chat-plan.sh
docs/sprintbias/ai/feature-creation.md
docs/features/.TEMPLATE-feature.md
docs/plans/.TEMPLATE-plan.md
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/create-feature.sh
docs/sprintbias/scripts/create-task.sh
docs/sprintbias/scripts/create-plan.sh

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual: Words used here, rules for AI agents, Plans), `docs/sprintbias/help/_registry` (command catalog: `newfeature`, `newtask`, `newplan`, `work plan`), `docs/guides/running-tests.md` (test ladder and unit-script contract for `test-start.sh`), `CLAUDE.md` (## Human-owned actions: commit, push and `done/` stay with the person).
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain words for the protocol and the closing summary; `docs/sprintbias/ai/feature-creation.md` and `docs/features/.TEMPLATE-feature.md` → how a feature is filled (owner-language form from task 481); `docs/plans/.TEMPLATE-plan.md` → plan shape (Goal, Member tasks, Signoff (human)); `docs/sprintbias/scripts/chat-plan.sh` → the closest example of a session that ends by offering `plan start`/`work`, matched for the build offer.
**Terms:**
- **the gate** — the AI check a task passes to enter `next/`; it grounds the task, decides open calls, and stamps it READY, BLOCKED or COMPLETE.
- **human test** — one `**Owner**: human` task per plan holding every person-only check, laid out as one walkthrough: set up once, then numbered steps in order.
- **emit** — sprint.sh hands its prompt to the agent already running it.
- **sprint** — the tasks in `next/`, ready to build now.
**Conflicts:**
- `docs/plans/.TEMPLATE-plan.md` has no `## Decided` section, while Done when puts the stack and cut calls in "the plan's `## Decided`" → the protocol has the AI add `## Decided` to the plan when it records a call (plan 36 does this, and `ai/plan-why.md:22` reads it); the template stays as it is.
- "smallest win" is not in the glossary (Words used here) → the reading in ## Notes holds (visible to the owner: a page, a working form, a script that does the one thing); suggest adding it to the lexicon with task 486.
- `docs/sprintbias/ai/start.md`, `docs/sprintbias/scripts/start.sh` and `docs/tests/test-start.sh` do not exist yet → task 477 creates them (listed in **Depends on**); this task adds the plan step, the build offer and its assertions to them.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/ai/start.md`, `docs/sprintbias/scripts/start.sh` and `docs/tests/test-start.sh` are absent; task 477 (in next/) creates them.
- The pieces the protocol calls already work: `create-feature.sh:26-31` exits 1 with a WARNING on a taken name; `create-task.sh` takes an optional feature name as its second argument; `newplan "<name>" [task-id ...]` groups ids (`sprint.sh:319-321`).
- `work.sh:612-631` starts a plan whose members sit in backlog/ through `plan-start.sh`, and in emit mode prints "Run the gate above, then re-run: ./sprint.sh work plan N" and exits 0, matching the two-run chat flow in ## Notes.

### Remaining work
- `ai/start.md` plan step: one `newfeature` per big piece, filled in the owner-language form and linked to the idea file, with the taken-name rule.
- Smallest win: up to three tasks filed with `newtask "<desc>" <feature>`, each with a tested Done when, READY left to the gate, grouped by `newplan`; the rest as backlog tasks under the features; cuts and (in an empty project) the stack recorded as `Decided:` in the plan's `## Decided`; never ask the person to pick a framework.
- Closing summary: what you'll get, in what order, what you'll be asked to check.
- `start.sh`: snapshot `docs/plans/` before the session, find the highest-numbered new plan after, ask `Build it now? [Y/n]` on a TTY, run `./sprint.sh work plan <id>` on yes; on no, no new plan, or no TTY print one `Next:` line.
- Emit mode in `ai/start.md`: the agent asks the same question and on yes runs `work plan <id>`, the gate it prints, then `work plan <id>` again.
- `test-start.sh` assertions for each item above (protocol greps; stub CLI writes a plan; answers y and n; stdin closed); `bash docs/tests/run-all.sh` green.

### Questions for the developer
None — task is fully defined.
