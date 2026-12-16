# Running Tests

How to prove a change to SprintBias itself works. For maintainers and agents
working in this repo; it never ships. A user's own project follows the product
rule in `docs/sprintbias/guides/test.md` ## Proving work: a task's **Tests**
while it is built, the full suite at plan close and before a release. Write docs here by [doc-style.md](../sprintbias/guides/doc-style.md).

## Two Kinds of Tests

Path					What it is											Who runs it
docs/tests/test-*.sh	Platform suite: bash scripts that test SprintBias	Maintainers and agents here
docs/tests/smoke-*.sh	Heavier smokes, run by the emit tier or by hand		Maintainers

The harness runs only the `.sh` scripts. `lib-*.sh` files are shared setup the
scripts source, and `user-testing.md` is the manual check on a real project.
They stay here: `docs/tests/` ships to a user's project as an empty folder.

The suite tests `src/`, the code being built. Every script sources
`lib-src.sh`, whose `SB_SRC` is this repo's `src/` (`src/sprint.sh`,
`src/docs/sprintbias/`, `src/DOCUMENTATION.md`, `src/GETSTARTED.md` and the
`src/docs/*/.TEMPLATE-*` files), and builds each board or sandbox from it; a
`src/` missing a piece stops the script in one line. `docs/sprintbias/` and the
root `sprint.sh` are the installed copy that runs this repo, changed only by
`./release.sh`, so a script reads them only when it tests the installed copy
itself and says so in a `# sb:tests-installed-copy <why>` line.
`test-tests-use-src.sh` guards the rule.

## The Tests Field

A task names the suite scripts that prove it. `./sprint.sh proof <id>` runs
them to write its **Proof** line, and `./sprint.sh ship <id>…` runs them to
close each task it names.

Rule		Meaning
Write		Tests: docs/tests/test-plan-lifecycle.sh in the task header (legacy Proven by still reads)
Values		none (your sign-off) or one or more scripts under docs/tests/ or a config TEST_ROOTS folder, comma-separated; words after a script are its arguments
Close		Every listed script green moves the task from review/ to done/
Set it		When a real script proves the Done when, including one written in the same change
Leave none	When no script proves it yet

**References** lists what you read while building; **Tests** is what proof and ship run.

## The Ladder

Run from the repo root, cheapest first. Stop and fix at the first red tier.

Tier		Cost		What it proves								Command
0 Integrity	seconds		Task graph and command surfaces agree		./sprint.sh validate && bash docs/tests/test-commands.sh
1 Unit		several min	Every test-*.sh, offline, in parallel					bash docs/tests/run-all.sh
2 Emit		+1 min		Unit plus the Grok spine smoke			bash docs/tests/run-all.sh --emit
3 Live		a few min	Real work under Claude and Grok			LIVE_SMOKE=1 bash docs/tests/smoke-live-dual-provider.sh

After a code change an agent runs tier 0 and the task's **Tests**; tier 1 runs
at plan close (the plan's test task runs the full suite, `TEST_SUITE` in
`docs/sprintbias.conf`, and `ship plan:N` waits on its pass) and before a release. Before a plan closes, run 0 through 2, and tier 3 when the change touches providers, setup or the spine.

```bash
./sprint.sh validate              # task IDs, Depends on / Dependents tokens, duplicates
bash docs/tests/test-commands.sh  # registry, dispatch, help pages and manual agree
bash docs/tests/test-docs.sh      # help pages match script flags
bash docs/tests/test-github-sync.sh  # GitHub workflow YAML, no GitHub call
bash docs/tests/run-all.sh        # tier 1
bash docs/tests/run-all.sh --emit # tier 2
bash docs/tests/test-sprint.sh    # one script
```

A script passes when it exits 0 and ends `Results: N passed, 0 failed`.
`run-all.sh` exits non-zero when any script fails. Each script runs with no
stdin, without the caller's `SPRINTBIAS_*` settings, and under a cap of
`RUN_ALL_TIMEOUT` seconds (400; `0` turns it off), so a script that waits on
a key or hangs fails by name instead of stalling the suite. At the cap, or on
Ctrl-C, the script's whole process tree stops, so nothing it started lingers.

Scripts run in parallel, one per job slot: `-j N` (or `RUN_ALL_JOBS`) sets the
count, the CPU count by default, and `-j 1` runs one at a time. Each script's
output is buffered and printed whole, in discovery order, with its elapsed and
CPU seconds on its `script OK` / `script FAIL` line (`· 12s · 8s CPU`); totals,
the failed list and the exit code are the same at any job count. The slowest
scripts start first, by the last run's times in `run-all-times` under
`docs/tmp/` (one `ELAPSED NAME CPU` line per script). `--slowest` adds the ten
slowest after the totals; start there when the suite grows slow.

Each script has a budget of 60 CPU seconds (user + system, the processes it
starts included) in a full run at the default job count, the run that the
plan's test task, plan close and release wait on. CPU time measures what a
script costs and barely moves when the machine is busy; elapsed time doubles
under load. A script over it gets one line after the totals,
`slow: <script> <N>s CPU (budget 60s)`, costliest first; `RUN_ALL_BUDGET` sets
the budget in whole CPU seconds (`0` turns it off). The line is a warning and
leaves the exit code; the cap stays the hard stop. The totals line ends with
the suite's elapsed time, its total CPU seconds and the load average at start
(`· 310s · 1450s CPU · load 3.2 on 10 cores`). A run started with load
above the core count adds `Busy machine: …`: its elapsed time does not count
against the budget. A measure the machine cannot give reads `unknown`, and the
warnings that need it are skipped.

Bring a slow script back under budget by waiting on events in place of fixed
sleeps, building a board once and copying it per case, and removing a case
another script already proves; every guard stays. Split a script that stays
over by section: shared setup goes in a `lib-*.sh` the parts source, each
section becomes its own `test-<name>-<part>.sh`, and each assertion keeps its
text. Read elapsed times from a run with no busy-machine note.

Scripts that drive `work.sh` with real sleeps and many process starts slow
each other down several times over when they run together, so they sit on the
`RUN_ALL_HEAVY` list at the top of `run-all.sh`, one per line with its reason.
At most `RUN_ALL_HEAVY_JOBS` of them (3; a whole number above 0) run at once,
slowest first within that limit; while those slots are full, the next light
script takes the free slot. The limit sits inside `-j`: `-j 1` still runs one
script at a time. Lower it on a small machine; raise it on a big one.

A script that cannot share the machine (a fixed port, a machine-wide `pgrep`,
writes outside its sandbox) goes on the `RUN_ALONE` list at the top of
`run-all.sh`, with a one-line reason, and runs alone after the parallel batch.
Fix the script when you can; list it only for a failure seen under `-j`.

A script that fails in the batch runs once more, alone, after it. One that
passes alone is listed under `Flaky` and does not fail the suite: it lost a
timing race on a busy machine, and a real defect fails alone too. A time-out
is not retried, and more than `RUN_ALL_RETRY_MAX` (5) failures reads as real
breakage, with no retries. A script that keeps showing up as flaky has a
timing check worth fixing.

The summary leads with each failing script, in discovery order: its cause and
the command to rerun it alone (`rerun: bash docs/tests/<name>`). The cause is
the script's first `FAIL`, `✗` or `not ok` line with the indented detail under
it (expected and actual, by the contract below), else its last output lines,
else `timed out after Ns`. A script that also fails alone shows the alone
run's cause; a flaky one shows none. `--fail-fast` stops at the first script
to fail: it launches no more, stops every running script's tree, skips the
alone retry and prints the summary with that cause, exit 1.

## Unit Script Contract

Rule		Do
Shell		Bash 3.2 safe; run touched scripts under /bin/bash on macOS
Counters	PASS and FAIL, final line Results: N passed, M failed, exit 1 on any fail
Sandbox		A mktemp -d project with a trap cleanup; never the live board
Framework	Copy, source or run the framework from $SB_SRC (lib-src.sh); the installed copy only in a script marked sb:tests-installed-copy
AI			A stub CLI on PATH or emit mode; no network in tiers 0-2; a faked AI step prints its result with stub_result from docs/tests/lib-work-stub.sh (test-ai-stub.sh guards it)
Terminal	Drive a pseudo-terminal only through docs/tests/lib-pty.sh: pty_run, then pty_tally before Results
Env		Unset inherited SPRINTBIAS_* at the start
Processes	Scope process checks to the script's own pids or a unique mark
Waits		Wait through wait_for CAP CMD… from docs/tests/lib-work-stub.sh: an event with a cap, never a fixed sleep
Coverage	The header comment says what the script covers
Timing		Assert event order (sequence numbers, a log's line order, or a marker the slow side writes only when it finishes), not elapsed seconds; speed is a count of work done; a duration the code promises (a timeout, a wake before a poll) is checked against a margin a loaded machine still meets

Discovery picks up every new `docs/tests/test-*.sh`. Copy an existing create or
validate test as the starting shape. Long protocols go in `docs/guides/`.

## Linux Before a Release

macOS bash 3.2 forgives what bash 5 rejects under `set -u`. Debian's default
C/POSIX locale matches bytes, so a character class of multibyte marks
(`[✓⚠·]`) eats one byte and misses the line; write an alternation
(`(✓|⚠|·)`) or one strip per mark instead. Run the suite in a Debian
container on a copy of the repo; a check that needs a missing shell (zsh)
skips itself.

```bash
docker run --rm -v "$PWD":/src:ro debian:bookworm-slim bash -c '
  apt-get update -qq >/dev/null && apt-get install -y -qq git python3 rsync procps >/dev/null
  cp -a /src /work && cd /work && git config --global user.email t@t && git config --global user.name t
  bash docs/tests/run-all.sh 2>&1 | grep -E "FAIL|Suite:"'
```

## Fresh Install

Edit and test in `src/`; `setup.sh` installs from it into a project, and
`./release.sh` installs it into this repo (`docs/sprintbias/`, the root
`sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md` and the templates). Running
`release.sh` is the maintainer's step; an agent stops after tier 2 and reports.
`release.sh` runs two gates, and either one failing stops the release before
the version bump and the install:

- **Suite gate**, before any change: a green full `bash docs/tests/run-all.sh`
  (unit or `--emit`) writes `run-all.pass` under `docs/tmp/`, a fingerprint of
  `src/`, the tests and `setup.sh`; a stamp matching the files now counts as
  green, and without one `release.sh` runs the suite itself. A red suite
  names the failing scripts and changes nothing.
- **Install gate**, after the suite gate: `setup.sh` installs the new `src/` into
  a temp folder, then `./sprint.sh status` and `./sprint.sh --version` run
  there. A failure prints the install output.

The bump needs no git or GitHub: install the new `src/` with `./setup.sh
<project>`. Publishing is optional and comes from `main` on GitHub only: the
maintainer commits and pushes `main`, then `./release.sh publish` tags the
latest commit on `main` `v<VERSION>` and creates the GitHub Release through
`gh`. `release.sh` runs no git.

`./release.sh --dry-run` reports both gates and runs neither. Tier 3 is one
command, described in [dual-provider-smoke.md](./dual-provider-smoke.md); it
needs real `claude` and `grok` on PATH, signed in.

## Plan Think Behavior

The unit suite proves plan think's prompt and report; only a real model shows
what it catches. After a change to `plan-think.sh`, run the live check: it
plants known flaws in a small plan (a member already done, a missing
dependency, a real one beside a shared file, a vague Done when, a repeated
Consequence, no Touching lines) and checks the files plan think leaves. It
costs about a dollar and a few minutes.

```bash
LIVE_SMOKE=1 bash docs/tests/smoke-live-plan-think.sh   # --keep keeps the project
```

Judge a prompt change by this check, not by the words in the prompt.

## Dependency Fixtures

The dependency glitch matrix is stress data for changes to **Depends on**,
**Dependents**, work holds and plan membership. It seeds ids 9000-9099, so run
it only under its own board folder or a temp copy.

```bash
bash docs/tests/fixtures/dep-glitch-matrix/seed.sh
bash docs/tests/fixtures/dep-glitch-matrix/check-inventory.sh
```

The catalog of cases is
[MATRIX.md](../tests/fixtures/dep-glitch-matrix/MATRIX.md).

## Full Pass Checklist

Paste this when asked to "test everything".

```text
[ ] 1. Repo root; git status read (commit only when asked)
[ ] 2. ./sprint.sh validate, bash docs/tests/test-commands.sh, bash docs/tests/test-docs.sh
[ ] 3. bash docs/tests/run-all.sh
[ ] 4. bash docs/tests/run-all.sh --emit
[ ] 5. Deps, work or graph touched: dep-glitch-matrix check-inventory.sh
[ ] 6. Run each changed command here: ./sprint.sh help <cmd>, ./sprint.sh <cmd>
[ ] 7. Setup, provider or ship path touched: ask the maintainer to run
       ./release.sh (it runs the suite and fresh-install gates)
[ ] 8. Before a release: oldest standard Updated: date over 90 days old
       runs the standards refresh first
[ ] 9. Report the tiers run, failures, and what was skipped and why
```

Step 8's oldest date comes from
`grep -rh '^Updated:' docs/sprintbias/standards | sort | head -1 | cut -d' ' -f2`; the routine is
[standards-refresh.md](./standards-refresh.md).

Inside an agent session, run commands in emit mode so no nested CLI starts.
A one-run provider flip is `./sprint.sh -g …` or `-c …`. Moving this repo's
own task files proves nothing; the suite does.

## Reporting

```text
Tier 1: FAIL
  test-no-stale-refs.sh: Results: 40 passed, 2 failed
  first failing assertion
Tier 2: SKIPPED (tier 1 red)
Tier 3: SKIPPED
```

A task or plan stays open while tier 1 is red. Fix the unit failure before
spending time on a live smoke.
