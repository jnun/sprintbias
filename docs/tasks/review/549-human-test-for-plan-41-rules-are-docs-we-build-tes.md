# Task 549: Human test for plan 41: Rules are docs: we build, test and audit by them

**Owner**: human
**Created**: 2026-11-12
**Plan**: 41
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 41 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 41` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** You need the heavymetal checkout (it has a stale crew
file and old guides that tell people to type SQL against production), this
repo's current `docs/` shipped into it (`./ship.sh`, then `./setup.sh
<path-to-heavymetal>`), Claude Code and Grok Build signed in, and about two
hours. Check each line that works; for each one that does not, add one
`- fail:` line under Results below.

**1. Write the rules and read them back.**

- [ ] #540: In heavymetal, put "Never hand-edit production data; use a host command with preview and an audit row" in `docs/guides/build.md` and add the map's `**Build:**` line. Run `./sprint.sh work` on a task that touches production data: the agent names the rule and follows it.
- [ ] #544: Read `build.md`, `test.md` and `audit.md` as a newcomer would: the moved judgment reads as plain rules a project could adopt, not as prompt text.

**2. Let the shell find what is missing.**

- [ ] #542: In a project with a stale crew file (heavymetal), run `./sprint.sh work` or `./sprint.sh profile check` and confirm the pointer line names the dead paths and the file to fix, in words you would act on.

**3. Baseline the project against its rules.**

- [ ] #546: In heavymetal, write its policy docs, run the baseline task with `./sprint.sh work`, and look over the plan it files. Each fix task names one rule and one `file:line`, and the old guides that told people to type SQL against production show up.

**4. Add a rule by conversation.**

- [ ] #454: In heavymetal, settle a rule in `./sprint.sh chat` ("Return always names a place") and accept the offer to save it: it lands in the Build doc. Then run `./sprint.sh plan think` on a plan that touches it: no Decided line re-decides it, and the final message has a Deleted list.

**5. Catch a bad change before review.**

- [ ] #541: In heavymetal, add `Check: \`python3 scripts/doc-lint.py\`` under the production rule in `docs/guides/build.md`, then run `./sprint.sh work` on a task that adds a guide telling people to type SQL against production. The check fails, and the agent rewrites the guide before the task reaches `review/`.
- [ ] #545: In heavymetal, plant a log line that prints a customer's email in a task's change and run `./sprint.sh work`. The breaker's `### Rules checked` shows the logging rule as `fail, fixed` with the line.

**6. Run a small plan the usual way.**

- [ ] #544: In heavymetal, run `./sprint.sh plan start` and `./sprint.sh work` on a small plan. Gated tasks still get a full `## Grounding`, landed tasks still carry `### Edges found` and Doc follow-ups, and nothing reads thinner than before.

**7. The whole plan.**

- [ ] In heavymetal, after `setup.sh` installs this plan, write the policy docs (production writes, SQL parameters and route access, each with `Check:` and `Break:` lines), run the baseline audit, then run one real plan end to end. The agents cite the rules, a `Check:` line catches a planted bad guide before `review/`, `### Rules checked` shows evidence, and `profile check` prints coverage and any dead crew pointer.

**8. Hooks load on both CLIs.**

- [ ] #543: Run the tier-3 hook step on Claude and Grok (both Grok runs), and record each result with date and CLI version in `docs/guides/provider-reality.md` (a KK/KU row). For a run where the agent ran the blocked command, file a fix task.
- [ ] #543 assumed: A full `./sprint.sh work` and `crew` run behave like `sprintbias_run`, since all pass through the same profile; the Signoff run confirms it.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:41 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
