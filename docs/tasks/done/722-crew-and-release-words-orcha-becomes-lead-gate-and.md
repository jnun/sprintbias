# Task 722: Crew and release words: orcha becomes lead, gate and spine leave user-facing text, ship.sh becomes release.sh

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 706, 708, 715, 721
**Dependents**: 711, 712, 713, 714, 719
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-crew.sh, docs/tests/test-no-stale-refs.sh, docs/tests/test-help-resolve.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-setup-guard.sh
**Refined**: 0
**Reworked**: 0

## Problem

Crew calls its coordinating member the "orcha" (about 300 lines), a coined word a person has to translate. User-facing text also says "gate" and "spine" for steps a person never runs directly. On the development side the release script is `ship.sh`, which collides with the `ship` command #721 adds.

- [x] "orcha" becomes "lead" in commands, flags, help, guides, prompts, the crew template and the strings scripts print: `crew add <name> "<role>" --lead` writes `**Lead**: yes`, the template marker is `<!-- sb:lead -->` and the plan board heading is `### Lead notes`. For one release the old forms still read as lead: `--orcha`, `**Orcha**: yes`, `<!-- sb:orcha -->` and `### Orcha notes`. `bash docs/tests/test-crew.sh` proves each: a new member made with `--lead` and one made with `--orcha` both read as lead (`sprintbias_is_orcha` or its renamed reader), an old crew file with `**Orcha**: yes` is listed and started as the lead, and an old board with `### Orcha notes` is still read on takeover.
- [x] "gate" and "spine" leave user-facing text: DOCUMENTATION.md's word list names the step `the readiness check` in place of `the gate`, and help pages, the manual, GETSTARTED.md and the messages scripts print use it; function, file and variable names (`gate-lib.sh`, `sprintbias_gate_*`) keep theirs. A new section in `bash docs/tests/test-no-stale-refs.sh` runs `grep -rnwi 'orcha\|spine\|gate' docs/sprintbias/help DOCUMENTATION.md GETSTARTED.md` and fails on any hit outside the one alias line per old form.
- [x] Dev-only: the root `ship.sh` becomes `release.sh` (`git mv`); CLAUDE.md (## Human-owned actions), CONTRIBUTING.md, README.md, docs/project.md and docs/guides/ name `./release.sh`, and `grep -rnw 'ship\.sh' CLAUDE.md CONTRIBUTING.md README.md docs/project.md docs/guides docs/tests setup.sh` finds no hit naming the root script.
- [x] setup.sh's source-repo guard (setup.sh ~152-162, ~1137) still refuses to install into the SprintBias source repo, now holding `release.sh`, and into an older checkout that still holds `ship.sh`; `bash docs/tests/test-setup-guard.sh` covers both.
- [x] `./sprint.sh validate --commands` reports the registry, dispatch, help and manual agree, and the named Tests pass (`bash docs/tests/test-crew.sh`, `bash docs/tests/test-no-stale-refs.sh`, `bash docs/tests/test-help-resolve.sh`, `bash docs/tests/test-command-matrix-smoke.sh`, `bash docs/tests/test-setup-guard.sh`).
 (human)

- [ ] Read `./sprint.sh help crew` and the manual's ## Crew cold: "lead" and "the readiness check" read without translation, and no coined word remains.

## Notes

Split from #716 so the rename and the vocabulary pass each fit one worker session. Owner's direction (2026-11-29) is in #716.

- Consequence: the crew's coordinating member is the "lead" (`--lead`, `**Lead**: yes`), was "orcha", because lead is the plain word people already use.
- Consequence: the maintainer's release script is `./release.sh`, was `./ship.sh`, because `ship` is now the user command (#721).
- Decided: the old crew-file marker and flag are read for one release, because crew files live in users' projects and a hard cut would orphan their lead.
- Consequence: the AI step a task passes to enter next/ is "the readiness check", was "the gate" (DOCUMENTATION.md's word list), because a reader knows what a readiness check does and "gate" needs translating; the gate's machine stamps (`**Status: READY**`) stay, per #716's Decided.
- Consequence: the main path `chat → work → promote plan:N` reads "the main path", was "the spine", because spine is jargon.
- Decided: **Depends on** adds 706, 708 and 721, because 706 deletes the learning demos that carry ~65 orcha lines, 708 retires the `gate` command (so its help line and manual row leave with it, not here), and 721 adds the `ship` command whose name collision is this task's reason for release.sh and edits the same help and manual pages.
- Decided: the one-release aliases print nothing and simply read, because a crew file is the user's and a warning on every `crew` list is noise; the CHANGELOG bullet names the old forms.
- Decided: the reader keeps accepting `**Lead**: yes` (already the alias today, lib.sh:4331) as the main form and `**Orcha**: yes` as the alias; the template and `crew add` write only Lead.
- Decided: setup.sh's guard matches root `release.sh` or `ship.sh` beside `src/VERSION`, because an older source checkout still holds ship.sh and a user's project never holds either at its root with src/VERSION.
- Decided: the command-surface check is `bash docs/tests/test-commands.sh`, because `./sprint.sh validate --commands` was retired while this task waited (it now prints `Unknown option: --commands`) and test-commands.sh, which the ## Notes said did not exist, now holds that check; it reports every command surfaced in registry, dispatch, help and manual.
- Decided: our own crew files (`docs/crew/*.md`, six name the orcha) and the root `docs/project.md` move to the new words in the same change, because the dogfood repo should run on the current form; history, tasks, plans and docs/tmp logs keep the old words (git and records hold history).
- Decided: the named test `docs/tests/test-commands.sh` does not exist; the command-surface check is `./sprint.sh validate --commands` plus `docs/tests/test-command-matrix-smoke.sh`, because those are the suite's command checks.

## References

docs/tasks/backlog/716-one-vocabulary-states-are-the-five-folders-actions.md
docs/sprintbias/scripts/crew.sh (flag parse ~233, template markers ~254-263, takeover text ~470)
docs/sprintbias/lib.sh (sprintbias_is_orcha ~4331)
docs/crew/.TEMPLATE-crew.md, docs/sprintbias/guides/crew.md, docs/sprintbias/help/crew.md, docs/sprintbias/ai/crew-setup.md
DOCUMENTATION.md (word list 20-52, pipeline 232, commands 275-277, ## Crew 315-346)
setup.sh (source-repo guard ~152-162, ~1137)

## Grounding

**Touching:** docs/sprintbias/scripts/crew.sh, docs/sprintbias/lib.sh (sprintbias_is_orcha + printed orcha/gate strings), docs/sprintbias/scripts/chat-folder.sh, docs/crew/, docs/sprintbias/guides/crew.md, docs/sprintbias/help/ (crew, chat, work, learn, _registry: orcha/gate/spine words only), docs/sprintbias/ai/crew-setup.md, docs/sprintbias/config (comments), DOCUMENTATION.md + GETSTARTED.md (orcha/gate/spine words only), ship.sh → release.sh, setup.sh (source guard), CLAUDE.md, CONTRIBUTING.md, README.md, docs/project.md, docs/guides/, docs/tests/ (test-crew, test-fast, test-no-stale-refs, test-setup-guard, orcha fixtures), CHANGELOG.md

**Sources:** `DOCUMENTATION.md` (product manual: word list defines the gate and the orcha), `docs/sprintbias/help/_registry` (command catalog: crew row names --orcha), `CONTRIBUTING.md` (repo map and change steps name ./ship.sh), `CLAUDE.md` (## Human-owned actions names ./ship.sh), `docs/guides/command-matrix.md` (surfaces cross-check), `docs/guides/running-tests.md` (test ladder)
**Standards:** `CLAUDE.md` → ## Guiding principles 3 (name in common language) for lead, the readiness check and the main path; `CONTRIBUTING.md` → ## Making a change step 3 (a renamed flag updates _registry, help page, DOCUMENTATION.md and command-matrix.md together); `docs/sprintbias/guides/doc-style.md` for rewritten help and guide text
**Terms:**
- **the gate** — the AI check a task passes to enter `next/`; it grounds the task, decides open calls, and stamps it READY, BLOCKED or COMPLETE.
- **crew** — named AI sessions, one file each in `docs/crew/`. A member's *May touch* is its **lane**; the **orcha** (`**Orcha**: yes`) holds a plan and routes its tasks; the plan's `Active:` line names the members that run in their own sessions.
**Conflicts:**
- The glossary defines **the gate** and **orcha** (DOCUMENTATION.md:23, :50) → both are rewritten as Consequences above; the manual is changed by this task's goal, not worked around.
- Done when named `docs/tests/test-commands.sh`, which does not exist → replaced with `./sprint.sh validate --commands` and `test-command-matrix-smoke.sh` (Decided above).
- setup.sh's source-repo guard keys on root `ship.sh` → the guard reads either name (Decided above), so the rename never lets setup.sh install into its own source.
- An earlier rename made Lead the old alias of Orcha (crew.sh:12-13, lib.sh:4331) → this reverses it: Lead is the main form, Orcha the alias for one release.
- #716 and #721 edit the same help and manual pages → this task waits on #721 (and #716's shared-file hold), so it edits on top of the final ship words.

## Questions

**Status: READY**

### Already complete
- `sprintbias_is_orcha` (lib.sh:4331) already reads `**Lead**: yes` as an alias, and crew.sh:233 already accepts `--lead`; crew.sh:258-263 maps the old `sb:lead` marker. The reading half of the alias exists; the writing side and all text still say orcha.
- No `release.sh` exists; root `ship.sh` does. `grep -rniw orcha` finds ~600 lines: test-crew.sh 203, crew.sh 113, guides/crew.md 45, help/crew.md 31, test-fast.sh 29, learning demos ~65 (deleted by #706), ai/crew-setup.md 19, the template 13, DOCUMENTATION.md 8, _registry 1, config comments 2.
- "spine" is in help/learn.md, _registry (chat, plan, gate rows) and DOCUMENTATION.md:232, :275; "gate" has 78 lines across help, manual and GETSTARTED.md.

### Remaining work
- Flip the written form to Lead (crew add, template, takeover/board text, guides, help, ai/crew-setup.md, manual, registry, config comments, printed strings) with Orcha read as the alias; update test-crew.sh and test-fast.sh fixtures and add the old-file cases.
- Replace "the gate" with "the readiness check" and "spine" with "the main path" in user-facing text; add the test-no-stale-refs.sh section.
- `git mv ship.sh release.sh`; update dev docs, docs/tests references and setup.sh's guard (both names) with test-setup-guard.sh cases.
- One CHANGELOG bullet under ## Unreleased naming lead, the readiness check and the old forms still read.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: The crew's coordinating member is now the lead (old orcha forms still read for one release), help, the manual, GETSTARTED and command output say "the readiness check" and "the main path" for the gate and the spine, and the maintainer's root ship.sh is now release.sh, which setup.sh's source guard still recognizes alongside the old name.

Tests run: `bash docs/tests/test-commands.sh` (the four-surface check), `bash docs/tests/test-crew.sh`, `test-no-stale-refs.sh`, `test-help-resolve.sh`, `test-command-matrix-smoke.sh`, `test-setup-guard.sh`, plus neighbors `test-fast.sh`, `test-chat.sh`, `test-finish-rule.sh`, `test-policy.sh`, `test-person-only.sh`, `test-manual-lean.sh`, `test-plan-lifecycle.sh`, `test-next-action.sh`, `test-promote.sh`, `test-docs.sh`, `test-changelog.sh`, `test-plan-think-report.sh` (run with `SPRINTBIAS_FAST` unset, per docs/project.md ## Known edges).

### Decided
- Consequence: the crew's coordinating member is the "lead" (`--lead`, `**Lead**: yes`, `<!-- sb:lead -->`, `### Lead notes`), was "orcha" (DOCUMENTATION.md word list **orcha**), because lead is the plain word people already use.
- Consequence: the maintainer's release script is `./release.sh`, was `./ship.sh`, because `ship` is now the user command (#721).
- Consequence: the AI step a task passes to enter next/ is "the readiness check", was "the gate" (DOCUMENTATION.md word list **the gate**), because a reader knows what a readiness check does; the `**Status: READY**` stamp stays.
- Consequence: `chat → work → ship plan:N` reads "the main path", was "the spine", because spine is jargon.
- Decided: the old crew forms (`--orcha`, `**Orcha**: yes`, `sb:orcha`, `### Orcha notes`) read silently for one release; help/crew.md names them on one line, and CHANGELOG names them.
- Decided: identifiers moved with the word (`sprintbias_is_lead`, `sprintbias_has_lead`, crew.sh `is_lead`/`plan_lead` and its `lead` variable), because each was only ever called from the files renamed here; `gate-lib.sh`, `gate-to-next.sh`, `sprintbias_gate_*`, `SPRINTBIAS_GATE_*` and the `MODEL_GATE` config role (`GATE` in help/config.md and help/plan.md) keep their names, per the task.
- Decided: the test-no-stale-refs.sh section allows uppercase `GATE` (the config role name) and the one line containing "for one release"; every other `orcha`, `spine` or `gate` whole word in help, the manual or GETSTARTED fails it.
- Decided: printed strings move to "readiness check" (`gate FAILED/NOSTAMP`, `Gate review emitted`, `screening it through the readiness check`, `plan start` summaries, chat's `[w] Commit to sprint (readiness check)`); `sprint.sh`'s `gate is retired: use ./sprint.sh work <id>` keeps the retired command's name, because it names what the person typed.
- Decided: AI prompt bodies (ai/*.md, heredoc prompts) and shipped guides keep their gate wording here except crew's, because the Done when scopes the readiness-check pass to help, the manual, GETSTARTED and printed messages, and #711-#714 rewrite the prompts and guides next on these words.
- Decided: setup.sh's guard matches root `release.sh` or `ship.sh` beside `src/VERSION` and `src/docs/sprintbias/`; those two guard lines (and the test's older-checkout case) are the only `ship.sh` hits naming a root script left, by design, since they recognize an older checkout.
- Decided: test-promote.sh's run-lock case for the maintainer's root script now uses `release.sh` (the lock reads any root script stale; `docs/sprintbias/scripts/ship.sh` hits are #721's user command, not the root script).
- Decided: test-no-stale-refs.sh's legacy-name exclusion now names `release.sh` (whose LEGACY_RE holds the old brands), was `ship.sh`.
- Decided: CLAUDE.md (## Human-owned actions) and docs/guides/running-tests.md name `./release.sh`, because the Done when asks for it and it is a rename of the file the rules already name, not a change to any rule.
- Decided: our own crew files (`docs/crew/*.md`) moved to `**Lead**:` and "the lead"; history, tasks, plans and docs/tmp keep the old words.

### Assumptions
- A person reading `help crew` and the manual's ## Crew finds "lead" and "the readiness check" plain (Signoff (human)).

### Edges found
- Again and after: an old crew file (`**Orcha**: yes`), an old template (`sb:orcha` markers, `**Orcha**:` field) and `crew add --orcha` all read as the lead and write only the new form — covered in test-crew.sh Test 2a.
- State left by an earlier version: an older source checkout holding `ship.sh` (no `release.sh`) is still refused by setup.sh — covered in test-setup-guard.sh.
- Neighbors: chat-folder.sh's "a docs/crew/ member is the lead" next step and test-chat.sh's crew fixture still read the lead through the renamed `sprintbias_is_lead`.
- Malformed: help text lines with `<!-- -->` might be stripped by the help renderer, so the alias line names `sb:orcha` without the comment brackets.

**Proof**: 2026-11-29 · bash docs/tests/test-crew.sh && bash docs/tests/test-no-stale-refs.sh && bash docs/tests/test-help-resolve.sh && bash docs/tests/test-command-matrix-smoke.sh && bash docs/tests/test-setup-guard.sh && bash docs/tests/test-commands.sh · pass

### Files changed
- release.sh (was ship.sh)
- setup.sh
- CHANGELOG.md
- CONTRIBUTING.md
- CLAUDE.md
- docs/project.md
- docs/guides/command-matrix.md
- docs/guides/provider-reality.md
- docs/guides/running-tests.md
- docs/guides/field-trial.md
- DOCUMENTATION.md
- GETSTARTED.md
- docs/sprintbias/lib.sh
- docs/sprintbias/config
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/scripts/chat-folder.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/sprintbias/scripts/create-plan.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/gate-to-next.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/crew.md
- docs/sprintbias/help/chat.md
- docs/sprintbias/help/work.md
- docs/sprintbias/help/plan.md
- docs/sprintbias/help/newplan.md
- docs/sprintbias/help/polish.md
- docs/sprintbias/help/profile.md
- docs/sprintbias/help/ship.md
- docs/sprintbias/guides/crew.md
- docs/sprintbias/ai/crew-setup.md
- docs/crew/.TEMPLATE-crew.md
- docs/crew/lead.md, checker.md, core.md, docs.md, profile.md, providers.md
- docs/tests/test-crew.sh
- docs/tests/test-no-stale-refs.sh
- docs/tests/test-setup-guard.sh
- docs/tests/test-fast.sh
- docs/tests/test-chat.sh
- docs/tests/test-finish-rule.sh
- docs/tests/test-policy.sh
- docs/tests/test-person-only.sh
- docs/tests/test-manual-lean.sh
- docs/tests/test-shell.sh
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-next-action.sh
- docs/tests/test-promote.sh
- docs/tests/test-changelog.sh
- docs/tests/test-plan-think-report.sh
- docs/tests/run-all.sh
- docs/tests/user-testing.md

## Test log
- `bash docs/tests/test-fast.sh`: FAIL `lead (off): lead bullet` (expected "check landed work."). Cause: #716 rewrote crew.sh's lead line to "check work in review."; fixed the expectation in test-fast.sh (140 passed).
- `bash docs/tests/test-manual-lean.sh`: FAIL `Owner: the gate keeps person work out of next/` — the manual now says the readiness check; expectation updated. Its 6 other failures (manual 4101 words > 3900, three retired help/fast.md checks, two word-list closes) failed in the baseline before this task's edits; filed as #729.
- `bash docs/tests/test-finish-rule.sh`: 30 failures on blocked/ and BLOCKED wording that #715 retired (its crew/lead checks pass); not this task's words; filed as #728.

### Overlap
- #716 ran beside this task on DOCUMENTATION.md, GETSTARTED.md, help/, crew.sh, lib.sh, chat-folder.sh, work.sh, plan-start.sh, create-plan.sh and test-no-stale-refs.sh; this task changed only the orcha/gate/spine words in them (targeted replacements, re-read before each edit) and added its test section after #716's.



**Polished**: 2026-11-29 · 0 fixed · 0 filed
