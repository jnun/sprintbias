<!-- SprintBias v0.0.77 -->
# SprintBias

Project management as plain markdown files in folders. The filesystem is the
state, so an agent reads `ls` and knows everything. (Installed as
`SPRINTDOCUMENTATION.md`? Same manual: your project already had a `DOCUMENTATION.md`.)

```
States: backlog → next → doing → review → done
Actions: idea → feature → task → plan → work → review → ship
```

Each state is a folder under `docs/tasks/`; each action is a command: idea
`newidea`, feature `newfeature`, task `newtask` → `backlog/`, plan
`plan start` → `next/`, work `work` → `doing/` → `review/`, review `status`
reads `review/`, ship `ship` → `done/`.

## How it works

1. **A task is a markdown file** describing an outcome in plain language.
2. **Its folder is its status.** Move the file to change status.
3. **The AI runs the pipeline:** `chat` defines work; `work` builds, tests and
   polishes it, fixing what it finds. You sign off.

One command drives it: `./sprint.sh`. `./sprint.sh help` lists the commands,
`./sprint.sh status` shows where work stands, and `GETSTARTED.md` covers
installing, updating and what each tool is for.

**Words used here:**

- **the sprint**: the tasks in `next/`, ready to build now.
- **the readiness check**: the AI check a task passes to enter `next/`: it grounds the task, decides open calls, and moves it on (to `review/` when it finds the work already done, a COMPLETE verdict).
- **lands**: moves to `review/` with a proof line, `**Proof**: YYYY-MM-DD · <targeted test commands> · pass`, which `./sprint.sh proof <id>` writes.
- **in review**: in `review/` with a proof line; its dependents may start. Without one it is *in review, unproven* and releases nothing.
- **signed off**: in `done/`. Only `ship` moves work there: on its own when **Tests** pass, with your approval otherwise.
- **held**: waiting in its folder with the reason written on it (a decision, a fix, a dependency).
- **project map**: `docs/project.md`, pointers to where the project's knowledge lives.
- **breaker**: a fresh agent that tries to break work in review, one per area in a plan's polish pass.
- **human test**: one `**Owner**: human` task per plan holding every person-only check as one walkthrough; `ship plan:N` closes it with the plan, or with `--test-later` the plan closes now and `ship --accept <id>` closes the test later.
- **person-only task**: an `**Owner**: human` task with no `## Results` section (a store listing, an approval); agents leave it where it sits and the person closes it with `./sprint.sh ship --accept <id>`; it holds a dependent only with `**Safety hold**: <why>`.
- **plan states**: each plan reads in folder words from its members: backlog, next, doing (paused when no live run holds a member), review, done. A plan whose members all sit in `backlog/` is one `work` may start. A plan that needs you keeps its word, its note names the cause (`next (held on #N: <question>)`, a failed run, a stalled claim), and `plan check` exits 3.
- **the next/ walk**: bare `chat`, a sweep of `next/` after a dependency check.
- **card verdicts**: on a `chat <folder>` card, RELEVANT is still a real need; OUTDATED is done already, not real, or replaced by other work; STALE is still right but low priority.
- **crew**: named AI sessions, one file each in `docs/crew/`; a member's *May touch* is its **lane**, the **lead** (`**Lead**: yes`) holds a plan and routes its tasks, and **emit** is sprint.sh handing its prompt to the agent already running it.

## Rules for AI agents

Every command ends with one result line, then `Next: ./sprint.sh …`. When the
person names no work, run `./sprint.sh status` and offer its `Next:` line.

When a person describes what they want built, or hands over notes or files for
it, follow `docs/sprintbias/ai/start.md` in this chat, running its steps.

1. **Change status by moving the file:** `git mv SRC DEST || mv SRC DEST` (plain
   `mv` covers a new, untracked file).
2. **Create work with `./sprint.sh`** (`newtask`, `newbug`, …); it assigns the ID
   from `docs/sprintbias.state` and fills the folder's `.TEMPLATE-*`.
3. **Leave the framework to `setup.sh`.** It updates `docs/sprintbias/`,
   `sprint.sh` and this manual; your work lives elsewhere under `docs/`.
4. **Old dates in `review/` or `done/` mean finished work.**
5. **You define, build, land, and perfect; the person approves.** You may run
   `ship <id>` or bare `ship`: it closes to `done/` only tasks whose
   **Tests** pass. `ship --accept`, the `ship plan:N` approval, commit,
   push, `sync` and releases are the person's: run them only when the person
   asks in this conversation. Secrets stay the person's.
6. **Chat asks; work finishes.** `start`, `chat`, `chat plan` and the next/ walk ask the
   person one question at a time, each with a `(suggested)` answer, until the work
   is clear (`docs/sprintbias/ai/conversation.md`). Everywhere else (work, the
   readiness check, `plan think`, crew), decide each open call by best practice,
   good security, elegant code and the best UX, record it as
   `- Decided: X, because Y`, and keep going; `docs/sprintbias/guides/build.md`
   says where each record goes, which calls are a `- Consequence:`, and what
   becomes a new task. The person changes any call with
   `./sprint.sh newtask "<the change you want>"`.
7. **Start from the project map** (`docs/project.md`). Ground a task before
   working it: its `## Grounding` names the sources, terms, standards and
   conflicts; sources of truth are the authority, and `docs/history/` says why
   an area is the way it is. No map yet? Ask the person to run
   `./sprint.sh profile`.
8. **Work alongside other agents.** Every task in `doing/` is an agent at work.
   Announce yours with one line in its `## Grounding`, full repo-relative paths
   (`**Touching:** src/auth/login.ts`). Read the others' at the start and whenever
   a file changes under you, and leave their changes alone. When two tasks rework
   the same code, the lower id goes first; the higher builds around it and notes
   the overlap under `## Completed`.
9. **Hand off at half your context window**, every session (or at
   `CREW_HANDOFF_TOKENS`): stop at a safe point, land what is done, and write
   what is done, the next step, the open calls and the files to read where the
   next session reads first (the task's `## Notes`, a lead's plan `## Crew`).
   Start the fresh session, or give the person its command.

## Structure

```
docs/
├── sprintbias/          # framework (rule 3)
├── sprintbias.conf      # team settings; .local.conf: yours (gitignored)
├── sprintbias.state     # ID counters
├── ideas/  features/    # rough concepts; fully defined specs
├── tasks/{backlog,next,doing,review,done}/   # work: folder = status
├── plans/  history/     # lists of task IDs; one record per retired plan
├── crew/  bugs/         # one file per AI session; the bug inbox
├── guides/  tests/  designs/  examples/  data/   # your content
└── tmp/                 # scratch (gitignored)
```

## Folders = status

| Folder | Meaning |
|--------|---------|
| `backlog/` | planned, not started |
| `next/` | passed the readiness check, ready to build (or held, or paused at its budget cap) |
| `doing/` | actively worked, or stopped short (its `## Outcome` says why); the next `work` resumes it |
| `review/` | built; in review once it lands, then awaiting your sign-off |
| `done/` | signed off by you |

A plan (`docs/plans/N-name.md`) lists related task IDs; its members stay in the
task folders. At review, `plan check N` lists your close steps; `ship plan:N`
closes it and retires it into `docs/history/`. A bare number is a task
(`work 5`); a plan is `plan N` or `plan:N`, in every command.

**Task fields** (metadata, not status):

- `Depends on`: prerequisite IDs; a dependent runs once each is in review or
  `done/`, and `work` works unfinished prerequisites first (one in `backlog/`
  through the readiness check). `Dependents`
  is the reverse edge; `Plan` its plan (`none` or an id).
- `Crew`: the member it is routed to; in `doing/`, the claim.
- `Tests`: scripts `ship` runs, comma-separated, under `docs/tests/` or a config
  `TEST_ROOTS` folder (non-`.sh` files by `TEST_RUN`); all green → `done/`.
  `none` means a person signs off.
- `Fixes`: the task a fix repairs (from `ship --reject <id>` or polish). The
  original stays in `review/` marked `Held: fix #<new>` and frees its
  dependents when the fix lands.
- `Owner`: `human` marks person work (the human test or a person-only task):
  the readiness check keeps it out of `next/`, and `work` and crew leave it to
  the person.

**Task sections:** `## Done when (automated)` (each outcome with the test or
command that proves it), `## Signoff (human)`, `## Test log` (command, failing
test, error excerpt), and `## Completed`, which ends with the proof line.

**Test loop** (every worker): build, test, adjust, resolve, fix, submit, in that order;
`docs/sprintbias/guides/test.md` (## Test loop, ## Edge cases) says how.

## The pipeline

One task's path:

```bash
./sprint.sh newtask "Add a login button"   # → backlog/12-add-login.md
./sprint.sh chat 12                         # define it until it's clear
./sprint.sh work 12                         # check it into next/; the AI builds, tests, lands it → review/
./sprint.sh ship                         # you sign off: Tests pass → done/ (no Tests: ship --accept 12)
```

For grouped work, use the main path **`chat → work → ship plan:N`**: `plan
start` commits the tasks, each lands on its passing tests (longest chain first),
then **polish** runs the full suite, one fixing run per area and the suite again
(`help polish`), and `ship plan:N` is your sign-off. A member stopped by its
budget cap returns to `next/` stamped `budget` and the next `work` resumes it.
For a plan held on your decision, write the answer under the decision task's
`## Decision`, then run `./sprint.sh ship --accept <N>`.

## Commands

`./sprint.sh help <cmd>` has the detail; `help <plain words>` finds a command.

```bash
# create (rule 2)
./sprint.sh start               # newcomers: idea → first plan
./sprint.sh newidea "..."       # idea (no name = AI Q&A)
./sprint.sh newfeature "..."    # feature (no name = AI Q&A)
./sprint.sh newtask "..."       # task
./sprint.sh newplan "Name" [ids]# plan; from:N gathers plan N's follow-ups, backlog the whole backlog
./sprint.sh newbug "..."        # bug report

# chat — the conversational engine
./sprint.sh chat [target] [id…]  # id: define a task · folder: one card per task · plan [id]: author · bugs: inbox

# plan — group and commit related tasks
./sprint.sh plan think 5        # product first, then how best to build each task
./sprint.sh plan start 5        # check + commit members into next/
./sprint.sh plan check [5]      # each member's standing and why it is stuck (none: one line per plan)
./sprint.sh plan done 5         # retire the plan into docs/history/

# work — execute and finish
./sprint.sh work [N]            # everything to your sign-off: start plans, build, polish (N = one task)
./sprint.sh work plan N         # the same on plan N only; the rest waits
./sprint.sh crew [name] [ID]    # list the crew · start one member (add <name> "<role>"; up plan:N)
./sprint.sh polish [plan N|id]  # suite, fix per area, suite (work runs it); --break
./sprint.sh ship [id]           # close review/ → done/ (Tests; --accept <id>, --reject <id> "why", plan:N)
./sprint.sh proof <id> ["cmd"]   # run tests, write its Proof

# look — read-only
./sprint.sh status              # where work stands, last run's cost, Next:
./sprint.sh status <id>         # one task: folder, plan, deps, proof, why it waits
./sprint.sh search <keyword>    # search tasks
./sprint.sh history [record]    # finished work, newest first (--since <date|tag>); record: write it down
./sprint.sh learn               # a 20-second demo; writes nothing

# keep — config & maintenance
./sprint.sh profile             # build/refresh the project map (show, check)
./sprint.sh sync                # push task changes to GitHub
./sprint.sh validate            # integrity-check IDs + deps
./sprint.sh cleanup             # clean stale docs/tmp/ files
./sprint.sh config              # walk provider + model, or show / set <KEY> <value> / models
```

Each run also writes a JSON-lines journal, `docs/tmp/run-<command>-<time>-<pid>.jsonl`;
its events are listed beside `sprintbias_journal` in `docs/sprintbias/lib.sh`.

## Crew

One agent at a time saves context; a crew saves time. Each member file,
`docs/crew/<name>.md`, holds its role, reads, lane and report; `crew setup`
builds a crew and `crew up plan:N` starts the lead on a plan (`help crew`).
Every member works by these:

1. **Claim through files.** Moving a task into `doing/` with `Crew` set to your
   name is the claim; what must last goes in a task or plan file.
2. **Stay in your lane.** Each member touches only what its file allows.
3. **Land fast and report it.** Land each task with its proof line, tell the
   lead the id and proof, and take your next.
4. **The lead splits and routes.** It decides like every agent (rule 6), holds
   the plan in its `## Crew` section, routes each task to the closest lane, and at
   review runs `polish plan:N` and hands you one `./sprint.sh ship plan:N`.
5. **Hand off by rule 9.**

Full guide: `docs/sprintbias/guides/crew.md`.

## Provider and model

Your CLI, provider, models and fast mode live in `docs/sprintbias.conf`
(team) and `docs/sprintbias.local.conf` (personal), over the defaults in
`docs/sprintbias/default.conf`; `config` shows and changes them.

```bash
./sprint.sh config              # pick provider (Claude Code / Grok Build) + default model
./sprint.sh config set MODEL_WORK claude-opus-5-5   # pin a model for one role
./sprint.sh -g work             # one run on Grok (-c / --claude for Claude Code)
```

Set `TEST_SUITE` to your full test command (`TEST_SUITE=npm test`) for polish.
`config set` writes your settings to `docs/sprintbias.local.conf`; `help
config` covers the team's file and which wins. `BUDGET_WORK` caps spending
(Claude Code only); empty means no cap.

### Fast mode

`./sprint.sh config set FAST on` (per machine) skips the AI CLI's permission
prompts and runs independent tasks 4 at a time; `--fast` or `--steady` sets one
run. Fast mode adds reach to `chat`, `chat plan`, `crew` and `work`:

- **Build what is missing.** A subagent may build a missing piece the goal
  needs; it lands like any task.
- **Serve both plans.** Touching another plan's task, read its Goal, serve both,
  and add `Touched by plan N: #id — what and why` to that plan.

## The project map

`docs/project.md` maps where to look: stack, code layout, commands, sources of
truth (glossary, architecture, decisions, API, security, instruction files) and
environments. Its **`## Policy`** lines (**Build:**, **Test:**, **Audit:**) name
its rule docs, which win over the defaults in `docs/sprintbias/guides/`. Only a
person changes a rule: a correction settled in chat becomes a line there.
`Check:` lines name fast commands that `work` runs as each task lands and `ship`
runs before Tests. `profile` refreshes the map. A new project's
stack goes in its **Build:** guide.

**Standards are a loop.** Every design call follows a written rule in
`docs/guides/` or `docs/designs/`: follow it, improve it when unclear, or write
one from the closest example. **Known edges** in the map come from `ship --reject` (`help ship`);
test the ones your change touches.

**Docs stay in step.** Work that changes what a source of truth describes
updates it in the same task; governing sources (security policy, decisions,
`CLAUDE.md` / `AGENTS.md`) and out-of-scope gaps go under `### Doc follow-ups`.

---

*Plain folders and markdown. That's it.*
