Decisive plan verbs — critique, commit, and retire. Authoring is `chat plan`.
`chat plan` also creates and edits tasks and wires dependencies across plans;
with fast on it can run `plan start` and `work` and build a missing piece
itself (see `help chat`).

**plan think [id] [--model <id>]** — think a plan into alignment. Two
collaborating leaders (Platform Architect + Experience Officer) shape the plan
by the five steps in `docs/sprintbias/guides/build.md`. First it **reality-checks
each unstarted member against the code**: is the problem real, already solved,
on Goal? Each gets a verdict — KEEP, TRIM (scope creep cut in place), or DONE
ALREADY / NOT REAL / OFF GOAL (taken out of the plan with file:line evidence;
the task file stays). It then **applies** the improved plan (Goal, Why,
members, order) and **rewrites the Problem/Done when of each unstarted member**
(backlog/next) to fit, with a ## Plan Think note per member. A finished member
(doing/review/done) is never reopened; when the plan needs more from it, a new
delta task is filed with `newtask` and added to the plan.

Analysis lands in docs/tmp/plan-think-<id>.md. At the end it prints a
**Changes** list (every file created, edited, moved or deleted, with `+N −M`
and one line each; also kept in docs/tmp/plan-think-<id>-changes.md), then a
**Deleted** list: each member, part, step or requirement it removed, and why. Every
call is decided, applied and listed under `## Decided` in the plan file
(`- Decided: X, because Y`; change one with `./sprint.sh newtask "<the change
you want>"`). A call that changes a word people read, a stored or public name,
or what a person can do is a `- Consequence: X, was Y, because Z` line, listed
first in the report. Only a question that changes the plan's goal is held, in
docs/tmp/plan-<id>_discuss.md; the pass then opens `chat plan <id>` (on a
terminal; otherwise it prints that command) to raise them one at a time.
`plan think` moves no task files; commitment stays with `plan start`. Bare
`plan think` picks a plan.

**plan start [id] [--commit-only] [--model <id>]** — gate, then commit that
plan's members into `next/` (the sprint). Every workable member is promoted, at
any plan size (a soft warning past 10). Each member goes through the shared
workability gate (the review `./sprint.sh gate` runs), and only what grades
READY sits in `next/`. By location:

  backlog/  → gate in place, then:
                READY   → stamp + move to next/
                BLOCKED → move to blocked/ (cannot start; never visits next/)
                COMPLETE → move to review/ (work already in codebase; not done/)
  next/     → stamped READY → leave (idempotent)
              not READY     → demote to backlog/ (self-heal a bad/accidental mv),
                              then gate with the rest unless --commit-only
  blocked/  → gate with the rest: READY → next/; still BLOCKED → stays, listed
              with ./sprint.sh chat <id> (--commit-only leaves it in place)
  doing|review|done → skip with a notice
  missing   → hard error (dangling member)

**Dependencies gate entry to `next/`.** Before promote (gated or `--commit-only`),
each member's **Depends on** is audited. A task is workable for the sprint only
when every prerequisite is already in `next/` or `doing/`, finished
(`review/` / `done/`), or co-promoted in this same start. A dependency still in
`backlog/` or `blocked/` that is not itself being promoted makes the dependent
**unworkable** — it stays in `backlog/` (or is demoted from `next/`) with a hold
message naming the missing dep: add it to this plan, start its plan, or finish
it. Co-members that depend on each other may enter `next/` together.

A member sitting in `blocked/` is gated with the others, so one blocked
member never stops the plan. The gate takes any suggested answers; a member
that can start now joins `next/`, and one that still cannot (no reasonable
reading, or access only you hold) stays in `blocked/` and the summary names its
command: `./sprint.sh chat <id>`.

`--commit-only` skips the AI gate and does the plain `backlog → next` move (for
members already READY, tests, or no AI). The dependency filter still runs;
unstamped `next/` members are demoted to `backlog/` and not re-promoted.

Bare `plan start` lists plans (id, name, and the DRAFT/READY/STARTED record)
and asks which to start. The plan file's **Status:** line is plan start's
record, not a state; its READY is separate from the task-level READY the gate
stamps on each member:

  **Status:** READY    → proceed
  **Status:** STARTED  → check members (heal misplaced next/, gate remaining;
                         no prompt)
  **Status:** DRAFT/…  → interactive: auto-mark READY (explicit start is the
                         confirm), then gate members; non-interactive (e.g.
                         loop --refill) requires **Status:** READY

A successful start sets the plan file to `**Status:** STARTED`, once ("members
committed", not "members in `next/`"); `loop --refill` picks READY plans only.

The run ends with ready / blocked / done counts and `Next: ./sprint.sh work`.
When the plan or any member lists `## Signoff (human)` items, the start also
makes the plan's **human test**: one `**Owner**: human` task in `review/`,
listed last, holding every person-only check. Agents never work or wait on it;
you run it once the plan lands, and `promote plan:N` refreshes it and turns its
failures into fix tasks. The sprint never stops for a person: a person-only
member (`**Owner**: human`) holds no other member unless it carries
`**Safety hold**: <why>` (a security or safety risk), and its step waits for
plan close.

**plan check [id]** — passive plan health report: it reads the files, changes
none, and calls no AI:

  - **Plan state** — the word and note bare `plan check` prints for this plan
    (backlog, next, doing, blocked, review, done; defined below), computed
    from the folders, never stamped: `review` once every member landed (in
    `review/` with a **Proof**: line; the human test, which only you run,
    never holds it), `done` once every member and the human test are in
    `done/`, the point `plan done` would retire it.
  - **Counts** — open (`backlog/next/doing/blocked`) · landed (`review/` with
    proof) · signed off (`done/`). Flags name each `review/` member without
    proof (in review, unproven), each held original (`review/` with proof and a
    `**Held**:` fix not yet landed, shown `held: fix #N`) and each open fix task
    (`**Fixes**: #N`); any of them keeps the plan out of review.
  - **Lifecycle** — which folder each member sits in
    (`backlog/next/doing/blocked/review/done`), plus a count rollup so the
    spread is visible at a glance. A member listed in the plan with no task file
    is reported `missing`, not silently dropped.
  - **Definition** — `undefined` (placeholder Done when, open `### Questions
    for the developer`, or in `blocked/`) · `defined` (real Done when, no open
    questions, or already worked) · `in process` (a live `doing/` claim) ·
    `abandoned` (a stale `doing/` claim with a failure stamp, which `work`
    reclaims).

  - **Blocked** — one line per cause, `#ID  cause: evidence`, with the
    command that clears it. The causes: `failed` (its last run crashed; the
    why is in its log), `stalled` (a `doing/` claim no run or session holds,
    with no stamp, untouched for an hour: `SPRINTBIAS_STALL_MIN`, 60),
    `sent-back` (sent back twice or more), `blocked` (in `blocked/`; a budget
    stop reads doing, paused, instead), `missing` (no task file), `unproven`
    (in `review/` with no proof).
  - **Why it is not landed** — one line for each other member not yet landed
    or signed off, read from its files, with the command that clears it: the
    open question (`chat <id>`), the placeholder Done when, the prerequisite
    it waits on and that one's folder, the `## Rework` reason it was sent back
    with, a paused claim and the `## Outcome` stamp its last run left
    (`work <id>`), a run or session that has it now, or the fix a held member
    waits on. A wait carries no command; its prerequisite's line does.

Each report ends with one result line and `Next: ./sprint.sh …`: the first
cause's command while it reads blocked, `work plan N` while members are open,
`promote plan:N` once it reads review, `plan done N` once it reads done.

Once it reads review, the report lists the steps that close the plan:

    Plan 27 reads review: every member landed. To close it:
      1. Run the human test #534 (2 open check(s)), top to bottom:
           docs/tasks/review/534-human-test-for-plan-27-portable-shell-setup.md
         Write each failure as '- fail: <what you saw>' under its ## Results.
      2. Do the step(s) only you can do; approving closes them with the plan:
           #561  Publish the store listing
      3. Read the 2 call(s) that change the product (each - Consequence: line);
         change one with ./sprint.sh newtask "<the change you want>".
      4. Approve:  ./sprint.sh promote plan:27
         It runs the full suite once, asks once, and on y closes every member
         to done/ and retires the plan into docs/history/.
      Can't test yet? ./sprint.sh promote plan:27 --test-later closes it now and keeps the test.

A step shows only when it applies; with nothing for you to do, the list is
the approval alone.

Bare `plan check` prints one line per plan, the same line `status` prints,
`plan N  <word>  <title>  (note)`, in the lifecycle folder words:

  backlog   scoped, not in the sprint; `(draft)` while its **Status:** record
            is DRAFT
  next      started, nothing worked yet
  doing     work begun, nothing wrong: `(K of T open, running)` while a live
            run or session holds a member, else `(K of T open, paused)`; a
            budget stop (a member in `blocked/` stamped `budget`), a
            dependency wait and a held fix read doing
  blocked   something went wrong; the note names the first cause. blocked
            outranks every other word
  review    every member landed; sign-off next
  done      every member signed off

Its Next goes to the plan most in need: blocked (`plan check N`), then doing
and paused (`work plan N`), review (`promote plan:N`), next (`work plan N`),
backlog (`plan start N`, or `chat plan N` for a draft).

Exit codes: `0` nothing reads blocked, or no plans yet · `1` misuse (a bad
id, an extra argument, no plan with that id) · `3` a plan reads blocked: a
member whose last run `failed`, a stalled `doing/` claim, a member sent back twice or more, a member
in `blocked/` (not a budget stop), a member with no task file, or one in
`review/` with no proof.
Bare `plan check` exits 3 when any plan reads blocked. A script that runs it
under `set -e` reads 3 as a finding, not a crash: `plan check 4 || rc=$?`.

**plan polish [id] [--force] [--model <id>]** — excellence-judge the plan's
finished work: the same deep-judge as `polish <id>`, over every member in
`review/` or `done/`. It appends a `## Excellence` section to each and files
enhancements as new `backlog/` tasks; it never edits product code or reopens a
task. Unfinished members are skipped, and so is a member already judged
(`--force` re-judges). Bare `plan polish` picks a plan.

**plan done [id]** — retire a finished plan. `promote plan:N` runs this on
its `y`; run it yourself for a plan whose members reached `done/` another way.
When every member task is in `docs/tasks/done/`, retires the plan into a history record: it writes
`docs/history/YYYY-MM-DD-plan-N-<slug>.md` (the plan's Goal, Why and Decided,
one line per member with its `**Summary**:`, and any follow-ups), stages it,
removes the plan file, and prints a changelog line you can paste. DONE is never
a stored status on a plan. If any member is still outstanding, it reports what
remains and writes nothing. Bare `plan done` picks a plan. Pure shell, no AI.
When tasks were filed from the plan's work (**From plan**: N — reworks, deltas,
put-off items, enhancements), plan done names them and prints the command that
groups them into the next plan: `./sprint.sh newplan "… — follow-ups" from:N`.

Usage:
  ./sprint.sh plan think  [id] [--model <id>]
  ./sprint.sh plan start  [id] [--commit-only] [--model <id>]
  ./sprint.sh plan check                    # one line per plan: backlog / next / doing / blocked / review / done
  ./sprint.sh plan check  [id]              # passive report: each blocked cause, why each member is stuck
  ./sprint.sh plan polish [id] [--force] [--model <id>]
  ./sprint.sh plan done   [id]
  ./sprint.sh plan              # prints this usage (no auto-planner)

Provider for this run only (AI subcommands; leading flags; no config rewrite):
  ./sprint.sh -g plan think [id]     # Grok Build
  ./sprint.sh -c plan start [id]     # Claude Code

Model for this run only: add --model <id> (e.g. ./sprint.sh plan start 23 --model claude-opus-5-5).
Precedence (same as work/chat/gate/polish):
  --model flag / SPRINTBIAS_MODEL_<ROLE> env
    → config MODEL_<ROLE> → config MODEL_DEFAULT → tier default → CLI default
Roles: plan think → PLAN_THINK · plan start → GATE · plan polish → EXCELLENCE.
Persist a pin with: ./sprint.sh model set gate claude-opus-5-5
(or `model set default …`). The short alias `opus` follows Claude's latest;
pin a full id when you want a specific generation.

Family order:
  1. ./sprint.sh newplan "…" [ids|parent:N]   # scaffold (+ fast-lane bind)
  2. ./sprint.sh chat plan [id]     # author (skip when members already bound)
  3. ./sprint.sh plan think [id]    # optional: improve plan + align its tasks
  4. ./sprint.sh plan start [id]    # gate members, commit READY → next/ (latches STARTED)
     ./sprint.sh plan start [id] --commit-only   # pure backlog→next, no AI gate
  5. ./sprint.sh work · loop        # members land in review/ with a proof line
  6. ./sprint.sh plan polish [id]    # optional: excellence-judge finished members (review/ + done/)
  7. ./sprint.sh plan check [id]     # reads review → the steps that close it (human test, your steps, calls)
  8. ./sprint.sh promote plan:[id]   # full suite once, one approval → done/, plan retired to docs/history/

  Anytime: ./sprint.sh plan check [id]   # passive "where does this stand, and why?" — no moves, no AI

`loop --refill` runs `plan start` on the next READY plan (lowest id).
