The project map — how every agent knows what it needs to know.

docs/project.md says where this project's knowledge lives: stack, code layout
(and where new code goes), commands (run / test / lint / build), sources of
truth (glossary, architecture, decisions, API, security, the instruction files
you own), and environments (local, CI, deploy — and who may deploy). It holds
pointers and one-line facts, never secrets or document content.
Every AI command and each task's ## Grounding orients from it.

Usage:
  ./sprint.sh profile           # build or refresh the map (interactive AI; you confirm)
  ./sprint.sh profile show      # print the map (no AI)
  ./sprint.sh profile check     # drift check (no AI) — exit 1 when stale
  ./sprint.sh -g profile        # Grok Build for this run (leading -c = Claude)

profile scans the project, drafts the map, and asks only what it could not
detect (which README is the authority, who may deploy). In a new project it
asks what you are building and proposes a stack, tools and commands. What you
settle lands in docs/guides/build.md (one rule each with its reason), and
it names ./sprint.sh start "what you want" next.
A docs/project.md you wrote stays as written, the map after it. A refresh
leads with what changed. The map ends with a **Checked:** stamp (date and
fingerprint of the tracked files).

Standards: profile offers each layer docs/sprintbias/standards/_index.md
(## Stacks) lists for your stack: adopt it, point at your team's own document,
or later. An adopted layer becomes docs/guides/<layer>.md (an existing guide
stays as written) and a line under ## Sources of truth. Ask any agent to
"adopt the auth standard" any time; it follows the same ## Adopt steps.

profile check runs before work and plan start (silent when current). It flags:
  - no map yet
  - a listed path that no longer exists
  - a tracked file changed since the **Checked:** fingerprint (sources of
    truth, environment files, manifests, CI/deploy config, new top-level docs;
    not code folders)
  - more than ~15 lines under ## Known edges
It also names each adopted guide whose standard has a later Updated: date than
its From: line, or no longer ships; those lines leave the exit code as is, and
a refresh offers the changed rules to merge or keep.

## Known edges lists cases that broke before, one line each (class: case
(#id)). ship --reject adds them, agents test the ones their change touches, and
a refresh keeps them, merging lines of one class. The check skips their paths.

Refresh with ./sprint.sh profile when it flags drift.
