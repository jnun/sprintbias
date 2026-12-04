Crew — named AI sessions with different powers, or sessions you steer.

Use crew when a task needs a member's power: production access, a provider
CLI, credentials, a device. Or when you want to steer a session yourself.
A plan of clear tasks needs no crew: ./sprint.sh work plan:N runs its tasks in
parallel, safely, with no setup.

A member is a file, docs/crew/<name>.md: its role, what it reads first, what
it may touch (its lane), and how it reports. One member is the lead
(**Lead**: yes). The lead sets **Crew** on each plan task that needs a
member's power, starts work plan:N for the rest, and keeps the plan's ## Crew
section current. A member takes each task routed to it once its Depends on are
in review/ or done/, and reports each landing (review/ with a proof line). A
task with **Owner**: human is yours (a store listing, a production switch, an
approval): the lead leaves it to you, and it holds a member only when it
carries a **Safety hold** line; close it with ship --accept <id>. At plan close
the lead runs the suite and hands you one sign-off: ship plan:N.

Usage:
  ./sprint.sh crew                          list members, the tasks each holds, and running or
                                            not running (no AI)
  ./sprint.sh crew setup                    an AI session reads the project, builds the crew and fills the files
                                            (the project map first, when there is none)
  ./sprint.sh crew add <name> "<role>"      add a member from docs/crew/.TEMPLATE-crew.md
  ./sprint.sh crew add <name> "<role>" --lead
                                            add the lead (its file arrives filled in)
  ./sprint.sh crew <name>                   start a session as that member
  ./sprint.sh crew <name> 42                start it on task 42
  ./sprint.sh crew <name> plan:5            start it on plan 5; the lead takes the plan,
                                            routes its power tasks and starts work plan:5
  ./sprint.sh crew up plan:5                open the lead on plan 5 in tmux session plan-5,
                                            wait for its Active: line, then open a window per
                                            member it names; again later starts only new ones.
                                            Without tmux it runs the lead here

Old forms still read as the lead for one release: --orcha, **Orcha**: yes, sb:orcha, ### Orcha notes.

Names use lowercase letters, digits and dashes. The session is named after
the member, so other sessions can message it by that name when the AI CLI
supports it.

How do I:
  set up a crew           ./sprint.sh crew setup, or by hand: a lead with --lead,
                          then one member per power or lane; fill in Job and May
                          touch. Shapes: guide → Recommended crews
  start the day           ./sprint.sh crew <lead> plan:N, then crew up plan:N
                          for the members it routed to. crew <lead> alone
                          resumes its plan (one plan per lead)
  catch up on a plan      the plan's ## Crew section: each member's task now and
                          next, what is done and by whom, what each landing
                          releases, open calls, and the lead's ### Lead notes
  hand off a session      at half its context window (CREW_HANDOFF_TOKENS, config;
                          empty = half the crew model's window; 0 turns the count
                          off) a session hands off in place. The lead rewrites
                          ### Lead notes and names crew <lead> plan:N; the fresh
                          lead resumes from ## Crew. A member lands its task or
                          writes its ## Notes and names crew <name>
  hand a task to someone  set its **Crew** field to their name; they take it once
                          its Depends on land, and work leaves it to them
  take a task             move it into doing/, set **Crew** to your name, and list
                          your files as **Touching:** in its ## Grounding
  take over a stalled task  fast mode only: when the lead confirms the stall, or
                          ./sprint.sh crew shows neither holder nor lead running;
                          set **Crew** to your name and add one takeover line to
                          the plan's ## Crew board
  close a plan            when ./sprint.sh plan check N reads review, the lead
                          runs the full suite and routes fixes; you sign off
                          with ./sprint.sh ship plan:N
  run a crew on a server  one clone in a fixed path; crew up plan:N opens a tmux
                          window per member (tmux attach -t plan-N to watch,
                          Ctrl-b d to leave); the human commits and pushes

In fast mode (./sprint.sh config set FAST on), May touch is a routing
preference, and the lead builds too. `ship plan:N` stays your sign-off.

Inside an AI session (emit mode) `crew <name>` prints the member's prompt
instead of opening a session, and `crew up` runs the lead there. Files are the
shared state; messages only nudge. You approve, commit and ship.

Guide: docs/sprintbias/guides/crew.md
