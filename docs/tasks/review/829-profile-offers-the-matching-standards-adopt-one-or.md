# Task 829: Developers adopt a standard any time, and profile offers them first

**Feature**: none
**Created**: 2026-12-10
**Plan**: 59
**From plan**: none
**Depends on**: none
**Dependents**: 830
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-profile.sh
**Refined**: 0
**Reworked**: 0

## Problem

A developer who picks FastAPI, Next.js, or an API with native iOS and Android clients has no project rules yet for auth, data, storage, sync, or permissions. SprintBias ships tested standards for those layers in `docs/sprintbias/standards/`, and today profile never mentions them. A developer should be able to pull a standard in at any point: profile offers the matching ones first, when the stack is stated, and later a developer asks any agent to adopt a layer when the need arrives.

## Done when (automated)

- [x] `docs/sprintbias/standards/_index.md` gains a ## Stacks table (FastAPI API, Next.js web, API with native iOS and Android clients, each row naming its layers) and an Adopt routine: copy the layer README's ## Rules and ## Sources into `docs/guides/<layer>.md` with one `From: docs/sprintbias/standards/<layer>/<file>.md, Updated <date>` line per copied file, skip a layer whose guide already exists, and record the choice as one line under ## Sources of truth in `docs/project.md`; `bash docs/tests/test-profile.sh` checks every layer the Stacks table names has a folder.
- [x] The profile prompt, create and update mode alike, points at `_index.md` ## Stacks and its Adopt routine, offers each matching layer in its one round of questions (adopt, point at the team's own document, or later), and lets the session write `docs/guides/<layer>.md` only for a layer the person adopted and only when that file is absent; `bash docs/tests/test-profile.sh` checks the rendered prompt in both modes.
- [x] A project without `docs/sprintbias/standards/_index.md` gets a profile prompt with no standards offer and the plain write rule; `bash docs/tests/test-profile.sh`.
- [x] `help/profile.md` and `DOCUMENTATION.md` say a developer can adopt a standard any time by asking an agent, and describe profile's offer, within the manual's word cap; `bash docs/tests/test-manual-lean.sh` and `bash docs/tests/test-docs.sh`.

## Signoff (human)

## Notes

- The stack-to-layers table covers at least: FastAPI API, Next.js web, API with native iOS and Android clients; each row lists the layers it needs (for example fastapi, db, auth, permissions, storage, sync, mobile, ios, android, plus _cross-cutting).
- Works for a new project (profile settles the stack) and an existing one (profile detects it).
- Decided: profile asks once per layer, in the same single round as its other questions, because one round is the profile rule.
- Decided: an adopted standard is copied into the project's own guide, because the project guide wins and each framework update replaces docs/sprintbias/.
- Decided: "bring your own" records a pointer to the team's document and copies nothing, because the team's document stays the authority.
- Decided: the Adopt routine and the Stacks table live once, in `_index.md`, and the profile prompt points at them instead of restating them, because one rule in one place keeps profile and a mid-build agent producing the same guide.
- Decided: "later" records nothing; a profile refresh re-offers every matching layer the map does not name yet, because absence already says "not chosen" and a stored "later" would be a second state to keep in step.
- Decided: a layer the project's docs/guides/ already covers is skipped, never overwritten, so a re-run or a second adoption leaves the person's guide as written.
- Decided: the profile prompt carries the offer only when `docs/sprintbias/standards/_index.md` exists, because an older install without the library must still get a working profile.
- Decided: the write rule widens to `docs/guides/<layer>.md` for adopted layers in both create and update mode, because adoption happens on a refresh as often as on day one.
- Consequence: a developer can say "adopt the auth standard" to any agent at any time, and the agent follows the Adopt step in `_index.md`, was profile-time only (and no adopt path at all), because needs arrive mid-build; no new command, because the agent already reads the routine.
- Consequence: `docs/project.md` ## Sources of truth gains one line per adopted or team-owned layer (for example **Auth:** `docs/guides/auth.md` — adopted from the auth standard), was none, because Sources of truth is the section every task grounds in and profile check path-checks; ## Policy keeps only its Build, Test and Audit pointers (lib.sh sprintbias_policy_doc).

## References

docs/sprintbias/scripts/profile.sh
docs/sprintbias/help/profile.md
docs/sprintbias/standards/_index.md
docs/sprintbias/guides/build.md
DOCUMENTATION.md

## Grounding

**Touching:** docs/sprintbias/standards/_index.md, docs/sprintbias/scripts/profile.sh, docs/sprintbias/help/profile.md, DOCUMENTATION.md, docs/tests/test-profile.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/standards/
**Sources:** `DOCUMENTATION.md` (product manual; profile and standards text), `docs/sprintbias/help/_registry` (command catalog; profile keeps its entry, no new command), `docs/guides/running-tests.md` (how the change is proved), `CLAUDE.md` (shipped files carry general best practice only)
**Standards:** `docs/sprintbias/guides/build.md` → ## Grounding and ## Docs in step, the guide and map updates; `docs/sprintbias/guides/doc-style.md`, the help and manual wording; `docs/sprintbias/standards/_index.md` → ## Shape, which part of a layer README the Adopt routine copies (## Rules, ## Sources)
**Terms:**
- None.
**Conflicts:**
- `_index.md` ## Use Adopt row says "keeping each rule's source line"; this task's routine copies ## Rules and ## Sources with one `From:` line per copied file → the Adopt row is rewritten to the routine, so one rule lives in one place.
- `docs/tests/test-profile.sh` setup copies only `lib.sh` and `cli/` into its temp project → the test copies `docs/sprintbias/standards/_index.md` (and the layer folders the Stacks check reads) for the with-library case and leaves it out for the without-library case.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/standards/_index.md` has ## Use, ## Layers and ## Shape; no ## Stacks table and no Adopt routine beyond one table row.
- `docs/sprintbias/scripts/profile.sh` builds the prompt with `_WRITE_RULE` (map only; create mode adds `docs/guides/build.md` for a new project) and `sprintbias_baseline_offer`; it never names standards.
- `docs/tests/test-profile.sh` covers only the non-AI paths and the rendered prompt text; no standards checks.
- `help/profile.md` and `DOCUMENTATION.md` mention `docs/sprintbias/standards/` only as a reference in "Standards are a loop".
- Task 828 (the library itself) is in review/, so the layer folders this task names exist.

### Remaining work
- Add ## Stacks (FastAPI API, Next.js web, API with native iOS and Android clients, each with its layers) and the Adopt routine to `_index.md`; rewrite the ## Use Adopt row to point at it.
- Add a standards offer to the profile prompt in both modes, gated on `docs/sprintbias/standards/_index.md` existing, and widen `_WRITE_RULE` to absent `docs/guides/<layer>.md` for adopted layers.
- Extend `docs/tests/test-profile.sh`: Stacks layers each have a folder; prompt carries the offer and widened write rule in create and update mode; no offer and plain write rule without `_index.md`.
- Update `help/profile.md` and `DOCUMENTATION.md` within the word cap; one `### Added` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Profile now offers each standard matching the stack (from the new ## Stacks table in `_index.md`) and adopts it by the one ## Adopt routine there, and the manual and help say any agent adopts a standard on request.

Tests run: `bash docs/tests/test-profile.sh` (249 passed), `bash docs/tests/test-manual-lean.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`, all green.

New tests (in `docs/tests/test-profile.sh`):
- Test 18 guards that each layer named in ## Stacks has a folder, and that the Adopt routine keeps its From line, skip rule and Sources of truth line.
- Test 19 guards the rendered prompt in create and update mode: it points at ## Stacks, offers adopt / own document / later in the one round, and widens the write rule to absent adopted guides.
- Test 20 guards an install without `_index.md`: no offer and the plain write rule in both modes.

### Decided
- Decided: fixed help/profile.md rewritten shorter (549 → 422 words) with the **Checked:** stamp sentence moved back out of the Standards paragraph, because help/*.md + _registry hit 11197 words, over test-policy.sh's 11000 cap, and the stamp read as part of adoption
- Decided: the adopted guide for `_cross-cutting` is `docs/guides/cross-cutting.md` (the layer name without its leading underscore), and since that layer has no README, Adopt copies ## Rules and ## Sources from each of its files, because a guide name should read plainly and the layer's rules live in its files.
- Decided: the "API with native iOS and Android clients" row uses the fastapi layer for its API, because that is the one API standard the library ships.
- Decided: a team's own document goes in as a pointer line under ## Sources of truth (`**<Layer>:** \`<path>\` — the team's own standard`) and nothing is copied, because the team's document stays the authority.
- Decided: the adopt write permission is its own prompt bullet after the write rule, so the map-only rule in update mode stays word for word.
- Decided: to stay inside the manual's 2,500-word cap, the Provider section drops "`config set` writes yours; `help config` says which wins" (the line above already says `config` shows and changes settings) and the TEST_SUITE line is shortened.
- Decided: help/profile.md is rewritten shorter (549 → 422 words) and its **Checked:** stamp sentence moves back out of the Standards paragraph, because the added Standards and stale-standard text pushed help/*.md plus _registry past test-policy.sh's 11,000-word cap and the stamp read as part of adoption.
- Decided: fixed help/profile.md so "settle lands in docs/guides/build.md", "it names ./sprint.sh start "what you…" and "A docs/project.md you wrote stays as written" each sit on one line again, because the shorter rewrite wrapped them across lines and test-help-resolve.sh pins those phrases as the help page's contract.
- Consequence: a developer can say "adopt the auth standard" to any agent at any time, and the agent follows ## Adopt in `_index.md`, was profile-time only (and no adopt path at all), because needs arrive mid-build; no new command, because the agent already reads the routine.
- Consequence: `docs/project.md` ## Sources of truth gains one line per adopted or team-owned layer (for example **Auth:** `docs/guides/auth.md` — adopted from the auth standard), was none, because Sources of truth is the section every task grounds in and profile check path-checks; ## Policy keeps only its Build, Test and Audit pointers.

### Files changed
- docs/sprintbias/standards/_index.md
- docs/sprintbias/scripts/profile.sh
- docs/sprintbias/help/profile.md
- DOCUMENTATION.md
- docs/tests/test-profile.sh
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-profile.sh · pass

**Breaker**: 17 cases tried · polish

**Polished**: 2026-12-10 · 11 fixed · 0 filed
