# Running a Crew

A crew is several AI sessions working one project at the same time, each with a
name and a job. One of them, the orchestrator (orcha for short), coordinates the rest. This guide covers setting one up, how the
members stay out of each other's way, and running the whole crew on a shared dev
server. The command reference is `./sprint.sh help crew`; to watch one run,
`./sprint.sh crew --demo`. To watch a crew fix one bug across two codebases,
play the three parts in order: `./sprint.sh learn teamwork` (claim and share),
`learn team-landing` (land, route, reject), `learn team-signoff` (one sign-off).

## When to use a crew

Situation																		Use
One task, or a queue of clear tasks												./sprint.sh work (runs to your sign-off)
Several kinds of work at once that you want to steer							a crew
Work that needs different powers (production access, the database, the build)	a crew, one member per power
A big problem that spans many tasks and needs one plan held in mind				a crew with an orcha

A crew costs one AI session per member running. Member files cost nothing, so
write one for every lane and run only the members a plan needs: about four to
six per orcha.

## Recommended crews

Build the smallest crew that gives every lane one owner. A lane is a kind of
work with its own files or powers (a codebase, the database, production), or a
pass over landed work (stress, security, UI and UX), never a single task. A
member whose lane is a pass is a pass member: it reviews what others landed
instead of building new work.
Start from the agents and standards docs the project already has. Not sure?
`./sprint.sh crew setup` reads the project (its own agents and standards docs
included), builds the project map first when there is none, builds the closest of these, fills the member files and lists the
calls it made.

Project shape									Crew (orcha first)			Who owns what
One codebase, a clear queue						none						./sprint.sh work
One codebase, work you want to steer			orcha, builder, checker		builder: product code; checker: runs tests, polishes review/, files bugs
Two codebases sharing a contract (API + app)	orcha, api, app				each its own codebase; the contract has one owner (usually api)
Any of these, plus production you deploy		add ops						ops: the only member with production credentials
A bug backlog to burn down						orcha, fixer-a, fixer-b		split May touch by folder so fixers never meet
One API, several clients (web, iOS, Android)	orcha, api, data, web, app	api owns the API contract; data owns schema and migrations
Money or regulated data (a ledger, tenants)		add checker					checker: tests the invariants, reviews each landing that touches them
A plan you ship to real users					add stress, security		passes over review/ work: polish --break, polish --code; filed fixes go to the builder
Screens with a design system or screen specs	add ux						ux: reviews each screen change against the design system and specs, and improves the standard where it is unclear; filed fixes go to the builder

The orcha's file arrives filled in from `crew add <name> "<role>" --orcha`.
A member's file arrives with Reports filled in; you
write its Job and May touch.

One rule routes work that fits no lane: the task goes to the member whose lane
is closest, and the orcha widens that member's May touch and records a
`- Decided:` line on the board. A new member is added only for a new kind of
work or a new power (a codebase, production, the database), because agents
route best to a few stable roles and every extra member costs a session.

Lanes run in parallel because their files never overlap. Passes run in order
over the same work, so a pass member runs its command on landed work in its
lanes: it fixes what it can in that change and files the rest as fix tasks for
the builder. A lane that builds only on one
kind of machine (iOS needs a Mac with Xcode) runs its member there, even when
the rest of the crew shares a server. Every member's Reads first points at the
project's policy docs, the rules every change keeps (tenant isolation, money
that balances): how it builds, tests and audits. The project map (`./sprint.sh
profile`, or `crew setup` when there is none) names them on its ## Policy
lines.

## Quick start

Step				Command
Guided build		./sprint.sh crew setup (builds the crew: the steps below)
Add the orcha		./sprint.sh crew add orcha "Keeps everyone rowing: holds the plan, routes tasks" --orcha
Add members			./sprint.sh crew add dill "Finds and fixes bugs"
Fill in each file	edit docs/crew/<name>.md: Job, Reads first, May touch, Reports
Start the orcha		./sprint.sh crew orcha plan:5 (in its own terminal; assigns plan 5 to orcha)
Watch a member		./sprint.sh crew dill (its own terminal; otherwise the orcha runs it as a subagent)
See who holds what	./sprint.sh crew

Run `crew <name>` from a plain terminal. Inside an AI session it prints the
member's startup prompt instead of opening a new session.

## An example crew

A crew that ships a web API and a mobile app:

Name	Orcha	Role																			May touch
orcha	yes		Orchestrator. Holds the plan and the central idea, routes tasks, unblocks		plan files, task routing, docs/crew/; product code only in fast mode
devops	no		Local builder. Builds and runs the stack, owns migrations and the dev database	build scripts, migrations, local services
cloudy	no		Cloud production ops. Deploys, backups, cloud resources							production; the only member with production credentials
dill	no		Diligent bug finder and fixer													product code and tests

Name members anything. What matters is that every kind of work has exactly one
owner, written in its file under May touch.

## The member file

Section		Holds
Role		One line. Shown by ./sprint.sh crew
Orcha		yes for the one member that coordinates; no for the rest
Job			What the member is for, in two to four sentences
Reads first	Docs and files to read before working. One path per line
May touch	What it edits or runs, and what it hands to someone else
Reports		Where it records progress and who it tells. Default: the task file, then the orcha

Keep files short. Each member reads its file at the start of every session.

## How the orcha works

The orcha is the coxswain: it keeps the crew rowing in time and thinks across
members instead of inside one task.

Duty						How
Take a plan					crew <orcha> plan:N assigns it (the plan's **Crew** field; one plan per orcha) and hands the orcha its tasks in waves from their Depends on lines
Split for parallel work		Tasks that run at once need disjoint **Touching:** sets. Overlapping tasks go to one member, or run in order through Depends on, lower id first
Hold the central idea		Writes the approach in the plan file under ## Crew
Keep its state there		## Crew is the orcha's whole state: member lines, Done (task, member and agent type, proof), Next (what each landing releases), Open calls, ### Orcha notes. A fresh orcha catches up from it alone
Route work					Sets each task's Crew field to the member whose role fits, then messages them. Routes all of wave 1 at once
Route on landing			When a member reports a landing, checks the **Proof**: line (plan check shows it landed) and routes the tasks it releases in that same turn. Landed releases; done/ is never the wait
Keep everyone busy			Every member has a task now and one queued next on the board. A stuck member (waiting on an answer, a resource or another lane) hands what it needs to that lane's owner and starts its next
Run the active set			Writes Active: on the board: the members this plan needs running. You start those terminals
Send work to passes			In a plan with pass members, routes each landing in their lanes to them before plan close
Route work no lane covers	Sends it to the member whose lane is closest and widens that member's May touch, with a Decided: line on the board. A new member only for a new kind of work or a new power
Trace unsigned work			Marks each released task "built on #N (landed)", so a rejection of #N shows everything it affects
Pick one path per stretch	Runs members as subagents (each fetches its rules with SPRINTBIAS_MODE=emit ./sprint.sh crew <member> <id>, so no nested session starts; one that returns Handoff: #id gets a fresh subagent on the same task); when no plan task left in next/ needs a particular member, drains them with work --parallel plan:N in the background instead, trading each member's specialist context for speed
Hand off early				At half its context window (CREW_HANDOFF_TOKENS, config; empty = half the crew model's window), or once its context has been compacted, rewrites ### Orcha notes (keeping what the next orcha needs, dropping what the files now show) and sets **Handoff:** ready in ## Crew. Inside tmux, crew opens the fresh orcha in a new window while this one keeps its subagents running, answers the new orcha's read-back, and sets **Handoff:** done to end; in a plain terminal, running work lands first and the fresh orcha starts in the same terminal
Take over					A new orcha reads ## Crew, sets **Handoff:** online, messages the outgoing orcha its read-back when that one still runs, and leaves each doing/ task with no live session and no Crew field in doing/: the next work run resumes it in place, with its log and ## Outcome. It starts that run for each one in the background (SPRINTBIAS_MODE=exec ./sprint.sh work <id> </dev/null), so the plan never waits on a task no one is working
Close the plan				When ./sprint.sh plan check N reads review, runs ./sprint.sh polish plan:N (the suite, one fixing run per area, the suite again), routes each task it files to the member who built the original, then hands the human one sign-off: ./sprint.sh promote plan:N
Decide and record			Settles each open call by the finishing rule and records it as a - Decided: line, in every mode; asks the human only goal questions. At plan close it lists the calls; the sign-off approval is always the human's

A ## Crew board in a plan file looks like this:

```markdown
## Crew

**Handoff:** online (2026-10-24 09:10)

Approach: fix duplicate detection in the importer first, then the dashboard
count, so the count reads the fixed data. One owner per file.

Active: dill, devops, cloudy

- dill — #412 landed; now #415 (built on #412 (landed)); next #418
- devops — #413 working (Touching: migrations/); next #416
- cloudy — #414 next, built on #412 (landed) and #413 when it lands

Done: #412 dill (general-purpose) · 2026-10-24 · bash tests/import.sh · pass
Next: #413 lands → #416 to devops, #414 to cloudy
Open calls: none

### Orcha notes

- devops saw a flaky port on the first run; it retries once before debugging.
```

### Closing a plan

1. ./sprint.sh plan check N reads review: every member is in review/ with a proof line.
2. The orcha runs ./sprint.sh polish plan:N </dev/null: the project's
   TEST_SUITE, one fixing run per area that fixes in place, the suite again.
   It files a task only for a person's step or a fix still failing after 2
   repair rounds (reverted).
3. Each filed task goes to the member who built the original; an unattributed one
   (Fixes: none) goes to the closest lane. A rejection found by
   reading (./sprint.sh promote --reject <id> "report") works the same way. The
   board's "built on" marks show which landed tasks to re-check.
4. When polish ends green with nothing filed, the orcha hands the human one
   command: ./sprint.sh promote plan:N. The human answers its approval and the
   whole plan moves to done/.

## Claiming and collisions

Rule																					Why it holds
A task's Crew field routes it															The orcha sets it; ./sprint.sh crew shows it
Moving a task into doing/ with Crew set to your name is the claim						A file move is atomic, so two members cannot both win
A task in doing/ held by someone else is theirs											Ask the orcha instead of taking it
New tasks come from ./sprint.sh newtask only											It locks the ID counter, so parallel members never draw the same ID
Each kind of work has one owner															Set in May touch; the main defense against two sessions editing one file
A member announces its task and **Touching:** files when it starts						Others check those lines before editing; on shared code the lower task id owns it, and the higher-id task builds around it and notes the overlap under ## Completed
A shared runtime resource serves one test run at a time									Before running against the iOS Simulator, a dev database or a server port, check no other run uses it (for the Simulator, pgrep xcodebuild) and wait
A task filed while working a plan carries it											./sprint.sh newtask "<the task>" --from-plan N, so plan done lists it as a follow-up
A member reports each landing: a message to the orcha and the proof line in the file	The file is the record, so a restarted session loses no state
Claude Code refuses to save a file changed since it was read							A second writer re-reads and retries instead of overwriting

In fast mode (./sprint.sh fast on) holds and lanes bend so work keeps moving:

Fast rule														Why it holds
A stalled hold can be taken over								Message the holder or the orcha first; take it when the orcha confirms the stall (it tracks subagent holders, which agents never lists), or when ./sprint.sh agents shows neither holder nor orcha live; then set Crew to your name and continue
A takeover leaves one line on the plan's ## Crew board			Who took what from whom, and why, so the orcha and the holder see it
May touch is a routing preference								Work your lane first; pick up an idle or stalled lane's work rather than wait
The orcha builds too											It takes a task when a lane is idle; it decides and records as in steady mode
Touching lines, never reverting others, and promote plan:N stay	The same collision rules and the human's sign-off hold in fast mode

## Messages between members

When the AI CLI can message other sessions (Claude Code: ListAgents, then
SendMessage), members reach each other by crew name, because each session
starts under its member name. Messages are for nudges and questions. Anything
that must last goes in a task file or the plan's ## Crew board, so a member
that restarts reads its state from disk. A landing is reported both ways: the
proof line in the task file, then one message to the orcha with the task id and
that line. Without messaging (Grok Build), the member writes the landing on
the ## Crew board and the orcha re-reads the board each turn.

## Fresh context

Sessions run fastest and cheapest while most of the context window is free, so
crew sessions hand off at half the window, long before auto-compaction can drop
nuance or priorities. The mark is half the window of the model the session
runs: 500000 for a 1M-window model (opus, or an id ending in [1m]), 100000
for a 200k one or an unknown model. A number in CREW_HANDOFF_TOKENS
(docs/sprintbias/config) pins the mark for every model; the orcha and each
subagent read the same mark.

CREW_HANDOFF_TOKENS=0 turns the count off; sessions still judge their own window.
The same mark counts every other Claude Code session SprintBias starts (work,
chat, plan think, polish); crew adds the count for each subagent.

CLI			How the session learns it is full
Claude Code	crew reads each session's context size, subagents included, every 30 seconds and tells that session once it passes the mark
Other CLIs	no count is available, so the session hands off at about half its window by its own estimate (on Claude Code too, if that comes first)

The predecessor ends only once its successor is working:

Who hands off		How the successor is briefed and vetted
Orcha in tmux		on Claude Code, crew opens the new orcha in a new window; it sets **Handoff:** online and messages the outgoing orcha its read-back (approach, Next, what is in flight); the outgoing one answers, fixes its notes, passes on its subagents' landings, and sets **Handoff:** done once they have all returned. Done ends it (CREW_HANDOFF_OVERLAP, 1800 seconds, caps the wait). A new orcha that is not online within CREW_HANDOFF_ONLINE seconds (300) is closed, and crew restarts the orcha in this terminal instead
Orcha elsewhere		one terminal holds one session, so running work lands first, then the fresh orcha starts in the same terminal and catches up from ## Crew
Subagent			it lands the task if done, or writes what the next worker needs under the task's ## Notes, and returns Handoff: #id. The orcha checks those Notes name what is done, the next step and open calls, messages the returned subagent to fill any gap, then starts the fresh one
Member terminal		it lands or writes its Notes the same way and asks you to run crew <name> again

## A crew on a shared dev server

The fastest setup is one always-on machine where every member works in one
checkout on one branch. Branches push collaboration cost to merge time and hide
task moves made on another branch. One tree keeps SprintBias's state in one
place and lets every member see every change the moment it lands.

Piece		Setup
Machine		Any always-on Linux box with enough memory for your dev stack plus a few hundred MB per AI session
Checkout	One clone, one branch, in a fixed path. Every member starts there
Git access	A deploy key scoped to this one repo. The human commits and pushes
Sessions	./sprint.sh crew up plan:N opens one tmux window per member in session plan-N: the orcha, then each member its Active: line names. tmux attach -t plan-N watches; Ctrl-b d leaves them running. Without tmux, crew up warns and runs the orcha in that terminal, with the members as subagents
Reaching it	SSH from the laptop, forwarding the dev ports. Remote control apps reach sessions from a phone
Credentials	Give the box the narrowest role that works. Production credentials go only where the operator member runs, or nowhere

Shared resources need one rule each, written into the project's own docs:

Resource					Rule
Source files				Edit freely; ownership by May touch plus the stale-read check
Task IDs					./sprint.sh newtask only
Database migrations			One member owns them, or a locked wrapper script generates them so two never fork the chain
Shared dev database			Read and test freely; risky changes go to a scratch copy first
Dev server with auto-reload	An edit mid-test can restart it; retry a failed request once before debugging
git							The human commits from the box; members edit files and stop

Logging an AI CLI in on a box with no browser: start it in tmux, read the
wrapped login URL with tmux capture-pane -pJ, open it on the laptop, and type
the returned code back with tmux send-keys -l. If the laptop terminal is one the
server does not know (TERM errors, broken keys), install its terminfo once:
infocmp -x $TERM | ssh <box> tic -x -.

## A day with a crew

Time		Do
Start		Start the orcha on the plan. It reads the board and routes the day's tasks
Morning		The orcha runs each routed member as a subagent, a wave at once. Each claims, works, and reports
Midday		Run ./sprint.sh crew to see who holds what; open crew <name> for a member you want to steer
Ongoing		Members land tasks in review/ with proof; the orcha routes what each landing releases
Plan close	The orcha runs polish and hands you ./sprint.sh promote plan:N. You approve once, commit, and push
Next day	Start fresh sessions. The board and task files carry the state, not the chat history

## Troubleshooting

Symptom														Fix
crew <name> printed a prompt instead of opening a session	You ran it inside an AI session. Run it from a plain terminal
A member cannot find another by name						Check the session list (ListAgents in Claude Code); restart the missing member with crew <name>
Two members edited the same file							Tighten May touch in their files; have the orcha order the work
A member forgot what it was doing							Point it at its task file and the plan's ## Crew board
A member sits idle											The orcha queues its next task on the ## Crew board; a stuck member says what it needs and takes that next task
Members on the server do not show up locally				Sessions are per machine. List and message them from the server
