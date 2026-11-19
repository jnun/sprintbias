<!-- SprintBias v0.0.77 -->
# SprintBias

Project management as plain markdown files in folders. The filesystem is the
state, so an agent reads `ls` and knows everything.

> Named `SPRINTDOCUMENTATION.md`? Same manual: your project already had a
> `DOCUMENTATION.md`, and your `CLAUDE.md` / `AGENTS.md` pointers target this name.

## How it works

1. **A task is a markdown file** describing an outcome in plain language.
2. **Its folder is its status.** Move the file to change status.
3. **The AI runs the pipeline:** `chat` defines work, `work` builds and tests it,
   `polish` perfects it. You sign off.

One command drives it: `./sprint.sh`. `./sprint.sh help` lists the commands and
`./sprint.sh status` shows where work stands.

**Words used here:**

- **sprint**: the tasks in `next/`, ready to build now.
- **the gate**: the AI check a task passes to enter `next/`; it grounds the task,
  decides open calls, and stamps it READY, BLOCKED or COMPLETE.
- **landed**: in `review/` with a proof line; its dependents may start.
  **Signed off**: in `done/`.
- **project map**: `docs/project.md`, pointers to where the project's
  knowledge lives.
- **breaker**: a fresh agent that tries to break landed work, one per area in a
  plan's **break pass**.
- **human test**: one `**Owner**: human` task per plan holding every person-only check,
  laid out as one walkthrough: set up once, then numbered steps in order.
  `promote plan:N` closes it with the plan; with `--test-later` the plan closes
  now and `promote --accept <id>` closes the test later.
- **person-only task**: an `**Owner**: human` task with no `## Results` section:
  work only the person can do (a store listing, an approval). Agents leave it
  where it sits; the person closes it with `./sprint.sh promote --accept <id>`.
  It holds no other task unless it carries `**Safety hold**: <why>`, for a
  security or safety risk (live secrets, production data, money, real users).
- **plan states**: `status` and `plan check` read each plan in folder words,
  from its members' folders: backlog, next, doing (running, or paused
  when no live run holds an open member), blocked (the note names the first
  cause), review (every member landed), done. The plan
  file's `**Status:**` line is only plan start's record (`DRAFT → READY → STARTED`,
  set once), never a state. A plan that reads blocked needs repair;
  a task in `blocked/` cannot start yet.
- **the sprint walk**: `chat sprint`, one conversation over `next/` and
  `blocked/` that checks dependencies and readiness.
- **crew**: named AI sessions, one file each in `docs/crew/`. A member's *May
  touch* is its **lane**; the **orcha** (`**Orcha**: yes`) holds a plan and routes
  its tasks; the plan's `Active:` line names the members that run in their own
  sessions. **emit**: sprint.sh hands its prompt to the agent already running it.

## Rules for AI agents

Every command ends with one result line, then `Next: ./sprint.sh …`, the best
next step. When the person names no work, run `./sprint.sh status` and offer its
`Next:` line.

1. **Change status by moving the file:** `git mv SRC DEST || mv SRC DEST` (plain
   `mv` covers a new, untracked file).
2. **Create work with `./sprint.sh`** (`newtask`, `newbug`, …); it assigns the ID
   and fills the template.
3. **Leave the framework to `setup.sh`.** It updates `docs/sprintbias/`, `sprint.sh`
   and this manual. `docs/sprintbias/` holds only the framework; your work
   lives everywhere else under `docs/`.
4. **Old dates in `review/` or `done/` mean finished, not stale.**
5. **You define, build, land, and perfect; the person approves.** You may run
   `promote <id>` or bare `promote`: it closes to `done/` only tasks whose
   **Tests** pass. `promote --accept`, the `promote plan:N` approval, commit,
   push, `sync` and releases are the person's: run them only when the person
   asks in this conversation. Secrets stay the person's.
6. **Chat asks; work finishes.** `start`, `chat`, `chat plan` and the sprint walk ask the
   person one question at a time, each with a `(suggested)` answer, until the work
   is clear (`docs/sprintbias/ai/conversation.md`). Everywhere else (work, the gate,
   `plan think`, crew), decide each open call by best practice, good security,
   elegant code and the best UX, record it as `- Decided: X, because Y` (a task's
   `## Notes` before work, `### Decided` under `## Completed` during work, a plan's
   `## Decided`), and keep going. A call that changes a word people read, a stored or
   public name, or what a person can do is written in its place as
   `- Consequence: X, was Y, because Z`, listed first in every end report. What only a person can confirm goes under
   `### Assumptions` and joins the human test. The person sees every call at the
   end and changes one with `./sprint.sh newtask "<the change you want>"`. An open
   question keeps its `(Suggestion: …)`, and `work` takes it as the answer.
   `blocked/` is for work with no reasonable reading. Missing access is built to
   a stub; the person's step and tests wait for plan close. A tool idea becomes `./sprint.sh newtask "…"`; then back to the goal.
7. **Start from the project map** (`docs/project.md`). Ground a task
   before working it: its `## Grounding` names the sources, terms, standards and
   conflicts. Sources of truth are the authority: name a conflict openly.
   `docs/history/` says why an area is the way it is. No map yet? Ask the person to
   run `./sprint.sh profile`, and read the README and code meanwhile.
8. **Work alongside other agents.** Every task in `doing/` is an agent at work.
   Announce yours with one line in its `## Grounding`, full repo-relative paths
   (`**Touching:** src/auth/login.ts, src/auth/session.ts`). Read the others' at
   the start and whenever a file changes under you, and leave their changes as
   they are. When two tasks rework the same code, the lower id goes first; the
   higher builds around it and notes the overlap under `## Completed`. A parallel
   `work` run runs overlapping tasks one after another (config
   `PARALLEL_SHARED_FILES` lists files every task may share).

   Each parallel job runs with `SPRINTBIAS_SLOT` (1, 2, …; unset otherwise).
   Map it in your test setup to keep jobs' data apart:
   `TEST_ENV_NUMBER=$SPRINTBIAS_SLOT` for Rails, or a test-database name suffix.
9. **Hand off at half your context window**, every session. Past half
   (the model's window, or `CREW_HANDOFF_TOKENS`), stop at a safe point,
   land what is done, and write the handoff as instructions where the next session
   reads first (the task's `## Notes`, the plan's `## Crew` for an orcha, a
   `Context from chat` note for `chat`): what is done, the next step, the open
   calls, the files to read. Start the fresh session when you can (a background
   `work <id>`, a fresh subagent), otherwise give the person its command, and
   answer the newcomer's read-back before you end.

## Principles

1. **Lean into agent bias**: build around what AI does well: read, reason, decide.
2. **Minimize context cost**: fewer, sharper commands. Pruning is a feature.
3. **Name in common language**: `task`, `chat`, `work`, `plan`.
4. **Instruct positively**: state the desired path; keep "never" for costly invariants.

Tie-breaker: **simple, clean, fast, common language, biased toward action.**

## Structure

```
docs/
├── sprintbias/          # framework, updated by setup.sh (rule 3)
│   ├── scripts/ ai/     # the commands and their AI instructions
│   ├── guides/ help/    # workflow guides; per-command help pages
│   ├── learning/        # demos you watch: ./sprint.sh learn
│   └── DOC_STATE.md     # ID counters (yours)
├── ideas/  features/    # rough concepts; fully defined specs
├── tasks/{backlog,next,doing,blocked,review,done}/   # work — folder = status
├── plans/               # named lists of task IDs (an index, not a stage)
├── history/             # finished work: one record per retired plan
├── crew/                # one file per named AI session
├── bugs/                # open bug reports (an inbox)
├── guides/  tests/  designs/  examples/  data/       # your content
└── tmp/                 # scratch (gitignored)
```

## Folders = status

| Folder | Meaning |
|--------|---------|
| `backlog/` | planned, not started |
| `next/` | the sprint: passed the gate, ready to build |
| `doing/` | actively worked, or stopped short (its `## Outcome` says why); the next `work` resumes it |
| `blocked/` | cannot go on without you: the task is unreadable, or it spent its budget cap (a budget stop: its plan reads `doing (… paused)`, not blocked) |
| `review/` | built; **landed** once it carries a proof line, then awaiting your sign-off |
| `done/` | **signed off** by you |

## Distinctions that trip up agents

- **landed ≠ signed off.** A landed task (`review/` with
  `**Proof**: YYYY-MM-DD · <targeted test commands> · pass` under `## Completed`)
  releases its dependents at once; in `review/` without proof it is *in review,
  unproven* and releases nothing. Only `promote` moves work to `done/`: on its own
  when **Tests** pass, with the person's approval otherwise (`promote --accept <id>`,
  or one `promote plan:N` per plan). The full suite runs once, at plan close (a
  green run is reused until the tree changes), or before sign-off for a task in no plan.
- **blocked ≠ dependent.** *Blocked* = *this* task can't start (no reasonable
  reading of it); fix with `chat <id>`, then re-gate. A
  question is decided, not blocked (rule 6). *Dependent* = clear but waiting on
  another task via `Depends on`; it stays where it is.
- **plan ≠ folder.** A plan (`docs/plans/N-name.md`) lists related task IDs; its
  members stay in the task folders. At review, `plan check N` lists your close
  steps; `promote plan:N` closes it and retires it into `docs/history/`.
- **COMPLETE ≠ done/.** COMPLETE is a gate verdict ("already built") and routes to
  `review/` like any finished task.
- **A bare number is a task** (`work 5`); a plan is `plan N` or `plan:N`, in every command.

**Task fields** (metadata, not status):

- `Depends on`: prerequisite IDs. A dependent runs once each prerequisite has
  landed or is in `done/`; `plan start`, `work` and `promote` all keep that order.
  `work N` works N's unfinished prerequisites first.
- `Dependents`: the reverse edge. `Plan`: its plan (`none` or an id).
- `Crew`: the member it is routed to; in `doing/`, the claim.
- `Tests`: test scripts that `promote` runs, comma-separated (`.sh` with bash;
  others with config `TEST_RUN`, else `.py` with pytest); all green → `done/`.
  They live under `docs/tests/` or a folder named in config `TEST_ROOTS`; words
  after a script are its arguments. `none`, or prose naming no script, means a
  person signs off.
- `Fixes`: the task a fix repairs, filed by `promote --reject <id>`
  or a failing suite at `promote plan:N` (`none` when no member's files match).
  `Held`: on the original, `fix #<new>`; it stays in `review/`, frees its
  dependents when the fix lands, and closes when it is in `done/`.
- `Owner`: `human` marks person work (a plan's human test or a person-only
  task, see **Words used here**): the gate keeps it out of `next/`, and `work`,
  `loop` and crew leave it to the person.

**Task sections:** `## Done when (automated)` (each outcome with the test or
command that proves it), `## Signoff (human)`, `## Test log` (command, failing
test, error excerpt), and `## Completed`, which ends with the proof line.

**Test loop** (every worker): build, test, adjust, resolve, fix, submit, in that order.
Build the smallest testable outcome first; test it with the targeted tests (those
Done when names, plus tests for the code your Touching files feed); adjust what
fails, logging it under `## Test log` and auditing the test first (one that leans
on the local `.env`, keys, network or clock sets up what it needs or skips);
resolve known conflicts (the docs, a `- Decided:` line, a task in `doing/`) and
record each; fix every known bug, including one the task did not cause, until
green; submit to `review/` with `## Completed` and the proof line, which ends in
`pass`. Only a failure still unexplained lands without proof.

**Edge cases** (one list for gate, worker, crew and breaker): a task's example
stands for its class. Test each Done when case plus round trips (every form your
docs tell people to write, and what real tools emit), again and after (run twice,
older state, hand edits), empty / one / many / malformed, and neighbors (other
code on the same data). Each known bug is fixed now, as deep as a solid result
needs, and listed under `### Edges found`.

## The pipeline

Work flows one way: **backlog → next → doing → review → done**. One task's path:

```bash
./sprint.sh newtask "Add a login button"   # → backlog/12-add-login.md
./sprint.sh chat 12                         # define it until it's clear
./sprint.sh work 12                         # gate it into next/; the AI builds, tests, lands it → review/
./sprint.sh promote                         # you sign off: Tests pass → done/ (no Tests: promote --accept 12)
```

A task enters `next/` through the gate (`work N`, `plan start`, or `chat
<folder>`'s [w]), or through `chat plan` when it is already READY with a tested
Done when.

For grouped work, use the spine **`chat → plan start → work → promote plan:N`**:
`plan start` commits a plan's tasks at once, then it runs in four stages
(`BREAK=plan`). **Build**: `work` or `loop` builds each task; its passing tests
land it. **Audit**: a read-only review checks it while
its dependents build. **Finish the plan**: every member lands, longest chain
first. **Break pass**: at `promote plan:N`, your one sign-off, the full suite
runs, then a breaker per area files what it cannot fix. `--no-break` skips
audit and breaker (`help work`, `help promote`). `plan start` gates a
member in `blocked/` with the rest; one that still cannot start stays there with
its `./sprint.sh chat <id>` line. A member stopped by its budget cap
sits in `blocked/` stamped `budget` while its plan reads `doing (… paused)`: raise
the cap (`BUDGET_WORK`) or split the task in its `chat <id>`.

`chat plan N` plans in one session: it creates tasks, edits them, and sets
**Depends on** / **Dependents** across plans.

## Commands

One line each; `./sprint.sh help <cmd>` has flags and detail;
`help <plain words>` (`help new idea`) finds a command.

```bash
# create (rule 2)
./sprint.sh start               # newcomers: idea → first plan
./sprint.sh newidea "..."       # idea (no name = AI Q&A)
./sprint.sh newfeature "..."    # feature (no name = AI Q&A)
./sprint.sh newtask "..."       # task
./sprint.sh newplan "Name" [ids]# plan — a named list of task IDs
./sprint.sh newbug "..."        # bug report
./sprint.sh newtest "Name"      # test loop for a deployed thing

# chat — the conversational engine
./sprint.sh chat [target] [id…]  # id: one task (several: one after another) · folder: one card per task · plan [id]: author · bugs: inbox · none: sprint health

# plan — group and commit related tasks
./sprint.sh plan think 5        # product first, then how best to build each task
./sprint.sh plan start 5        # gate + commit members into next/
./sprint.sh plan check 5        # each member's standing and why it is stuck
./sprint.sh plan check          # one line per plan, in folder words (backlog … done)
./sprint.sh plan polish 5       # excellence-judge the plan's finished work
./sprint.sh plan done 5         # retire the plan into a history record (docs/history/)

# work — execute and finish
./sprint.sh work [N]            # run READY tasks (work N = one by id; count N caps how many; --no-break skips the breaker)
./sprint.sh work plan N         # start plan N if needed, work only its tasks; the rest waits
./sprint.sh loop                # autopilot: drain next/ (--refill starts the next READY plan when it empties)
./sprint.sh gate [folder]       # off-spine quality gate: re-gate next/ or report elsewhere
./sprint.sh crew [name] [ID]    # list the crew · start a session as one member (add <name> "<role>";
                                #   up plan:N starts the orcha; tmux adds a window per member)
./sprint.sh split <path>        # split a large task into subtasks
./sprint.sh polish [id]         # sweep review/, deep-judge a task, --code audit, or --break <id|plan:N>
./sprint.sh promote [id]        # close review/ → done/ (Tests; --accept <id>, --audit, --reject <id> "why",
                                #   plan:N = sign off a plan that reads review, one approval)
./sprint.sh proof <id> ["cmd"]   # run tests, write its Proof

# look — read-only
./sprint.sh status              # where work stands, each line's command, then Next: (--edges: agents' catches vs yours)
./sprint.sh status <id>         # one task: folder, plan, deps, proof, why it waits
./sprint.sh agents              # every AI session, local and remote
./sprint.sh search <keyword>    # search tasks
./sprint.sh history             # finished work, newest first (--since <date|tag> = release notes)
./sprint.sh history record      # write done/ tasks no plan record covers into docs/history/
./sprint.sh learn [demo]        # watch a demo (bare lists them)
./sprint.sh align               # feature alignment

# keep — config & maintenance
./sprint.sh profile             # build/refresh the project map (show = print, check = drift, no AI)
./sprint.sh sync                # push task changes to GitHub
./sprint.sh validate            # integrity-check IDs + deps (--docs, --commands guard the catalog)
./sprint.sh cleanup             # clean stale docs/tmp/ files
./sprint.sh model show          # see/list/set the AI model per role
./sprint.sh config              # set provider + default model (interactive)
./sprint.sh fast [on|off]       # fast mode for this machine (bare = show; off = steady)
./sprint.sh shell               # terminal prompt with branch and clock (--statusline for AI windows)
./sprint.sh deps                # file a task auditing outdated/vulnerable deps
```

> Shorter: `alias sprint='./sprint.sh'` (`docs/sprintbias/guides/sprint_command.md`).

## Solo

One agent at a time saves context: the code is read once. **Crew**, several
sessions at once, saves time.

- **Run in dependency order.** `work` drains `next/`, releasing each dependent as
  its prerequisite lands; `loop` does it on autopilot (`help loop`).
- **Batch related tasks** in one plan, so what one task learned serves the next.
- **Close with one sign-off:** `promote plan:N`.

## Crew

The orcha (orchestrator) keeps everyone busy; members such as a builder, a bug
fixer or a security pass do the work. Each member is one file,
`docs/crew/<name>.md`: its role, what it reads first, what it may touch, how it
reports. `./sprint.sh crew setup` builds a crew from your project, and the
project map first when there is none.
`crew <orcha> plan:N` runs the members as subagents (each reads its rules from
`SPRINTBIAS_MODE=emit ./sprint.sh crew <member> <id>`); `crew <name>` starts one
member in its own terminal. `crew up plan:N` starts each member the plan's `Active:`
line names in its own session (tmux suggested; without it, members run as
subagents). Every member works by these:

1. **Claim and route through files.** A task's `Crew` field routes it to a member.
   Moving it into `doing/` with `Crew` set to your own name is the claim; a task in
   `doing/` held by someone else is theirs. Messages reach members by crew name and
   only nudge; what must last goes in a task or plan file.
2. **Stay in your lane.** Each member touches only what its file allows.
3. **Land fast and report it.** Land each task with its proof line, tell the orcha the
   id and proof (or write it on the plan's `## Crew` board), and take your next.
4. **The orcha splits and routes.** It decides like every agent (rule 6) and holds
   the plan in its `## Crew` section. It sends a task no lane covers to the closest
   lane, splits work as wide as disjoint `**Touching:**` lists allow, and routes what
   each landing releases. At review it runs the full suite, routes each fix to the
   original's builder (else the closest lane), and hands you one
   `./sprint.sh promote plan:N`.
5. **Hand off by rule 9.** The orcha keeps its state in the plan's `## Crew` and
   sets `**Handoff:** ready`; a subagent member returns `Handoff: #id`.

With fast on, holds and lanes bend: `help crew`. Without a crew, `work N` in each
terminal runs agents side by side (rule 8). Watch one with `./sprint.sh learn
teamwork`; the full guide is `docs/sprintbias/guides/crew.md`.

## Learn more

| Question | Where |
|----------|-------|
| How do I do X with a command? | `./sprint.sh help <cmd>` or `help <plain words>` (pages in `docs/sprintbias/help/`) |
| What does it look like in motion? | `./sprint.sh learn` or `<cmd> --demo` (demos in `docs/sprintbias/learning/`) |
| How does a whole workflow fit together? | `docs/sprintbias/guides/` |

## Creating work

Each **create** command fills `docs/<type>/.TEMPLATE-*` and advances
`DOC_STATE.md`. `newplan "Name" from:24` gathers a finished
plan's follow-ups; `newplan "Name" backlog` gathers the whole backlog.

## Provider and model

Your CLI, provider, and per-role models live in `docs/sprintbias/config`.

```bash
./sprint.sh config              # pick provider (Claude Code / Grok Build) + default model
./sprint.sh model set work claude-opus-5-5   # pin a model for one role
./sprint.sh -g work             # one run on Grok (-c / --claude for Claude Code)
```

Set `TEST_SUITE` to your full test command (`TEST_SUITE=npm test`) for
`promote plan:N` to run at plan close. `docs/sprintbias/config.local` (gitignored)
holds personal overrides; precedence: env var → per-run flag → `config.local` →
`config` → tier default. Agents have no spending cap unless you set `BUDGET_WORK`
(and `BUDGET_AUDIT`, `BUDGET_BREAK`; Claude Code only).

### Fast mode

`fast on` skips the AI CLI's permission prompts and runs independent tasks 4 at a
time; `fast off` (steady) is the default. It is per machine; `--fast` or `--steady`
before any command sets one run (`help fast`). Fast mode adds reach to `chat`,
`chat plan`, `crew` and `work`:

- **Build what is missing.** An agent may start a subagent to build a missing piece
  the goal needs; it lands in `review/` with a proof line like any task.
- **Serve both plans.** Before touching another plan's task, the agent reads
  that plan's Goal, serves both goals, and adds `Touched by plan N: #id — what
  and why` to that plan.

## The project map

`docs/project.md` maps where to look: stack, code layout, commands, sources of truth (glossary,
architecture, decisions, API, security, instruction files), and
environments (local, CI, deploy). Its **`## Policy`** lines (**Build:**, **Test:**, **Audit:**) name
its rule docs. Each prompt points at its phase's doc after the framework
default in `docs/sprintbias/guides/`; the project's doc wins. Only a person changes a rule:
a correction settled in chat becomes a line there. `Check:` lines name fast commands that `work` runs as each task lands
(repairing failures) and `promote` runs before Tests.
`./sprint.sh profile` refreshes the map; `crew setup` builds one if missing.
Before work, the gate writes each task's **`## Grounding`**: sources, glossary
terms, **Standards**, and each conflict settled.

**Standards are a loop.** Every design call follows a written rule in the standards docs (`docs/guides/`,
`docs/designs/`): follow it, improve it when unclear, or write one from the closest
example. **Known edges** in the map come from `promote --reject` (`help promote`);
test the ones your change touches.

**Docs stay in step.** When work changes what a source of truth describes, update
it in the same task. Governing sources (security policy, decision records,
`CLAUDE.md` / `AGENTS.md`) and out-of-scope gaps go under `### Doc follow-ups`;
`work` and `promote` gather them into one backlog task.

## Installing

Website: [sprintbias.com](https://sprintbias.com) · Source: [github.com/jnun/sprintbias](https://github.com/jnun/sprintbias)

`./setup.sh` (from a clone, or `curl -fsSL
https://raw.githubusercontent.com/jnun/sprintbias/main/install.sh | bash`) installs
SprintBias into your project and adds a short pointer to this manual at the top of
`CLAUDE.md`, `AGENTS.md` and `README.md`; the rest of your files stay yours. Re-run
it to update: your ID counters and work stay. It needs `bash`, `git`, and Claude
Code or Grok Build for the AI commands, `gh` for `sync --all`, and `python3` for
`agents`, the demos (`learn <demo>`, `<cmd> --demo`) and `status --edges`.
`tmux` is a suggestion: a command warns and goes on without it.

---

*Plain folders and markdown. That's it.*
