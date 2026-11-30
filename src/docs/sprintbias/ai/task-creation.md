# AI Task Creation Protocol

## Core Principle

**A task is a super-helpful user story, not a build script.** Write in plain
English what is wrong and what "done" looks like. The developer — human or AI —
chooses how to implement. Micromanaging steps slows work and closes options.

**Plain text.** Write words, lists and tables. A tool's own output line is
data; keep it in backticks. Emoji, color, badges and drawn ASCII art add no
data and cost the next reader context, so leave them out. Full rule:
`docs/sprintbias/guides/doc-style.md`.

Work flows **Feature → Task → Audit**: a task usually builds toward a feature,
and it will later be audited against the problem and Done when you write
here. Write both so a future auditor can judge "done" without asking you.
Check `docs/history/` first for why an area is the way it is.

## The ultimate task file

Every workable task answers two questions in the body. Everything else is
optional fuel or post-work audit.

| Section | Required? | Job |
|---|---|---|
| **## Problem** | Yes | Clear, simple language. Concisely define the problem at a high level. |
| **## Done when (automated)** | Yes | What done looks like, each outcome with the test or command that proves it. When these pass, an agent may land the task. |
| **## Signoff (human)** | When a person must judge | What only a person can check: user stories to try, screens to look at, real hardware. Never holds the work; a plan gathers these into one human test. |
| **## Notes** | No | Helpful hints that assist the developer in figuring out how to work the task. |
| **## References** | No | Direct paths to docs or files known to be related. |
| **### Files changed** (under **## Completed**) | After work only | The product files you edited to close the task — one path per line, not this task file. |

**Replace the helper comments.** Each template section carries an
`<!-- sb:hint ... -->` comment saying what belongs there. When you fill a
section, put the real content in place of its hint. An empty section is fine.

**How to implement is the developer's decision.** For a library or detailed
technical fix, write the technical *needs* as outcomes under Done when
(automated). Deep how-to (guides, patterns, specs) lives in `docs/guides/`,
`docs/examples/` and `docs/features/`; link to it.

The durable brief is **Problem + Done when (automated) + Signoff (human)**. The
gate's `## Questions` holds its stamp and findings; the work itself lives in
those three sections.

### Questions become instructions

1. **Ask** the question under `### Questions for the developer`, with a
   suggestion when it is a real decision.
2. **Convert** the answer into a clear, positive instruction in the body:
   `## Done when (automated)` when a test proves it, `## Signoff (human)` when
   a person checks it, otherwise `## Notes`.
3. **Delete** the answered question.

When every question is answered, that subsection reads
`None — task is fully defined.`

**Decide micro-choices.** When you can write a useful `(Suggestion: …)`, apply
it as body instruction and record it in `## Notes` as `- Decided: X, because Y`.
A call that changes a word people read, a stored or public name, or what a person can do is a `- Consequence: X, was Y, because Z` line (full rule: `sprintbias_consequence_rule` in `docs/sprintbias/lib.sh`).
A question still open when the conversation ends stays listed with its
`(Suggestion: …)`; `work` takes the
suggestion as the answer, so the task keeps moving.

A task with no reasonable reading yet stays in `backlog/` until it is defined.
Missing access or credentials is built to a stub and the person's step filed
as an `**Owner**: human` task (`guides/build.md` ## Every change).

## Instruct positively

**State the desired path as the rule.** Done when and Signoff say what is true
when the work is done: "User can log in with email and password", "Export
completes and the CSV downloads". Rewrite each "don't do X" as the outcome you
want; keep a lone "never" for a costly invariant ("Never store passwords in
plain text").

**Name the product outcome.** Commit, push and release belong to the person;
a task that names them is not an ask.

Move a task between folders with `git mv SRC DEST || mv SRC DEST`. Change a
**Depends on** / **Dependents** edge with the lib helpers in
`docs/sprintbias/lib.sh` (`sprintbias_ensure_reciprocal`,
`sprintbias_rewrite_dep_id`) so both ends move together.

## Task Structure

### Header Fields

The header carries the task's place in the larger body of work. Set what applies; leave the rest as `none`.

- **Feature** — the feature this builds toward, e.g. `/docs/features/user-auth.md`. `none` if no feature applies.
- **Created** — date the task was created (`YYYY-MM-DD`). Set automatically by `./sprint.sh newtask`; used for time audits.
- **Plan** — the plan this task belongs to, e.g. `15` for `docs/plans/15-…`. Reverse index of plan membership only. `none` if not in a plan. The plan *file* remains the membership authority.
- **From plan** — the plan whose work produced this task (a rework, delta, put-off item, or enhancement filed while working plan N). Set by `./sprint.sh newtask "…" --from-plan N`; `none` otherwise. `newplan "…" from:N` groups these follow-ups once plan N is done.
- **Depends on** — prerequisite task IDs that must land before this one can start. A task waiting on them is dependent, not blocked: the runner holds it until each lands (review/ with a proof line) or reaches done/, then starts it.
- **Dependents** — reverse edge: task IDs that wait on this one. Graph metadata only; the folder stays the status.
- **Parent** — a task that groups this one with related work. Task-to-task only; not **Plan**.
- **Tests** — suite scripts that prove Done when (automated) so `./sprint.sh ship` may move `review/ → done/` without a human. Scripts under `docs/tests/` (typically `test-*.sh`) or a folder in config `TEST_ROOTS`; words after a script are its arguments; comma-separate several — **all** must pass. `none` = human sign-off in `review/`. Set only when a real script already proves the criteria; a hopeful path that is missing keeps the task in `review/`.

### Problem Section

Clear, simple language — who is affected, what they can't do today, why it
matters. Prefer 2–5 short sentences, as you'd explain it to a colleague new to
the area. Loose Gherkin (Given/When/Then) is welcome. The *how* belongs to the
developer.

### Done When (automated) Section

What done looks like, proven by a machine. Write observable outcomes, and name
the test or command that proves them in backticks: the suite script that covers
the change, or the new test the work adds. This is the yardstick agents, audits
and `ship` measure against; when it passes, an agent may land the task. The
gate keeps a task out of `next/` until this section names at least one test or
command.

Patterns that work:
- "User can [do what]; `[test command]` covers it"
- "[Action] completes within [time]"
- For technical/library tasks: "[API/module] exposes [capability] and `[test]` covers it"

```markdown
## Done when (automated)
- [ ] User can log in with email and password
- [ ] Error message appears when password is wrong
- [ ] `npm test -- login` passes
```

### Signoff (human) Section

What only a person can judge: a user story to try end to end, a screen to look
at, wording to read, a run on real hardware. Leave it empty when Done when
proves everything.

**A person-only check never holds the work.** Agents build to the most
reasonable assumption, prove what a test can reach (simulate the device, stub
the service), and land the task in `review/`. `plan start` gathers every
member's Signoff (human) items into **one human test** per plan, so write each
person-only check here, inside the task it verifies.

Work only a person can do (store listings, production switches, approvals,
setting live secrets) is its own `**Owner**: human` task: agents skip it, it
holds no other task, and the person does it at plan close or any time
(`./sprint.sh ship --accept <id>`). Its steps live in that task; nothing in a
person-only task joins the human test. Add `**Safety hold**: <why>` only when
building past it risks security or safety (live secrets, production data, real
money, real users, an irreversible step); then its dependents wait for it.

Write each Signoff (human) line as one action and what you see: the exact
command to type, screen to open or button to press. The line is copied word for
word into the human test, so reword a check at its source task.

```markdown
## Signoff (human)
- [ ] Log in on a phone; the form fits the screen and reads clearly
- [ ] Run `./setup.sh`, answer `yes` to the status line, run `claude` and
      send a message; the status line ends with `done HH:MM`
```

### Notes Section

Optional hints that help the developer work the task: decisions already made,
constraints, edge cases, gotchas, pointers to patterns. Fuel for the
developer's choice, alongside Problem and Done when.

### References Section

Direct paths to documentation or files known to be related — existing code to
reuse, specs, examples. One path per line. An audit reads this for design fit,
so name files you already know are involved.

```markdown
## References
src/auth/session.ts — session helpers to reuse
docs/features/user-auth.md — spec this serves
```

### Completed / Files changed (after work only)

When the task is finished, open `## Completed` with a `**Summary**:` line, one
plain sentence on what changed; `plan done` copies it into the plan's history
record in `docs/history/`. Then list under `### Files changed` the product files
you edited — one repo-relative path per line, leaving out the task file itself.
Write both headings exactly, at column 0, and only after work: `## Completed`
routes a finished task to `review/`, and `### Files changed` is the list the
audit trusts.

```markdown
## Completed

**Summary**: <one plain sentence: what changed, for someone reading the project's history>

### Files changed
src/auth/login.ts
src/auth/login.test.ts
```

## Verify Before Saving

1. **Problem** is clear, simple, and high-level — someone unfamiliar can understand it
2. **Done when (automated)** states what done looks like and names the test or command that proves it
3. **Signoff (human)** holds only what a person must judge; both state the desired path
4. **Notes** and **References** (if any) are hints and real paths; deep how-to lives in guides
5. Header fields set what applies (Feature, Docs, Plan, Depends on, Dependents, Tests)
6. **Files changed** appears only after work
7. The brief stands alone: a later reader knows the problem and done from the file alone
