# Task 702: A new project's stack choices land in docs/guides/build.md, with docs/project.md pointing at them

**Feature**: none
**Created**: 2026-11-28
**Docs**: docs/sprintbias/help/start.md, docs/sprintbias/help/profile.md
**Plan**: 47
**From plan**: none
**Depends on**: 701
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start.sh docs/tests/test-profile.sh
**Refined**: 0
**Reworked**: 0

## Problem

When a project has no code yet, its framework, dependency and tooling choices
end up in the wrong place. `start` records the stack in the first plan's
`## Decided` (`ai/start.md`, step 6), which retires with the plan. `profile`
writes the choices straight into `docs/project.md`, which is meant to be a
map of pointers and one-line facts. Developer guidance belongs in
`docs/guides/`, where every later agent and person looks for how to build. The
map's `**Build:**` Policy line already names `docs/guides/build.md`, so the
choices belong there and the map should point at them.

## Done when (automated)

- [ ] `start` in a project with no code and no `docs/project.md`: its prompt
  tells the AI to record the chosen framework, dependencies, tooling and
  commands, each with a few words on why, in `docs/guides/build.md` (created
  when absent), and to write a short `docs/project.md` holding a one-line
  architecture fact, the Stack line and `## Policy` with
  a **Build:** line pointing at `docs/guides/build.md` (`bash docs/tests/test-start.sh`).
- [ ] `profile` in new-project mode gives the same instruction, and its write
  rule allows `docs/guides/build.md` as well as the map
  (`bash docs/tests/test-profile.sh`).
- [ ] When `docs/guides/build.md` already exists, both prompts tell the AI to
  add to it and keep the person's existing rules as written (both tests).
- [ ] A map written this way passes `./sprint.sh profile check`: a planned
  folder is named in plain words until it exists (`bash docs/tests/test-profile.sh`,
  with a fixture map and guide).
- [ ] `profile` on a project with code keeps scanning and writes only the
  map (`bash docs/tests/test-profile.sh`).
- [ ] `profile` new-project mode ends by naming `./sprint.sh start "what you
  want"` as the next step, in place of the `newtask "Set up the <stack>
  project skeleton"` line (`bash docs/tests/test-profile.sh`).
- [ ] `help start` and `help profile` say where a new project's choices land
  (`bash docs/tests/test-help-resolve.sh`).

## Signoff (human)

- [ ] Run `./sprint.sh start "a booking page"` in an empty folder. When the
  interview ends, `docs/guides/build.md` names the framework and tools with a
  reason for each, and `docs/project.md` points at it in a line or two.

## Notes

- Consequence: a new project's framework, dependency and tooling choices land
  in `docs/guides/build.md`, with `docs/project.md` pointing at it, was the
  first plan's `## Decided` (start) or facts written into `docs/project.md`
  (profile), because developer guidance lives in `docs/guides/` and the map
  holds pointers.
- Decided: use `build.md`, the guide the Build Policy line already names, and
  no new `stack.md`, because build rules belong in one place and the
  correction-that-holds-for-good rule already writes there.
- Decided: `docs/project.md` stays pointers and one-line facts. It carries the
  architecture fact; the reasons live in the guide.
- Decided: the plan's `## Decided` may still name the stack in one line for
  the person reading the plan, but `docs/guides/build.md` is the record.
- `start` still picks the stack for the person and never asks them to choose
  a framework (`ai/start.md`, step 6); only where it is recorded changes.
- Shipped files: `ai/start.md`, `profile.sh`, the help pages. Keep them free of
  maintainer terms.
- Depends on #701, which routes an empty-folder install to `start` and adds
  the code-project closing line to profile; this task builds on that same
  closing text and `test-profile.sh`.

- Decided: profile checks a `docs/project.md` the person wrote before treating it as the map (profile.sh:166-190 takes any existing file as the map and rewrites it): a file without the map's headings stays as written, and profile asks to write the map beside it or merge, because that file is the person's own.

## References

docs/sprintbias/ai/start.md
docs/sprintbias/scripts/profile.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/start.md
docs/sprintbias/help/profile.md
docs/tests/test-start.sh
docs/tests/test-profile.sh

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
