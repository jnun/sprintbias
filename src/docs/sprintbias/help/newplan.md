Create a plan in docs/plans/.

Usage:
  ./sprint.sh newplan "Method accuracy audit"
  ./sprint.sh newplan "Method accuracy audit" 213 214 215
  ./sprint.sh newplan "Method accuracy audit" 213-220
  ./sprint.sh newplan "Finish split of 335" parent:335
  ./sprint.sh newplan "Login flow — follow-ups" from:24
  ./sprint.sh newplan "Clear the backlog" backlog

Burn through a finished plan's follow-ups in three commands:

  ./sprint.sh newplan "Login flow — follow-ups" from:24   # every task filed from plan 24's work
  ./sprint.sh plan start <id>                             # gate them → next/
  ./sprint.sh work                                        # execute

While you work plan 24 (chat plan decisions, plan think, polish), anything
that needs reworking after the plan is filed with `newtask … --from-plan 24`
and kept out of plan 24. `plan done 24` prints the newplan line above when any
follow-ups are waiting.

A plan is **an index, not a folder**: one file, `docs/plans/N-name.md`, that
lists related task IDs. Each task stays in its own lifecycle folder. A plan
created with members bound (ids, `parent:N`,
`from:N`, `backlog`) starts `**Status:** READY` — naming the members is the approval — so
`plan start` runs from an agent session too. A plan created empty starts
`**Status:** DRAFT`; flip it to `READY` once it is authored (`chat plan`).
`plan start` then sets `**Status:** STARTED` as it commits members to `next/`;
`promote plan:<id>` signs them off, and `plan done <id>` retires the plan into
`docs/history/`.

The ID comes from the `sprint_PLAN_ID` counter in `docs/sprintbias/DOC_STATE.md`.
Pass members as extra arguments:

- plain numbers and `N-M` ranges
- **`parent:N`** — bind open-stage task N (if still open) plus every open-stage
  task stamped `**Parent**: N` exactly (not a substring). Fail loud if that is
  the only token and nothing matches. Never pulls `review/` or `done/`.
- **`from:N`** — every open task stamped `**From plan**: N` (filed from plan
  N's work) and not already in another plan, lowest id first. Fail loud if that
  is the only token and nothing matches.
- **`backlog`** — every `backlog/` task not yet in a plan (`**Plan**: none`),
  lowest id first. Tasks already in a plan stay where they are. Fail loud if
  that is the only token and nothing is unplanned. Also works at the prompt.

Omit tokens to pick interactively from `backlog/`.

With members bound, go straight to `plan start <id>` → `work`; `chat plan`
and `plan think` are optional. Binding stamps each member's **Plan** field.
`./sprint.sh status` shows each plan's members by folder.
