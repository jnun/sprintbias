# Project Profile

**Language:** Bash (3.2-safe, macOS + Linux) with Python 3 stdlib helpers (`docs/sprintbias/scripts/handoff.py`, `docs/sprintbias/scripts/prettydoc.py`, learn demos in `docs/sprintbias/learning/`) and Markdown
**Framework:** None: plain shell CLI, no packages or build step; AI runs through the Claude Code / Grok Build profiles in `docs/sprintbias/cli/`
**Tests:** `docs/tests/` — test-*.sh bash suite (sandboxed mktemp project, stub AI CLI, ends `Results: N passed, M failed`); heavier smoke-*.sh run by the emit tier
**Style:** `docs/sprintbias/guides/doc-style.md` for docs; scripts run `set -euo pipefail` and stay bash 3.2 safe
**Error handling:** `set -euo pipefail` per script; `docs/sprintbias/lib.sh` is sourced and guards field reads against `set -e`; optional tools warn and fall back
**Patterns:** shared helpers in `docs/sprintbias/lib.sh`; the files are the source of truth: folder = status, moved and deleted through git when present (`git mv || mv`, `git rm || rm`), staging and commits left to the person; commands defined once in `docs/sprintbias/help/_registry`

## Code
**Structure:** `src/` the product, edited and tested here: `src/docs/sprintbias/` framework (scripts/, ai/ prompts, help/, cli/, guides/, standards/ library, learning/ demo, shell/ AI status line), `src/sprint.sh` launcher, manual and templates · `docs/sprintbias/` and root `sprint.sh` the installed copy that runs this repo, changed only by `release.sh` · `setup.sh` / `install.sh` installer · `docs/tests/` suite · `docs/guides/` maintainer guides · `docs/tasks/`, `docs/plans/`, `docs/bugs/`, `docs/ideas/`, `docs/features/`, `docs/crew/`, `docs/history/` our own work (never ships)
**New code goes:** command scripts in `src/docs/sprintbias/scripts/`, helpers in `src/docs/sprintbias/lib.sh` or a topic `*-lib.sh` in `src/docs/sprintbias/scripts/` that every caller sources, prompts in `src/docs/sprintbias/ai/`, help in `src/docs/sprintbias/help/`, workflows in `src/.github/`, tests as test-*.sh in `docs/tests/` (they exercise `src/`); the AI pointer text is the pointer_block function in `setup.sh`

## Commands
**Run:** `./sprint.sh status`
**Test:** `bash docs/tests/run-all.sh` — the full suite (tier 1; `--emit` adds the smoke tier 2); the same command is TEST_SUITE in `docs/sprintbias.conf`
**Test one:** `bash docs/tests/test-<name>.sh` — each test script runs alone
**Lint:** `./sprint.sh validate && bash docs/tests/test-commands.sh` (tier 0; `bash docs/tests/test-docs.sh` for help flags)
**Build:** `./release.sh` installs `src/` into this repo (`./release.sh --dry-run` previews)

## Sources of truth
**Contributing:** `CONTRIBUTING.md` — repo map (what ships) and change steps
**Manual:** `DOCUMENTATION.md` — product manual for users' projects
**Tests:** `docs/guides/running-tests.md` — tiers 0–3 test ladder and unit-script contract; tier 3 live smoke: `docs/tests/smoke-live-dual-provider.sh`
**Commands:** `docs/sprintbias/help/_registry` — command catalog; surfaces cross-checked in `docs/guides/command-matrix.md`
**Providers:** `docs/guides/provider-reality.md` — Claude/Grok behavior and proven unknowns
**Standards:** `docs/guides/standards-refresh.md` — how the maintainer keeps `docs/sprintbias/standards/` current
**Instructions:** `CLAUDE.md` — agent instructions the project owns

## Policy
**Build:** `CLAUDE.md` (## Human-owned actions) — rules every change keeps
**Test:** `docs/guides/running-tests.md` — how we prove work

## Environments
**Local:** no setup beyond bash, git, python3 and claude or grok; personal overrides in `docs/sprintbias.local.conf` (gitignored)
**CI:** `.github/workflows/` — task↔issue and label↔status sync only; no test CI
**Deploy:** `./release.sh` on main → `src/`, a fresh-install check, then it commits, tags, pushes and creates the GitHub Release — human-owned (maintainer), as are other commits, pushes and `./sprint.sh sync`

**Checked:** 2026-12-11 @ 1672768239

## Known edges

- Bash 3.2: a `case` pattern or an apostrophe in a heredoc inside `$(…)`/`<(…)` breaks the parse; `wait -n` is missing; `\~` in a replacement keeps the backslash; `read -t` fired inside a trap abandons it. Build rows and fixtures outside command substitution and run touched scripts under `/bin/bash`. (#562, #589, #632, #640, #700, #733)
- Signals: a `&` job of a non-interactive shell starts with SIGINT ignored and keeps it through `exec` and `script(1)`, so Ctrl-C cases fail there; run in the foreground or through `pty_run`/run-all's shim. A lost terminal sends HUP twice; cleanup traps must not re-enter and must remove their temp files. (#627, #628, #632, #640, #648, #649, #654)
- Environment: an exported `SPRINTBIAS_*` (`SPRINTBIAS_FAST=on`, `SPRINTBIAS_CLI`) changes work, loop and crew paths; tests unset inherited `SPRINTBIAS_*`, and the repo config pins `PROVIDER`, so a Grok case sets `SPRINTBIAS_PROVIDER=grok-build`. (#516, #584, #586, #589)
- Platform: macOS SIP hides `/bin` and `/usr/bin` programs' environment from `ps -E` (tests probe and skip), so a worker leftover that is an Apple binary (`/bin/sleep`, `/bin/bash run-all.sh`) is reached only through the tool-shell group record; Debian's C locale matches bytes, so a class of multibyte marks needs an alternation. (#629, #639)
- Test harness: a test that evals a lib.sh function loads lib.sh first (`set -u`); backticks inside a double-quoted needle run as a command; `grep -qF "- x"` needs `--` on BSD grep; a script saved while it runs breaks the run that reads it. (#481, #554, #628, #666)
- Timing and load: `run-all.sh` prints a `slow:` line for any script over its 60 s budget; outside load (other live sessions, a VM, Spotlight) stretches scripts about 2–3× their alone time, so read timing from a quiet run; `test-live-progress.sh` and `test-chat.sh` "quit: no prefetch" flake under that load and pass alone. (#481, #633, #656, #878, #883)
- Fences (`test-proof.sh`): plain, indented, tilde and info-string fences; a two-backtick run is text; a closer matches its opener; a real fence hides proof, and the task index and `status <id>` count the same. (#554)
- Parsing rules-checked and breaker lines (`test-rules-checked.sh`): em or ASCII dashes, dashes inside evidence or notes, and verdict-like words (`fail closed`, `pass-through`) keep rule, verdict, evidence and held fix id apart; `- Vague — passes mostly` is skipped. (#545, #564, #565)
- Map and pointer forms: bulleted Policy lines read; a `./` prefix is dropped; a `../` link resolves from its citing file; a section name with parentheses stays whole; a map naming the framework guide itself is read once. (#540, #542)
- Edges lifting (`test-edge-cases.sh`): a case wrapped onto indented lines under ### Edges found joins whole into ## Known edges. (#552)
- Status line and hook (`test-shell.sh`): tests clear `NO_COLOR`, `CLAUDE_CONFIG_DIR`, `GROK_HOME`; session ids are plain names; two installs leave one line and hook per tool; Grok inline TOML stays valid; one tool's refusal never stops the other. (#395)
- Ordering: a function defined or loaded after its first top-level use dies with "command not found"; keep helpers above the startup sweep and source gate-lib.sh before use. (#630, #641)
- Performance: a grep per hold lookup pushed plan check over its subprocess bound; keep hot lookups in bash. (#545)
- Emit mode: `work` prints the backlog/ prerequisite check and stops; the next run reads a skipped check as kept, and an edit brings it back (`test-work-backlog-prereq.sh`). (#736, #741)
- Import (`import-doc.py`): textutil `.docx` stores bullets as `•<tab>` text and writes no heading styles; empty, corrupt and missing inputs exit 1 with no folder; repeat runs add `-2`, `-3`. (#620)
