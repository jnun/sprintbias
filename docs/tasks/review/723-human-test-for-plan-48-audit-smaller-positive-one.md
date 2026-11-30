# Task 723: Human test for plan 48: Audit: smaller, positive, one source per rule

**Owner**: human
**Created**: 2026-11-29
**Plan**: none
**Depends on**: none
**Deferred**: 2026-11-29 — plan 48 closes without this test; run it later, then ./sprint.sh ship --accept 723
**From plan**: 48
**Tests**: none

## Problem

Agents built plan 48 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 48` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. Keep one demo: example.py shows start; delete the other 29 demos and the --demo plumbing.**

- [ ] #706: Run `./sprint.sh learn` in a fresh project: the walk reads as a clear 20-second look at start → work → review → promote, and the banner reads "A recording: your project stays exactly as it is."
- [ ] #706: Re-record the README GIF from the new demo (`vhs docs/guides/example.tape`, then upload `tmp/example.gif` to the `demo-assets` release): the GIF README.md shows still plays the old newtask → chat → work walk.
- [ ] #706 assumed: The re-recorded GIF fits the tape's 21 s window (the demo plays in 19 s under a real TTY).

**2. Retire the shell command; keep the AI status line.**

- [ ] #707: On a real machine, run `./setup.sh` into a fresh project, accept the status line, and see the context % in a Claude Code window.
- [ ] #707 assumed: A real Claude Code session reads the `statusLine` command setup.sh writes the same way it read shell.sh's (the JSON written is the same bytes: same function, same DEST).

**3. Retire the duplicate judges: the gate command, polish --code and promote --audit.**

- [ ] #708: Run `./sprint.sh work <id>` on a next/ task with no READY stamp and read the output: it gates the task and goes on, with no mention of `gate`.
- [ ] #708 assumed: A person who typed `gate next` to re-gate the queue now runs `work <id>` (one task) or `plan start N` (a plan); bare `work` already skips unvetted next/ tasks.

**4. Fewer commands: drop status --edges, the chat menu and the chat-sprint overlap.**

- [ ] #709: In a real terminal, run bare `./sprint.sh chat` on a board with a queued sprint: it opens straight on the sprint walk (no menu) and the first finding reads clearly.
- [ ] #709 assumed: On a real terminal the walk conversation opens before the cards and reads clearly (Signoff (human)); the stub-CLI terminal test proves the preflight prints first with no menu.

**5. Retire the agents command: its handoff hooks move to handoff.py and bare crew lists who is running.**

- [ ] #717: In a real Claude Code crew session, bare `./sprint.sh crew` shows the running member as running and a stopped one as not running.
- [ ] #717 assumed: A Claude Code member started in a plain terminal writes its `--name` to `~/.claude/sessions/<pid>.json` with this folder as `cwd` (as #396 proved), so crew reads it as running.

**6. One config command for provider, models and fast mode; model and fast retire.**

- [ ] #718: In a real terminal, `./sprint.sh config` walks provider and default model as before, and `./sprint.sh help config` reads as the one place to change any setting.
- [ ] #718 assumed: The bare walk in a real terminal behaves as the pseudo-terminal run did (Signoff (human) checks it).

**7. Retire blocked/: fix within policy, file new problems to backlog, hold the plan for a decision.**

- [ ] #715: Read DOCUMENTATION.md's folder table and the `work` end report after a run that filed a new problem and one that hit a person-only decision: the five states and the held plan read plainly, with one next step each.
- [ ] #715 assumed: A fresh install from src/ creates no blocked/ folder once `./ship.sh` mirrors these files; today's src/ still holds the old scripts, which recreate it.

**8. One vocabulary: the five states and the owner's actions read the same everywhere.**

- [ ] #716: Read the top of DOCUMENTATION.md cold: the States and Actions lines tell you what to run next and where the work goes, with no word to translate.
- [ ] #716 assumed: A person reading "in review" and "in next/" needs no glossary step (the Signoff's cold read checks it).

**9. Rename promote to ship: same jobs, promote prints the new form for one release.**

- [ ] #721: Run `./sprint.sh` bare and `./sprint.sh help ship` in a project with tasks in review/: the next step reads `ship`, and the page reads as the release step of ideas → features → tasks → plans → work → review → ship.
- [ ] #721 assumed: The person's check (bare `./sprint.sh` and `help ship` in a project with review/ work) reads as built: the next step names `ship`, and the help page opens on ideas → features → tasks → plans → work → review → ship.

**10. Crew and release words: orcha becomes lead, gate and spine leave user-facing text, ship.sh becomes release.sh.**

- [ ] #722: Read `./sprint.sh help crew` and the manual's ## Crew cold: "lead" and "the readiness check" read without translation, and no coined word remains.
- [ ] #722 assumed: A person reading `help crew` and the manual's ## Crew finds "lead" and "the readiness check" plain (Signoff (human)).

**11. Help pages and registry: one line per command, work/plan/promote/chat near 1,100 words each.**

- [ ] #711: Read `./sprint.sh help` and `./sprint.sh help work` cold: each command reads clearly in one line, and the work page tells a newcomer what to type without a second page.

**12. Shorter prompts: chat <id>, the gate brief, task-creation.md and one home per rule.**

- [ ] #712: Open `./sprint.sh chat <id>` on a real backlog task: the shorter prompt still offers the four modes, sharpens the file and hands back a clear next step.
- [ ] #653: Open `./sprint.sh chat <id>` on a stub task with a real model: it opens with a draft, a small stub finishes in one confirm, a multi-job stub is split within two turns, and every question is a numbered choice.

**13. Manual, config and templates: one glossary, one line per config key, shorter task hints.**

- [ ] #713: Read the trimmed DOCUMENTATION.md top to bottom as a newcomer: each term is clear from its one glossary line, and nothing you need to start a task is missing.

**14. Positive prompts: rewrite the prohibitions with a positive form in ai/, guides/ and script prompts.**

- [ ] #720: Read two rewritten prompts (the gate brief in `gate-lib.sh` and the chat folder sweep in `chat-folder.sh`): each rule still says the same thing, now as the path to take.

**15. The whole plan.**

- [ ] Run `./sprint.sh help`, `./sprint.sh start` and `./sprint.sh learn` in a fresh install and confirm the command list reads clearly in one screen.

**New since the last pass.**

- [ ] #727: None — a machine proves everything.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:48 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
