# Task 534: Human test for plan 27: Portable shell setup

**Owner**: human
**Created**: 2026-11-11
**Plan**: 27
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 27 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 27` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Check each line that works; for each one that does not,
add one `- fail:` line under Results below. You need this project on your Mac,
Claude Code and Grok Build each run once (both have been), and tmux (installed).

Claude Code already runs your own status line and Stop hook from
`~/.claude/settings.json` (`statusline-combined.sh`, `record-stop-time.sh`).
Install asks before it replaces them, and `./sprint.sh shell remove` puts them
back exactly as they were.

**1. Install on your Mac.**

- [x] #395: Install: in this project on your Mac, run
      `./sprint.sh shell install --statusline`. It finds Claude Code and Grok
      Build, says Claude Code already has its own status line, and asks before
      replacing it: type `yes`. Then `./sprint.sh shell` shows
      `AI installed Claude Code Grok Build`.

**2. Claude Code.**

- [x] #395: Claude Code: open a new terminal tab, `cd` into this project, run
      `claude`, and send any short message. Under the prompt box one line shows,
      in order: the session name, your machine name, `ctx:N%`, `$X.XX session`,
      and `done HH:MM` with the time the reply finished. Send a second message a
      minute later: the `done` time moves to the new time.
- [x] #395 assumed: Claude Code sends context used and session cost under the
      field names the status line reads, so `ctx:N%` and `$X.XX session` show.
      The Claude Code check proves it (KK-48).

**3. Grok Build.**

- [x] #395: Grok Build: in another new tab in this project, run `grok` and send
      the same two messages. The same line shows with Grok's session name, and
      `done` moves after each reply.
- [x] #395 assumed: Grok Build sends the status-line input its docs describe,
      and its status line and reply-done hook see the same session id, so `done`
      shows in Grok windows. Tested only on sample input; the Grok Build check
      proves it (KU-44).

**4. A crew in tmux.**

- [ ] #395: Crew: start the next plan you give a crew with
      `./sprint.sh crew up plan:<N>` (three or more windows), then `tmux attach -t plan-<N>`. Step through the windows
      with `Ctrl-b n`: each line names its member, `ctx` turns yellow past 40%
      and red past 50%, and a window that stopped working keeps an old `done`
      time while the others move. Leave with `Ctrl-b d`; the crew keeps running.

**5. Linux.**

- [ ] #395: Linux: on a Linux machine with Claude Code or Grok Build, `cd` into
      a project that has SprintBias, run
      `./sprint.sh shell install --statusline`, and repeat the Claude Code (or
      Grok Build) check above.
- [ ] #395: Crew: start the next plan you give a crew with `./sprint.sh crew up plan:<N>` (three or more windows; plan 39 runs lead, core and demos), then `tmux attach -t plan-<N>`. Step through the windows with `Ctrl-b n`: each line names its member, `ctx` turns yellow past 40% and red past 50%, and a window that stopped working keeps an old `done` time while the others move. Leave with `Ctrl-b d`; the crew keeps running.

**When you are done.** Keep the new status line, or get yours back with
`./sprint.sh shell remove` (answer `yes`). All passed: leave Results empty and
run `./sprint.sh promote plan:27`. Anything failed: add its `- fail:` line,
then run the same command; it files each one as a fix task.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:27 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
