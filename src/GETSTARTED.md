<!-- SprintBias v0.0.134 -->
# Getting Started with SprintBias

SprintBias keeps your project's work as markdown files in your repo. The folder
a task sits in is its status, and an AI agent helps you define and build it.

## New to this?

1. Open Claude (the desktop app or Claude Code) in your project folder, once
   SprintBias is installed there (## Install below).
2. Tell it what you want: "I have an idea for a booking page".
3. Attach your notes or documents, or point at where they are.

It turns that into a plan and offers to build it. In a terminal,
`./sprint.sh start` does the same.

## What you need

- `bash` and `git`
- [Claude Code](https://claude.com/claude-code) or Grok Build, installed and
  logged in, for the AI commands
- Optional: `python3` (for the demo, the counted context
  handoff, and tidier live output) and `gh` (for `sync --all` to GitHub Issues)

## Install

```bash
./setup.sh ~/code/my-app      # from a clone of SprintBias
# or, from inside your project:
curl -fsSL https://raw.githubusercontent.com/jnun/sprintbias/main/install.sh | bash
```

Press **Enter** for Claude Code or **g** for Grok Build. Setup adds
`sprint.sh`, the manual, and the task folders, and leaves your own files in
place. Run it again any time to update: your work and ID counters stay.

Setup also offers an AI status line (context used, red at half; cost). It saves
`<file>.sprintbias-bak` before its first change to a settings file; put that
copy back to take the line out. `tmux` is suggested for crew sessions; without
it a command warns and goes on.

## First run

```bash
./sprint.sh learn                     # 20-second demo; changes nothing
```

New, empty folder: say what you want to build. The stack follows from the idea.

```bash
./sprint.sh start "what you want"     # the AI drafts it and plans a first small win
```

Project with code: map it first, then say what you want.

```bash
./sprint.sh profile                   # once: the AI maps your stack and docs
./sprint.sh start "what you want"
```

## The loop

```bash
./sprint.sh newtask "Reject empty password on login"   # → backlog/
./sprint.sh chat 12      # sharpen it with the AI until it's clear
./sprint.sh work 12      # check it into next/; the AI builds, tests, lands it → review/
git diff                 # check the change
./sprint.sh ship      # sign off: a last breaker check, its Tests pass → done/
```

A task lands in `review/` with a proof line of the tests it passed, and that
releases the tasks waiting on it. `done/` is your sign-off: `ship` closes
each task whose **Tests** pass, and a task with no **Tests** waits for you to
try it and run `./sprint.sh ship --accept 12`.

## The board

```text
docs/tasks/backlog/   planned
docs/tasks/next/      ready to build (or waiting on your decision)
docs/tasks/doing/     in progress
docs/tasks/review/    in review: built and tested, waiting for your sign-off
docs/tasks/done/      signed off
```

Tasks enter `next/` through the readiness check: `work 12`, `plan start`, or `chat backlog`.
For other moves, use `git mv SRC DEST || mv SRC DEST`. Plain `work` builds
everything forward: it starts plans still in backlog/, builds, polishes what is in review and
ends with what is yours to sign off. `./sprint.sh status` shows the board.

## Going further

```bash
./sprint.sh newplan "Auth" 12 13 14   # group tasks into a plan
./sprint.sh work plan 7               # start, build and polish the whole plan
./sprint.sh ship plan 7            # sign off the whole plan: one y

./sprint.sh crew add lead "Holds the plan" --lead # several named AI sessions
./sprint.sh crew up plan:7                          # one terminal per member
./sprint.sh crew                                    # who holds what, who is running

./sprint.sh -g work                   # this run on Grok (-c for Claude Code)
./sprint.sh config                    # set the default AI and model
```

Run one agent at a time (**Solo**, saves context) or several named sessions you
steer (**Crew**, saves time); `DOCUMENTATION.md` explains both.

Ideas, features, and bugs have their own commands: `newidea`,
`newfeature`, `newbug`.

`./sprint.sh help` lists every command; `help <command>` explains one.
`DOCUMENTATION.md` is the full manual.
