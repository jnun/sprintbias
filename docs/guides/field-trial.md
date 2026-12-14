# Field trial: edge-case catching on a real product

Maintainer guide (does not ship). How to run the edge-case model (finishing
rule, edge-case classes, breaker, known edges) on a real project, measure it,
and bring the results back here.

**Hypothesis.** Agents that test the class of an input, starting from real use,
plus a fresh breaker pass after each task, find most defects before a person
does, at a cost per defect worth paying.

**Primary measure: escaped defects.** Escaped defects are the defects you find
(`ship --reject`, human-test failures, and defects found later in done/
work); each becomes a fix task with `**Fixes**: #N` and `**Found by**:
person`. Caught defects are what the agents found: each task's `**Breaker**:
N cases tried · N fixed · N filed · $cost` line and its `### Edges found`
list, plus the fix tasks the fix pass and work file and the ones an agent files by
hand with `./sprint.sh newtask "<the defect>" --fixes N`, which carry
`**Found by**: agent`. A fix task with no **Found by** line predates the field and counts
as escaped. Read all of it from the task files, with no AI:

```bash
grep -h '^\*\*Breaker\*\*:' docs/tasks/review/*.md docs/tasks/done/*.md
grep -l '^\*\*Found by\*\*: agent' docs/tasks/*/*.md | wc -l      # caught: fix tasks agents filed
grep -l '^\*\*Fixes\*\*: #' docs/tasks/*/*.md | xargs -r grep -L '^\*\*Found by\*\*: agent' | wc -l   # escaped
```

| Number | Target | Read from |
|---|---|---|
| Catch rate (agents ÷ all found, on checked work) | ≥ 80% | Breaker fixed + filed and the caught count vs the escaped count |
| Escapes per 10 tasks, breaker vs no breaker | breaker ≤ half | escaped fix tasks, split by whether the original has a Breaker line |
| Breaker cost per defect caught | ≤ $3 | `· $cost` on Breaker lines |
| Breaker not run (crash / timeout) | ~0 | `**Breaker**: not run (…)` lines |

The numbers are honest only if **every defect you find goes through
`ship --reject <id> "class: case"`**, including bugs you find weeks later
in `done/` work. Tasks with no Breaker line then give the baseline going
forward.

## Setup (once, about 15 minutes)

In this repo:

```bash
./release.sh                    # release with today's changes
```

In the product (heavymetal is the first trial):

```bash
cd ~/Projects/heavymetal
~/Projects/sprint/setup.sh ~/Projects/heavymetal   # update; keeps tasks, config, IDs
./sprint.sh profile             # project map: Known edges are kept here
cat >> docs/sprintbias.local.conf <<'EOF'
# Python tests run on the app's venv; the full suite runs once at plan sign-off
TEST_ROOTS=tests/
TEST_RUN=scripts/pytest.sh {file}
TEST_SUITE=scripts/pytest.sh
# Field trial: break every task as it lands, and push harder (per machine, untracked)
BREAK=on
BUDGET_BREAK=5.00
BREAK_MAX_TURNS=80
BREAK_TIMEOUT=3600
EOF
./sprint.sh config set FAST on  # optional: 4 jobs, no permission prompts
```

Start the local stack before any breaker run (`./server.sh` or
`docker-compose.dev.yml`). The breaker runs the task's own tests, such as
`scripts/pytest.sh <file>`, so they must run. `TEST_ROOTS` names the folders
a task's Tests may point into (set it to where the app's tests live),
`TEST_RUN` lets `ship <id>` run heavymetal's `.py` Tests on the app's venv,
and `TEST_SUITE` is the whole suite the plan's test task runs once at plan
close, before sign-off. `BREAK=on` (the default) runs the breaker on every
task as it lands; `ship <id>` runs it by hand on a task that has no
**Breaker** line. Move the test keys to the tracked config once they prove out.

## Experiment 1: a plan checked after the fact (start here)

Pick a plan that reads review and is unchecked: its members in `review/`
with no Breaker line, plus its human test. Best is one in the class the
model was tuned on: CSV import, identity, RBAC, a migration and web UI.

```bash
./sprint.sh ship plan N --dry-run   # what will be checked; moves nothing
./sprint.sh ship 12 13 14           # the breaker on each unchecked member, then its Tests
```

Read each task's Breaker line, its `### Edges found` and its `## Test log`. Review the code diffs
before you commit; git stays yours. **Then** run the plan's human test, writing
each failure as `- fail: …` under `## Results`. The order matters: the human
test runs after the breaker, so it counts what got past it.

```bash
./sprint.sh ship plan N             # files a fix task per failure; nothing moves
./sprint.sh work                    # builds the fix tasks
./sprint.sh ship plan N             # signs off once the fixes are in done/
```

Then read caught versus escaped for the plan from its members' Breaker lines
and the fix tasks you filed.

## Experiment 2: a plan built with the model from the start

Pick the next plan you'd build anyway, such as the api-perf group
(#1386–1395) or sync v2. Build it on the normal path, so the edge-case
classes shape the gate and the work, and the breaker runs after each task
lands:

```bash
./sprint.sh work plan N             # starts the plan, then builds it
# human test, then:
./sprint.sh ship plan N
```

Compare with experiment 1. The difference is roughly the effect of building
with the edge-case classes versus checking after the fact.

## Experiment 3: ongoing production escapes

Any defect found later, in any done/ task:

```bash
./sprint.sh ship --reject <id> "class: the case"   # e.g. "csv import: Excel BOM header"
```

It files a linked fix task and adds a Known edges line, and the original
stays signed off. Weekly: count the new fix tasks and Breaker lines.

## Bring back

- The caught and escaped counts, overall and per plan.
- Each escape: the fix task and the original's Breaker line. For each, why the classes
  missed it: a class we lack, a real-use form we never named, or a breaker
  that ran out of turns.
- One or two breaker logs (`docs/tmp/log-break-*.json`) from runs that
  missed, and from runs that ran out of turns or time.
- Wall time for the breaker runs (`ship <id>` on each member) and for sign-off.

Each escape class becomes a change here, in
`docs/sprintbias/guides/test.md` ## Edge cases, the breaker rule, or the gate
contract, tested in `docs/tests/test-edge-cases.sh`
and shipped.

## Brief for the product's agents

Paste into the agent session in the product:

```text
We are trialing SprintBias's edge-case model on this product. Goal: agents find
and fix defects before a person sees the work, and we measure how often they do.

- Build through ./sprint.sh (plan start, work, ship). The breaker runs after
  each task lands, and `ship <id>` runs it by hand; keep it on.
- For every input your change accepts, test its class: every form the docs,
  UI and real tools produce (Excel/Numbers/Google CSV exports, BOM, CRLF,
  quoted commas, pasted text), again and after (run twice, older data, hand
  edits), empty / one / many / malformed, and neighbors on the same data.
  Read ## Known edges in docs/project.md first.
- A failing case in your code path: fix it and prove it. One in another
  path: file it with ./sprint.sh newtask "<the failing case>". Never record a
  known failure as a decision.
- Push hard: start from real use, then extremes. Run the project's tests for
  real (local stack up), not by reading code.
- When the person reports a defect, file it with
  ./sprint.sh ship --reject <id> "class: case", even for done/ work.
- Git is the person's (CLAUDE.md Rule 0): edit files, never commit.
- Report each task's **Breaker** line and the fix tasks filed.
```
