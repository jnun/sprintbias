The project map — how every agent knows what it needs to know.

docs/project.md says where this project's knowledge lives: stack, code layout
(and where new code goes), commands (run / test / lint / build), sources of
truth (glossary, architecture, decisions, API, security, the instruction files
you own), and environments (local, CI, deploy, and who may deploy). It holds
pointers and one-line facts, never secrets. Every AI command orients from it.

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

Standards: for each layer docs/sprintbias/standards/_index.md lists for your
stack, profile offers adopt, point at your team's own document, or later.
Adopted becomes docs/guides/<layer>.md (an existing guide stays as written);
each choice gets a line under ## Sources of truth, and a refresh offers later
layers again. Ask any agent to "adopt the auth standard" any time. Once the
map has a ## Policy or a standard, profile offers once to file the task
"Audit the code against our policy docs".

Check: lines: profile offers each fast check the project already has (a lint,
a grep guard, a registry or contract test, a compile of about a minute) as a
Check: line under the policy rule it enforces, and writes it once you confirm.

profile check runs before work and plan start (silent when current). It flags:
  - no map yet
  - a listed path that no longer exists (a glob counts while it matches)
  - a tracked file changed since the **Checked:** fingerprint (sources of
    truth, environment files, manifests, CI/deploy config, new top-level docs;
    not code the stack header or ## Code names)
  - more than ~15 lines under ## Known edges
  - a path in a crew file or Policy doc that leads nowhere (globs and
    placeholders such as docs/{id}.md are skipped). Mark another repo's
    paths repo:path (api:docs/guides/auth.md), or skip a file with a
    "Paths are relative to <name>" line in its first 10 lines.
It also names each adopted guide whose standard changed or no longer ships,
without changing the exit code; a refresh offers the changed rules.

## Known edges lists cases that broke before, one line each (class: case
(#id)). ship --reject adds them, agents test the ones their change touches, and
a refresh merges lines of one class.

Refresh with ./sprint.sh profile when it flags drift.
