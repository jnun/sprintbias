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

**This guide lives in `docs/guides/` (repo-only, not mirrored into `src/`).**
Provider edges (tools, models, emit) live in
[provider-reality.md](./provider-reality.md).

**Every command ends the same way:** one plain result line (what happened or
where things stand), then `Next: ./sprint.sh <command>`, optionally followed by
`   # why`. One command, the best next step, so a person copies it and an agent
runs or offers it. Lines above the pair name a command per item they list.

---

## The loop this surface exists to run

```
chat  →  plan start  →  work  →  polish
 │            │            │         │
 human      commit      automate   quality
 decides    to next/    the queue  after
```

Human judgment injects at **chat**. Logic and automation carry **plan**,
**work**, and **polish**. Bare `work` runs the spine from plan start through
polish to the person's sign-off. Everything else is mint, look, or keep.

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
keep	Housekeeping			Integrity, config, sync, deps

**`chat` shapes. `plan` acts. `work` does.**

- A plan is scaffolded by `newplan` (optional members: ids, ranges, `parent:N`, `from:N`, `backlog`). Work filed while reviewing plan N carries `**From plan**: N` (`newtask --from-plan N`); `plan done N` prints `newplan "…" from:N` to group it.
  When members are pre-bound, fast-lane next step is `plan start` → `work`
  without full `chat plan` ceremony. Otherwise author with **`chat plan`**, then
  decisive plan verbs: `plan think` (optional critique), `plan start` (gate +
  commit to `next/`; `--commit-only` skips the AI gate). `work` then builds and
  polishes the plan; `promote plan:N` signs it off.
- There is no bare conversational `plan`. Authoring lives in `chat` so one
  engine owns every human-in-the-loop walk.
- The unit of work stays a **task** (file under `docs/tasks/`, created by
  `newtask`). `work` is the *verb* that executes READY tasks — not a rename of
  the noun.

---

## Target catalog

Only target names. No archaeology in this table.

**Several ids:** a command that acts on one task id takes several, space-separated,
and handles them one at a time in the order given (a repeated id runs once). An
id-first argument list is ids only; a word-first form keeps its own arguments.

### Create — `new*`

Command				Mints
start [words] [file or folder…]	Idea, features and a first plan in one conversation (runs the new* steps); brings the person's files into docs/ideas/sources/ first
newidea [name]		Idea to refine (no name = AI Q&A; with name = template)
newfeature [name]	Feature spec (no name = AI Q&A; with name = template)
newtask				Task (the unit of work)
newplan				Plan (named list of task IDs; trailing ids / ranges / parent:N / from:N / backlog bind members)
newbug				Bug report (inbox)
newtest				Test loop for a deployed thing

### chat — shape with a human

Command					Does
chat \<id\> [\<id\> …]	Define / refine / split one task in conversation; several space-separated ids run one after another, each in a fresh session
chat \<folder\>			Sweep backlog / next / blocked — verdict-first sort; [p] files a task into an open or new plan (never starts it); the summary names each touched plan's next command
chat plan [id]			Author or refine a plan (plan id; bare = pick one); works plan think's decision checklist first, one line at a time
chat bugs				Sort bug inbox into backlog (fixed → delete, clear → task, unclear → task with an open question)
chat					Menu that includes newtask, newplan, chat folder, chat plan (plan id; bare = pick one), chat bugs (bare = work through oldest to newest or until stopped)

One conversational engine. Target chooses depth; the method is always
Probe → Ground → Recommend → Open the floor. Decisions land in the durable
artifact, never only in the chat.

### plan — compose the sprint

Command						Does
plan think [id] [--model]	Automated critique of a plan, product first (laid out, solves the big problem, best ways in), then each member (elegant, efficient to build, provable, more antifragile); decides and applies each finding (each call in the file it governs), holds only goal questions in docs/tmp/plan-<id>_discuss.md and hands off to chat plan <id>
plan start [id] [--model]	Gate every workable member and commit into `next/` (deps must be in sprint or co-promoted; no hard size cap; warn over 10; latches STARTED; `--model` pins the gate model); gathers every Signoff (human) item into one human test (`**Owner**: human`, review/)
plan check [id]				Passive health report (reads files, changes none, no AI) — computed plan state in the folder words (the word and note bare `plan check` prints: backlog / next / doing / blocked / review / done), open · landed · signed off counts, flags for review/ without proof and open fix tasks, member lifecycle rollup, and per-member definition state (undefined / defined / in process / abandoned). A Shape block (lib.sh sprintbias_plan_shape, advice only) gives member count, critical path, widest set, overlap groups and `split` / `sweep` flags for oversized unlanded members; plan start prints the same flags as warnings. A Blocked section prints each cause record (lib.sh sprintbias_plan_causes: failed, stalled, sent-back, blocked, missing, unproven) with the command that clears it; a Why section names each other unlanded member's reason from its files. Bare: one line per plan from lib.sh sprintbias_plan_summary, `plan N  <word>  <title>  (note)` in the folder words (backlog / next / doing / blocked / review / done), the same line status prints, and a Next ranked blocked, doing (paused), review, next, backlog. Ends with a result line and Next: ./sprint.sh …. Exit 0 clean · 1 misuse · 3 a plan reads blocked (failed run, stalled claim, sent back 2+, blocked/, missing file, review/ without proof). No moves, no AI (`plan-check.sh`)
plan done [id]				Retire — write the plan's history record to `docs/history/` and remove the plan file once every member is in `done/`; prints a changelog line

`next/` **is** the sprint. A plan file never moves; only member tasks do. A plan
file carries its own `**Status:** DRAFT | READY | STARTED` — plan start's
one-way record (members committed to `next/`), never a state and not a mirror of
where members sit; the plan reads in the folder words, computed from them.
`plan done` retires the plan into a history record in `docs/history/` and
removes the file, never a stored DONE status.

### work — autonomous transform

Implements only. Never `git commit`, never `./ship.sh` / version bump / mirror —
those stay with the developer (even when a task file names them).

Command							Does
work							Run everything forward to the person's sign-off (`pipeline.sh`): resume doing/, start every READY plan, work next/ (`work.sh`), look again at most 3 more rounds, polish what landed (`polish.sh`), then the sign-off list (ready / needs you / commands). Bounds: a second CLI crash stops the run; `--hours N` caps it; `--safe` makes polish report and file. `count N`, `--dry-run` and emit mode run only the queue
work \<id\>						Work ONE task by number (a bare number is always a task; with no task N but a plan N it exits 1 with `Did you mean: ./sprint.sh work plan N?`); auto-gate into next/ if out of frame, else re-run; unfinished prerequisites (backlog/, next/, doing/) are gated in and worked first, held only on review/-unproven, blocked/, person-only or a cycle
work count N					Execute at most N READY tasks (replaces the old bare-number cap)
work --dry-run					List what this run would work and the person-only (`**Owner**: human`) tasks it leaves for you; moves nothing. Every work run skips person-only tasks and lists each with `promote --accept <id>`
work plan N						The same stages on plan N only (runs plan start first for backlog/ members); the rest of next/ waits
work --no-break					Skip the breaker and the polish pass for this run. A finished task goes through one landing path: proof, checks, breaker, audit (`--audit`), each printing one `✓ pass` / `⚠ findings` / `· skipped` line under one time limit (BREAK_TIMEOUT). BREAK=plan (default): a plan task lands on proof and checks, and polish breaks the whole plan once every member lands; a task in no plan gets the breaker when it lands. BREAK=on: the breaker after every task, with dependents waiting; BREAK=off: none
work --model \<id\>				Pin the model for this run only (also chat / gate / polish / plan think|start)
gate [folder]					READY-gate next/ (default), or quality report on another folder
split \<path\>					One-shot: one large task → atomic children (no conversation)
crew [name [id / plan:N]]		Named interactive sessions with roles (docs/crew/); bare = list who holds what (no AI); `setup` = guided build; `add <name> "<role>" [--orcha]` (`--lead` is an alias); `<name> <id>` with no task id but a plan prints `Did you mean: ./sprint.sh crew <name> plan:<id>?`; `up plan:N` = the orcha (`crew <orcha> plan:N`) in tmux session `plan-N`, a capped wait (`CREW_UP_WAIT`, 600s) for the board's `Active:` line, then one window per member it names (`crew <name>`); running windows are left alone, so a re-run starts only new members and restarts ended ones (a window tmux kept with remain-on-exit restarts in place); when another project's crew holds `plan-N` the session is `<folder>-plan-N`; without tmux or inside an AI session it warns (suggesting tmux when missing) and runs the orcha here, which runs the members as subagents; with tmux it ends with `Next: tmux attach -t plan-N`
agents [label]					Live view of every running AI session, here and on AGENT_HOSTS over ssh (no AI); `label` titles each terminal / tmux window with the session name. Reads Claude Code's ~/.claude/sessions registry + transcripts
polish [plan N / id] [--safe]	The polish pass (`polish-lib.sh`): full suite, one fixing run per area (audit, breaker, suite failures), suite again; each fix re-runs its test and is a `- Decided: fixed …` line in its task; a finding still failing after 2 repair rounds is reverted and filed once; a person's step is filed as an `**Owner**: human` task; green stamps docs/tmp/polish-plan-N.pass. Bare: every unpolished plan that reads review + landed tasks in no plan. --safe: report and file, change no code
polish --code \<id/file\>		Fixer/verifier code audit of one task
polish --break \<id/plan:N\>	The breaker alone on landed work (review/ or done/; plan:N = each landed member but the human test); prints each **Breaker** line and the next command
								(the pass takes --fast/--steady/--jobs N for areas at once)
proof \<id\> ["\<cmd\>" …]		Run the commands (none given: the task's **Tests** checks) from the project root on a task in doing/ or review/; all pass → one `**Proof**: YYYY-MM-DD · <cmds> · pass` last in ## Completed (replacing any earlier); a failure removes every Proof line, logs command, exit code and the failure lines (first 30 FAIL/✗/not ok/Error lines plus the last line; else the last 20 lines) to ## Test log, exits with its code; 2 = could not run; --dry-run prints commands and line, runs nothing; never moves the file (`proof.sh`)
promote [id]					Test-gated close: the breaker once per task in no plan (every task under BREAK=on) without a **Breaker** line (parallel; --steady/--jobs N; --no-break skips; a crash never blocks), then each review/ task's **Tests**, all green → done/
promote plan N					Same as plan:N. A bare N is always task N; with no task N but a plan N it exits 1 with `Did you mean: ./sprint.sh promote plan:N?` (one plan-target reader: work, promote, polish --break, crew)
promote --accept \<id\>			Your sign-off for one task with no **Tests** → done/ (named Tests still run; holds apply)
								--audit: AI acceptance judge (Done when (automated) → DONE/NOT-DONE); --move closes DONE → done/
								--reject <id> "what is wrong": file a linked fix task (**Fixes**), hold the original (**Held**), trace its dependents; on a done/ task (found broken later) the fix is linked and nothing is held
								plan:N: sign off a plan that reads review and that polish left green on this code (its stamp) — files a fix task per `- fail:` line in the human test's ## Results first; runs no suite and no breaker; shows the human test, one y → every member and the human test done/
								plan:N --test-later: set the human test aside (off the member list, **Plan**: none, **From plan**: N, review/), then sign off without it; promote --accept <id> closes it later, filing its `- fail:` lines first

Happy path: mark a plan READY → `work` → `promote plan:N`. `work` runs
`plan start`, which gates on commit, so `gate` is off-spine — re-gate after
edits, or report on backlog/doing/blocked.

`crew` is the one interactive member of this family: it starts named sessions a
human steers, while `work` stays the headless path. Its claim is the task's
**Crew** field plus the `doing/` folder — no lock files, no new stage.

`polish` is the one post-work quality surface (the fixing pass, code audit, breaker).
Argument shape selects the mode; do not re-split it into sibling commands. A
bare number is read id-first (a number that names an existing task targets that
task, uniform with `work`/`chat`); only a number matching no task is a sweep
limit. Under `--break`, a plan is `plan:N`.

**Completion path — dependency edge, one lifecycle.** The same **Depends on**
edge gates entry, run, and close:

- **`Depends on` gates `plan start`.** A member does not enter `next/` until
  every prerequisite is already in the sprint (`next/` / `doing/`), finished
  (`review/` / `done/`), or co-promoted in that start. An outside-sprint dep
  (still in `backlog/` or `blocked/`) makes the dependent unworkable.
- **`Depends on` gates `work`.** A task does not *run* until every prerequisite
  has landed (`review/` with a `**Proof**:` line) or reached `done/`. `work`
  holds a dependent until then; `review/` without proof holds it too.
- **`Tests` gates `promote`.** A task does not *close* until the suite scripts
  named in its **Tests** field all pass **and** its `Depends on` prerequisites
  are already closed. `promote` is the one automated `review/ → done/` move; a
  task with `Tests: none` waits for human sign-off.

`promote` closes in dependency order: a `review/` task whose `Depends on`
prerequisite is not yet in `review/`/`done/` is *held* (not moved), named with
its stage, and released automatically once that prerequisite closes — a
dependent never lands in `done/` ahead of the work it needs, and a chain closes
over successive `promote` runs. `validate` mirrors this on the close side with a
report-only **Tests**-field pass: a path that is a typo, missing, out-of-tree,
or non-runnable is named with its task id, so a broken **Tests** path is loud,
never a silent never-promote.

`promote --reject <id> "what is wrong"` sends a `review/` task back without
reworking it: `sprintbias_file_fix_task` files a fix task through `newtask`
(`**Fixes**: #<id>`, the original's **Crew** and **Plan**, each reported item a
test to add), stamps the original `**Held**: fix #<new>` in `review/`, and adds
a re-check line to the ## Test log of every landed or signed-off dependent.
A held original releases its dependents once the fix lands, and `promote`
closes it once the fix is in `done/`.

`promote plan:N` is the plan-close batch: on a plan that reads review and that
polish left green on this code, it asks once for the plan's combined
`## Signoff (human)` checklist before moving every member to `done/`. It runs
no suite and no breaker; a missing or stale polish stamp names `polish plan:N`.

When a plan's every member reaches `done/`, `promote` names it for retirement
via `plan done` (which retires the plan into a history record). See
`docs/guides/running-tests.md` for the suite ladder.

### look — read, don't mutate

Command							Does
status							Board by folder, each with its meaning; blocked/ (chat <id>), in progress (work <id> --force if its run stopped), review/ (promote <id> or promote --accept <id>), one line per plan in the folder words (the bare plan check line; drill down with plan check <id>); ends with a result line and Next: ./sprint.sh …
status <id>						One task, no AI (`status-task.sh`): folder and meaning, `Plan: N` (`N (also in M)` when several plans list it, else none), Depends on with each id's folder, Dependents from the other tasks' **Depends on** lines (never the stored field), **Proof** or else **Tests**, the cause records plan check prints (lib.sh sprintbias_task_causes) or else the why line (sprintbias_member_why), then a result line and Next: ./sprint.sh …. `007` and `#7` read as 7; an unknown id prints `No task N.` and exits 1; a plan of the same id gets `Plan N: ./sprint.sh plan check N`
status --edges [plan:N]			Edge-case scorecard, no AI: defects the breaker caught (Breaker lines) vs defects you found (**Fixes** tasks from --reject and human tests), split by breaker-checked vs unchecked, with catch rate, breaker cost and the escapes to learn from
search \<kw\>					Find tasks by keyword
history							Finished work from docs/history/ (plan records and tasks records), newest first, no AI
history --since \<date|ref\>	Markdown release notes for the work finished since a date or git ref (oldest first; writes nothing)
history record					Write every `done/` task no record names yet — planless, or in a retired plan — into `docs/history/YYYY-MM-DD-tasks.md` and stage it; open plans' members wait for `plan done`. The one `history` form that writes
learn [name]					Watch the flow run — catalog (no name) or play a sandboxed demo by name
align							Feature ↔ task alignment

`learn` is read-only theater: a demo writes nothing, moves no task files, and
makes no network calls, so it earns the look family. It is **not on the spine** —
watching a demo teaches the chat → plan start → work loop; it never runs it.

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
sync				Push task changes to GitHub
validate			Integrity: IDs, edges, help/docs/commands surface
cleanup				Clear stale scratch files
deps				Scan package ecosystems; file one backlog task on upgrades/advisories
model				Show / list / set effective AI model per role (no AI; config only)
model show			Print CLI, tier, and effective model per role with source
model list			Models the current provider offers (Grok: `grok models`; Claude: known aliases)
model set KEY VALUE	Write `MODEL_DEFAULT` or `MODEL_<ROLE>` into config
config				Interactive: set AI provider + default model in config (no AI)
fast				Show fast mode (bare) or set it for this machine: `fast on` / `fast off` write `FAST=` to `config.local` (no AI)
shell				Terminal prompt status; guided `install` (asks zsh / bash / tmux / AI status line, or `--zsh --bash --tmux --statusline`) / `remove` (no AI; one marked block per user file; `--statusline` merges into `~/.claude/settings.json` and `~/.grok/config.toml`)

### Global launcher flags — not commands

Leading flags on `./sprint.sh` (before the command). They apply for **this run
only** and do **not** rewrite `docs/sprintbias/config`. Durable default stays
setup / config; env `SPRINTBIAS_CLI` / `SPRINTBIAS_PROVIDER` is the same override
without the short flag.

Flag				Does
-c / --claude		Claude Code for this run (`CLI=claude`, `PROVIDER=claude-code`)
-g / --grok			Grok Build for this run (`CLI=grok`, `PROVIDER=grok-build`)
--fast / --steady	Fast mode on / off for this run (`SPRINTBIAS_FAST`); `fast on|off` is the durable switch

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

`help` lives in `sprint.sh`'s dispatcher, not the registry (`check-commands.sh`
hides it). Forms:

Form				Does
help				Static list; at a terminal it ends with the prompt `What command would you like to understand better? (Enter to skip)`
help <command>		That command's page (same as `<command> --help`)
help <plain words>	Resolve with no AI: exact name → words joined (`new idea` → `newidea`) → keyword match over registry names + summaries. One hit → its page; several → short list, exit 0; none → one line + pointer, exit 1

At the terminal prompt, an answer that finds no single command offers
`Ask the AI instead? [y/N]`; yes runs `scripts/help-ask.sh` — a read-only session
(read tools, plan permission mode, fast mode held off) guided by
`ai/help-ask.md`, honoring `-c` / `-g`. Off a terminal (agents, pipes, CI) bare
`help` prints the list and never prompts. Locked by `test-help-resolve.sh`.

### Per-command flags — `--help` and `--demo`

Trailing flags on any command (**after** the command name). Command-local, not
the leading launcher flags above.

Flag		Does
--help / -h	Explain the command — usage, flags, behavior (text explains)
--demo		Play the walkthrough mapped to this command (theater shows)

`--help` explains; `--demo` shows. The pair is symmetric and data-driven: an
optional 5th field on `docs/sprintbias/help/_registry` maps a command to a demo
name. When that field is set, the command's `--help` output ends with a one-line
pointer (`Demo:  ./sprint.sh <cmd> --demo`) and `<cmd> --demo` plays that demo
through the same engine as `learn`. Unmapped commands carry **no** pointer (no
dead affordance) and soft-fail on a bare `--demo` — a one-line "no demo, try
`learn`" that exits clean. `learn` owns the catalog and plays by name, so it is
exempt from the `--demo` intercept.

`--demo` is a **flag on a command**, not a command itself and not a leading
launcher flag. Never mint `demo <cmd>`.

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

**Demos are data, not a family.** Placement for the `learn` / `--demo` pair:

If the demo...			Then reach it with...
teaches a host command	registry 5th-field map + `<cmd> --demo`
has no host command		`learn <name>` only (the catalog)

Never mint `demo <cmd>` and never add a demo family — `--demo` is a per-command
flag and `learn` is the one look-family catalog.

---

## Retired names

Dispatch labels below are **deleted outright** — no runtime redirect. Typing a
retired name falls through to generic help. Listed so none return, and so each
behavior's home stays findable.

Old name		Successor					Why it's gone
talk			chat						chat is mutual; talk is one-way / TTS-adjacent
tasks			work						work is the execute verb; task stays the noun
define			gate						honest name for the READY-gate; matches "plan start gates"
checkfeatures	align						verb; feature↔task alignment
ai-context		context						plain word, same job (context itself retired below)
context			status · profile			state is `status`; "what you need to know" is the project map (`profile`)
audit-deps		deps						drop the auditor persona; still files one dep task
sprint (cmd)	plan						"sprint" is a concept — next/ IS the sprint
triage			chat · chat \<folder\>		folded into the conversational engine
find			chat \<id\> · work			stress-test absorbed by chat
review-sprint	plan think					plain plan sub-form
newepic			newplan						"epic" jargon → plan grouping
audit			gate						task-quality is the gate
excellence		polish						post-work quality unifies in polish
review-code		polish --code				code-diff mode of polish
settle			work \<id\> · chat \<id\>	gate and work take every (Suggestion: …) themselves
work --drift	gate · the worker			the gate and the worker already read the code before work starts
work --assist	work --fast · --steady		a menu over flags you can type
work --verbose	docs/tmp/log-work-*.json	it printed task files, not event detail; the log holds the detail
loop			work						work now runs everything to sign-off; a second autopilot verb was overlap
plan polish		polish plan:N				one polish, and it fixes instead of filing
work --excellence	polish					the deep judge filed enhancements; polish fixes in place

A retired name never returns as a command.

---

## What this is not

- **Not a rename of the task noun.** Files stay under `docs/tasks/`. Creators
  stay `newtask`. Lifecycle folders stay `backlog → next → doing → review →
  done` (+ `blocked`). Only the *execute command* is `work`.
- **Not a second conversational surface.** If it needs a human turn-by-turn,
  it is `chat` or it is wrong.
- **Not a profession kit.** No command teaches the agent to "be an auditor,"
  "run excellence," or "do a code review." Quality verbs are `gate` and
  `polish`; dependency scanning is `deps`.

---

## Live surface lag

When `./sprint.sh help` still shows old labels, the matrix is ahead on purpose.
Close the gap with backlog work driven by the retired-names table — one rename
pass per row if needed, registry + dispatch + help + manual + AI guidance
together so the validator stays green.
