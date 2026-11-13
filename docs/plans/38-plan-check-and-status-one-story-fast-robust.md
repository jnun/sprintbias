# Plan 38: Plan check and status: passive, plain, fast

**Created**: 2026-11-10
**Status:** STARTED
**Crew**: none

## Goal

G1. `plan check` is passive: it changes no file and calls no AI.
G2. `status` and `plan check` say each plan's state in one line in the folder words (backlog, next, doing, blocked, review, done), fast at any size and right on odd input.
G3. `./sprint.sh status <id>` explains one task: its folder, plan, dependencies, proof, cause and next command.

## Why

A review of the plan check, status and crew handoff code found AI spent unasked, status printing every member of every plan (plan 28 takes eleven lines to say done), the rollup taking 3.7s / 7.9s here and 23s / 46s on a 400-task board, and a breaker pass reproduced nine input faults the shared summary would otherwise inherit.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #505 — Plan check is passive: no AI, no Status explanation
- #506 — Plan and task listing tolerates odd files
- #507 — Status and plan check share one plan line in the folder words
- #510 — Plan state reads in folder words everywhere
- #508 — Plan rollup reads the task folders and fix tasks once per run
- #509 — status <id> explains one task
- #517 — Audit DOCUMENTATION.md: positive, brief, no redundancy, no unused commands or broken ideas
- #518 — Human test for plan 38

## Crew

**Handoff:** done (2026-11-10 17:32)

Approach: the steady loop finishes #509 and then exits (sent TERM by the person's other session); it does not pick up #517. Once #509 lands, lead routes #517 to demos, which has its own live window, by message, and starts the checker's breaker pass on the landed members in the background (breakers fix code, so they wait until no builder edits lib.sh / plan-check.sh). Then lead closes the plan.

Active: core (#509 via the loop, then done), demos (live window, #517), checker (breaker pass, run by lead)

- core: #520 landed; now: none (fixes from the breaker rerun come back here); state: idle
- demos: #528 landed; now: none (doc fixes from the suite come back here); state: idle
- checker: gate complete on #505-#510 and #517 (filed #522, #523, #528); now: none; state: idle
  - checker gate (five lenses, read-only), 2026-11-10: #505 passes; #506 passes (filed #522: oversized plan id echoes a wrapped number, plan-check.sh PLAN_ID=$((10#...)), malformed input); #507 targeted tests green (plan-lifecycle, status-feedback, crew), review half done: filed #523 (provider-reality.md missing: sprintbias_crew_live reads Claude Code sessions only, so a Grok crew claim reads stalled, plan blocked; doc surface). Next checker: finish #507 (Edges found, golden, cause commands), then #508, #510, #509.
  - checker window handed off at its context mark 17:2x; the new lead started a fresh checker subagent on the remaining gate
  - checker gate finished (fresh subagent), 2026-11-10: #507 passes (Edges found hold, clean.golden green under UTC and Asia/Tokyo, cause commands match its Decided); #508 passes (index bash 3.2 safe, one outcome reader); #510 passes (no-stale-refs 22, learning-demos 122, validate --commands/--docs green, shipped-file grep clean); #509 passes (status-feedback 120, edge-cases 213, live status <id> on doing/backlog/human/unknown/plan-id/malformed ids reads right); no new tasks filed. Gate complete.
  - checker gate #517, 2026-11-10: pass (3,881 words; never-grep 2, both Decided; shipped-file grep clean; CHANGELOG bullet present; 9 Tests + validate --commands/--docs green; run-all 53/53; moved rules found in help loop/fast/promote/work/chat and guides/crew.md); filed #528 (Installing says python3 is only a suggestion, but status --edges and learn demos exit without it; name it the way gh is named for sync --all).
- signoff: none this stretch
- human: #518 human test, close with ./sprint.sh promote --accept 518 (after plan close prep)

Done:
- breaker rerun (lead, polish --break, new caps): #505 31 cases 2 fixed; #506 24 cases 3 fixed (hit 50 turns, results stamped); #507 14/2; #508 17/2; #510 14/3; 0 filed, 0 lost proof
- #528: landed by demos general-purpose subagent, Proof: 2026-11-10 · validate --commands --docs · no-stale-refs · learning-demos · help-resolve · setup-detection · pass (python3 named for agents, learn demos, status --edges; manual 3,889 words)
- #520: landed by core general-purpose subagent, Proof: 2026-11-10 · test-edge-cases · test-work-parallel · test-crew · validate --commands --docs · pass (BREAK_MAX_TURNS=50, BREAK_TIMEOUT=2400; full run-all then finished 53/53 green)
- #523: landed by core general-purpose subagent, Proof: 2026-11-10 · grep KU-19b/sprintbias_crew_live in provider-reality.md · test-no-stale-refs · validate --commands · pass (KU-19b row beside KU-19a; Decided lines in task)
- #522: landed by core window [0bf790] (live session), Proof: 2026-11-10 · test-plan-lifecycle 360 · test-status-feedback 120 · test-dep-graph 29 · test-edge-cases 213 · pass; also fixed the same wrap in lib.sh sprintbias_plan_files
- #517: landed by old lead's general-purpose subagents (demos lane, 2 handoffs), proof line in task
- #505, #506, #507, #510, #508: landed in review/ by the steady loop (work pool), proof lines in each task
- #509: landed by sprint-a0 (loop work run, general-purpose), Proof: 2026-11-10 · test-status-feedback · test-edge-cases · test-plan-lifecycle · pass; core verified green

Next:
- promote plan:38 ran (lead, </dev/null): plan check 38 reads review (11 landed of 11 + #518); full suite passed (log docs/tmp/promote-plan-38-suite.log), nothing moved. Next orcha: arrange #518's walkthrough (rewrite Before you start, keep check lines and #IDs) and hand the person ./sprint.sh promote plan:38
- promote plan:38 suite: fixes routed to the original builder lane (core code, demos docs), rerun until green
- green -> arrange #518 walkthrough, hand the human ./sprint.sh promote plan:38

Open calls:
- Decided: #506's breaker, which hit the 50-turn cap after 24 cases and 3 fixes, is not rerun, because it stamped its results, filed nothing and kept the proof; the suite is the next check
- Decided: #528 waits on #520 (Depends on), because both may edit DOCUMENTATION.md and two builders on one file overwrite each other; it gates close as a checker fix on #517
- Decided: #523 and #520 run at once and #520 now Depends on #522, because #523 is doc-only (provider-reality.md) and #520 is breaker code, so their Touching sets are disjoint and the plan-check.sh contention that set the order ended when #522 landed
- Decided: #520 (raise breaker turn cap / timeout) joins core's queue after #523, then lead reruns polish --break one task at a time on #505, #506, #507, #508, #510 before the suite, because the breaker ran fully only on #509 (34 cases, 4 fixed, 0 filed), the others stopped at 25 turns / 900s, a rerun under the same caps would stop again, and breakers edit shared lib.sh / plan-check.sh, so they run one at a time
- Decided: follow-ups #520-#527 (filed --from-plan 38) stay in backlog and out of the member list, so they do not gate close; #522 then #523 go to core, in that order, once the breaker frees plan-check.sh, because both are small fixes on this plan's own code and core owns sprintbias_crew_live, which #523 documents (demos' May touch leaves out docs/guides), and #524-#527 retire commands, which the person should see first
- Decided: #517 keeps the manual phrase "never a state" that test-no-stale-refs.sh pins instead of editing that core-lane test, because it states a costly invariant and keeps the change inside demos' lane
- Decided: core's window verifies #509 only (reads, runs tests, writes findings to #509's ## Notes) while sprint-a0 builds it, because two sessions editing lib.sh and plan-check.sh at once overwrite each other; sprint-a0 owns the build until it lands
- Decided: demos keeps its early #517 claim but holds DOCUMENTATION.md, help/_registry and command-matrix.md (shared with #509's Touching) until #509 lands, because two builders editing one file at once can overwrite each other
- Decided: breaker pass waits for #509 to land and runs alongside #517, because breakers edit the same lib.sh / plan-check.sh / status code #509 is building, while #517 is doc-only

### Orcha notes

- Orcha 3 session ended by the person (/exit) right after the promote plan:38 suite run, before the #518 walkthrough was arranged; that is the next step.
- Orcha 3 (lead [c310f7], tmux plan-38:@5 pid 99302) online 17:31; read-back sent to lead [6daa54] (plan-38:@5 per its own note; ListAgents shows it at @5, me at plan-38:5). #517 checker gate subagent started 17:31; core, demos, checker windows told.
- Handoff 2 (17:27, outgoing orcha in tmux plan-38:5, session lead [6daa54]). In flight: core (live window plan-38:2, session core [0bf790]) has #522 claimed in doing/, routed by message; #523 then #520 follow by Depends on, all Crew: core in next/. #520 was filed empty: core was told to write its Problem / Done when from its title first. Core was told to stay out of DOCUMENTATION.md / _registry / command-matrix.md and to put any manual line in task ## Notes for a demos subagent.
- plan check counts #522 as a member while it sits in doing/ (From plan: 38), so the plan reads doing until #522 lands; that is expected. #523 / #520 will do the same.
- To do first: start a checker subagent gate on #517 (prompt shape: SPRINTBIAS_MODE=emit ./sprint.sh crew checker plan:38, gate only #517, read-only, file fixes --from-plan 38, one indented line under the checker line, return ids + pass/fail). It can run now: it is read-only and core is not in #517's files.
- After #520 lands: rerun SPRINTBIAS_MODE=exec ./sprint.sh polish --break <id> </dev/null one at a time on #505, #506, #507, #508, #510 (the breakers edit shared lib.sh / plan-check.sh); code fixes go to core by message.
- Then close: plan check 38 reads review -> ./sprint.sh promote plan:38 </dev/null -> route failures (#505-#510, #520, #522, #523 to core; #517 to demos subagent) -> green -> arrange #518 walkthrough and hand the person ./sprint.sh promote plan:38.
- Old orcha #1 (lead [589972], plan-38:1) is finished: it relayed #517 (DOCUMENTATION.md at 3,881 words, 14 Decided lines in the task, follow-ups #524-#527 retire align/newtest/deps/split) and wrote Handoff: done over my ready at 17:27, which I put back to ready at 17:28. If it writes the line again, ignore it.
- sprint-70 (tmux plan-38:@1) was a session the breaker pass started; nothing to route to it.
- The checker window (plan-38:4) handed off at its context mark: run checker work as subagents.

## Signoff (human)

- [ ] `./sprint.sh status` in this repo and one real project: each plan reads in one line in the folder words, and the closing Next is the step you would take.
- [ ] `./sprint.sh plan check` and `./sprint.sh plan check <id>` at your terminal: no AI runs, no file changes, and a broken plan says blocked with its cause.
- [ ] `./sprint.sh status <id>` on a stuck task, a landed one and one in no plan tells you what you would have dug for.

## Decided

- Decided (person, 2026-11-10): AI steps in deterministically when a deterministic process glitches, fails, or does not complete: assesses, fixes by the project's rules (style, goals, tasks), and hands back to the person only on a roadblock from a clear conflict in written goals.
- Decided (person, 2026-11-10): plan check is PASSIVE: never changes a file, no AI. Bare: which plans are done / ready / broken. With an id: what is wrong with that plan, or that it is complete.
- Decided (person, 2026-11-10): State words reuse the lifecycle folder words, no new vocabulary: backlog (scoped, not in the sprint; note "(draft)" while being written), next (started, nothing worked yet), doing (work begun, nothing wrong; note "(2 of 5 open, running)" or "(..., paused)" when no session holds it), blocked (something went wrong; note names the first cause; blocked outranks every other word), review (all landed, sign-off next), done (signed off). Budget stop = doing (paused). blocked covers: failed run, doing/ claim with no session and no record, sent back >=2, task in blocked/, plan member with no task file, review/ task with no proof.
- Decided (person, 2026-11-10): A repair/settle command: `plan fix N` repairs plan N and settles its conflicts with other open plans; bare `plan fix` sweeps every open plan: repairs broken ones, then finds and settles conflicts between plans and against project rules. Conflicts (mostly cross-plan goal contradictions) are the common problem, not breakage. Conflict sweep: shell finds overlaps (same Touching files, a task in two plans, dependency cycles across plans, a plan leaning on a task another retired); AI compares Goals / Decided / Done when / project rules; settles by precedence: project written rules > person's newest explicit decision > plan Decided (newer over older) > task text; edits the losing side, records Decided quoting both; files tasks; work builds them in order. Person asked only on a same-rank direct contradiction no best practice settles. work / loop call fix when a run fails or does not finish.
- Decided (person, 2026-11-10): Goals: lightweight, no new process or command. ## Goal becomes 2-5 numbered, positive, testable outcome lines (G1...). Tasks name the goal they serve. plan think and plan start check a plan's goals against every open plan's goals and the project rules (shell overlap, then AI), settle by precedence, record. Person's chat decisions get a written home (plan ## Decided marked as the person's, or project rules when general) so checks can see them.
- Decided (person, 2026-11-10): Remove the unnecessary; bias for progress; best practice; consistent documentation; policy adherence.
- Decided (agent, 2026-11-10): cut #504 (pty helper and goldens up front) and #511 (older tests adopt lib-pty.sh): with check carrying no AI, a grep proves it, so the pty helper and the five-file migration are unnecessary.
- Decided (agent, 2026-11-10): #510 repurposed from a demos catch-up to the plan-state word pass (about thirty places), core lane, because it touches promote.sh, lib.sh and plan-check.sh as well as the docs.
- Decided (agent, 2026-11-10): the one golden, clean.golden, is built in #507, where the output takes its final shape; later tasks keep it byte-identical or update it with a one-line reason under their ### Decided. Fixtures pin file times and mask dates and ages, compared under two time zones with no sleep.
- Decided (agent, 2026-11-10): order #505, #506, #507, #510, #508, #509, #517: deletion first, then input robustness, then the shared line and words, then the words everywhere, then speed on the final shape, then the new view, then the manual trimmed in its final shape.
- Decided (agent, 2026-11-10): checker gates each landing through five lenses (best practice; consistent documentation and the four command surfaces; policy adherence incl. shipped-file rules and CHANGELOG; bias for progress; remove the unnecessary) and files fixes with promote --reject <id> "what is wrong"; lead releases the next task once checker passes it or its fixes land.
- Decided (agent, 2026-11-10): promote's built-in breaker runs on every landed task at sign-off, so no breaker crew member.
- Decided (agent, 2026-11-10): dropped the watch_handoff pid change (crew.sh): the CLI runs in the foreground of crew.sh with no pid to pass; backgrounding it in a non-interactive shell sends its stdin to /dev/null and splits Ctrl-C handling, and the `pgrep -P` sweep reaches only the two watchers and the CLI, so it is correct today.
- Decided (agent, 2026-11-10): keep the **Status:** DRAFT / READY / STARTED latch as plan start's record (six readers use STARTED, loop --refill uses READY); only its explanation lines and its use as a state vocabulary go.
- Decided (agent, 2026-11-10): zero plans is not an error: "No plans yet." and Next: newplan, exit 0.
- Decided (agent, 2026-11-10): each task updates whatever its change breaks, demo lines included, so every task lands with its targeted tests green.

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders. Status is
DRAFT | READY | STARTED. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->
- Decided (agent, 2026-11-10): the breaker did not finish on #505, #506, #507, #508 or #510 (turn cap or 900s timeout during the loop run), so checker runs `./sprint.sh polish --break <id>` on each, in parallel, before the plan closes, alongside #509 and #517.
