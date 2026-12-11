Create a new task in docs/tasks/backlog/.

Usage:
  ./sprint.sh newtask "Add login endpoint"
  ./sprint.sh newtask "Add login endpoint" user-auth
  ./sprint.sh newtask "Rework the login copy" --from-plan 24
  ./sprint.sh newtask "Login rejects a valid email" --fixes 42

Pass an optional feature name as the second argument to set the task's
**Feature** field to /docs/features/<name>.md.

--from-plan N sets **From plan**: N — the task came out of plan N's work (a
rework decided while reviewing it, a delta, a put-off item, an enhancement).
It stays out of plan N; once plan N is done, `./sprint.sh newplan "…" from:N`
groups every such follow-up into the next plan. chat plan, plan think, and
polish set it for you.

--fixes N (or #N) files a fix for existing task N: it sets **Fixes**: #N and
**Found by** (`agent` inside an AI agent session, else `person`).

Tasks get an auto-assigned ID and the task template. Fill in **Problem**
(what is wrong), **Done when (automated)** (each check with the test that
proves it) and **Signoff (human)** (what a person checks) yourself, or run
`./sprint.sh chat <id>`. Notes and References are optional hints.

The header stamps **Plan** (its `docs/plans/N-…`), **Depends on**
(prerequisite task IDs), **Dependents** (task IDs that wait on this one) and
**Tests** (the `docs/tests/*.sh` scripts `ship` runs to close), all `none` by
default; guides to read while building go under `## References`.
