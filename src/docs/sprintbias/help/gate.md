Task quality review. `plan start` and `work` already run this gate as they
commit tasks, so you run `gate` alone for two jobs:
  - re-gate `next/` on demand (e.g. after editing a task) — `gate --force`
  - read-only quality report on backlog/doing/blocked — `gate <folder>`

On **next/** (default) gate:
  - Checks which action items are already complete (and verifies quality)
  - Identifies remaining work
  - Decides each open call by its best answer and records it in Notes
    (`- Decided: X, because Y`); no question is left waiting on you
  - Grounds the task: writes ## Grounding — the project-map sources it relies
    on, the glossary / lexicon / taxonomy terms it uses (word for word), and its
    conflicts settled before work (printed as "Conflicts noted")
  - Writes a ## Questions section (stamp + findings + open questions); any
    question left with a (Suggestion: …) is taken as its answer

Verdicts on next/ (workability stamps — **not** lifecycle folders):
  READY    — task stays in next/, ready for execution (question list clear)
  BLOCKED  — cannot start: no reasonable reading of the task, or it needs
             access only you hold; moves to blocked/
  COMPLETE — work already present in the codebase; task moves to **review/**
             (not `docs/tasks/done/`; you approve and move to done/ later)

Every call the gate makes is written into the task and listed at the end of
`work`, each with `./sprint.sh newtask "<the change you want>"` to change it.
READY and promotion into next/ need a clear list (`None — task is fully defined.`).

On **backlog/**, **doing/**, or **blocked/** gate reports only (read-only):
  COMPLETE  — work already present in the codebase (not the done/ folder)
  OUTDATED  — references files/patterns that no longer exist
  UNDEFINED — too vague to be actionable
  KEEP      — still relevant, well-defined, not yet completed
No files are written or moved. Use this to scan a folder; act on findings with
`chat`, a lifecycle move (`git mv SRC DEST || mv SRC DEST`), or by editing the task.

Usage:
  ./sprint.sh gate              # READY-gate all tasks in next/
  ./sprint.sh gate 3            # gate at most 3 tasks in next/
  ./sprint.sh gate --force      # re-review tasks already stamped READY
  ./sprint.sh gate backlog      # quality report on backlog/ (no moves)
  ./sprint.sh gate blocked 5    # report at most 5 blocked tasks
  ./sprint.sh gate next 1       # same as: gate 1
  ./sprint.sh gate --model <id> # pin the model for this run only

Folders: next (default), backlog, doing, blocked. Gate skips next/ tasks
already stamped 'Status: READY'; --force (next/ only) re-reviews them.

After running on next/:
  - READY tasks: run ./sprint.sh work to execute them
  - BLOCKED tasks: `./sprint.sh chat <id>`, then `./sprint.sh work <id>` gates
    it back into next/ and runs it
  - COMPLETE tasks: sign off from review/ with `./sprint.sh promote`

Every path into `next/` runs this gate. An agent moving one task in uses
`bash docs/sprintbias/scripts/promote-to-sprint.sh <task-file>`; the one
unvetted path is `plan start --commit-only`.

Provider for this run only (leading flags; does not rewrite config):
  ./sprint.sh -g gate                # Grok Build
  ./sprint.sh -c gate --force        # Claude Code

Model for this run only: add --model <id> (e.g. ./sprint.sh gate --model opus)
to pin the model without editing config. Precedence, highest first:
  --model flag / SPRINTBIAS_MODEL_GATE env
    → config MODEL_GATE → config MODEL_DEFAULT → tier default → CLI default
On a folder report (gate backlog/doing/blocked) --model pins the audit model
the same way. See and set persistent pins with ./sprint.sh model (help model).

Related commands:
  chat    — interactive refine/split on one task or a folder sweep
  work    — execute READY tasks from next/ (happy path after plan start)
  plan start — commit plan members into next/ (runs this same gate as it promotes)
