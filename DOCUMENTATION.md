<!-- SprintBias v0.0.77 -->
# SprintBias

Project management as plain markdown files in folders. The files are the
state, so an agent reads `ls` and knows everything. (Installed as
`SPRINTDOCUMENTATION.md` when your project already had a `DOCUMENTATION.md`.)

**Agents finish it. People judge it. Every change leaves it smaller.**

**Bias for done:**

1. Act on what you know. Record each assumption as `Decided:` and keep moving.
2. Build it right the first time: follow the project's rules, then published best practice.
3. Agents build, test and repair until everything passes. People see only passing work, and they judge the live result and make the ship call.

Every change runs the five steps in `docs/sprintbias/guides/build.md`, in order.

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
2. **The file system is the source of truth.** A task's folder is its status;
   move the file to change it. Git is yours, by hand or automated: agents work
   from the files, pass on only their own moves and deletes (`git mv || mv`,
   `git rm || rm`), and do more in git when you ask.
3. **The AI runs the pipeline:** `chat` defines work; `work` builds and tests
   it, and every failure becomes a fix task it builds. You sign off.

One command drives it: `./sprint.sh` (`help` finds a command; `status` shows
where work stands); `GETSTARTED.md` covers installing and updating.

**Words used here:**

- **the sprint**: the tasks in `next/`, ready to build now.
- **the readiness check**: the AI check a task passes to enter `next/`: it grounds the task, decides open calls, and moves it on (to `review/` when already done).
- **lands**: moves to `review/` with a proof line, `**Proof**: YYYY-MM-DD · <targeted test commands> · pass`, which `./sprint.sh proof <id>` writes.
- **in review**: in `review/` with a proof line; its dependents may start. Without one it is *in review, unproven* and releases nothing.
- **signed off**: in `done/`. Only `ship` moves work there: on its own when **Tests** pass, with your approval otherwise.
- **held**: waiting in its folder with the reason written on it (a decision, a fix, a dependency).
- **project map**: `docs/project.md`, pointers to where the project's knowledge lives.
- **breaker**: a fresh session that tries to break each task as it lands, plan members included; it fixes defects in the task's own files and sends each failure outside them to the fix pass. `ship <id>` runs it again when it did not run.
- **test task**: one harness-run task per plan, `Tests for plan N: <plan title>`, listed last; once every other member lands, `work` runs each member's **Tests**, then the full suite, with no AI session, and its Proof line names the suite too; each failure goes to the fix pass.
- **human test**: one `**Owner**: human` task per plan gathering the person-only checks into one walkthrough, made only when a check needs a person, after every automated check and task is done; `ship plan:N` closes it with the plan; after `--test-later`, `ship --accept <id>` closes the test.
- **person-only task**: an `**Owner**: human` task with no `## Results` section (a store listing, an approval); agents leave it where it sits and the person closes it with `./sprint.sh ship --accept <id>`; it holds a dependent only with `**Safety hold**: <why>`.
- **plan states**: each plan reads in folder words from its members: backlog, next, doing (paused when no live run holds a member), review, done. A plan in `backlog/` waits for `work plan N`. A plan that needs you keeps its word, its note names the cause (`next (held on #N: <question>)`, a failed run, a stalled claim), and `plan check` exits 3.
- **the next/ walk**: bare `chat`, a sweep of `next/` after a dependency check.
- **Consequence**: a call that changes words people read, a stored or public name, or what a person can do; the record names what changes, what it replaces and why.
- **card verdicts**: on a `chat <folder>` card, RELEVANT is still a real need; OUTDATED is done already, not real, or replaced by other work; STALE is still right but low priority.
- **crew**: named AI sessions, one file each in `docs/crew/`; a member's *May touch* is its **lane**, and the **lead** (`**Lead**: yes`) holds a plan and routes its tasks (`help crew`).

## Rules for AI agents

Every command ends with one result line, then `Next: ./sprint.sh …`. When the
person names no work, run `./sprint.sh status` and offer its `Next:` line.

When a person describes what they want built, or hands over notes or files for
it, follow `docs/sprintbias/ai/start.md` in this chat, running its steps.

1. **Change status by moving the file:** `git mv SRC DEST || mv SRC DEST` (plain
   `mv` covers a new, untracked file).
2. **Create work with `./sprint.sh`** (`newtask`, `newbug`, …); it assigns the ID
   and fills the folder's `.TEMPLATE-*`.
3. **Leave the framework to `setup.sh`.** It updates `docs/sprintbias/`,
   `sprint.sh` and this manual; your work lives elsewhere under `docs/`. An
   update waits for a live `work` or `ship` run; `setup.sh --force` goes ahead.
4. **`review/` and `done/` hold finished work, whatever its date.** Done stays
   done: carry what you learned into a new task or plan.
5. **You define, build, land, and perfect; the person approves.** You may run
   `ship <id>` or bare `ship`: it closes to `done/` only tasks whose
   **Tests** pass. `ship --accept`, the `ship plan:N` approval, commit,
   push, `sync` and releases are the person's: run them only when the person
   asks in this conversation. Secrets stay the person's.
6. **Chat asks; work finishes.** `start`, `chat`, `chat plan` and the next/ walk ask the
   person one question at a time, each with a `(suggested)` answer, until the work
   is clear (`docs/sprintbias/ai/conversation.md`). Everywhere else (work, the
   readiness check, `plan think`, crew), decide each open call by best practice,
   good security, elegant code and the best UX, and record it by Bias for done
   point 1 as `- Decided: X, because Y`; `docs/sprintbias/guides/build.md`
   says where each record goes, which calls are a `- Consequence:`, and what
   becomes a new task. The person changes any call with
   `./sprint.sh newtask "<the change you want>"`.
7. **Start from the project map** (`docs/project.md`). Ground a task before
   working it: its `## Grounding` names the sources, terms, standards and
   conflicts; sources of truth are the authority, and `docs/history/` says why
   an area is as it is. No map yet? Ask the person to run
   `./sprint.sh profile`.
8. **Work alongside other agents.** In your `## Grounding`, name by
   repo-relative path the files you change (`**Touching:** src/auth/login.ts`),
   then the few you rely on unchanged (`**Uses:** src/auth/session.ts` or
   `none`); keep both current. Read the other `doing/` tasks' lines first and
   whenever files change under you; leave their changes alone. On shared code
   the lower id goes first, and the higher builds around it, noting the overlap
   in `## Completed`.
9. **Hand off at half your context window**, every session (or at
   `CREW_HANDOFF_TOKENS`): stop at a safe point, land what is done, and write
   the next step, the open calls and the files to read where the next session
   reads first (the task's `## Notes`, a lead's plan `## Crew`).
   Start the fresh session, or give the person its command.

## Structure

```
DOCUMENTATION.md         # this manual: start here
GETSTARTED.md            # install and update
sprint.sh                # the one command (./sprint.sh help)
docs/
├── project.md           # project map: where this project's knowledge lives
├── sprintbias/          # the framework; setup.sh updates it (rule 3)
│   ├── guides/          #   how every change is built, tested and audited
│   ├── help/            #   one page per command
│   └── standards/       #   published standards to adopt
├── tasks/               # backlog/ next/ doing/ review/ done/: folder = status
├── plans/               # one file per plan, listing task IDs
├── ideas/  features/  bugs/   # rough ideas, defined features, bug reports
├── crew/  history/      # one file per AI session; one record per finished plan
├── guides/  designs/  tests/  examples/  data/   # your project's own docs, tests and data
├── sprintbias.conf      # team settings; .local.conf is yours (gitignored)
├── sprintbias.state     # ID counters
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

A plan (`docs/plans/N-name.md`) lists task IDs; its members stay in the
task folders. At review, `plan check N` lists your close steps; `ship plan:N`
closes it and retires it into `docs/history/`. A bare number is a task
(`work 5`); a plan is `plan N` or `plan:N`, in every command.

**Task fields** (metadata, not status):

- `Depends on`: prerequisite IDs; a dependent runs once each is in review or
  `done/`, and `work` works unfinished prerequisites first. `Dependents` is the
  reverse edge; `Plan` its plan (`none` or an id).
- `Crew`: the member it is routed to; in `doing/`, the claim.
- `Tests`: the comma-separated test scripts `ship` runs (`help ship`); all
  green → `done/`. `none` means a person signs off.
- `Fixes`: the task a fix repairs (`help ship`); the original waits in
  `review/` marked `Held: fix #<new>` until the fix lands.
- `Owner`: `human` marks person work (the human test or a person-only task):
  the readiness check keeps it out of `next/` for the person.

**Task sections:** `## Done when (automated)` (each outcome with the targeted
test that proves it, filter arguments included; the whole-codebase suite runs
on its own), `## Signoff (human)`, `## Test log` (command, failing
test, error excerpt), and `## Completed`, which ends with the proof line.

**Test loop** (every worker): check each piece as it is built, fix what fails,
end the session; `work` then runs the task's **Tests** as the harness proof and sends a failure back for one repair round; a failure on missing local setup (an unset variable, `command not found`) holds the task in doing/ with that line named, for you to set up and rerun with `./sprint.sh proof <id>`; a failure that names only files another member of its plan (in review/ or done/) changed files a fix on that member and holds the task in doing/ (`held: fix #N on #B`, the fix added to its **Depends on**) until the fix is in review. `work <id>` on a held task proves it first and starts a session only if it still fails.
`docs/sprintbias/guides/test.md` (## Test loop, ## Edge cases) says how.

## The pipeline

One task's path:

```bash
./sprint.sh newtask "Add a login button"   # → backlog/12-add-login.md
./sprint.sh chat 12                         # define it until it's clear
./sprint.sh work 12                         # into next/; the AI builds, tests, lands it → review/
./sprint.sh ship                         # you sign off: Tests pass → done/ (no Tests: ship --accept 12)
```

For grouped work, use the main path **`chat → work → ship plan:N`**: `plan
start` commits the tasks, each lands on its passing tests and the breaker,
and the run ends once the plan's **test task** lands: after every member lands,
it runs every member's tests, then the full suite, and each failure goes to the
fix pass, whose fix tasks the same run builds. `ship plan:N`, your sign-off,
runs the test task again only when the code changed since it passed.
Plan held on your decision? Answer under the decision task's `## Decision`,
then `./sprint.sh ship --accept <N>`.

## Commands

`./sprint.sh help <cmd>` has the detail; `help <plain words>` finds a command.

```bash
# create (rule 2)
./sprint.sh start               # newcomers: idea → first plan
./sprint.sh newidea "..."       # idea (no name = AI Q&A)
./sprint.sh newfeature "..."    # feature (no name = AI Q&A)
./sprint.sh newtask "..."       # task; --fixes N files a fix for task N
./sprint.sh newplan "Name" [ids]# plan; from:N or backlog gathers its tasks
./sprint.sh newbug "..."        # bug report

# chat
./sprint.sh chat [target] [id…]  # id: define a task · folder: one card per task · plan [id]: author · bugs: inbox

# plan — group and commit related tasks
./sprint.sh plan think 5        # product first, then how best to build each task
./sprint.sh plan start 5        # organize, check + commit members into next/
./sprint.sh plan check [5]      # each member's standing and why it is stuck
./sprint.sh plan done 5         # retire the plan into docs/history/

# work — execute and finish
./sprint.sh work [id …]         # next/ to your sign-off: build, test, fix (ids = just those tasks)
./sprint.sh work plan N         # start plan N, then the same on its members only
./sprint.sh crew [name] [ID]    # list the crew · start one member (add <name> "<role>"; up plan:N)
./sprint.sh ship [id …]         # close review/ → done/ (Tests; --accept <id>, --reject <id> "why", plan:N)
./sprint.sh proof <id> ["cmd"]   # run tests, write its Proof

# look — read-only
./sprint.sh status              # where work stands, what runs now, Next:
./sprint.sh status <id>         # one task: folder, deps, proof, checks, why it waits
./sprint.sh search <keyword>    # search tasks
./sprint.sh history [record]    # finished work, newest first (--since <date>); record: write it down
./sprint.sh learn               # a 20-second demo; writes nothing
./sprint.sh version             # the installed release (also --version)

# keep — config & maintenance
./sprint.sh profile             # build/refresh the project map (show, check)
./sprint.sh sync                # push task changes to GitHub
./sprint.sh validate            # check IDs, deps; --fix renumbers duplicates
./sprint.sh cleanup             # clean stale docs/tmp/ files
./sprint.sh config              # walk provider + model, or show / set <KEY> <value> / models
```

Each run writes a journal, `docs/tmp/run-*.jsonl`, its events listed beside `sprintbias_journal` in `docs/sprintbias/lib.sh`.

## Crew

Crew is for members with different powers (production, credentials) or
sessions you steer. A plan run (`work plan:N`) of clear tasks is
parallel by default (2 jobs; `--steady` runs one task at a time). Each
`docs/crew/<name>.md` holds a member's role, reads, lane and report (`help crew`).
Every member works by these:

1. **Claim through files.** Moving a task into `doing/` with `Crew` set to your
   name is the claim; what must last goes in a task or plan file.
2. **Stay in your lane.** Each member touches only what its file allows.
3. **Land fast and report it.** Land each task with its proof line, send the
   lead the id and proof, take your next.
4. **The lead routes power tasks** from its plan's `## Crew` section, runs
   `work plan:N` for the rest, and hands you one `./sprint.sh ship plan:N`.
5. **Hand off by rule 9.**

## Provider and model

`config` sets keys over `docs/sprintbias/default.conf`: yours in
`docs/sprintbias.local.conf`, the team's in `docs/sprintbias.conf`
(`help config`; every key and its default is in `default.conf`).

```bash
./sprint.sh config set MODEL_WORK claude-opus-5-5   # pin a model for one role
./sprint.sh -g work             # one run on Grok (-c / --claude for Claude Code)
```

Each plan's test task runs `TEST_SUITE`, your full suite (else the **Test:**
command in `docs/project.md`), last; `profile` sets it.

A headless run (`work`, the readiness check, the breaker) gets the SprintBias rules as
its system prompt and loads the project's own settings and `CLAUDE.md`. On
Claude Code it leaves out your `~/.claude/CLAUDE.md`, user settings, user hooks
and auto-memory, so a run behaves the same on every machine: put a hook every
run needs in the project's `.claude/settings.json`, and sign in with OAuth or
an API key in your shell environment. Grok leaves out its memory. `chat`, `plan`, `profile` and
`crew` keep your own setup.

### Fast mode

`./sprint.sh config set FAST on` skips the AI CLI's permission prompts and
runs 4 tasks at a time (`help work`). Fast mode adds reach to `chat`, `crew` and `work`:

- **Build what is missing.** A subagent may build a missing piece the goal
  needs; it lands like any task.
- **Serve both plans.** On another plan's task, read its Goal, serve both,
  and add `Touched by plan N: #id — what and why` to that plan.

## The project map

`docs/project.md` maps where to look: stack, code layout, commands (with
**Test one:**, how to run one test), sources of
truth (glossary, architecture, decisions, API, security, instruction files) and
environments. Its **`## Policy`** lines (**Build:**, **Test:**, **Audit:**) name
its rule docs, which win over the defaults in `docs/sprintbias/guides/`. Only a
person changes a rule: a correction settled in chat becomes a line there.
`Check:` lines name fast commands that `work` runs as each task lands and `ship`
runs before Tests; `profile` offers each fast check the project already has as
one, written once you confirm. `profile` refreshes the map; a new project's
stack goes in its **Build:** guide.

**Standards are a loop.** Every design call follows a written rule in
`docs/guides/` or `docs/designs/`: follow it, improve it, or write one from
the closest example and `docs/sprintbias/standards/`. `profile` offers layers;
`./sprint.sh chat` → "audit us against our standards" checks them.
**Known edges** come from `ship --reject`; test those you touch.

**Docs stay in step.** Work that changes what a source of truth describes
updates it in the same task; governing sources (security policy, decisions,
`CLAUDE.md` / `AGENTS.md`) and out-of-scope gaps go under `### Doc follow-ups`.

---

*Plain folders and markdown. That's it.*
