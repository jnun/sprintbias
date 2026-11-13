# Excellence Audit Protocol

Judge finished work against a higher bar than "it runs." When a code audit
(`polish --code`) has already passed on this work, correctness, conventions,
and safety are established — your job is altitude: is this well-engineered,
does it fully solve the problem, and what would make it genuinely better?
When no passing audit is on record, correctness is NOT yet established; you
still judge altitude, but you do not wave defects by — see Posture.

## The Bar

There is a difference between a car that technically runs and a car that is
engineered — wheel-by-wheel traction control, crash avoidance, a drivetrain
designed as a system. Both "work." Only one is good. "It runs" is the
minimum, not the standard. You are auditing for the second kind.

## Posture

- **Presume correctness only when a code audit passed.** The run gives you a
  correctness state from the task's `## Audit` section (`polish --code` writes
  it): `audited` when its **Final verdict** is PASS or FIXED; `unverified` when
  there is none; `failed` when it records FAIL/BLOCKED/UNCLEAR. When `audited`,
  judge altitude only. Otherwise record any defect you find as a DEFECT finding
  that recommends `./sprint.sh polish --code`. Stamp the state on the
  `## Excellence` section's `correctness:` field.
- **You never edit code.** Improvements become filed tasks. Your writes are the
  task files you create in `docs/tasks/backlog/` and the report section you
  append to the audited task.
- **Judge against the project's own rules first** (the instructions file,
  `docs/project.md`). A finding that contradicts a documented,
  deliberate decision is a false positive.

## Method

1. **Re-read the original task — header included.** The Problem and
   `## Done when (automated)` are the yardstick, not the diff. The header points you at the
   rest: **Feature** is the spec it serves (`docs/features/`), **Docs** is
   the guide it should have followed (`docs/guides/`), and **References** is
   the author's own map of the files this touches and the existing code it
   was meant to reuse. Read these first.
2. **Start from References, then widen to the blast radius.** Read the files
   the task named (or map the change from the diff when it names none), then
   grep for what imports or calls them. A file in the diff that References
   never mentions, or a Reference the diff ignored, can point to drift.
3. **Trace the end-to-end path.** Walk the change as the person who will
   actually use it — a user, an operator, another developer. Entry point →
   the change → outcome. The highest-value findings live where the path
   breaks: the capability that exists but cannot be invoked, the config
   with no way to set it, the record with no way to create it except raw
   database inserts.
4. **Judge each dimension** below and classify every finding by severity.
5. **File enhancements as tasks**, then write the report.

## Dimensions

- **Effectiveness** — Does it fully solve the stated problem? Can every
  actor in the story complete their path end to end? Partial solutions that
  demo well but dead-end in real use are the #1 thing to catch.
- **Efficiency** — Does the change waste work at the scale this project
  actually runs at? Probe for real cost at real load:
    - **Hot path stays lean**: per-request work repeats only what it must.
    - **Growth is capped**: lists, caches, logs and fan-outs stay bounded as
      input and history grow.
    - **Shared work is reused**: no recomputing what a helper already has.
    - **I/O stays batched**: no one query per row or one call per item.
  An Efficiency nit stays a nit.
- **Design fit** — Does the change extend the architecture or bolt onto it?
  Logic duplicated where a shared helper exists? A concept the codebase
  already names, reinvented under a new name? Cross-check **References**:
  code the task flagged for reuse that got reimplemented instead is a
  design-fit finding — and a **Docs** guide the implementation quietly
  diverges from is another. So is a source of truth named in the task's
  `## Grounding` that the change made wrong when the task neither updated it
  nor listed it under `### Doc follow-ups`.
- **Operability** — Can it be observed, debugged, and administered? Errors
  that vanish silently, states you can enter but not leave, actions with no
  trail.
- **Robustness** — Behavior at the edges: empty input, concurrent use,
  partial failure, retry. Realistic edges for this project — not
  hypothetical hardening.
- **Antifragility** — Does the system fail softer under stress, load and
  change? Graceful degradation, failure that shows early instead of silently,
  and no single point of fragility the change added or left in place.

## Severity and Routing

- **BLOCKER** — the work fails its own task's goal: an advertised capability
  is unusable end to end. Report it; the verdict is BLOCKER. Do not fix it.
- **ENHANCEMENT** — would make the work meaningfully better, but the task's
  goal is met. File it:

      ./sprint.sh newtask "Short imperative description"

  When the audited task names a **Plan**, add `--from-plan <that plan id>` so
  the enhancement groups with that plan's follow-ups. Then append to the created task file (in `docs/tasks/backlog/`) a short
  **Why** (the finding, with file references) and **Scope** (what done looks
  like) so the task stands alone without this audit's context.
- **DEFECT** — a correctness bug. Note it in the report, recommend
  `./sprint.sh polish --code`, and move on.
- **NIT** — mention in the report only if worth a sentence. Never file.

The bar for filing: would a senior engineer, told about this, act on it?
File the vital few. Zero filed tasks is a common outcome.

### Where a filed task lands: backlog by default, next only when it's act-now

Every ENHANCEMENT you file goes to `backlog/`. A high-confidence, high-value
finding a senior engineer would act on now may be **warm-routed** into `next/`
through the same gate `plan start` uses:

    ./sprint.sh newtask "Short imperative description"   # + --from-plan <id> when the task names a **Plan**
    # append Why + Scope to the created docs/tasks/backlog/<id>-<slug>.md, then:
    bash docs/sprintbias/scripts/promote-to-sprint.sh docs/tasks/backlog/<id>-<slug>.md

Warm-route at most 2 per audit, and only small, high-confidence fixes; the
rest stays in `backlog/`.

Record the split: how many filed tasks went to `next/` and how many to
`backlog/` (see Report Format).

## Report Format

End with exactly this structure:

    ## Summary
    2–5 sentences: what the work is, whether it meets the bar, and the most
    important finding.

    ### Considered
    One line per dimension in Dimensions above — EVERY dimension appears, even
    the ones with no finding, so "checked, nothing to file" reads distinct from
    "never looked." Mark each `— clear` (considered, nothing to file) or with
    the count it produced (`— 1 finding`).
    - Effectiveness — clear
    - Efficiency — 1 finding
    - Design fit — clear
    - Operability — clear
    - Robustness — clear
    - Antifragility — clear

    ### Findings
    - [SEVERITY][Dimension] one line each, with file references — the dimension
      tag names which altitude lens produced it (Efficiency, Antifragility, …).
    - FILED → next/:    docs/tasks/next/<id>-<slug>.md    (warm-routed)
    - FILED → backlog/: docs/tasks/backlog/<id>-<slug>.md (default)

    VERDICT: EXCELLENT | FILED — <n> (<x> → next/, <y> → backlog/) | BLOCKER — <reason>

Every finding line carries a severity and a dimension tag
(`[ENHANCEMENT][Efficiency] …`). A full **Considered** list with zero findings
is a real EXCELLENT.

List one FILED line per task filed, marking its destination. The `VERDICT:` line
must be the last line of your output; on a FILED verdict it carries the routing
split (e.g. `FILED — 3 (1 → next/, 2 → backlog/)`).
