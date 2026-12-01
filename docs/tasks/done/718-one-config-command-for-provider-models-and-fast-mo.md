# Task 718: One config command for provider, models and fast mode; model and fast retire

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 705
**Dependents**: 710, 713
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-config.sh, docs/tests/test-fast.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-help-resolve.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/scripts/config.sh, docs/sprintbias/scripts/model.sh, docs/sprintbias/scripts/fast.sh, docs/sprintbias/help/config.md, docs/sprintbias/help/model.md, docs/sprintbias/help/fast.md, docs/sprintbias/help/_registry, docs/sprintbias/config, sprint.sh, setup.sh, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/test-fast.sh, docs/tests/test-config.sh, docs/tests/test-command-matrix-smoke.sh, docs/sprintbias/lib.sh, docs/sprintbias/guides/crew.md, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/chat.sh, docs/sprintbias/scripts/gate.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/plan-think.sh, docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/help/gate.md, docs/sprintbias/help/crew.md, docs/sprintbias/help/work.md, docs/sprintbias/help/chat.md, docs/sprintbias/help/polish.md, docs/sprintbias/help/plan.md, docs/sprintbias/scripts/gate-lib.sh, docs/crew/.TEMPLATE-crew.md, docs/crew/lead.md, docs/tests/test-policy.sh, docs/tests/smoke-grok-spine.sh, docs/tests/test-grok-provider.sh, docs/tests/test-crew.sh, docs/guides/provider-reality.md, docs/guides/field-trial.md, CHANGELOG.md

## Problem

Three commands write the same settings with differing precedence text: `config` walks provider and default model into config (config.sh:1-11), `model` shows and sets per-role models (model.sh), and `fast` writes FAST into config.local (fast.sh:1-10). A person has to learn three commands and three explanations of which value wins to change one setting.

## Done when (automated)

- [x] One `config` command covers provider, models and fast mode: bare `config` is the interactive walk (terminal only, as today); `config show` prints each effective value and the file it comes from; `config set <key> <value>` writes it; `config models` lists the provider's model ids. `show`, `set` and `models` run without a terminal and call no AI (`bash docs/tests/test-config.sh`, `expect_noai` lines in `bash docs/tests/test-command-matrix-smoke.sh`)
- [x] `config set` accepts CLI, PROVIDER, FAST, MODEL_DEFAULT and MODEL_<ROLE> for each role in KNOWN_ROLES, refuses any other key with exit 1 and the valid list, refuses a FAST value other than on/off, and `config set MODEL_WORK ""` clears the pin; checks per case: a known key, an unknown key, an empty value, a malformed FAST value, setting the same key twice leaves one line (`bash docs/tests/test-config.sh`)
- [x] FAST is written to config.local (per machine) and every other key to config; `config show` names config.local for a local FAST and the environment for `--fast` (`bash docs/tests/test-config.sh`, `bash docs/tests/test-fast.sh`); one precedence order (environment, then config.local, then config) is stated once in help/config.md and the config header
- [x] model.sh's role resolution and listing move into config.sh; model.sh, fast.sh, help/model.md and help/fast.md are deleted and listed in setup.sh's RETIRED_FRAMEWORK_FILES; the `model` and `fast` rows leave help/_registry and command-matrix.md's catalog and join its ## Retired names (`./sprint.sh validate --commands`)
- [x] `./sprint.sh model` and `./sprint.sh fast` print `model is retired: use ./sprint.sh config show` and `fast is retired: use ./sprint.sh config set FAST on`, one line each with exit 1, checked in `bash docs/tests/test-command-matrix-smoke.sh`; `--fast` / `--steady` before a command still set fast mode for one run (`bash docs/tests/test-fast.sh`)
- [x] No shipped file sends people to the retired commands: `grep -rnE 'sprint\.sh (model|fast)\b|model (show|list|set)|fast (on|off)' docs/sprintbias sprint.sh DOCUMENTATION.md GETSTARTED.md` prints only the two retirement lines in sprint.sh (status banner, the --model persist hint, script comments and help pages name `config`)
- [x] #705's role-set check reads KNOWN_ROLES from config.sh and passes (`bash docs/tests/test-policy.sh`); the named Tests, `bash docs/tests/test-help-resolve.sh` and `./sprint.sh validate --commands` pass

## Signoff (human)

- In a real terminal, `./sprint.sh config` walks provider and default model as before, and `./sprint.sh help config` reads as the one place to change any setting.

## Notes

Split from #709 so each command retirement fits one worker session. Audit: help auditor items 15, 16; scripts auditor item 7.

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Consequence: `./sprint.sh config` is the one settings command (`config`, `config show`, `config set <key> <value>`, `config models`), was `config`, `model show/list/set` and `fast on/off`, because one setting should have one place to change it.
- Decided: keys are the config file's own names (`config set MODEL_WORK opus`, `config set FAST on`), because people then type what they read in the file and no second naming scheme ships.
- Decided: FAST stays per machine in config.local, because fast mode is a choice about this machine's throughput, as fast.sh already treats it.
- Decided: the one precedence line reads environment (including a run's `--model`, `--fast`, `--steady`), then config.local, then config; inside each layer MODEL_<ROLE> beats MODEL_DEFAULT, and the tier default fills an empty result, because that is the order lib.sh already resolves (model.sh:8-18) and one sentence plus one clause states it.
- Decided: `config show` covers CLI, PROVIDER, FAST, MODEL_DEFAULT and each role, one line each with its source, because a person reads every setting the command can change in one place.
- Decided: a new `docs/tests/test-config.sh` proves show/set/models on a temp board, because no test covers model set or config today (only smoke-grok-spine.sh names model.sh).
- Decided: the retirement lines follow sprint.sh's existing `align`/`newtest`/`deps`/`split` pattern (sprint.sh:842-845) and command-matrix.md's ## Retired names list, because that is the established form for a retired command.
- Decided: one CHANGELOG bullet under ### Changed names the move, because people who typed `model` or `fast` need the new form.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).
- `docs/sprintbias/scripts/config.sh`, `model.sh`, `fast.sh` — the three commands today
- `docs/sprintbias/lib.sh` — `sprintbias_cfg`, `sprintbias_cfg_set`, `sprintbias_fast_on`, `sprintbias_resolve_model`, `sprintbias_tier_model`
- `sprint.sh:138`, `sprint.sh:382`, `sprint.sh:670`, `sprint.sh:833-845` — persist hint, status Mode line, fast dispatch, retired lines
- `docs/tasks/next/705-fix-the-helper-crash-and-the-wrong-text-users-see.md` — KNOWN_ROLES alignment and the role-set check

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (surface cross-check and retired names), `DOCUMENTATION.md` (manual's config and fast sections), `docs/guides/running-tests.md` (test ladder), `CLAUDE.md` (## Human-owned actions)
**Standards:** `CONTRIBUTING.md` → Making a change step 3 (a retired command updates registry, help, manual and command-matrix together); `docs/guides/command-matrix.md` → ## Retired names (one-line successor, exit 1); `docs/sprintbias/guides/doc-style.md` for help/config.md
**Terms:**
- None. (The project map lists no glossary; #713 writes one.)
**Conflicts:**
- The current config.sh refuses to run without a terminal and its usage points to `model set` → `show`, `set` and `models` run headless; only the bare walk keeps the terminal check.
- #705 (next/) edits model.sh KNOWN_ROLES and help/model.md, both of which this task deletes → this task waits on #705 (**Depends on**: 705) and carries the aligned role set into config.sh unchanged.
- The header's Touching line named 13 files; about 20 more shipped files point at `model`/`fast` → Touching now lists them, and the grep line in Done when proves none are left.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- config.sh (165 lines) is interactive only (provider + MODEL_DEFAULT), exits 1 without a terminal, and has no show/set/models.
- model.sh holds KNOWN_ROLES (model.sh:31), role_line source labels, list and set; fast.sh writes FAST to config.local with fast_source labels.
- sprint.sh dispatches `model` and `fast`; registry rows at _registry:55-57; no test covers config or model set.

### Remaining work
- Fold model.sh's show/list/set and fast.sh's on/off and source label into config.sh as `config show|set|models`; keep the bare walk.
- Delete model.sh, fast.sh, help/model.md, help/fast.md; add them to RETIRED_FRAMEWORK_FILES; add the two retirement lines to sprint.sh.
- Rewrite help/config.md and the config header with the one precedence line; update registry, command-matrix.md, DOCUMENTATION.md and every pointer the grep finds.
- Add docs/tests/test-config.sh; update test-fast.sh and test-command-matrix-smoke.sh; point #705's role-set check at config.sh; CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `./sprint.sh config` is now the one settings command (bare walk, `show`, `set <KEY> <value>`, `models`); `model` and `fast` are retired with one-line successors, and every shipped pointer names `config`.

Tests run: `bash docs/tests/test-config.sh` (68 passed, new), `bash docs/tests/test-fast.sh` (140), `bash docs/tests/test-command-matrix-smoke.sh` (140), `bash docs/tests/test-help-resolve.sh` (52), `bash docs/tests/test-policy.sh` (212), `bash docs/tests/test-crew.sh` (482), `bash docs/tests/test-grok-provider.sh` (70), `./sprint.sh validate --commands` and `--docs` pass; the Done-when grep prints nothing (the two retirement lines read `model is retired` / `fast is retired`, so the pattern does not match them either). The bare walk was driven through a pseudo-terminal (`script`) on a temp board: `g`, `1` wrote CLI=grok, PROVIDER=grok-build, MODEL_DEFAULT=grok-4.5.

### Decided
- Consequence: `./sprint.sh config` is the one settings command (`config`, `config show`, `config set <KEY> <value>`, `config models`), was `config`, `model show/list/set` and `fast on/off`, because one setting should have one place to change it.
- Consequence: keys are the config file's own names, exact case (`config set MODEL_WORK opus`, `config set FAST on`), was `model set work opus` and `fast on`, because people type what they read in the file; `model_work` is refused like any unknown key.
- Decided: FAST is written to config.local and every other key to config, because fast mode is a per-machine choice; a config write that config.local still overrides prints a warning naming the local value.
- Decided: `set` also refuses a PROVIDER outside claude-code, grok-build, cursor, openai, generic or "" and any value with a newline, because both would write a line no script reads correctly.
- Decided: the one precedence statement says "key by key" (environment, then config.local, then config; MODEL_<ROLE> beats MODEL_DEFAULT; tier default fills an empty result), because lib.sh resolves config MODEL_WORK ahead of config.local MODEL_DEFAULT, and "inside each layer" alone would misstate that. It lives in help/config.md and the config header; DOCUMENTATION.md points to `help config`.
- Decided: `show` labels a role's source through sprintbias_cfg, so an empty `MODEL_X=` in config.local that clears config's pin reads as the next layer, not as the cleared config pin (model.sh labelled it wrong).
- Decided: the walk now writes through `cmd_set`, so it prints one saved line per key and the same config.local warning as `set`.
- Decided: prose "with fast on / fast off" in shipped help became "in fast mode / steady mode", so the Done-when grep holds and no line reads like the retired command.
- Decided: smoke-grok-spine.sh, test-grok-provider.sh, test-crew.sh, the shipped crew template and provider-reality.md now name `config show` / `config models`, because they called or cited the retired commands.

### Edges found
- precedence: an empty `MODEL_CHAT=` in config.local over a config pin: `show` now names the fallback layer (test-config.sh "empty local pin clears config's pin").
- input: a value with `|`, `&`, `\` is written as typed; a two-line value is refused.
- arity: `config set KEY` (no value) and `config set KEY a b` exit 1; `config set KEY ""` clears.

### Assumptions
- The bare walk in a real terminal behaves as the pseudo-terminal run did (Signoff (human) checks it).

### Notes for others
- CHANGELOG.md ## Unreleased ### Fixed still has #705's bullet naming `./sprint.sh model set crew <model>`; that command ships retired in the same release, so the bullet could read `config set MODEL_CREW <model>`. Left as #705 wrote it.
- `bash docs/tests/smoke-grok-spine.sh` fails one check, "GROK_AGENT=1 → emit", here; the HEAD copy of the test fails it too (run inside a Claude Code session), so it predates this change.

### Files changed
- docs/sprintbias/scripts/config.sh
- docs/sprintbias/scripts/model.sh (deleted)
- docs/sprintbias/scripts/fast.sh (deleted)
- docs/sprintbias/help/config.md
- docs/sprintbias/help/model.md (deleted)
- docs/sprintbias/help/fast.md (deleted)
- docs/sprintbias/help/_registry
- docs/sprintbias/config
- docs/sprintbias/lib.sh
- docs/sprintbias/guides/crew.md
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/scripts/gate.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/plan-think.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/sprintbias/help/gate.md
- docs/sprintbias/help/crew.md
- docs/sprintbias/help/work.md
- docs/sprintbias/help/chat.md
- docs/sprintbias/help/polish.md
- docs/sprintbias/help/plan.md
- docs/crew/.TEMPLATE-crew.md
- sprint.sh
- setup.sh
- DOCUMENTATION.md

**Proof**: 2026-11-29 · bash docs/tests/test-config.sh && bash docs/tests/test-fast.sh && bash docs/tests/test-command-matrix-smoke.sh && bash docs/tests/test-help-resolve.sh && bash docs/tests/test-policy.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
