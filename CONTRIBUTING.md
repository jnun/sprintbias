# Contributing to SprintBias

SprintBias is a file-based project-management system that installs into other
people's projects. This repo also uses SprintBias to track its own work; that
work never ships.

## Setup

```bash
git clone git@github.com:jnun/sprintbias.git && cd sprintbias
```

No build step or packages. You need `bash`, `git`, and `python3`; the AI
commands also need Claude Code (`claude`) or Grok Build (`grok`).

## How a change reaches users

```
docs/  ──./ship.sh──▶  src/  ──./setup.sh──▶  user's project
(edit + test here)     (distribution mirror)   (installed)
```

- **`docs/`** is live: `./sprint.sh` runs `docs/sprintbias/scripts/` directly,
  so a saved change works at once.
- **`src/`** is the package `setup.sh` installs from, filled by `./ship.sh`. It
  mirrors `docs/sprintbias/` plus the root `sprint.sh`, `DOCUMENTATION.md`,
  `GETSTARTED.md` and the `.TEMPLATE-*` files, bumps `src/VERSION`, rolls the
  changelog, and byte-verifies the mirror. New files under `docs/sprintbias/`
  ship automatically; edit `ship.sh`'s manifest only for a new distributable
  path elsewhere. Preview with `./ship.sh --dry-run`.
- **`./setup.sh`** installs `src/` into a project. Re-running it updates the
  framework and keeps the user's work and ID counters.

## Repo map: what ships

**If you can't point to a file under `src/`, it does not ship.** When in doubt,
it doesn't.

| Path | Ships? | What it is |
|------|--------|------------|
| `docs/sprintbias/` | yes, via `ship.sh` | The framework; `help/_registry` is the command catalog |
| `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md` | yes, via `ship.sh` | Launcher, user manual, onboarding guide |
| `docs/*/.TEMPLATE-*` | yes, via `ship.sh` | Work-item templates; `create-*.sh` reads the `docs/` copy |
| `src/CLAUDE.md`, `src/AGENTS.md`, `src/.cursorrules`, `src/.windsurfrules`, `src/.github/` | yes, edit in `src/` | AI pointers and GitHub templates; no `docs/` copy |
| Everything else under `docs/` (`tasks/`, `plans/`, `bugs/`, `features/`, `ideas/`, `crew/`, `history/`, `tests/`, `guides/`, …) | folder only | Our own work, test suite, and maintainer guides; users get the folders empty |
| `setup.sh`, `install.sh`, `ship.sh` | no | Installer, curl bootstrap, mirror tool |
| Root `CLAUDE.md`, `README.md`, `CONTRIBUTING.md`, `CHANGELOG.md` | no | Development support |

The AI pointers stay a few lines pointing at `DOCUMENTATION.md`, because users
own those files in their projects. The pointer text a user actually receives
comes from `pointer_block` in `setup.sh`.

## Making a change

1. **Edit the live file**: under `docs/`, `setup.sh`, or a `src/` pointer file.
   Guides follow [doc-style.md](docs/sprintbias/guides/doc-style.md).
2. **Run it**: the real `./sprint.sh` command, `./sprint.sh validate
   --commands`, and the test scripts for what you changed (the task's
   **Tests** and their neighbors). The full suite (`bash docs/tests/run-all.sh`)
   runs once at plan close (`promote plan:N`) or by the maintainer before
   `./ship.sh`; a task's worker leaves it to them. The full ladder is
   [docs/guides/running-tests.md](docs/guides/running-tests.md).
3. **Keep the surfaces in step** in the same change:
   - A user-facing command (added, renamed, retired, new flag) →
     `help/_registry`, its `help/<cmd>.md`, `DOCUMENTATION.md`, and
     [docs/guides/command-matrix.md](docs/guides/command-matrix.md). Check with
     `./sprint.sh validate --commands`, and `--docs` for help flags.
   - Provider or dual-host behavior (CLI profile, tool map, emit, subagents,
     model resolution, install tier), or a known unknown you proved →
     [docs/guides/provider-reality.md](docs/guides/provider-reality.md).
   - A prompt fragment in `lib.sh` → it carries the output contract the shell
     reads and a `sprintbias_policy` line; the judgment behind it lives once in
     the phase guide (`build.md`, `test.md`, `audit.md`). Keep
     `docs/tests/test-policy.sh` under its word cap.
4. **Log user-facing changes**: one plain-language bullet under `## Unreleased`
   in `CHANGELOG.md` (`### Added`, `### Changed`, or `### Fixed`). Internal
   refactors need none.
5. **Ship** (maintainer): `./ship.sh`, then check a fresh install. A broken
   install blocks the release.

   ```bash
   mkdir -p /tmp/test-sprint && ./setup.sh /tmp/test-sprint
   (cd /tmp/test-sprint && ./sprint.sh status)
   rm -rf /tmp/test-sprint
   ```

6. **Commit** (maintainer). `ship.sh` prints a suggested message.

Agents do steps 1–4, then stop.

## Tracking our own work

Create items with `./sprint.sh newtask "..."` (or `newbug`, `newidea`,
`newfeature`, `newplan`); they assign IDs and apply the templates. A task's
folder is its status (`backlog → next → doing → review → done`, or `blocked/`).
Agents move tasks as far as `review/` with:

```bash
git mv SRC DEST || mv SRC DEST
```

Plain `mv` covers a new, untracked file. `./sprint.sh promote <id>` takes a
task whose Tests pass on to `done/`; `promote --accept` stays the human's.
`./sprint.sh status` shows where everything stands and ends with the next
command; `./sprint.sh help <command>` covers each one.

Here the framework builds itself, so give a `work` or `promote` run the
checkout to itself. A run keeps the `work.sh` it started with, so framework
changes that land mid-run take effect in the next run. A second queue `work`
or full `promote` in the same checkout stops and names the live one; run it in
a separate clone.
