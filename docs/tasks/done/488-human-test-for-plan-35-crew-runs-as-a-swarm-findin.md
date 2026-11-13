# Task 488: Human test for plan 35: Crew runs as a swarm: findings from the heavymetal plan 69 run

**Owner**: human
**Created**: 2026-10-25
**Plan**: 35
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 35 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 35` reads
LANDED (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work on heavymetal with plan 69 READY, its crew in docs/crew/ and tmux installed. Have a second project with no crew and no docs/sprintbias/project.md for step 2, and the Linux dev box (EC2) for step 9. Check each line that works; for each one that does not, add one `- fail:` line under Results below.

**1. Read the manual.**

- [ ] #462: Read the new budget sentence in DOCUMENTATION.md: a newcomer understands there is no cap and how to set one.
- [ ] #472: Read DOCUMENTATION.md **Test loop** and `./sprint.sh help work`: the six steps read plainly and match what a worker prompt says.
- [ ] #464: None — the wording is fully checked by the suite.

**2. Build the crew.**

- [ ] #461: On a project with no crew, run `./sprint.sh crew`, then `./sprint.sh crew setup`: the hint and the session both read as "this builds your crew", the session asks nothing, and it ends with the crew table, its calls and the start commands.
- [x] #460: `./sprint.sh crew setup` on another project keeps the seven members, adds a ux pass reading the design docs, and names plan 69's active set.
- [ ] #460: `./sprint.sh crew setup` on heavymetal keeps the seven members, adds a ux pass reading the design docs, and names plan 69's active set.
- [x] #465: On a project with no map, `./sprint.sh crew setup` leaves a project map that `./sprint.sh profile check` reads as current, and a crew whose Reads first names the invariants document.
- [ ] #465 assumed: The person's signoff run uses a real AI session; emit mode proves the prompt, not the map an agent writes.

**3. Keep person-only work out of the queue.**

- [ ] #456: On heavymetal, put 1478 and 1735 back in next/ with **Owner**: human, run `./sprint.sh --fast work --dry-run`: neither is picked.
- [ ] #456 assumed: A person-only task never carries a `## Results` heading; that heading marks a plan's human test.

**4. Start the plan with the orcha alone.**

- [ ] #458: `./sprint.sh crew orcha plan:69` on a READY plan runs plan start and routes wave 1 with no prompt from you.
- [ ] #466: On heavymetal, `./sprint.sh crew orcha plan:69` alone runs wave 1 (#1796, #1797, #1799) as three subagents of the project's own agent types, and routes #1798 to db when #1797 lands.
- [ ] #459: On heavymetal plan 69, orcha routes #1798 to db on its own.

**5. Stop it (Ctrl-C), then restart it as a live crew.**

- [ ] #455: On heavymetal, `./sprint.sh crew up plan:<N>` opens the orcha and the Active members, and the members message each other by name while the plan runs.
- [ ] #455: `tmux attach -t <session>` and the printed leave keys read clearly to someone who rarely uses tmux.
- [ ] #455 assumed: The members' windows run `./sprint.sh crew <name>` from the repo root (`-c $PWD`), and the tmux server inherits a shell where the AI CLI is on PATH; checked with stubs and real tmux, not with a live AI session (Signoff).
- [ ] #467: On a long plan, the plan file's `## Crew` section is current after each landing, and a fresh `crew <orcha> plan:N` prints `Resuming plan N from its ## Crew section` and resumes without re-reading every task.

**6. Let the plan run to close, then sign it off.**

- [ ] #473: On a long plan, the orcha hands off at `CREW_HANDOFF_TOKENS` or about a quarter of its context window, its `### Orcha notes` in `## Crew` read as a useful briefing, and a fresh orcha comes online in the same terminal by itself and carries on without asking you anything.
- [ ] #471: On a real plan, a defect the breaker finds in neighboring code is fixed in the same task, and the case shows up in the project map's ## Known edges after promote.

**7. Chat repairs.**

- [ ] #457: In a `chat plan` that repairs something, the repair reads `Fixed: …` and the question stands alone.

**8. Next crew plan with iOS work.**

- [ ] #469: On the next crew plan with iOS work, each iOS task's proof line names filtered sim tests, and the full suite runs once at close.
- [ ] #470: On the next crew plan with iOS work, no two xcodebuild test runs overlap, and no test fails with "signal kill before establishing connection".

**9. Linux.**

- [ ] #468: Run a crew or `work` on the Linux dev box (heavymetal's EC2) and see the first task build.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:35 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
