# Crew Setup

Build the smallest crew that gives every lane of work exactly one owner. A lane
is a kind of work with its own files or powers (a codebase, the database,
production) or a pass over work in review (stress, security, UI and UX), always wider
than a single task. Start from how the project is already built: its own agents,
standards and decisions are the crew's starting position.
Member files are cheap and sessions are not: write a file for every lane, and
run only the members a plan needs. The recommended shapes are in
docs/sprintbias/guides/crew.md → Recommended crews; start from the closest one.

0. **Build the map first** when the project has none: the map method arrives
   above this one. Write `docs/project.md` with it, then read it in
   step 1 like any map.
1. **Read first.** The project map, the instruction file, `./sprint.sh crew`
   (members that already exist, their files in docs/crew/), the open plans in docs/plans/, the project's
   own agent definitions (`.claude/agents/`, roles named in AGENTS.md), and its
   standards docs (API and security standards, RBAC or permission matrix,
   design system, UI and form standards, screen specs). Name the lanes you
   see: codebases, shared contracts, migrations, deploys, and the passes the
   project needs. An existing agent definition becomes the lane it describes,
   and its member's Reads first names that file: a builder agent is a lane, a
   reviewer agent is a pass. A design system or screen specs mean a UI and UX
   pass that reviews each screen change against them (how a flow opens, its
   layout, buttons, words, style) and writes or improves the rule wherever
   the standard is unclear or silent; a security matrix or
   reviewer agent means a security pass. Name its invariants too, the rules every change
   keeps (tenant isolation, money that balances, records kept append-only), and
   find the documents that hold them: the map's ## Policy lines (**Build:**,
   **Test:**, **Audit:**), or its sources of truth.
2. **Decide.** Settle each open call from what the project already
   shows, as a `- Decided: X, because Y` line for the lead's file (step 3
   writes them once `crew add` creates it):
   which document is the authority and who may deploy, when you built the map;
   lanes that share no files run in parallel; production deploys belong to one
   member (ops) or to the person when no deploy tooling exists; each lane runs
   on this machine unless it needs another (iOS on a Mac with Xcode).
3. **Build the crew now.** Run `./sprint.sh crew add <name> "<role>" [--lead]`
   for each new member; members that exist get edits, not re-creation. Then
   fill each file: Job (2-4 sentences on its lane), Reads first (the lane's
   own agent file, its docs and code roots, plus the policy docs the map's
   ## Policy lines name, the map you just built included: **Build:** and
   **Test:** for a builder, **Audit:** for a pass member), May
   touch (folders, powers, and who owns anything shared), Reports. The lead's
   sections arrive filled; add the project's docs to its Reads first and your
   `- Decided:` lines under a closing ## Decided section. Keep every
   file short: members read it each session. When no document holds the
   invariants, file one task to write them down
   (`./sprint.sh newtask "Write down the project's invariants"`) and list them
   in the lead's Job until it lands. The map's ## Known edges stays the record of cases that broke; rules
   live in their own document. A solo lane with a clear queue needs no crew:
   say so, recommend `./sprint.sh work`, and stop. A plan of clear tasks
   that needs no member's power needs no crew either: recommend
   `./sprint.sh work plan:N`, and stop. Everything the crew needs
   lives in these project files; members read the files, not your memory notes.
4. **Name the active set** for each open plan: the members it needs running,
   about four to six per lead, or fewer where your CLI's notes below say so.
5. **Hand off** in a short table (name, lead, role, May touch, active), then the
   calls you made (each `- Decided:` line, with `./sprint.sh newtask "<the
   change you want>"` to change one), then the start command: the lead on a plan,
   as the closing line `Next: ./sprint.sh crew <lead> plan:N`. The lead routes
   power tasks and starts `work plan:N` for the rest; `./sprint.sh crew up
   plan:N` opens each active member in its own session.

Ownership rules every crew follows: one owner per kind of work; a shared file
(an API contract, a schema) has one named owner and the others read it and ask;
only one member, or none, holds production credentials. A pass member's Job names its command (`./sprint.sh ship <id>`, which runs the
breaker, for stress, edge cases and security) and its lanes; its May touch is review/
work in those lanes, and the fix tasks it files go back to the builder.

How the crew runs, so the files you fill support it: the lead writes the
active set on the plan's ## Crew board, sets **Crew** on each task that needs a
member's power at start, starts `work plan:N` for the rest, sends each landing to its
pass owners before plan close, keeps every member's next task queued on the
board, and sends a task no lane covers to the member whose lane is closest,
widening its May touch (a new member only for a new kind of work or a new
power). It closes
the plan when `./sprint.sh plan check N` reads review by running the full suite
once and handing the human one sign-off, `./sprint.sh ship plan:N`. Members
report each landing to the lead with the task id and its proof line.

## Claude Code

**Tuned**: 2026-10-08

- Sessions start under their member names, and members message each other with
  ListAgents, then SendMessage. The lead routes by setting **Crew** and sending
  one message; a member reports each landing the same way (task id and proof
  line), and the lead routes what it releases in that turn.
- The proof line in the task file is the record; the message is the nudge. A
  restarted session reads its state from the files and the ## Crew board.
- Each active member runs in its own session (`crew up plan:N`, or `crew
  <name>`); three or four run comfortably on one machine.
- Give the lead the strongest model available; members do well on the default.

## Grok Build

**Tuned**: 2026-10-08

- Sessions cannot message each other, so the plan's ## Crew board is the
  channel. Add to each member's Reports: "write each landing (task id and proof
  line) on the plan's ## Crew board; re-read the board and ./sprint.sh crew at
  the start and after each task." Add to the lead's Reports: "re-read the board
  and ./sprint.sh plan check N each turn, then route what is in review."
- The lead writes every routing decision, each member's queued next task and
  each "built on #N (in review)" mark on the board, since members learn their
  work only from it.
- Run two or three members at once; each one coordinates through files.

## Other CLIs

- Treat the plan's ## Crew board as the only channel, as for Grok Build: members
  write each landing there and the lead re-reads it. Run two or three
  members at once.
