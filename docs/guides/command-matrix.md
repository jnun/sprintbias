# Command Matrix

How every SprintBias command earns its name.

A command that won't sit in one cell is the wrong command: fix the command,
not the matrix.

**One rule: the matrix changes with the command, on purpose.** When you create
or change a command on purpose (dispatch, registry, help, script, family,
flags, retirement), update its row in the same change; a retired name moves to
**Retired names**. When live behavior drifts from a row without such a change,
the row is the spec: file a backlog task to bring the command back. Pure
internals that never surface as a command need no row.

**This guide lives in `docs/guides/` (repo-only, never in `src/`).**
Provider edges (tools, models, emit) live in
[provider-reality.md](./provider-reality.md).

**Every command ends the same way:** one plain result line (what happened or
where things stand), then `Next: ./sprint.sh <command>`, optionally followed by
`   # why`. One command, the best next step, so a person copies it and an agent
runs or offers it. Lines above the pair name a command per item they list.

---

## The loop this surface exists to run

```
chat  →  plan start  →  work  →  ship plan:N
 │            │            │            │
 human      commit      automate      human
 decides    to next/    the queue,    signs off
                        then tests
```

Human judgment injects at **chat** and **ship plan:N**. Logic and automation
carry **plan** and **work**: each task lands on its tests and the breaker, and
each plan closes on its test task, whose failures go to the fix pass. Bare
`work` runs the spine from plan start to the person's sign-off. Everything else is mint, look, or keep.

---

## Two primitives

Prefix		Primitive	Meaning				Output
new*		Create		Mint a scaffold.	A new file, unfilled.
bare verb	Act			Run a process.		Work moved, or read.

`new` is a reserved namespace. Only creators wear it. Everything else is a
verb that does something. Family names **are** the archetype commands —
no abstract layer to translate.

---

## Five act families

Family	Interaction				Touches
chat	Human in the loop, Q&A	One item, one folder, or the board
plan	Decisive compose		The sprint (`next/` is the sprint)
work	Autonomous transform	Tasks in motion
look	Read-only				Surfaces state, no mutation
keep	Housekeeping			Integrity, config, sync

**`chat` shapes. `plan` acts. `work` does.**

- A plan is scaffolded by `newplan` (optional members: ids, ranges, `parent:N`, `from:N`, `backlog`). Work filed while reviewing plan N carries `**From plan**: N` (`newtask --from-plan N`); `plan done N` prints `newplan "…" from:N` to group it. A fix task filed by hand uses `newtask "<the defect>" --fixes N`: it writes `**Fixes**: #N` and `**Found by**: agent` inside an agent session (`sprintbias_in_agent_session`), else `person`.
  When members are pre-bound, fast-lane next step is `plan start` → `work`
  without full `chat plan` ceremony. Otherwise author with **`chat plan`**, then
  decisive plan verbs: `plan think` (optional critique), `plan start` (gate +
  commit to `next/`; `--commit-only` skips the AI gate). `work` then builds the
  plan and runs its test task; `ship plan:N` signs it off.
- There is no bare conversational `plan`. Authoring lives in `chat` so one
  engine owns every human-in-the-loop walk.
- The unit of work stays a **task** (file under `docs/tasks/`, created by
  `newtask`). `work` is the *verb* that executes the tasks in `next/` — not a rename of
  the noun.

---

## Target catalog

Only target names. No archaeology in this table.

**Several ids:** a command that acts on one task id takes several, space-separated
(`chat`, `ship`, `work`), and a repeated id runs once. An id-first argument list
is ids only, and a non-number in it prints the ids-only usage line; a word-first
form keeps its own arguments. Each command orders the ids by its own job:
`chat` talks them through in the order given, `ship` signs them off one at a
time in **Depends on** order, and `work` resolves them in **Depends on** order,
claims each task as it moves it into doing/ (another run leaves it alone until
this run ends), then runs them through the queue scheduler.

### Create — `new*`

Command				Mints
start [words] [file or folder…]	Idea, features and a first plan in one conversation (runs the new* steps); brings the person's files into docs/ideas/sources/ first
newidea [name]		Idea to refine (no name = AI Q&A; with name = template)
newfeature [name]	Feature spec (no name = AI Q&A; with name = template)
newtask				Task (the unit of work)
newplan				Plan (named list of task IDs; trailing ids / ranges / parent:N / from:N / backlog bind members)
newbug				Bug report (inbox)

### chat — shape with a human

Command					Does
chat \<id\> [\<id\> …]	Define / refine / split one task in conversation; several space-separated ids run one after another, each in a fresh session
chat \<folder\>			Sweep backlog / next — verdict-first sort; [p] files a task into an open or new plan (never starts it); the summary names each touched plan's next command
chat plan [id]			Author or refine a plan (plan id; bare = pick one); works plan think's decision checklist first, one line at a time
chat bugs				Sort bug inbox into backlog (fixed → delete, clear → task, unclear → task with an open question)
chat · chat sprint		The sprint walk: a shell preflight over next/ (broken and one-way edges, stage violations, stale markers, open questions, orphaned parents, cycles), one conversation walks the findings, then the chat next sweep; empty next/ names plan

One conversational engine. Target chooses depth; the method is always
Probe → Ground → Recommend → Open the floor. Decisions land in the durable
artifact, never only in the chat.

### plan — compose the sprint

Command						Does
plan think [id] [--model]	Automated critique of a plan, product first (laid out, solves the big problem, best ways in), then each member (elegant, efficient to build, provable, more antifragile); decides and applies each finding (each call in the file it governs), holds only goal questions in docs/tmp/plan-<id>_discuss.md and hands off to chat plan <id>
plan start [id] [--model]	First organizes the plan: one AI pass (MODEL_GATE) over every backlog/ and next/ member with the Shape block sets **Depends on** (each area built once, foundation first), merges a rebuild, gives each member a targeted check, ties each Done when to the Goal and turns each machine-provable Signoff (human) item into a Done when line, each a `- Decided:` line in the plan; the shell checks it (no Depends on cycle, a targeted check per member), one repair turn, else stops with nothing moved (a suite-only **Tests** line left after it warns and the start goes on); `Organized: unchanged since <time>` on an unchanged re-run and `--commit-only`. Then gates every workable member and commits into `next/` (deps must be in `next/` or moved with it; no hard size cap; warn over 10; `--model` pins the gate model); creates no human test: prints `Human test after the plan's tests: N checks` or `Human test: none needed` (the run makes the one human test once every member lands and the test task is green); adds the plan's test task (next/, listed last): after every member lands, it runs every member's tests, then the full suite, and each failure goes to the fix pass
plan check [id]				Passive health report (reads files, changes none, no AI) — computed plan state in the folder words (the word and note bare `plan check` prints: backlog / next / doing / review / done, plus a cause note), open · in review · signed off counts, flags for review/ without proof and open fix tasks, member lifecycle rollup, and per-member definition state (undefined / defined / in process / abandoned). A Shape block (lib.sh sprintbias_plan_shape, advice only) gives member count, critical path, widest set, overlap groups and `split` / `sweep` flags for oversized unmembers in review; plan start prints the same flags as warnings. A Needs you section prints each cause record (lib.sh sprintbias_plan_causes: held, failed, stalled, sent-back, missing, unproven) with the command that clears it; a Why section names each other unmember in review's reason from its files. Bare: one line per plan from lib.sh sprintbias_plan_summary, `plan N  <word>  <title>  (note)` in the folder words (backlog / next / doing / review / done; a cause keeps the word and names itself in the note, `next (held on #N: <question>)`), the same line status prints, and a Next ranked needs-you, doing (paused), review, next, backlog. Ends with a result line and Next: ./sprint.sh …. Exit 0 clean · 1 misuse · 3 a plan needs you (held on a decision, failed run, stalled claim, sent back 2+, missing file, review/ without proof). No moves, no AI (`plan-check.sh`)
plan done [id]				Retire — write the plan's history record to `docs/history/` and remove the plan file once every member is in `done/`; prints a changelog line

`next/` **is** the sprint. A plan file never moves; only member tasks do. A plan
file carries no status line (an old file's `**Status:**` line is ignored); the
plan reads in the folder words, computed from its members': every member in
`backlog/` is a plan `work` may start, one past `backlog/` reads started.
`plan done` retires the plan into a history record in `docs/history/` and
removes the file, never a stored DONE status.

### work — autonomous transform

Implements only. Never `git commit`, never `./release.sh` / version bump / install —
those stay with the developer (even when a task file names them).

Command							Does
work							Run everything forward to the person's sign-off (`pipeline.sh`): resume doing/, work next/ (backlog/ waits for `plan start` or `work plan N`) (`work.sh`), look again at most 3 more rounds (a plan's test task runs with no AI session, alone, once every other member lands: every member's tests, then the full suite; its failures go to the fix pass, whose fix tasks join the run, and it runs again starting with what failed), then the sign-off list (each plan's test task result and the fix tasks it filed / ready / needs you / commands). Bounds: a second CLI crash stops the run; `--hours N` caps it; `--safe` is retired (exits 1). `count N`, `--dry-run` and emit mode run only the queue
work \<id\>						Work ONE task by number (a bare number is always a task; with no task N but a plan N it exits 1 with `Did you mean: ./sprint.sh work plan N?`); auto-gate into next/ if out of frame, else re-run; unfinished prerequisites (backlog/, next/, doing/) are gated in and worked first, held only on review/-unproven, a Safety-hold person task (a safety risk or a decision only the person can make) or a cycle
work \<id\> \<id\> …				Work the named tasks and their prerequisite chains as one queue run restricted to them: the same scheduler orders them (tasks sharing Touching / Uses / Tests files run in sequence, the rest in parallel, so two never edit one file at once), each prerequisite runs first or its dependent waits, and each id gets a result line that says why it waits; `work <id> plan N` prints the usage line
work count N					Execute at most N tasks from next/ (replaces the old bare-number cap)
work --dry-run					List what this run would work, the `backlog/` prerequisites it would gate, and the person-only (`**Owner**: human`) tasks it leaves for you; moves nothing. Every work run skips person-only tasks and lists each with `ship --accept <id>`, and leaves a task whose **Crew** names a member to that member, naming it at run end (`work plan N` waits while a plan task depends on one)
work plan N						The same stages on plan N only (runs plan start first for backlog/ members), parallel by default at 2 jobs (`--steady` one at a time, `--jobs N`, `--fast` 4); the rest of next/ waits
work --no-break					Skip the breaker for this run. A finished task goes through one landing path: proof, files (each `### Files changed` path Touching, Uses and Tests leave out; one repair round when a running task declares it), new files (a file the session added outside `docs/tmp/` that the task does not name; one repair round, then held in doing/), checks, breaker, each printing one `✓ pass` / `⚠ findings` / `· skipped` line under one time limit (BREAK_TIMEOUT). BREAK=on (default): the breaker after every task, plan members included (not the plan's test task), with dependents waiting; it fixes defects in the task's own files and sends each `### Outside failures` line to the fix pass. BREAK=off: none; an older BREAK=plan reads as on
work --model \<id\>				Pin the model for this run only (also chat / plan think|start)
crew [name [id / plan:N]]		Named interactive sessions with roles (docs/crew/); bare = list who holds what, and each member `running` (a live Claude Code session named after it in this folder, `sprintbias_crew_live`, or a live tmux window named after it in a session started here) or `not running` (no AI); `setup` = guided build; `add <name> "<role>" [--lead]` (for one release `--orcha`, `**Orcha**: yes`, `sb:orcha` and `### Orcha notes` still read as the lead); `<name> <id>` first waits (`⏸ #id waits: …`, polling `CREW_HOLD_POLL` s; emit prints it and exits 1) while a doing/ task held by a live member or work run overlaps its Touching or Uses (`sprintbias_doing_hold`); `<name> <id>` with no task id but a plan prints `Did you mean: ./sprint.sh crew <name> plan:<id>?`; `up plan:N` = the lead (`crew <lead> plan:N`) in tmux session `plan-N`, a capped wait (`CREW_UP_WAIT`, 600s) for the board's `Active:` line, then one window per member it names (`crew <name>`); running windows are left alone, so a re-run starts only new members and restarts ended ones (a window tmux kept with remain-on-exit restarts in place); when another project's crew holds `plan-N` the session is `<folder>-plan-N`; without tmux or inside an AI session it warns (suggesting tmux when missing) and runs the lead here, naming `crew <name> plan:N` for each Active member's own terminal; with tmux it ends with `Next: tmux attach -t plan-N`
								(the pass takes --fast/--steady/--jobs N for areas at once)
proof \<id\> ["\<cmd\>" …]		Run the commands (none given: the task's **Tests** checks) from the project root on a task in doing/ or review/; a failing command reruns up to PROOF_RERUNS more times (default 2), stopping when a rerun fails with the same failure lines as the run before (logged deterministic) or at once when the command or its failure lines name a file another doing/ task declares (Touching or Files changed; that task is named in the output and ## Test log), and a pass on a rerun ends the line `pass (flaky: F of M runs failed)` and files a fix task for it through the fix pass (or notes the open one); all pass → one `**Proof**: YYYY-MM-DD · <cmds> · pass` last in ## Completed (replacing any earlier); a failure removes every Proof line, logs command, exit code and the failure lines (first 30 FAIL/✗/not ok/Error lines plus the last line; else the last 20 lines) to ## Test log, exits with its code; 2 = could not run; --dry-run prints commands, the rerun count and rule, and the line, runs nothing; a pass removes each open bug report whose **Fix task** is the task; never moves the file (`proof.sh`)
ship [id …]					Test-gated close: the breaker once per task (BREAK=on) without a **Breaker** line or with a not-run one (parallel; --steady/--jobs N; --no-break skips; a crash never blocks), then each review/ task's **Tests**, all green → done/. Several ids sign off one at a time in **Depends on** order (one `ship.sh` run per id), with a result line per id; one that fails leaves the others' results standing and the run exits non-zero naming it
ship plan N					Same as plan:N. A bare N is always task N; with no task N but a plan N it exits 1 with `Did you mean: ./sprint.sh ship plan:N?` (one plan-target reader, lib.sh sprintbias_plan_args: work, ship, crew)
ship --accept \<id\>			Your sign-off for one task with no **Tests** → done/ (named Tests still run; holds apply); `--accept` and `--reject` take exactly one id and print their usage line when given two
								--reject <id> "what is wrong": file a linked fix task (**Fixes**) through the fix pass, one round on its plan, hold the original (**Held**), trace its dependents; on a done/ task (found broken later) the fix is linked and nothing is held
								plan:N: sign off a plan that reads review — files a fix task per `- fail:` line in the human test's ## Results first; the plan's test task must have passed on this code (docs/tmp/plan-test-N.pass), else ship runs it first (no AI) and a failure files fixes through the fix pass, moves nothing, exit 1; a fresh pass runs no suite and no breaker (--dry-run says ship runs the test task first and runs nothing); shows the human test, one y → every member and the human test done/
								plan:N --test-later: set the human test aside (off the member list, **Plan**: none, **From plan**: N, review/), then sign off without it; ship --accept <id> closes it later, filing its `- fail:` lines first

Happy path: write a plan → `work` → `ship plan:N`. `work` runs
`plan start`, which gates on commit, and `work <id>` gates an unvetted next/
task before it builds it, so every task is gated on the main path.

`crew` is the one interactive member of this family: it starts named sessions a
human steers, while `work` stays the headless path. Its claim is the task's
**Crew** field plus the `doing/` folder — no lock files, no new stage.

After work there is one quality path: the breaker at each task's landing (run
by hand with `ship <id>`) and the plan's test task, whose failures go to the
fix pass. A bare number is always a task, uniform with `work`/`ship`; one that
names no task but a plan exits 1 with `Did you mean: ./sprint.sh ship plan:N?`.
A plan is `plan N` or `plan:N`.

**Completion path — dependency edge, one lifecycle.** The same **Depends on**
edge gates entry, run, and close:

- **`Depends on` gates `plan start`.** A member does not enter `next/` until
  every prerequisite is already in the sprint (`next/` / `doing/`), finished
  (`review/` / `done/`), or co-promoted in that start. An outside-sprint dep
  (still in `backlog/`) makes the dependent unworkable.
- **`Depends on` gates `work`.** A task does not *run* until every prerequisite
  is in review (`review/` with a `**Proof**:` line) or reached `done/`. `work`
  holds a dependent until then; `review/` without proof holds it too. A
  `backlog/` prerequisite of queued work goes through the readiness check once
  per run (skipped under `--force`): READY joins the run ahead of its
  dependent; one the check kept in `backlog/` is checked again only after its
  file changes (`docs/tmp/gate-backlog.sums`).
- **`Tests` gates `ship`.** A task does not *close* until the suite scripts
  named in its **Tests** field all pass **and** its `Depends on` prerequisites
  are already closed. `ship` is the one automated `review/ → done/` move; a
  task with `Tests: none` waits for human sign-off.

`ship` closes in dependency order: a `review/` task whose `Depends on`
prerequisite is not yet in `review/`/`done/` is *held* (not moved), named with
its stage, and released automatically once that prerequisite closes — a
dependent never lands in `done/` ahead of the work it needs, and a chain closes
over successive `ship` runs. `validate` mirrors this on the close side with a
report-only **Tests**-field pass: a path that is a typo, missing, out-of-tree,
or non-runnable is named with its task id, so a broken **Tests** path is loud,
never a silent never-close.

`ship --reject <id> "what is wrong"` sends a `review/` task back without
reworking it: `sprintbias_file_fix_task` files a fix task through `newtask`
(`**Fixes**: #<id>`, the original's **Crew** and **Plan**, each reported item a
test to add), stamps the original `**Held**: fix #<new>` in `review/`, and adds
a re-check line to the ## Test log of every dependent in review or signed off.
A held original releases its dependents once the fix lands, and `ship`
closes it once the fix is in `done/`.

`ship plan:N` is the plan-close batch: on a plan that reads review it makes
sure the plan's test task passed on this code, running it first when its pass
is missing or stale, then asks once for the plan's combined
`## Signoff (human)` checklist before moving every member to `done/`. A fresh
pass runs no suite and no breaker; a red run files fixes through the fix pass,
moves nothing and names `./sprint.sh work plan N`.

When a plan's every member reaches `done/`, `ship` names it for retirement
via `plan done` (which retires the plan into a history record). See
`docs/guides/running-tests.md` for the suite ladder.

### look — read, don't mutate

Command							Does
status							Board by folder, each with its meaning (Next counts the tasks held on your decision); yours (ship --accept <id>), in progress (work <id> --force if its run stopped), review/ (ship <id> or ship --accept <id>), one line per plan in the folder words (the bare plan check line; drill down with plan check <id>); ends with a result line and Next: ./sprint.sh …
status <id>						One task, no AI (`status-task.sh`): folder and meaning, `Plan: N` (`N (also in M)` when several plans list it, else none), Depends on with each id's folder, Dependents from the other tasks' **Depends on** lines (never the stored field), **Proof** or else **Tests**, `Done when: X/N checked` (boxes with text; none when there are none), `Signoff:` its count and first item (`_sprintbias_items`, as the human test gathers them; a plan member's line names the plan's human test), the cause records plan check prints (lib.sh sprintbias_task_causes) or else the why line (sprintbias_member_why), then a result line and Next: ./sprint.sh …. `007` and `#7` read as 7; an unknown id prints `No task N.` and exits 1; a plan of the same id gets `Plan N: ./sprint.sh plan check N`
search \<kw\>					Find tasks by keyword
history							Finished work from docs/history/ (plan records and tasks records), newest first, no AI
history --since \<date\>	Markdown release notes for the work finished on or after a date, YYYY-MM-DD (oldest first; writes nothing)
history record					Write every `done/` task no record names yet — planless, or in a retired plan — into `docs/history/YYYY-MM-DD-tasks.md`; open plans' members wait for `plan done`. The one `history` form that writes
learn							Watch the loop run — a 20-second recording of start → work → review → ship
version							`SprintBias <version>` from the `VERSION=` line of `docs/sprintbias.state` (`--version` too); `SprintBias unknown` when there is none, exit 0. `status` names it in its header

`learn` plays the one demo, `learning/example.py`: a recording that writes
nothing, moves no task files, and makes no network calls, so it earns the look
family. It is **not on the spine**: watching it teaches the start → work →
review → ship loop; it never runs it. A name after it (`learn session`, from
an older pointer) still plays the demo, with one line saying it is the one demo.

`status` stays a noun on purpose — universal CLI habit (`git status`), zero
translation cost. A bare number after it always means a task (`status 12`);
plan ids overlap task ids, so a plan of the same id is named as a pointer to
`plan check N`, never switched to. The rest are short verbs or plain nouns that read as
actions when typed.

### keep — housekeep

Command				Does
profile				Create or update the project map — stack, code, commands, sources of truth, environments (interactive)
profile show		Print the project map, no AI
profile check		Map drift check, no AI — work + plan start run it; exit 1 when stale
sync [--all]		Push task changes to GitHub (`--all` resyncs every task; needs `gh`)
validate [--fix]	Integrity: IDs, edges, Tests paths; `--fix` repairs the safe ones and renumbers duplicate IDs (`--dry-run` shows them)
cleanup [--force]	Clear stale scratch files (lists them, asks y/N; `--force` skips the question)
config				Interactive walk: AI provider + default model into config (terminal)
config show			Each setting (CLI, PROVIDER, FAST, KEEP_AWAKE, MODEL_DEFAULT, MODEL_<ROLE>, the team keys) with its value and source (no AI)
config set KEY VALUE	Write one key: personal keys to `docs/sprintbias.local.conf`, team keys (TEST_SUITE PROOF_RERUNS TEST_RUN BREAK WORK_TIMEOUT TEST_TIMEOUT) to `docs/sprintbias.conf`; each value checked; `""` clears (no AI)
config models		Model ids the current provider offers (Grok: `grok models`; Claude: known aliases)

### Global launcher flags — not commands

Leading flags on `./sprint.sh` (before the command). They apply for **this run
only** and do **not** rewrite `docs/sprintbias.conf`. Durable default stays
setup / config; env `SPRINTBIAS_CLI` / `SPRINTBIAS_PROVIDER` is the same override
without the short flag.

Flag				Does
-c / --claude		Claude Code for this run (`CLI=claude`, `PROVIDER=claude-code`)
-g / --grok			Grok Build for this run (`CLI=grok`, `PROVIDER=grok-build`)
--fast / --steady	Fast mode on / off for this run (`SPRINTBIAS_FAST`); `config set FAST on|off` is the durable switch

```bash
./sprint.sh -g work              # Grok Build this run
./sprint.sh -c chat 12           # Claude Code this run
./sprint.sh --grok work plan 7
./sprint.sh --fast chat 12       # fast mode this run
sprint -g work                   # same, with the shell alias
```

Placement: **flag, not a command** (see rules below). Do not invent sibling
commands like `work-grok` or a top-level `provider` verb for one-shot switches.
Last leading flag wins if both are passed. Flags after the command name are
command-local, not these.

### `help` — find a command by plain words

`help` lives in `sprint.sh`'s dispatcher, not the registry (`docs/tests/test-commands.sh`
hides it). Forms:

Form				Does
help				Static list; at a terminal a menu instead: the main commands (`HELP_MAIN`: start, chat <id>, work, ship, status), then `1` list all commands, `2` search for a command, `3` walk me through (`learn`); Enter, end of input or any other answer exits 0
help <command>		That command's page (same as `<command> --help`)
help <plain words>	Resolve with no AI: exact name → words joined (`new idea` → `newidea`) → keyword match over registry names + summaries. One hit → its page; several → short list, exit 0; none → one line + pointer, exit 1

After menu choice `2`, words that find no single command offer
`Ask the AI instead? [y/N]`; yes runs `scripts/help-ask.sh` — a read-only session
(read tools, plan permission mode, fast mode held off) guided by
`ai/help-ask.md`, honoring `-c` / `-g`. Off a terminal (agents, pipes, CI) bare
`help` prints the list and never shows the menu. Locked by `test-help-resolve.sh`.

### Per-command flag — `--help`

A trailing flag on any command (**after** the command name). Command-local, not
the leading launcher flags above.

Flag		Does
--help / -h	Explain the command: its help page, usage, flags, behavior

The dispatcher prints `help/<cmd>.md` and exits, so no command script parses
`--help` itself.

### Maintainer release — `./release.sh`, not a command

`./release.sh` lives at the repo root and never ships: users never see it, and
it has no registry row or help page. It is the maintainer's, run by hand. It
differs from `./sprint.sh ship`, which takes a finished task to `done/`;
`./release.sh` ships the framework itself to users.

`./release.sh` bumps and installs `src/` into this repo offline; install the
result anywhere with `./setup.sh <project>`. Publishing is optional: after the maintainer pushes `main`,
`./release.sh publish` reads and writes GitHub through `gh` (signed in), so
only what is pushed to `main` can become a release. `release.sh` runs no git.

Step						Who				Does
./release.sh [patch|minor|major]	release.sh		Needs no git or GitHub. The suite gate, the install gate, the bump of `src/VERSION`, the CHANGELOG roll to `## <version> — <date>`, and the install of `src/` into this repo's `docs/` and root files. Ends naming `setup.sh` and the optional publish
commit and push `main`		the maintainer	Optional: review, commit the release, push `main`
./release.sh publish		release.sh		Optional. Reads `main` on GitHub: its latest commit, `src/VERSION` and CHANGELOG. When that version has no tag yet and that commit's `src/` matches its `src/.release-manifest`, `gh` creates the tag `v<VERSION>` on that commit and the GitHub Release with that version's CHANGELOG section. Changes no file

Flag / form					Does
--dry-run					Shows what the run would do and what would block it; changes nothing. Works on both runs
--no-bump					Mirror and both gates only; no bump, nothing to publish
publish --dry-run			Prints the `gh release create` line for `main`'s latest commit; creates nothing

What each run touches:

						./release.sh	./release.sh publish
Files on disk			yes				no
Test suite, install		yes				no
git commit, push or tag	no				no
Tag and GitHub Release	no				yes

Installs pin their GitHub sync workflows to the published tag (`setup.sh`
`github_pin`), so an unpublished version installs on `@main`. Locked by
`docs/tests/test-release-tag.sh`; the steps in full are in `CONTRIBUTING.md`.

---

## Placement rules

If the command...													Then it is...
mints a scaffold file												new* — nothing else wears new
walks a newcomer through several create steps in one conversation	create, listed first
puts a human in the loop											chat (or a chat target)
assembles or commits next/											plan (think or start)
runs or transforms tasks alone										work family
reads without mutating												look
touches integrity/config/sync										keep
overlaps a sibling's job											roll into the sibling — don't add a command
needs two families													split into two commands
fits no family														it's a flag, not a command
carries a profession word											retire the word (`audit`, `excellence`, `review-` as command names)

Registry groups, help sections, and this matrix use the **same six labels**:
`create · chat · plan · work · look · keep`. No parallel taxonomy
(pipeline / workflow / maint / …). Global provider switches stay **launcher
flags** (`-c` / `-g`), not a seventh family.

The index also carries a few how-to blocks that list no commands (Provider,
Model, Several agents at once). They live in `show_help` in `sprint.sh`, stay
a handful of lines, and point to `help <cmd>` for depth. The several-agents
block covers `work N` side by side and a crew on a shared server; its depth is
`help crew` and `guides/crew.md`.

**One demo, no family.** `learn` plays `learning/example.py`, the one
walk through the loop. Keep it current with the commands it shows; a new
command earns its teaching in its help page, not in a second demo.

---

## Retired names

Dispatch labels below are **deleted outright** — no runtime redirect. Typing a
retired name falls through to generic help, except `align`, `newtest`, `deps`,
`split`, `shell`, `model`, `fast`, `agents`, `gate`, `polish`, `polish --code`, `work --safe`, `ship --audit`, `status --edges`, `chat newtask`, `chat newplan` and `chat blocked`: typed, each prints one line naming its successor and exits 1. A renamed command keeps one release of grace: `promote` prints `promote is now ship: ./sprint.sh ship …` and runs `ship` with the same arguments. Listed so none return, and so each
behavior's home stays findable.

Old name		Successor					Why it's gone
talk			chat						chat is mutual; talk is one-way / TTS-adjacent
tasks			work						work is the execute verb; task stays the noun
define			work \<id\> · plan start	both run the gate
checkfeatures	plan think					align, then plan think: it critiques a plan against its goal
ai-context		context						plain word, same job (context itself retired below)
context			status · profile			state is `status`; "what you need to know" is the project map (`profile`)
audit-deps		newtask						deps, then a one-off task: file the dependency audit as work
sprint (cmd)	plan						"sprint" is a concept — next/ IS the sprint
triage			chat · chat \<folder\>		folded into the conversational engine
find			chat \<id\> · work			stress-test absorbed by chat
review-sprint	plan think					plain plan sub-form
newepic			newplan						"epic" jargon → plan grouping
audit			work \<id\> · plan start	task-quality is the gate both run
excellence		ship \<id\> · work plan N	the breaker and the plan's test task are the one quality path
review-code		ship \<id\>					the breaker attacks a task in review
settle			work \<id\> · chat \<id\>	gate and work take every (Suggestion: …) themselves
work --drift	the gate · the worker		the gate and the worker already read the code before work starts
work --assist	work --fast · --steady		a menu over flags you can type
work --verbose	docs/tmp/log-work-*.json	it printed task files, not event detail; the log holds the detail
loop			work						work now runs everything to sign-off; a second autopilot verb was overlap
plan polish		work plan N					the plan's test task runs every member's tests and the suite
work --excellence	ship \<id\>					the deep judge filed enhancements; the breaker fixes in place
align			plan think					plan think critiques a plan against its goal
newtest			newtask						a test loop is a one-off task
deps			newtask						a dependency audit is a one-off task
split			chat \<id\>					chat splits a task in conversation (SPLIT mode)
shell			./setup.sh					a prompt and tmux bar are not project work; setup.sh offers the AI status line
model			config show · config set		one settings command: a setting has one place to change it
fast			config set FAST on|off		one settings command: a setting has one place to change it
agents			crew						bare crew shows who holds what and who is running; a machine-wide session monitor was more than a crew needs
\<cmd\> --demo	learn						one current demo teaches more than 30 that drift
status --edges	status						it scored the framework's own catches, not your project; the **Breaker**: line on each task stays
chat newtask	newtask						one way to create work; chat then does one thing
chat newplan	newplan						one way to create work; chat then does one thing
chat blocked	chat backlog				undefined work lives in backlog/; the blocked/ folder is retired
gate			work \<id\>					work and plan start gate every task on the main path; a third entry was off-path
polish --code	ship \<id\>					the breaker judges the change; the fixer/verifier loop repeated it
polish			work plan N · ship \<id\>	the plan's test task and the fix pass close a plan in one path; the breaker runs at landing and by hand through ship; a second close path drifted and cost every plan its lanes and a second suite run
work --safe		work --no-break				it only made polish report; the breaker changes only its own task's files
promote			ship						the owner's action list ends ideas → features → tasks → plans → work → review → ship; promote named a career step, not a release
ship --audit	ship \<id\>				Tests, the breaker and the plan's test task judge the work; an AI acceptance judge was a third
validate --commands	bash docs/tests/test-commands.sh	it checks the framework's own surfaces, which a user never edits; run-all.sh runs it here
validate --docs	bash docs/tests/test-docs.sh		it checks the framework's own help flags, which a user never edits; run-all.sh runs it here

A retired name never returns as a command.

---

## What this is not

- **Not a rename of the task noun.** Files stay under `docs/tasks/`. Creators
  stay `newtask`. Lifecycle folders stay `backlog → next → doing → review →
  done`. Only the *execute command* is `work`.
- **Not a second conversational surface.** If it needs a human turn-by-turn,
  it is `chat` or it is wrong.
- **Not a profession kit.** No command teaches the agent to "be an auditor,"
  "run excellence," or "do a code review." Quality verbs are `work` (it gates,
  breaks and tests) and `ship`.

---

## Live surface lag

When `./sprint.sh help` still shows old labels, the matrix is ahead on purpose.
Close the gap with backlog work driven by the retired-names table — one rename
pass per row if needed, registry + dispatch + help + manual + AI guidance
together so the validator stays green.
