Create a plan in docs/plans/.

Usage:
  ./sprint.sh newplan "Method accuracy audit"
  ./sprint.sh newplan "Method accuracy audit" 213 214 215
  ./sprint.sh newplan "Method accuracy audit" 213-220
  ./sprint.sh newplan "Finish split of 335" parent:335
  ./sprint.sh newplan "Login flow — follow-ups" from:24
  ./sprint.sh newplan "Clear the backlog" backlog

A plan is **an index, not a folder**: one file, `docs/plans/N-name.md`, that
lists related task IDs. Each task stays in its own lifecycle folder, and the
plan's state reads from them: every member in `backlog/` is a plan `work`
may start; one member past `backlog/` and it reads started. The ID comes
from the `PLAN_ID` counter in `docs/sprintbias.state`.

Pass members as extra arguments; binding stamps each member's **Plan** field:

- plain numbers and `N-M` ranges
- **`parent:N`** — open-stage task N plus every open-stage task stamped
  `**Parent**: N` exactly (not a substring)
- **`from:N`** — every open task stamped `**From plan**: N` (filed from plan
  N's work) and not already in another plan, lowest id first
- **`backlog`** — every `backlog/` task not yet in a plan (`**Plan**: none`),
  lowest id first. Also works at the prompt.

A `parent:`, `from:` or `backlog` token that is the only one and matches
nothing fails loud. Omit tokens to pick interactively from `backlog/`.

With members bound, go straight to `plan start <id>` → `work`; `chat plan`
and `plan think` are optional. One created empty is authored first with
`chat plan`. `ship plan:<id>` signs the members off, and `plan done <id>`
retires the plan into `docs/history/`.

While you work plan 24, anything that needs reworking after it is filed
with `newtask … --from-plan 24` and kept out of plan 24. `plan done 24`
prints the `newplan … from:24` line when follow-ups are waiting:

  ./sprint.sh newplan "Login flow — follow-ups" from:24
  ./sprint.sh plan start <id>
  ./sprint.sh work

`./sprint.sh status` shows each plan's members by folder.
