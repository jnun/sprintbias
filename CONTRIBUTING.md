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
docs/  ──./release.sh──▶  src/  ──./setup.sh──▶  user's project
(edit + test here)     (distribution mirror)   (installed)
```

- **`docs/`** is live: `./sprint.sh` runs `docs/sprintbias/scripts/` directly,
  so a saved change works at once.
- **`src/`** is the package `setup.sh` installs from, filled by `./release.sh`. It
  mirrors `docs/sprintbias/` plus the root `sprint.sh`, `DOCUMENTATION.md`,
  `GETSTARTED.md` and the `.TEMPLATE-*` files, bumps `src/VERSION`, rolls the
  changelog, and byte-verifies the mirror. New files under `docs/sprintbias/`
  ship automatically; edit `release.sh`'s manifest only for a new distributable
  path elsewhere. Preview with `./release.sh --dry-run`.
- **`./setup.sh`** installs `src/` into a project. Re-running it updates the
  framework and keeps the user's work and ID counters.

## Repo map: what ships

**If you can't point to a file under `src/`, it does not ship.** When in doubt,
it doesn't.

| Path | Ships? | What it is |
|------|--------|------------|
| `docs/sprintbias/` | yes, via `release.sh` | The framework; `help/_registry` is the command catalog |
| `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md` | yes, via `release.sh` | Launcher, user manual, onboarding guide |
| `docs/*/.TEMPLATE-*` | yes, via `release.sh` | Work-item templates; `create-*.sh` reads the `docs/` copy |
| `src/.github/` | yes, edit in `src/` | GitHub workflows and issue/PR templates; no `docs/` copy |
| `pointer_block` in `setup.sh` | yes, written at install | The one AI pointer text: `CLAUDE.md` and `AGENTS.md` (Cursor, Windsurf and Copilot read `AGENTS.md`) |
| Everything else under `docs/` (`tasks/`, `plans/`, `bugs/`, `features/`, `ideas/`, `crew/`, `history/`, `tests/`, `guides/`, …) | folder only | Our own work, test suite, and maintainer guides; users get the folders empty |
| `docs/sprintbias.conf`, `.local.conf`, `.state` | no | This repo's own settings and ID counters; `setup.sh` writes each project its own |
| `setup.sh`, `install.sh`, `release.sh` | no | Installer, curl bootstrap, mirror tool |
| Root `CLAUDE.md`, `README.md`, `CONTRIBUTING.md`, `CHANGELOG.md` | no | Development support |

The AI pointers stay a few lines pointing at `DOCUMENTATION.md`, because users
own those files in their projects. `pointer_block` in `setup.sh` is their one
source; `src/` holds no copy.

## Making a change

1. **Edit the live file**: under `docs/`, `setup.sh`, or `src/.github/`.
   Guides follow [doc-style.md](docs/sprintbias/guides/doc-style.md).
2. **Run it**: the real `./sprint.sh` command, `bash
   docs/tests/test-commands.sh`, and the task's **Tests** until they pass (a neighbor
   script only when it answers a question about code you changed). The full suite (`bash docs/tests/run-all.sh`)
   runs once at plan close (`ship plan:N`) or by the maintainer before
   `./release.sh`; a task's worker leaves it to them. The full ladder is
   [docs/guides/running-tests.md](docs/guides/running-tests.md).
3. **Keep the surfaces in step** in the same change:
   - A user-facing command (added, renamed, retired, new flag) →
     `help/_registry`, its `help/<cmd>.md`, `DOCUMENTATION.md`, and
     [docs/guides/command-matrix.md](docs/guides/command-matrix.md). Check with
     `bash docs/tests/test-commands.sh`, and `bash docs/tests/test-docs.sh`
     for help flags.
   - Provider or dual-host behavior (CLI profile, tool map, emit, subagents,
     model resolution, install tier), or a known unknown you proved →
     [docs/guides/provider-reality.md](docs/guides/provider-reality.md).
   - A prompt fragment in `lib.sh` → it carries the output contract the shell
     reads and a `sprintbias_policy` line; the judgment behind it lives once in
     the phase guide (`build.md`, `test.md`, `audit.md`). Write it by
     [doc-style.md](docs/sprintbias/guides/doc-style.md) ## Instructions;
     `bash docs/tests/test-policy.sh` checks it.
4. **Log user-facing changes**: one plain-language bullet under `## Unreleased`
   in `CHANGELOG.md` (`### Added`, `### Changed`, or `### Fixed`). Internal
   refactors need none.
5. **Ship** (maintainer): `./release.sh`. It runs no git; it asks GitHub
   through `gh` (signed in). It runs once the current version is published,
   `src/VERSION` matches `main` on GitHub, and the next tag is free; anything
   else stops it before any file changes. It runs two gates, and either one
   failing stops the release before the version bump:
   - **Suite gate**, before the mirror: a green `bash docs/tests/run-all.sh`
     on these exact files leaves `docs/tmp/run-all.pass`, which counts as
     green; without a current one, `release.sh` runs the suite itself.
   - **Install gate**, after the mirror: `setup.sh` installs the new `src/`
     into a temp folder, then `./sprint.sh status` and `./sprint.sh --version`
     run there.

   `./release.sh --dry-run` reports both gates and runs neither.

6. **Commit, push, publish** (maintainer). Commit the release and push
   `main` yourself, then run `./release.sh publish`. It reads `main` on
   GitHub, and `gh` creates the tag `v<VERSION>` on its latest commit and the
   GitHub Release with that commit's CHANGELOG section. Only what is pushed
   to `main` can publish; a branch never does. `release.sh` runs no git. Installs call the
   sync workflows at that tag, and the next `./release.sh` stops until the
   current version is published.

Agents do steps 1–4, then stop.

Try things outside the tracked tree: a trial install, experiment or scratch file
goes in `docs/tmp/` (`./setup.sh docs/tmp/try-x`), which git ignores, so nothing
temporary reaches a commit. Root `tmp/` stays the developer's own.

## Tracking our own work

Create items with `./sprint.sh newtask "..."` (or `newbug`, `newidea`,
`newfeature`, `newplan`); they assign IDs and apply the templates. A task's
folder is its status (`backlog → next → doing → review → done`, or `blocked/`).
Agents move tasks as far as `review/` with:

```bash
git mv SRC DEST || mv SRC DEST
```

Plain `mv` covers a new, untracked file. The files are the source of truth: the
framework moves and deletes through git when present (`git mv || mv`,
`git rm || rm`) and leaves staging and commits to the person.
`./sprint.sh ship <id>` takes a task whose Tests pass on to `done/`;
`ship --accept` stays the human's.
`./sprint.sh status` shows where everything stands and ends with the next
command; `./sprint.sh help <command>` covers each one.

Here the framework builds itself, so give a `work` or `ship` run the
checkout to itself. A run keeps the `work.sh` it started with, so framework
changes that land mid-run take effect in the next run. A second queue `work`
or full `ship` in the same checkout stops and names the live one; run it in
a separate clone.
