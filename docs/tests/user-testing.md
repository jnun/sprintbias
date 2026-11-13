# User testing

Manual checks that prove SprintBias does what the README and `DOCUMENTATION.md`
promise. Run them in a fresh install, never in this repo:

```bash
mkdir /tmp/sb-try && ./setup.sh /tmp/sb-try && cd /tmp/sb-try && git init
```

Each line is an action and what you should see. A failure becomes
`./sprint.sh newbug "…"` in this repo with the step and what happened.

## Install and onboarding

- `./setup.sh <path>` into an empty project → one provider question; Enter picks Claude Code, `g` picks Grok Build.
- Install into a project that already has `CLAUDE.md` / `AGENTS.md` → the installer adds a pointer or asks first; your own text is untouched.
- Re-run `./setup.sh` on an installed project with tasks in it → framework updates; your tasks, plans and ID counter are kept.
- `.gitignore` gains the SprintBias entries; `docs/tasks/{backlog,next,doing,review,done,blocked}` exist and are empty.
- `./sprint.sh learn example` → a 20-second demo plays and touches no project files (`git status` clean).
- `./sprint.sh learn` with no name → lists every demo; each one plays to the end.
- `GETSTARTED.md` walkthrough, followed word for word, works without guessing.

## Help and discovery

- `./sprint.sh help` → command list grouped create · chat · plan · work · look · keep.
- `./sprint.sh help work` and `./sprint.sh work --help` → the same page.
- `./sprint.sh help new idea` → finds `newidea` with no AI; nonsense words print one line and exit 1.
- Bare `help` at a terminal, then words that match nothing → offers `Ask the AI instead? [y/N]`; `y` gives a read-only answer.

## The core loop (README "Try it")

- `./sprint.sh profile` → interactive; writes `docs/project.md` with stack, commands and sources of truth.
- `./sprint.sh profile show` prints it; `profile check` reports drift after you rename a file it lists.
- `./sprint.sh newtask "Reject empty password on login"` → `backlog/<id>-reject-empty-password….md`, ID assigned, counter advanced.
- `./sprint.sh chat <id>` → one question at a time, each with a `(suggested)` answer, until the task is clear.
- `./sprint.sh work <id>` → gate moves it to `next/`, the AI builds and tests it, task lands in `review/` with `## Completed` and a `**Proof**:` line.
- `git status` → the code change and the task move both show as git changes.
- `./sprint.sh promote` → runs the task's **Tests**; green moves it to `done/`.
- A task with no Tests → `promote --accept <id>` is the only way it reaches `done/`.

## Creating work

- `newidea`, `newfeature`, `newbug`, `newtest` each create a templated file with the right name and ID.
- `newidea` / `newfeature` with no name → AI Q&A that writes the file.
- Two terminals running `newtask` at the same moment → two different IDs.
- `newplan "Auth" 12 13` → plan file listing both tasks; `newplan "Next" backlog` binds every unplanned backlog task.

## Chat

- `chat 12 13 14` → talks the three tasks through one after another.
- `chat backlog` / `chat blocked` → sweeps the folder, offering a move per task (`[w]` gates into `next/`).
- `chat bugs` → walks the bug inbox; a confirmed bug becomes a task.
- `chat` with no target → sprint health walk.
- `chat plan <id>` → creates missing tasks and sets **Depends on** / **Dependents** on both sides.

## Plans

- `plan think <id>` → improves the plan; every call listed under `## Decided`.
- `plan start <id>` → gates members into `next/`, Status becomes STARTED; an underdefined member stays in `blocked/` with its `chat <id>` line.
- `plan check <id>` → STARTED / LANDED / SIGNED OFF and each member's standing; moves nothing.
- `work plan <id>` → starts the plan if needed and works only its tasks; other `next/` tasks wait.
- `promote plan:<id>` → runs `TEST_SUITE` once, files a fix task per failure, asks you for one approval, moves the whole plan to `done/`.
- `plan done <id>` → retires the plan into `docs/history/`.
- `history` lists it; `history --since <date>` prints release notes.

## Work and quality

- `work` with tasks that depend on each other → each dependent starts only after its prerequisite lands with proof.
- A task the AI cannot start → lands in `blocked/` with `## Outcome` and a reason; never left half-done.
- Kill the AI CLI mid-task → task stays in `doing/` stamped `failed`, with a resume command; it does not go to `blocked/`.
- Every run ends listing its `- Decided:` calls; `newtask "<the change you want>"` is offered to change one.
- Breaker runs after each landing and writes its result in the task; `work --no-break` skips it.
- `polish` sweeps `review/`; `polish <id>` deep-judges one task; `polish --code` audits code.
- `promote --reject <id> "class: case"` → files a linked fix task, holds the original, adds a line to `## Known edges`.
- `status --edges` → defects the agents caught vs defects you found.
- `gate next` re-gates `next/`; `split <path>` splits a large task into subtasks.

## Parallel work and autopilot

- `work --fast` with four independent tasks → up to four run at once; progress line per task every 30 seconds.
- Two tasks whose `**Touching:**` lines name the same file → never run at the same time; tasks touching only `CHANGELOG.md` still run together.
- One task's breaker running → other tasks keep launching and landing; that task's dependents wait.
- `loop` → drains `next/` one task at a time with no pause between tasks.
- `loop --fast` → each pass runs a parallel batch; status line counts completed, failed and crashed.
- `loop --refill --retry` → when `next/` empties, starts the next READY plan and retries this run's blocked tasks once.
- A task that crashes twice in `loop` → retried once, then left in `doing/` with a resume command, and the loop stops.
- `loop --hours 1 --fast` → stops starting new work after an hour.
- Ctrl-C during any run → no AI processes left running (`./sprint.sh agents` shows none); tasks are in `doing/` or `next/`, none lost.

## Crew

- `crew setup` → reads the project, builds the smallest crew, fills member files, lists its calls and the start commands.
- `crew add dill "Finds and fixes bugs"` → `docs/crew/dill.md` from the template.
- `crew` → lists members and the tasks each holds.
- `crew <orcha> plan:<id>` → the orcha routes wave 1 at once, keeps the plan's `## Crew` board current, and runs members as subagents.
- `crew <member>` in its own terminal → starts as that member and claims its routed task by moving it to `doing/` with its name.
- Two members never edit the same file at once; the lower task id owns shared code.
- A long orcha session → hands off by itself: writes `### Orcha notes`, a fresh orcha starts and continues from Next.
- At plan close the orcha hands you exactly one command: `promote plan:<id>`.
- `crew <name>` run inside an AI session → prints the startup prompt instead of opening a session.

## Look

- `status` → counts per folder and `fast: on|off`.
- `agents` → every AI session on this machine with name, project@branch, model, context and topic; `agents label` titles each terminal.
- `search <keyword>` finds tasks; `align` reports feature alignment.

## Keep

- `config` → sets provider and default model; `model show` reflects it; `model set work <id>` pins one role.
- `config.local` overrides `config` and is gitignored.
- `fast on` / `fast off` → saved per machine; `--fast` / `--steady` before a command applies to one run.
- `validate` flags a broken **Depends on**; `validate --fix` repairs it.
- `cleanup` removes stale `docs/tmp/` files; `deps` files a dependency-audit task.
- `shell install` → prompt shows machine, path, branch and clock; `shell remove` restores your prompt.
- `sync` → pushes task changes to GitHub issues (needs `gh` auth).

## Providers

- `./sprint.sh -g work <id>` → the same task lands on Grok Build exactly as on Claude Code.
- Inside a Claude Code or Grok session, an AI command prints its prompt for that session instead of nesting a CLI.

## Human-owned actions

- No command commits, pushes or moves anything to `done/` without your answer.
- Uninstall: delete `docs/sprintbias/` and `sprint.sh` → your tasks and history stay in git as plain Markdown.
