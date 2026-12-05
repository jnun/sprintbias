# Running a Crew

A crew is named AI sessions that hold powers the others lack, or that a person
steers. One of them, the lead, holds a plan and routes the tasks that need a
member's power. This guide covers setting one up, how the members stay out of
each other's way, and running the whole crew on a shared dev server. The command
reference is `./sprint.sh help crew`.

## When to use a crew

Situation																			Use
One task, a queue, or a plan of clear tasks											./sprint.sh work or work plan:N (runs in parallel, to your sign-off)
Work that needs different powers (production access, a provider CLI, credentials)	a crew, one member per power
A session you want to steer yourself												a crew member

A crew costs one AI session per member running. Member files cost nothing, so
write one for every lane and run only the members a plan needs: about four to
six per lead.

## Recommended crews

Build the smallest crew that gives every lane one owner. A lane is a kind of
work with its own files or powers (a codebase, the database, production), or a
pass over work in review (stress, security, UI and UX), always wider than a single task. A
member whose lane is a pass is a pass member: it reviews what others put in review
instead of building new work.
Start from the agents and standards docs the project already has. Not sure?
`./sprint.sh crew setup` reads the project (its own agents and standards docs
included), builds the project map first when there is none, builds the closest of these, fills the member files and lists the
calls it made.

Project shape									Crew (lead first)			Who owns what
One codebase, a clear queue						none						./sprint.sh work
One codebase, work you want to steer			lead, builder, checker		builder: product code; checker: runs tests, polishes review/, files bugs
Two codebases sharing a contract (API + app)	lead, api, app				each its own codebase; the contract has one owner (usually api)
Any of these, plus production you deploy		add ops						ops: the only member with production credentials
One API, several clients (web, iOS, Android)	lead, api, data, web, app	api owns the API contract; data owns schema and migrations
Money or regulated data (a ledger, tenants)		add checker					checker: tests the invariants, reviews each landing that touches them
A plan you ship to real users					add stress, security		passes over review/ work: polish --break, polish <id>; filed fixes go to the builder
Screens with a design system or screen specs	add ux						ux: reviews each screen change against the design system and specs, and improves the standard where it is unclear; filed fixes go to the builder

The lead's file arrives filled in from `crew add <name> "<role>" --lead`.
A member's file arrives with Reports filled in; you
write its Job and May touch.

One rule routes work that fits no lane: the task goes to the member whose lane
is closest, and the lead widens that member's May touch and records a
`- Decided:` line on the board. A new member is added only for a new kind of
work or a new power (a codebase, production, the database), because agents
route best to a few stable roles and every extra member costs a session.

Lanes run in parallel because each owns its own files. Passes run in order
over the same work, so a pass member runs its command on work in review in its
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
Add the lead		./sprint.sh crew add lead "Keeps everyone rowing: holds the plan, routes tasks" --lead
Add members			./sprint.sh crew add dill "Finds and fixes bugs"
Fill in each file	edit docs/crew/<name>.md: Job, Reads first, May touch, Reports
Start the lead		./sprint.sh crew lead plan:5 (in its own terminal; assigns plan 5 to lead)
Start a member		./sprint.sh crew dill (its own terminal; crew up plan:N opens the Active: ones)
See who holds what	./sprint.sh crew

Run `crew <name>` from a plain terminal. Inside an AI session it prints the
member's startup prompt instead of opening a new session.

## An example crew

A crew that ships a web API and a mobile app:

Name	Lead	Role																			May touch
lead	yes		Orchestrator. Holds the plan and the central idea, routes tasks, unblocks		plan files, task routing, docs/crew/; product code only in fast mode
devops	no		Local builder. Builds and runs the stack, owns migrations and the dev database	build scripts, migrations, local services
cloudy	no		Cloud production ops. Deploys, backups, cloud resources							production; the only member with production credentials
dill	no		Diligent bug finder and fixer													product code and tests

Name members anything. What matters is that every kind of work has exactly one
owner, written in its file under May touch.

## The member file

Section		Holds
Role		One line. Shown by ./sprint.sh crew
Lead		yes for the one member that coordinates; no for the rest
Job			What the member is for, in two to four sentences
Reads first	Docs and files to read before working. One path per line
May touch	What it edits or runs, and what it hands to someone else
Reports		Where it records progress and who it tells. Default: the task file, then the lead

Keep files short. Each member reads its file at the start of every session.

## How the lead works

The lead is the coxswain: it keeps the crew rowing in time and thinks across
members instead of inside one task.

Duty						How
Take a plan					crew <lead> plan:N assigns it (the plan's **Crew** field; one plan per lead)
Hold the central idea		Writes the approach in the plan file under ## Crew
Keep its state there		## Crew is the lead's whole state: member lines, Done (task, the member or work run that built it, proof), Next (what each landing releases), Open calls, ### Lead notes. A fresh lead catches up from it alone
Route power tasks			At start, all at once, sets **Crew** on every plan task that needs a member's power (a migration, a deploy, production, a device) to that member. Each member takes its tasks once their Depends on are in review/ or done/, with no word from the lead
Hand the rest to work		Then starts work plan:N in the background. It builds every plan task with no **Crew**, leaves each routed one to its member, and starts a task waiting on a routed one once that lands in review/. Its hold, landing check and Cost line cover the whole plan
Unblock						A stuck member (waiting on an answer, a resource or another lane) hands what it needs to that lane's owner or the lead
Run the active set			Writes Active: on the board: the members with a routed task. crew up plan:N opens them
Send work to passes			In a plan with pass members, routes each landing in their lanes to them before plan close
Route work no lane covers	Sends it to the member whose lane is closest and widens that member's May touch, with a Decided: line on the board. A new member only for a new kind of work or a new power
Trace unsigned work			Marks each released task "built on #N (in review)", so a rejection of #N shows everything it affects
Hand off early				At half its context window, or once its context has been compacted, rewrites ### Lead notes (keeping what the next lead needs, dropping what the files now show), tells the members, and names crew <lead> plan:N. The fresh lead starts in the same terminal or tmux window; the running work plan:N carries on
Take over					A new lead reads ## Crew, its ### Lead notes included, messages each member that it leads now, starts work plan:N unless one already runs, and continues from Next
Close the plan				When the last plan task lands, from work or a member, ./sprint.sh plan check N reads review and names the one sign-off: ./sprint.sh ship plan:N (it polishes first when the code moved)
Decide and record			Settles each open call by the finishing rule and records it as a - Decided: line, in every mode; asks the human only goal questions. At plan close it lists the calls; the sign-off approval is always the human's

A ## Crew board in a plan file looks like this:

```markdown
## Crew

Approach: fix duplicate detection in the importer first, then the dashboard
count, so the count reads the fixed data. One owner per file.

Active: dill, devops, cloudy

- dill — #412 in review; now #415 (built on #412 (in review)); next #418
- devops — #413 working (Touching: migrations/); next #416
- cloudy — #414 next, built on #412 (in review) and #413 when it lands

Done: #412 dill · 2026-10-24 · bash tests/import.sh · pass
Next: #413 lands → #416 to devops, #414 to cloudy
Open calls: none

### Lead notes

- devops saw a flaky port on the first run; it retries once before debugging.
```

### Closing a plan

1. ./sprint.sh plan check N reads review: every member is in review/ with a proof line.
2. The lead runs ./sprint.sh ship plan:N </dev/null. It polishes when the
   code moved since the last green polish (the project's TEST_SUITE, one
   fixing run per area that fixes in place, the suite again), and with no
   answer to its close question it moves nothing. Polish files a task only
   for a person's step or a fix still failing after 2 repair rounds
   (reverted).
3. Each filed task goes to the member who built the original; an unattributed one
   (Fixes: none) goes to the closest lane. A rejection found by
   reading (./sprint.sh ship --reject <id> "report") works the same way. The
   board's "built on" marks show which tasks in review to re-check.
4. When it ends green with nothing filed, the lead hands the human one
   command: ./sprint.sh ship plan:N. The human answers its approval and the
   whole plan moves to done/.

## Claiming and collisions

Rule																				Why it holds
A task's Crew field routes it														The lead sets it; ./sprint.sh crew shows it
Moving a task into doing/ with Crew set to your name is the claim					A file move is atomic, so two members cannot both win
A task in doing/ held by someone else is theirs										Ask the lead instead of taking it
New tasks come from ./sprint.sh newtask only										It locks the ID counter, so each parallel member draws a unique ID
Each kind of work has one owner														Set in May touch; the main defense against two sessions editing one file
crew <name> <id> waits while a doing/ task held by a live member or work run changes or uses one of its files	It names that task (⏸ #12 waits: shares lib.sh with #9 (crew: dill)) and starts once the file is free; work holds a task the same way
A member announces its task and **Touching:** files when it starts					Others check those lines before editing; on shared code the lower task id owns it, and the higher-id task builds around it and notes the overlap under ## Completed
A shared runtime resource serves one test run at a time								Before running against the iOS Simulator, a dev database or a server port, check no other run uses it (for the Simulator, pgrep xcodebuild) and wait
A task filed while working a plan carries it										./sprint.sh newtask "<the task>" --from-plan N, so plan done lists it as a follow-up
A member reports each landing: a message to the lead and the proof line in the file	The file is the record, so a restarted session loses no state
Claude Code refuses to save a file changed since it was read						A second writer re-reads and retries instead of overwriting

In fast mode (./sprint.sh config set FAST on) holds and lanes bend so work keeps moving:

Fast rule																Why it holds
A stalled hold can be taken over										Message the holder or the lead first; take it when the lead confirms the stall, or when ./sprint.sh crew shows neither holder nor lead running; then set Crew to your name and continue
A takeover leaves one line on the plan's ## Crew board					Who took what from whom, and why, so the lead and the holder see it
May touch is a routing preference										Work your lane first; pick up an idle or stalled lane's work rather than wait
The lead builds too														It takes a task when a lane is idle; it decides and records as in steady mode
Touching lines, leaving others' changes in place, and ship plan:N stay	The same collision rules and the human's sign-off hold in fast mode

## Messages between members

When the AI CLI can message other sessions (Claude Code: ListAgents, then
SendMessage), members reach each other by crew name, because each session
starts under its member name. Messages are for nudges and questions. Anything
that must last goes in a task file or the plan's ## Crew board, so a member
that restarts reads its state from disk. A landing is reported both ways: the
proof line in the task file, then one message to the lead with the task id and
that line. Without messaging (Grok Build), the member writes the landing on
the ## Crew board and the lead re-reads the board each turn.

## Fresh context

Sessions run fastest and cheapest while most of the context window is free, so
crew sessions hand off at half the window, long before auto-compaction can drop
nuance or priorities. The mark is half the window of the model the session
runs: 500000 for a 1M-window model (opus, or an id ending in [1m]), 100000
for a 200k one or an unknown model. A number in CREW_HANDOFF_TOKENS
(docs/sprintbias.conf) pins the mark for every model.

CREW_HANDOFF_TOKENS=0 turns the count off; sessions still judge their own window.
The same mark counts every Claude Code session SprintBias starts (work, chat,
plan think, polish, crew).

CLI			How the session learns it is full
Claude Code	a hook reads the session's context size after each tool call and hands it one note once it passes the mark
Other CLIs	no count is available, so the session hands off at about half its window by its own estimate (on Claude Code too, if that comes first)

Every crew session hands off in place, in a plain terminal and in tmux alike:

Who hands off	How the next session picks up
Lead			rewrites ### Lead notes in ## Crew, tells the members, and names crew <lead> plan:N; the fresh lead starts in the same terminal or window and resumes from ## Crew. A running work plan:N carries on through the change
Member			lands its task if done, else writes what the next worker needs under the task's ## Notes, and names crew <name>

## A crew on a shared dev server

The fastest setup is one always-on machine where every member works in one
checkout on one branch. Branches push collaboration cost to merge time and hide
task moves made on another branch. One tree keeps SprintBias's state in one
place and lets every member see every change the moment it lands.

Piece		Setup
Machine		Any always-on Linux box with enough memory for your dev stack plus a few hundred MB per AI session
Checkout	One clone, one branch, in a fixed path. Every member starts there
Git access	A deploy key scoped to this one repo. The human commits and pushes
Sessions	./sprint.sh crew up plan:N opens one tmux window per member in session plan-N: the lead, then each member its Active: line names. tmux attach -t plan-N watches; Ctrl-b d leaves them running. Without tmux, crew up warns and runs the lead in that terminal; open each Active member in its own
Reaching it	SSH from the laptop, forwarding the dev ports. Remote control apps reach sessions from a phone
Credentials	Give the box the narrowest role that works. Production credentials go only where the operator member runs, or nowhere

Shared resources need one rule each, written into the project's own docs:

Resource					Rule
Source files				Edit freely; ownership by May touch plus the stale-read check
Task IDs					./sprint.sh newtask only
Database migrations			One member owns them, or a locked wrapper script generates them so the chain stays one line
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
Start		Start the lead on the plan. It routes each power task to its member, then starts work plan:N for the rest
Morning		Each member takes its routed tasks as their Depends on land; work builds the others. Each lands in review/ with proof
Midday		Run ./sprint.sh crew to see who holds what; open crew <name> for a member you want to steer
Ongoing		A landing releases what waits on it, from work or from a member, with no word from the lead
Plan close	When the last task lands, plan check names ./sprint.sh ship plan:N. You approve once, commit, and push
Next day	Start fresh sessions. The board and task files carry the state, not the chat history

## Troubleshooting

Symptom														Fix
crew <name> printed a prompt instead of opening a session	You ran it inside an AI session. Run it from a plain terminal
A member cannot find another by name						Check the session list (ListAgents in Claude Code); restart the missing member with crew <name>
Two members edited the same file							Tighten May touch in their files; have the lead order the work
A member forgot what it was doing							Point it at its task file and the plan's ## Crew board
A member sits idle											The lead queues its next task on the ## Crew board; a stuck member says what it needs and takes that next task
Members on the server list on the server					Sessions are per machine. List and message them from the server
