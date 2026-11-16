# AI Task Creation Protocol

## Core Principle

**A task is a super-helpful user story, not a build script.** Write in plain
English what is wrong and what "done" looks like. The developer — human or AI —
chooses how to implement. Micromanaging steps slows work and closes options.

**Plain text, no decoration.** Skip emoji, color, badges, and drawn ASCII art —
they add no data and cost the next reader context. A tool's own output line is
data; keep it in backticks. Full rule: `docs/sprintbias/guides/doc-style.md`.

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
(automated), not as a build path.

**Where content belongs**

| Content | Location |
|---|---|
| Problem and outcomes | This task file (`## Problem`, `## Done when (automated)`, `## Signoff (human)`) |
| Hints for the implementer | `## Notes` (optional) |
| Related paths | `## References` (optional) |
| How to implement (guides, patterns, specs) | `docs/guides/`, `docs/examples/`, `docs/features/` — link, don't inline a build plan |
| After-work audit trail | `## Completed` → `### Files changed` |

The durable brief is **Problem + Done when (automated) + Signoff (human)**. The
gate's `## Questions` holds its stamp and findings; the work itself lives in
those three sections.

### Questions become instructions

1. **Ask** the question under `### Questions for the developer` (with a
   suggestion when it is a real decision).
2. **Get** the answer from the user or agent.
3. **Convert** the answer into clear instruction or guidance (positive, direct,
   concise).
4. **Update** the task body — `## Done when (automated)` when a test proves it,
   `## Signoff (human)` when a person checks it, otherwise `## Notes` as
   guidance the implementer follows.
5. **Delete** the original question — it has been answered.

When every question has been answered this way, that subsection reads
`None — task is fully defined.`

**Decide micro-choices.** When you can write a useful `(Suggestion: …)`, apply
it as body instruction and record it in `## Notes` as `- Decided: X, because Y`.
A call that changes a word people read, a stored or public name, or what a
person can do is written in its place as `- Consequence: X, was Y, because Z`.
Only product forks that change what done looks like need the person. A question still open when the
conversation ends stays listed with its `(Suggestion: …)`; `work` takes the
suggestion as the answer, so it never holds the task.

A task goes to `blocked/` only when it cannot start: no reasonable reading of
it exists, or it needs access or credentials only the person holds.

## Instruct positively

**State the desired path as the rule.** Done when and Signoff say what should be true
when the work is done — not a checklist of things to avoid.

- "User can log in with email and password"
- "Export completes and the CSV downloads"
- A lone "never" anchors a costly invariant ("Never store passwords in plain
  text").

A list of prohibitions maps the forbidden behavior, and under ambiguity the
implementer drifts into it. Rewrite each "don't do X" as the positive outcome.

**Name the product outcome, not release steps.** Commit, push and release
belong to the person; a task that names them is not an ask.

Move a task between folders with `git mv SRC DEST || mv SRC DEST`.

## Keep the dependency graph reciprocal (fold / split / retire)

**Depends on** and **Dependents** are the two ends of one edge. When you mint,
fold, split, or retire a task, change the edge through the lib helpers so both
ends move together.

Load them once, then call the one that fits (from the repo root):

```bash
source docs/sprintbias/lib.sh
```

- **Mint a child that depends on N** — after you write the child's
  `**Depends on**: N`, make the reverse edge:
  `sprintbias_ensure_reciprocal N <child-id>` (adds the child to N's
  **Dependents**). Do this for every id on the child's **Depends on** line.
- **Fold A into B** — `sprintbias_rewrite_dep_id A B`. Every task that depended
  on A now depends on B, A's **Dependents** move onto B, and A is stamped with
  a fold note. Then, for each task that depended on A,
  `sprintbias_ensure_reciprocal B <that-id>` so B lists them back. Retire A last.
- **Split** — children get reciprocal edges among themselves (the rule above);
  then fold the parent into its first child (`sprintbias_rewrite_dep_id <parent>
  <first-child>`) before retiring the parent, so nothing is left pointing at the
  deleted id. `split` and `chat`'s SPLIT mode already do this.
- **Retire without a fold** — keep a real prerequisite: fold the edge onto its
  replacement, or leave the dangling id for `chat` (the sprint walk) and
  `validate` to report. `sprintbias_classify_dep <id>` says whether a missing
  prerequisite is broken, folded or archived.

## The Q&A Process

Before creating any task, work through these questions with the user, one at
a time. Read the code and docs first so each question carries your suggested
answer; a question the request or code already answers, state the answer in a
line and move on.

### 1. Understand the Problem

Ask:
- "What's happening now?"
- "What should happen instead?"
- "When does this occur? (Always? Sometimes? Under specific conditions?)"

Wait for answers. Build understanding together. The answers become **## Problem**.

### 2. Clarify the Scope

Ask:
- "Is this about [specific thing] or something broader?"
- "Are there related issues we should address together or separately?"
- "What's the boundary of this task?"

### 3. Map the Dependencies and Reuse

Dependencies are sequencing, not a blocked state. A task that needs another
task finished first is **dependent** (on hold until that prerequisite lands) —
it is not blocked. **Blocked** / **BLOCKED** means *this* task cannot start:
no reasonable reading of it, or it needs access only the person holds.

Ask:
- "Does anything need to be done first?" (→ **Depends on** — prerequisites)
- "What other work waits on this one?" (→ **Dependents** — the reverse edge)
- "Which plan does this belong to?" (→ **Plan** — plan membership)
- "What existing files or docs help?" (→ **References** — optional pointers)
- "Is there a guide or feature spec this follows?" (→ **Docs** / **Feature**)
- "What suite script proves Done when?" (→ **Tests** — or leave `none`)

The fields are defined under **Header Fields** below.

### 4. Define Success Behaviorally

Ask:
- "When this is done, what will a user be able to do?"
- "How would you test that it works?"
- "What would you check to verify it's complete?"

What a test or command proves becomes **## Done when (automated)**, with that
test or command named; what a person must try or look at becomes
**## Signoff (human)**. For a library or detailed technical fix, Done when may
name new technical *needs* as checkable outcomes — still not a line-by-line
build plan.

### 5. Confirm Understanding

Before writing anything, summarize back:
- "So the problem is [X], and we'll know it's fixed when [Y]. Is that right?"

Proceed after confirmation. Optional Notes and References come after that core
is solid — only if they help the developer without prescribing the build. End
with the next command (`./sprint.sh work <id>`).

## Task Structure

### Header Fields

The header carries the task's place in the larger body of work. Set what applies; leave the rest as `none`.

- **Feature** — the feature this builds toward, e.g. `/docs/features/user-auth.md`. `none` if no feature applies.
- **Created** — date the task was created (`YYYY-MM-DD`). Set automatically by `./sprint.sh newtask`; used for time audits.
- **Docs** — a guide the implementer should follow, e.g. `docs/guides/api-errors.md`. `none` if there is none.
- **Plan** — the plan this task belongs to, e.g. `15` for `docs/plans/15-…`. Reverse index of plan membership only. `none` if not in a plan. The plan *file* remains the membership authority.
- **From plan** — the plan whose work produced this task (a rework, delta, put-off item, or enhancement filed while working plan N). Set by `./sprint.sh newtask "…" --from-plan N`; `none` otherwise. `newplan "…" from:N` groups these follow-ups once plan N is done.
- **Depends on** — prerequisite task IDs that must land before this one can start. The runner holds a READY dependent task until those land (review/ with a proof line) or reach done/ — sequencing, not a block.
- **Dependents** — reverse edge: task IDs that wait on this one. Graph metadata only — does not put anyone in `blocked/`.
- **Parent** — a task that groups this one with related work. Task-to-task only; not **Plan**.
- **Tests** — suite scripts that prove Done when (automated) so `./sprint.sh promote` may move `review/ → done/` without a human. Scripts under `docs/tests/` (typically `test-*.sh`) or a folder in config `TEST_ROOTS`; words after a script are its arguments; comma-separate several — **all** must pass. `none` = human sign-off in `review/`. Set only when a real script already proves the criteria; a hopeful path that is missing keeps the task in `review/`.

### Problem Section

Clear, simple language — who is affected, what they can't do today, why it
matters. Prefer 2–5 short sentences, as you'd explain it to a colleague new to
the area. Loose Gherkin (Given/When/Then) is welcome, not required. The *how*
belongs in the implementation the developer chooses, not here.

### Done When (automated) Section

What done looks like, proven by a machine. Write observable outcomes, and name
the test or command that proves them in backticks: the suite script that covers
the change, or the new test the work adds. This is the yardstick agents, audits
and `promote` measure against; when it passes, an agent may land the task. The
gate keeps a task out of `next/` until this section names at least one test or
command. Phrase each item as the desired path (see **Instruct positively**
above).

Patterns that work:
- "User can [do what]; `[test command]` covers it"
- "App shows [result]"
- "[Action] completes within [time]"
- For technical/library tasks: "[API/module] exposes [capability] and `[test]` covers it"

Example:
```markdown
## Done when (automated)
- [ ] User can log in with email and password
- [ ] Error message appears when password is wrong
- [ ] Session persists across browser refresh
- [ ] `npm test -- login` passes
```

### Signoff (human) Section

What only a person can judge: a user story to try end to end, a screen to look
at, wording to read, a run on real hardware. Leave it empty when Done when
proves everything.

**A person-only check never holds the work.** Agents build to the most
reasonable assumption, prove what a test can reach (simulate the device, stub
the service), record each assumption under `### Assumptions` in `## Completed`
(their own calls go under `### Decided`),
and land the task in `review/`. `plan start` gathers every member's Signoff
(human) items, the plan's own, and later each assumption into **one human test**
per plan: a task marked `**Owner**: human`, parked in `review/`, listed last in
the plan. The person runs it once the plan lands and writes each failure under
its `## Results` as `- fail: <what you saw>`; `promote plan:N` files each as a
fix task the agents build. So write person-only checks here, inside the task
they verify. A standalone task whose whole job is a person testing on hardware
belongs in that human test instead. Work only a person can do (store listings,
production switches, approvals) is its own `**Owner**: human` task, a
person-only task: agents skip it, it holds no other task, and the person does
it at plan close (or any time, closing it with
`./sprint.sh promote --accept <id>`). A task that needs it builds to the
assumption that it happens: a placeholder for the key, a stub for the service.
Add `**Safety hold**: <why>` to the person-only task only when building past it
first risks security or safety (live secrets, production data, real money,
real users, an irreversible step); then its dependents wait for it. Write its steps (set the secrets, roll out
the release) in that task; nothing in a person-only task joins the human test.
The check that the live thing works goes under `## Signoff (human)` of the
agent task that built it, so the human test gathers it.

Write each Signoff (human) line as one action and what you see. Name the
exact command to type, screen to open or button to press, so a person can
follow it without reading the code: "run `./sprint.sh shell install
--statusline` and type `yes`", not "install it". The line is copied word for
word into the human test, so reword a check at its source task: the next
refresh replaces the old line with the new wording.

Example:
```markdown
## Signoff (human)
- [ ] Log in on a phone; the form fits the screen and reads clearly
- [ ] Run `./sprint.sh shell install --statusline`, open a new tab, run
      `claude` and send a message; the status line ends with `done HH:MM`
```

**The human test reads as one walkthrough.** A person sets up once and works
it top to bottom. Its `## Signoff (human)` opens with `Work top to bottom: each
step sets up the next.`, then a **Before you start.** paragraph naming the real
setup (projects, devices, accounts, data) and how to report a failure, then
numbered bold steps (`**1. Build the crew.**`) on their own lines, each followed
by its checks. The shell writes one step per member task, prerequisites first,
and closes with `**N. The whole plan.**` for the plan's own checks. At plan
close an agent arranges it by flow: rewrites **Before you start.**, regroups
and orders the steps in the order a person meets them, and keeps each check's
exact text and `#ID:` tag. A refresh never moves a line: a new check joins its
`#ID` tag's last line, else a final **New since the last pass.** step.

```markdown
## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Open the app on a phone, signed in as the test user.
Check each line that works; for each one that does not, add one `- fail:`
line under Results below.

**1. Sign in.**

- [ ] #12: Log in on a phone; the form fits the screen and reads clearly

**2. The whole plan.**

- [ ] Sign up, log out and log back in with the new account
```

### Notes Section

Optional hints that help the developer work the task: decisions already made,
constraints, edge cases, gotchas, pointers to patterns. Fuel for the developer's
choice — not a step list, not a substitute for Problem or Done when.
Leave empty when there is nothing useful to add.

### References Section

Direct paths to documentation or files known to be related — existing code to
reuse rather than reinvent, specs, examples. One path per line. Leave empty if
none. This is also what an audit checks for design fit, so name files you already
know are involved.

Example:
```markdown
## References
src/auth/session.ts — session helpers to reuse
src/auth/login.ts — existing pattern to follow
docs/features/user-auth.md — spec this serves
```

### Completed / Files changed (after work only)

When the task is finished, open `## Completed` with a `**Summary**:` line, one
plain sentence on what changed; `plan done` copies it into the plan's history
record in `docs/history/`. Then list under `### Files changed` the product files you
edited to complete it — one repo-relative path per line. Reviews and the change
manifest read this list. Leave the task file itself out. Write both headings at
column 0, and only after work.

```markdown
## Completed

**Summary**: <one plain sentence: what changed, for someone reading the project's history>

### Files changed
src/auth/login.ts
src/auth/login.test.ts
```

Keep the headings exact — they are machine-read: `## Completed` routes a finished
task to `review/`, and `### Files changed` is the list the audit trusts.

## Verify Before Saving

1. **Problem** is clear, simple, and high-level — someone unfamiliar can understand it
2. **Done when (automated)** states what done looks like and names the test or command that proves it
3. **Signoff (human)** holds only what a person must judge; both state the desired path — no prohibition-shaped rule list
4. **Notes** (if any) are optional hints, not a mandatory build plan
5. **References** (if any) are real paths that help; deep HOW lives in guides/examples/features
6. Header fields set what applies (Feature, Docs, Plan, Depends on, Dependents, Tests)
7. **Files changed** is absent until after work
8. The brief stands alone: a later reader does not need gate Remaining work or chat history to know the problem and done
