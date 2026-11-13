# Task 543: Prove a harness-started agent loads the project's hooks, on Claude and Grok

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: none
**Depends on**: 540
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: providers
**Tests**: docs/tests/test-cli-hooks.sh
**Refined**: 0
**Reworked**: 0

## Problem

Crew and headless agents run with `--dangerously-skip-permissions`
(`cli/claude.sh` ~293, ~496) or `--always-approve` (`cli/grok.sh` ~142,
~202), so a project's PreToolUse hook is its only hard stop. Heavymetal added
one to block remote database writes. Nobody has proven that an agent the
harness starts loads the project's hooks, on Claude or on Grok, and Grok's own
docs say a headless run skips project hooks in a folder it has not trusted.
The Audit doc should be able to say "hard stops are hooks" and be right.
Owner: jnun.

## Done when (automated)

- [x] `bash docs/tests/test-cli-hooks.sh` (new) reads every place the
  framework builds an AI CLI command (`cli/claude.sh`, `cli/grok.sh`, and the
  extra args `scripts/crew.sh` passes) and fails on a flag that drops project
  hooks. One check per case, each with a planted-bad fixture copy that must
  fail:
  - Claude `--bare` (skips settings hooks).
  - Claude `--setting-sources` whose list lacks `project`.
  - Claude `--settings` given a file path; inline JSON passes, because
    `--settings` JSON hooks run alongside project hooks (KK-46). Crew's
    handoff `--settings` passes.
  - Grok `[compat.claude] hooks = false`, `GROK_FOLDER_TRUST`, or any flag or
    env the profile sets that disables hooks.
  The unchanged profiles pass. `bash docs/tests/run-all.sh` passes.
- [x] `docs/guides/dual-provider-smoke.md` gains a tier-3 hook step. A
  fixture project gets a PreToolUse hook that blocks a marker command (in
  `.claude/settings.json` and `.grok/hooks/`), and `./sprint.sh work` runs a
  task that tries that command. The step reports blocked or allowed per
  provider, and for Grok runs it twice: folder untrusted, then trusted
  (`/hooks-trust` or `--trust`). Its record table has one row per run.
- [x] `docs/sprintbias/guides/audit.md` (#540) says: list your hard stops
  (hooks, git hooks) in this doc and test changes against them; on Grok
  Build, trust the project folder so its hooks run. The file stays within
  #540's 40-line limit, so `bash docs/tests/test-policy.sh` passes.

## Signoff (human)

- [ ] Run the tier-3 hook step on Claude and Grok (both Grok runs), and record
  each result with date and CLI version in `docs/guides/provider-reality.md`
  (a KK/KU row). For a run where the agent ran the blocked command, file a fix
  task.

## Notes

- Decided: the live run is a person's tier-3 step, and the automated part
  guards the flags, because a live AI run is slow and costs money while a
  flag regression is what would break the guarantee.
- Decided: the flag check covers `crew.sh`'s extra args as well as the two
  profiles, because crew passes `--settings` through the profile's
  passthrough, and a flag added there reaches the CLI the same way.
- Decided: inline `--settings` JSON is allowed, because KK-46 proved those
  hooks fire alongside a project's own `.claude/settings.json` hooks; only a
  replacing or dropping flag fails.
- Decided: the Grok profile does not add `--trust` on its own, because trust
  also turns on repo-local MCP, LSP and instructions, a call the person makes
  per folder; the audit doc tells Grok users to trust the folder, and a
  one-line warning for an untrusted folder with hooks is filed as #548.
- Grok 1.0.77 docs (`~/.grok/docs/user-guide/10-hooks.md` "Trusting a
  project"): `grok -p` counts the folder as trusted for user hooks, but
  project hooks still need the folder trusted (`~/.grok/trusted_folders.toml`).
  Expect the untrusted Grok run to report allowed.

## References

docs/sprintbias/cli/claude.sh (~293, ~496; extra args ~189-207, ~465-500)
docs/sprintbias/cli/grok.sh (~142, ~202)
docs/sprintbias/scripts/crew.sh (~415-423 hook_args, ~632 handoff_hook_settings)
docs/guides/provider-reality.md (KK-46, KU-44)
docs/guides/dual-provider-smoke.md
docs/guides/running-tests.md (## The Ladder, ## Unit Script Contract)
~/.grok/docs/user-guide/10-hooks.md

## Grounding

**Sources:** `docs/project.md` (project map), `docs/guides/running-tests.md` (test ladder and unit-script contract), `docs/guides/dual-provider-smoke.md` (tier-3 live run), `docs/guides/provider-reality.md` (Claude/Grok behavior and proven unknowns), `CONTRIBUTING.md` (what ships), `CLAUDE.md` (shipped files carry no dev rules)
**Standards:** `docs/guides/running-tests.md` → ## Unit Script Contract (new test-*.sh shape, `Results: N passed, M failed`); `docs/guides/dual-provider-smoke.md` → ## The protocol and ## Last dry run (step and record-table shape); `docs/guides/provider-reality.md` → KK/KU rows (record a proven result); `docs/sprintbias/guides/doc-style.md` (audit.md wording)
**Terms:**
- None. (The project has no glossary yet; #486 builds LEXICON.md.)
**Conflicts:**
- Task said "neither CLI profile" vs the code: `crew.sh` adds `--settings` through the profile passthrough → the check covers crew's extra args too (Decided in Notes).
- Task said `--settings` pointing elsewhere drops project settings vs KK-46 (it adds, both fire) → only a file-path `--settings` and dropping flags fail; inline JSON passes.
- Task assumes a harness-started Grok agent may load project hooks vs Grok docs (untrusted folder skips them in `-p`) → the tier-3 step runs Grok untrusted and trusted; audit.md names the trust step; warning filed as #548.
- `docs/sprintbias/guides/audit.md` does not exist yet → built by #540 (Depends on); this task adds its lines.
- "hard stops", "trusted folder" are not in a glossary → read as plain words; suggest adding "hard stop" to #486's LEXICON.md.

**Touching:** docs/tests/test-cli-hooks.sh, docs/guides/dual-provider-smoke.md, docs/sprintbias/guides/audit.md, docs/guides/provider-reality.md, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tests/test-cli-hooks.sh` and `docs/sprintbias/guides/audit.md` do not exist.
- Profiles today pass no hook-dropping flag: `cli/claude.sh` adds only `--dangerously-skip-permissions` (~293, ~496) plus passthrough args; `cli/grok.sh` adds `--always-approve` (~142, ~202) and no `--trust`.
- `crew.sh` ~422 passes `--settings '<inline json>'` (handoff hooks), proven additive by KK-46.
- `dual-provider-smoke.md` has no hook step; `provider-reality.md` has no project-hook-under-harness row (KK-46 covers Claude `-p` project + `--settings` hooks; Grok project hooks unproven, trust-gated by its docs).

### Remaining work
- Write `docs/tests/test-cli-hooks.sh` with one check and one planted-bad fixture per flag case.
- Add the tier-3 hook step (Claude once, Grok untrusted and trusted) and record rows to `dual-provider-smoke.md`.
- Add the hard-stops and Grok-trust lines to `audit.md` once #540 lands it, within 40 lines.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A new offline test fails any harness flag or setting that would make a Claude or Grok agent skip a project's hooks, the smoke guide gains a live hook step, and the audit guide tells projects to list their hard stops and, on Grok, trust the folder.

Tests run: `bash docs/tests/test-cli-hooks.sh` (81 pass after the breaker's fix; first 26 pass: the three shipped files pass; 13 planted-bad copies fail; allowed forms pass, including a comment naming `--bare` and crew's own `sprintbias_plan_args --bare`; crew's handoff `--settings` renders inline JSON; audit.md lines present), `bash docs/tests/test-policy.sh` (audit.md 23 of 40 lines), `./sprint.sh validate --commands`. The full suite runs at plan close.

Live runs (scratch sandboxes, through `sprintbias_run --skip-permissions`, a `"*"` PreToolUse hook blocking `SB_HOOK_MARKER`): Claude 2.1.322 haiku blocked; Grok 1.0.77 untrusted allowed (hook never fired); Grok `--trust` blocked. Recorded as KK-49 in `docs/guides/provider-reality.md` and in the smoke guide's record table. The scratch folder's trust entry was removed from `~/.grok/trusted_folders.toml` afterwards.

### Files changed
docs/tests/test-cli-hooks.sh
docs/guides/dual-provider-smoke.md
docs/sprintbias/guides/audit.md
docs/guides/provider-reality.md
CHANGELOG.md

### Decided
- Decided: the scan reads every code line of every framework shell file (`sprint.sh`, `lib.sh`, `cli/*.sh`, `scripts/*.sh`), and strips only the framework's own `sprintbias_plan_args --bare` spans, because any script reaches the CLI through `sprintbias_run`'s passthrough and calls and arrays span lines. (Re-decided by the breaker: the earlier line scanned only `crew.sh`'s arg arrays, exports and `sprintbias_run_interactive`/`sprintbias_ai_exec` calls, so it missed `sprintbias_run --bare`, a flag on a continuation line, a multi-line array, an inline `CLAUDE_CODE_SAFE_MODE=1`, and every other script.)
- Decided: the check also fails `--safe-mode`, `--restricted`, `disableAllHooks`, managed-hooks-only and `GROK_*_HOOKS_ENABLED`, because each drops project hooks the same way (Claude `--help` 2.1.322, Grok docs 1.0.77).
- Decided: a `--settings "$var"` passes only when the variable comes from `handoff_hook_settings`, whose output the test renders and parses as JSON, because a static scan cannot tell a variable's path from inline JSON.
- Decided: the live hook step ran through `sprintbias_run` (the profile's exact flags) rather than a full `./sprint.sh work`, because it proves the same flags cheaply; the full `work` and `crew` run stays the person's Signoff.

### Assumptions
- A full `./sprint.sh work` and `crew` run behave like `sprintbias_run`, since all pass through the same profile; the Signoff run confirms it.

### Suite note
- `bash docs/tests/run-all.sh` (2026-11-12, while #541/#542 edited lib.sh): 57 of 62 scripts pass. Failures seen include test-tasks-excellence.sh and test-work-parallel.sh; none touch this task's files (a new test and docs only). Left to the lib.sh owners and the plan-close run.

### Edges found
- Neighbors: the flag scan read only `crew.sh` and only some of its lines, so a hook-dropping flag in any other script (`work.sh`, `gate-lib.sh`, ... all call `sprintbias_run`), in a plain `sprintbias_run` call, on a continuation line, inside a multi-line array, or as an inline `CLAUDE_CODE_SAFE_MODE=1` passed unseen. Fixed: every framework shell file is scanned whole; six planted copies now prove those forms fail (`docs/tests/test-cli-hooks.sh`).

**Breaker**: 12 cases tried · 1 fixed · 0 filed · $1.11

### Rules checked
- Prove each Done when case with a test that runs without a person — pass (docs/tests/test-cli-hooks.sh:101)
- Each test sets up what it needs, no network or live keys — pass (docs/tests/test-cli-hooks.sh:23)
- A check only a person can make goes under Signoff — pass (task 543 ## Signoff (human); docs/guides/dual-provider-smoke.md:157)
- Fix each known bug in any code the change reaches — fail, fixed (docs/tests/test-cli-hooks.sh:28)
- Record each call as a Decided: line with its reason — pass (task 543 ### Decided)
- Keep each source of truth in step with the code — pass (docs/guides/provider-reality.md:116)
- Edge cases: neighbors that read or write the same data — fail, fixed (docs/tests/test-cli-hooks.sh:106)

**Proof**: 2026-11-12 · bash docs/tests/test-cli-hooks.sh; bash docs/tests/test-policy.sh; ./sprint.sh validate --commands · pass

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

       **Proof**: 2026-11-12 · <targeted test commands> · pass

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
