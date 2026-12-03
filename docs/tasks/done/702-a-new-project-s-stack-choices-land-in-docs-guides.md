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
**Tests**: docs/tests/test-start.sh docs/tests/test-profile.sh docs/tests/test-help-resolve.sh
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

- [x] `start` in a project with no code and no `docs/project.md`: its prompt
  tells the AI to record the chosen framework, dependencies, tooling and
  commands, each with a few words on why, in `docs/guides/build.md` (created
  when absent), and to write a short `docs/project.md` holding a one-line
  architecture fact, the Stack line and `## Policy` with
  a **Build:** line pointing at `docs/guides/build.md` (`bash docs/tests/test-start.sh`).
- [x] `profile` in new-project mode gives the same instruction, and its write
  rule allows `docs/guides/build.md` as well as the map
  (`bash docs/tests/test-profile.sh`).
- [x] When `docs/guides/build.md` already exists, both prompts tell the AI to
  add to it and keep the person's existing rules as written (both tests).
- [x] A map written this way passes `./sprint.sh profile check`: a planned
  folder is named in plain words until it exists (`bash docs/tests/test-profile.sh`,
  with a fixture map and guide).
- [x] `profile` on a project with code keeps scanning and writes only the
  map (`bash docs/tests/test-profile.sh`).
- [x] `profile` new-project mode ends by naming `./sprint.sh start "what you
  want"` as the next step, in place of the `newtask "Set up the <stack>
  project skeleton"` line (`bash docs/tests/test-profile.sh`).
- [x] A `docs/project.md` the person wrote (none of the map's `## Code`,
  `## Commands`, `## Policy` headings) keeps its text as written, with the
  map's sections added after it, and both prompts tell the AI so and to say
  it in one line (`bash docs/tests/test-profile.sh`, `bash docs/tests/test-start.sh`).
- [x] `help start` and `help profile` say where a new project's choices land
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

- Decided: a `docs/project.md` the person wrote (no map headings) keeps its text as written and gains the map's sections after it, and profile says so in one line, because that file is the person's own and keeping it needs no question.
- Decided: write the choices in `docs/guides/build.md` as top-level bullets
  in rule form ("Use X for Y, because Z"), because the policy reader counts
  each top-level bullet as a rule every change keeps, which is what a stack
  choice is.
- Decided: `test-help-resolve.sh` gains the help-page assertions (it has none
  for start or profile today), because Done when names it.

## References

docs/sprintbias/ai/start.md
docs/sprintbias/scripts/profile.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/start.md
docs/sprintbias/help/profile.md
docs/tests/test-start.sh
docs/tests/test-profile.sh

## Grounding

**Touching:** docs/sprintbias/ai/start.md, docs/sprintbias/scripts/profile.sh, docs/sprintbias/help/start.md, docs/sprintbias/help/profile.md, docs/tests/test-start.sh, docs/tests/test-profile.sh, docs/tests/test-help-resolve.sh, DOCUMENTATION.md, CHANGELOG.md

**Sources:** `docs/sprintbias/help/_registry` (command catalog; no command added or renamed, so only the help pages change), `DOCUMENTATION.md` (product manual; line 262 describes the map as pointers, which this keeps), `docs/guides/running-tests.md` (test ladder), `CONTRIBUTING.md` (shipped files carry no maintainer terms)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding (a design call follows a written rule; the map's own format rules in `docs/sprintbias/lib.sh` sprintbias_map_format: "Pointers and one-line facts only" and the `**Build:**` Policy line), `docs/sprintbias/guides/doc-style.md` → help page and prompt wording
**Terms:**
- None. (This repo has no glossary; "project map", "Policy" and "Build" are used as `docs/sprintbias/help/profile.md` and sprintbias_map_format define them.)
**Conflicts:**
- `docs/sprintbias/guides/build.md` (framework) and the project's `docs/guides/build.md` share a name → the prompts name the project's file by its full path `docs/guides/build.md`; the framework guide says the project's doc adds to it and wins, so both load as today.
- profile.sh's write rule "You may only write to docs/project.md" contradicts new-project mode writing the guide → new-project mode allows `docs/guides/build.md` too; update mode keeps the map-only rule (Done when line 5).
- `ai/start.md` step 6 records the stack in the plan's `## Decided` → the guide becomes the record; the plan may keep one line (Notes).
- Task 701 (next/, same plan) rewrites profile's closing line in the same file → this task depends on it and builds on its text.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/ai/start.md` step 6 still records the stack only in the plan's `## Decided`; no mention of `docs/guides/build.md` or of writing `docs/project.md`.
- `docs/sprintbias/scripts/profile.sh` new-project block (NEW PROJECT, ~line 201) records choices "as a plain fact" in the map, ends with `newtask "Set up the <stack> project skeleton"`, and the write rule allows only `docs/project.md`.
- `docs/sprintbias/help/start.md` and `help/profile.md` say nothing about where a new project's choices land.
- `docs/tests/test-start.sh:314-315` pin the current step-6 wording; `test-profile.sh` has no new-project-mode assertions; `test-help-resolve.sh` has none for start or profile.
- The map format already carries `**Build:** \`docs/guides/build.md\`` (lib.sh sprintbias_map_format), and profile check already handles a planned folder named in plain words.

### Remaining work
- `ai/start.md` step 6: record the chosen framework, dependencies, tooling and commands with reasons in `docs/guides/build.md` (create when absent, add to it and keep existing rules when present), and write a short `docs/project.md` (one-line architecture fact, Stack line, `## Policy` **Build:** pointer); update `test-start.sh`.
- profile new-project mode: same instruction, write rule widened to the guide in that mode only, closing line names `./sprint.sh start "what you want"`; code-project mode unchanged; assertions plus a fixture map and guide passing `./sprint.sh profile check` in `test-profile.sh`.
- A `docs/project.md` the person wrote (no map headings; profile.sh today takes any existing file as the map and rewrites it): both prompts keep its text and add the map's sections after it, saying so in one line; fixture in `test-profile.sh`.
- `help start` and `help profile` say where the choices land; assertions in `test-help-resolve.sh`.
- One `### Changed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Test log



## Completed

**Summary**: A new project's stack choices now land in `docs/guides/build.md` as rules with reasons, with a short `docs/project.md` pointing at it, from both `start` and `profile`; a `docs/project.md` the person wrote is kept and the map goes after it.

Tests run: `bash docs/tests/test-start.sh` (248 passed), `bash docs/tests/test-profile.sh` (179 passed), `bash docs/tests/test-help-resolve.sh` (58 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-policy.sh` (245 passed), `bash docs/tests/test-setup-detection.sh` (202 passed).

### Decided
- Decided: fixed start.md's map test names all six map headings (adds Sources of truth, Environments, Known edges), because it listed three of profile's six, so the two front doors disagreed on whether a file is the map
- Decided: fixed profile update mode's keep-above scan stops only at a map heading, because the person's text opening with its own ## heading ("## About us") lost the keep-as-written note on a second run
- Decided: fixed profile update mode dropped the keep-above note when the person's text opened with its own `##` heading ("## About us"); the scan now stops only at a map heading, because any other heading is the person's text (polish 2)
- Decided: fixed start.md's map test listed three of profile's six map headings; it now names all six, because the two front doors must agree on what a map is (polish 2)
- Decided: fixed profile update mode now says to keep the person's text above the map as written, because a second profile run on own text + appended map got no word about that text and "update in place" in the one-screen format could drop it
- Decided: fixed start.md's short map now ends with a **Checked:** YYYY-MM-DD stamp, because without it `profile check` failed (exit 1) and every work run after start nudged "no **Checked:** stamp", against Done when's "passes profile check"
- Decided: fixed start.md step 6 now reads a map by any mark of it (title, map heading, Language/Framework/Checked line), the same test profile uses, because a stub map from an earlier run was read as the person's own text and would get a second map appended
- Decided: fixed start's step 6 read a stub map (`# Project Profile` + **Language:**) as the person's own text and told the AI to append a second map; it now uses profile's test (any map title, heading, Language/Framework/Checked line), because the two front doors must agree on what a map is (polish)
- Decided: fixed the short map start writes had no **Checked:** stamp, so `profile check` failed and every `work` run after start nudged "no **Checked:** stamp"; start.md now ends the map with `**Checked:** YYYY-MM-DD`, because Done when says a map written this way passes `profile check` (polish)
- Decided: fixed a second `profile` run on a person's text plus the map the first run appended went to update mode with no word about that text, so "update in place" in the one-screen format could drop it; update mode now says to keep the text above the map as written when there is any, because the person's file keeps its text on every run (polish)
- Decided: fixed the manual's new map sentence pushed DOCUMENTATION.md to 2521 words and named `docs/guides/build.md`, a user-project path missing here; cut to "A new project's stack goes in its **Build:** guide." (2500 words), because test-manual-lean.sh caps the manual at 2500 and resolves every backticked docs/ path
- Decided: fixed profile read a stub map (`# Project Profile` + **Language:**, no ## Code/Commands/Policy) as the person's own text and ran a create, and called an empty or whitespace-only docs/project.md the person's text; it now reads any map mark (title, section heading, Language/Framework field, Checked stamp, CRLF-safe) as the map and an empty file as no map, because test-crew.sh "Profile update still re-scans" failed and a stub map from an earlier run must update in place
- Consequence: a new project's framework, dependency and tooling choices land in `docs/guides/build.md`, with `docs/project.md` pointing at it, was the first plan's `## Decided` (start) or facts written into `docs/project.md` (profile), because developer guidance lives in `docs/guides/` and the map holds pointers.
- Consequence: `profile` treats a `docs/project.md` with none of the `## Code`, `## Commands`, `## Policy` headings as the person's own text: it runs a create, keeps that text and adds the map after it, was an update that rewrote any existing file as the map, because the file is the person's and keeping it needs no question.
- Decided: "the Stack line" is the map format's **Language:** and **Framework:** lines, and the architecture fact goes on **Patterns:**, because the map format has no Stack field and adding one would be new vocabulary.
- Decided: the shell spots a person-written map by the three headings (CRLF-safe), and the AI still decides new-project versus code-project from its scan, because only the scan can tell whether code exists; the write rule therefore says "in a NEW PROJECT also `docs/guides/build.md`; on a project with code, only the map", and update mode keeps the map-only rule word for word.
- Decided: profile's closing line now names `./sprint.sh start "what you want"` for every project, and the NEW PROJECT block keeps only "run profile again once code exists", because both paths now share the same next step (this rewrites #701's closing text and its test assertion, as the task's Notes planned).
- Decided: `test-profile.sh` renders the real prompt through a stub AI CLI (Tests 13–15) instead of grepping the script source, because the rendered string is what the AI reads and catches escaping mistakes.
- Decided: help text kept short to stay under `test-policy.sh`'s 11000-word help cap (first draft went 11 over).
- Decided: `DOCUMENTATION.md` ## The project map gains one sentence on where a new project's choices land, because it is the descriptive source for the map.
- Decided: profile reads `docs/project.md` as the map when it carries any mark of the map (the `# Project Profile` title, a map section heading, a **Language:**/**Framework:** field or the **Checked:** stamp), and an empty or whitespace-only file as no map, because the three-heading test sent a stub map (`# Project Profile` + **Language:**) down the own-text create path, failing `test-crew.sh` ("Profile update still re-scans"), and called an empty file the person's own text.
- Decided: the manual's map sentence is cut to "A new project's stack goes in its **Build:** guide." (and `profile` loses its `./sprint.sh` prefix there), because the longer sentence put the manual at 2521 words (cap 2500) and its backticked `docs/guides/build.md` is a user-project path this repo lacks, failing `test-manual-lean.sh`.

### Edges found
- Round trips: a `docs/project.md` with CRLF line endings and one map heading still reads as the map (Test 15).
- Again and after: rendering the own-text prompt twice gives the same prompt, and the script leaves the person's text untouched (Test 15).
- Neighbors: the stack bullets in the fixture guide count as rules in `profile check`'s coverage line; a map pointing at a missing guide fails the check (Test 16).

### Assumptions
- The Signoff run (`./sprint.sh start "a booking page"` in an empty folder) follows the prompt text the tests pin; the AI's actual output is only checkable by a person.

### Files changed
- docs/sprintbias/ai/start.md
- docs/sprintbias/scripts/profile.sh
- docs/sprintbias/help/start.md
- docs/sprintbias/help/profile.md
- DOCUMENTATION.md
- docs/tests/test-start.sh
- docs/tests/test-profile.sh
- docs/tests/test-help-resolve.sh
- CHANGELOG.md

**Proof**: 2026-12-01 · bash docs/tests/test-start.sh && bash docs/tests/test-profile.sh && bash docs/tests/test-help-resolve.sh · pass

**Breaker**: 14 cases tried · polish



**Polished**: 2026-12-02 · 3 fixed · 0 filed
