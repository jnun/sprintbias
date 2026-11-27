Crew — run several named AI sessions on one project, each with a role.

A member is a file, docs/crew/<name>.md: its role, what it reads first,
what it may touch, and how it reports. One member is the orchestrator,
orcha for short (**Orcha**: yes). The orcha
decides and records like every agent, holds the plan, routes tasks to members by
setting their **Crew** field, and keeps a ## Crew section in the plan
file current. Members claim a task by moving it into doing/ and setting
**Crew** to their own name, and report each landing (review/ with a proof
line) to the orcha, who routes what it releases in the same turn. A task with
**Owner**: human is yours (a store listing, a production switch, an approval):
no member takes it, the orcha routes it to no one, and it holds no member
unless it carries a **Safety hold** line; close it with promote --accept <id>. At plan close the orcha runs the suite and hands you one
sign-off: promote plan:N.

Usage:
  ./sprint.sh crew                          list members and the tasks each holds (no AI)
  ./sprint.sh crew setup                    an AI session reads the project, builds the crew and fills the files
                                            (the project map first, when there is none)
  ./sprint.sh crew add <name> "<role>"      add a member from docs/crew/.TEMPLATE-crew.md
  ./sprint.sh crew add <name> "<role>" --orcha  add the orcha (its file arrives filled in;
                                            alias --lead)
  ./sprint.sh crew <name>                   start a session as that member
  ./sprint.sh crew <name> 42                start it on task 42
  ./sprint.sh crew <name> plan:5            start it on plan 5; for the orcha this assigns the
                                            plan and lays its tasks out in parallel waves
  ./sprint.sh crew up plan:5                open the orcha on plan 5 in tmux session plan-5,
                                            wait for its Active: line, then open a window per
                                            member it names, each on plan 5; again later starts
                                            only new ones.
                                            Without tmux it warns and runs the orcha here;
                                            the orcha runs the members as subagents

Names use lowercase letters, digits and dashes. The session is named
after the member, so other sessions can message it by that name when
the AI CLI supports messaging between sessions.

How do I:
  set up a crew           ./sprint.sh crew setup, or by hand: an orcha with
                          --orcha, then one member per lane (a kind of work with
                          its own files or powers, or a pass such as security);
                          fill in Job and May touch so each lane has one owner.
                          Shapes: guide → Recommended crews
  route work no lane fits the orcha sends it to the member whose lane is
                          closest and widens that member's May touch (a
                          - Decided: line on the board); a new member only for
                          a new kind of work or a new power
  start the day           ./sprint.sh crew <orcha> plan:N: the orcha runs each
                          member as a subagent (the project's own agent when
                          its file names one); open crew <name> in another
                          terminal only for a member you want to watch or
                          steer. Later, crew <orcha> alone resumes its plan
                          (one plan per orcha). A bare number is a task;
                          plan:N is a plan
  catch up on a plan      the plan file's ## Crew section: each member's task
                          now and next, what is done and by which member and
                          agent, what each landing releases next, open calls,
                          and the orcha's ### Orcha notes. The orcha rewrites it
                          as work lands
  hand off the orcha      at half its context window (CREW_HANDOFF_TOKENS,
                          config; empty = half the crew model's window,
                          the mark for every session; 0 turns the count
                          off) the orcha
                          rewrites its ### Orcha notes, tells the crew a new
                          orcha is coming and sets **Handoff:** ready in
                          ## Crew. In tmux, crew opens the new orcha in a new
                          window; it messages its read-back, the outgoing one
                          vets it, lets its subagents return, and sets
                          **Handoff:** done to end. In a plain terminal,
                          running work lands first and the new orcha starts in
                          place. Any session also hands off at about half its
                          window. /quit or Ctrl-C ends the loop;
                          crew <orcha> plan:N resumes it
  restart a member        a member out of context lands its task if done, else
                          writes what the next worker needs in the task's
                          ## Notes. A subagent returns Handoff: #id; the orcha
                          checks those Notes, asks the returned subagent to
                          fill any gap, then starts a fresh one; in its own terminal it asks you
                          to run crew <name>
  drain a free wave       when no plan task left in next/ needs a particular
                          member, the orcha runs work --parallel plan:N in the
                          background instead of subagents
  hand a task to someone  set the task's **Crew** field to their name (the
                          orcha does this) and tell them
  see who holds what      ./sprint.sh crew (tasks) or ./sprint.sh agents (sessions)
  take a task             move it into doing/, set **Crew** to your name, and list
                          your files as **Touching:** in its ## Grounding; a task
                          in doing/ held by someone else is theirs
  take over a stalled task  fast mode only: message the holder or the orcha;
                          take it when the orcha confirms the stall (it tracks
                          subagent holders), or when ./sprint.sh agents shows
                          neither live; then set **Crew** to your name and add
                          one takeover line to the plan's ## Crew board (who
                          took what from whom, and why)
  finish a task           land it: proof line under ## Completed, move it to
                          review/, then tell the orcha the task id and proof (or
                          write it on the plan's ## Crew board); take your next
  close a plan            when ./sprint.sh plan check N reads review, the orcha
                          runs the full suite and routes fixes; you sign off
                          the whole plan with ./sprint.sh promote plan:N
  run agents, no crew     ./sprint.sh work N in each terminal (work 12, work 15);
                          the same doing/ claim and Touching lines keep them apart
  run a crew on a server  one clone on one branch in a fixed path; ./sprint.sh
                          crew up plan:N opens a tmux window per member
                          (tmux attach -t plan-N to watch, Ctrl-b d to leave,
                          the crew keeps running); on your
                          laptop, add the server's ssh alias to AGENT_HOSTS in
                          docs/sprintbias/config.local so agents lists them; the
                          human commits and pushes from the server

With fast on (./sprint.sh fast on), May touch is a routing preference: a
member works its lane first and picks up an idle or stalled lane's work.
The orcha builds too and asks you only goal questions. Promote plan:N stays
your sign-off.

Inside an AI session `crew <name>` prints the member's prompt instead of
opening a session, and `crew up` prints the commands to run by hand. Files are the shared state; messages only nudge. You
approve, commit and ship.

Guide: docs/sprintbias/guides/crew.md
Watch a crew share one fix across two codebases, in three parts:
./sprint.sh learn teamwork, then team-landing, then team-signoff
