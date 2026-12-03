The project map — how every agent knows what it needs to know.

docs/project.md is the one place that says where this project's
knowledge lives: stack, code layout (and where new code goes), commands (run /
test / lint / build), sources of truth (glossary / lexicon / taxonomy,
architecture, decisions, API, security, the instruction files you own), and
environments (local, CI, deploy — and who may deploy). It records pointers
and one-line facts only, and leaves secrets and document content where they are.

Every AI command orients from it. The readiness check grounds each task in it: the task's
## Grounding names the sources it relies on, the terms it uses, and the
conflicts settled before work.

Usage:
  ./sprint.sh profile           # build or refresh the map (interactive AI; you confirm)
  ./sprint.sh profile show      # print the map (no AI)
  ./sprint.sh profile check     # drift check (no AI) — exit 1 when stale
  ./sprint.sh -g profile        # Grok Build for this run (leading -c = Claude)

profile scans the project, drafts the map, and asks you to confirm only what it
could not detect (which of two READMEs is the authority, who may deploy).
In a new project with no code yet, it helps you choose instead: it asks what
you are building and proposes a common stack, tools, and commands. What you
settle lands in docs/guides/build.md, one rule each with its reason, after any
rules you have; the map points at it, and it names ./sprint.sh start "what you
want" next. A docs/project.md you wrote stays as written, the map after it.
On a refresh it diffs against the existing map and leads with
what changed. It ends
the file with a **Checked:** stamp: the date and a fingerprint of the files the
map tracks, the same with or without git.

profile check needs no AI and runs automatically before work and plan start
(silent when current). It flags:
  - no map yet
  - a listed path that no longer exists
  - a tracked file changed since the **Checked:** stamp's fingerprint — sources of truth,
    environment files, manifests, CI/deploy config, new top-level docs
    (code folders under ## Code are not tracked; they change every task)
  - more than ~15 lines under ## Known edges

The map's ## Known edges section lists cases that broke before, one line each
(class: case (#id)). ship --reject adds them; every agent is told to test the ones its
change touches; a profile refresh keeps them, merging lines of one class. The
check skips its paths.

Refresh with ./sprint.sh profile when it flags drift.
