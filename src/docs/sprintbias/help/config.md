The one place to change a setting: provider, models, fast mode and the
team's test and run settings. No AI.

Usage:
  ./sprint.sh config                    # walk through provider + default model
  ./sprint.sh config show               # each setting, its value and its source
  ./sprint.sh config set <KEY> <value>  # write one setting
  ./sprint.sh config models             # model ids this provider offers
  ./sprint.sh config --help             # this help

What it does:
  (bare)  — Asks two things in a terminal. Provider: [c] Claude Code or
            [g] Grok Build (Enter keeps the current one). Default model: that
            provider's common ids or `custom id…` ([k] keeps the current
            one). Writes CLI, PROVIDER and MODEL_DEFAULT to
            docs/sprintbias.local.conf.
  show    — One line per key with its effective value and its source
            (environment, sprintbias.local.conf, sprintbias.conf, default,
            tier default or CLI default).
  set     — Writes one key and names the file: a personal key to
            docs/sprintbias.local.conf, a team key to docs/sprintbias.conf
            (committed, read by every teammate's runs). FAST and KEEP_AWAKE
            take on or off; BREAK takes on, plan or off; PROOF_RERUNS,
            WORK_TIMEOUT and TEST_TIMEOUT take a whole number, 0 or more.
            An empty value ("") clears the key back to its default. A bad
            value or unknown key exits 1 and changes no file.
  models  — On grok-build, runs `grok models` (known aliases when grok is
            not on PATH). On claude-code, shows opus, sonnet, haiku and the
            model-docs URL.

Keys:
  CLI             the AI CLI binary: claude or grok
  PROVIDER        claude-code, grok-build, cursor, openai or generic ("" = from CLI)
  FAST            on: agents decide and keep going at high throughput; off: steady
  KEEP_AWAKE      on (default): a work or ship run keeps the Mac awake; off: it may sleep
  MODEL_DEFAULT   the model every role uses unless a role pin is set
  MODEL_<ROLE>    one role's model; roles: WORK CHAT GATE FEATURE IDEA PROFILE
                  BREAK TRIAGE PLAN_THINK CREW

Team keys (docs/sprintbias.conf, committed):
  TEST_SUITE      the full test command polish runs once per plan (e.g. npm test)
  PROOF_RERUNS    reruns of a failing proof command before it fails (default 2)
  TEST_RUN        command for a non-.sh Tests file ({} = path, {file} = name)
  BREAK           when the breaker runs: plan (default), on or off
  WORK_TIMEOUT    seconds one worker session may run (default 7200, 0 = no limit)
  TEST_TIMEOUT    seconds one Tests command or TEST_SUITE run may take (default 900, 0 = no limit)

Precedence:
  The environment (a run's --model, --fast, --steady, -c, -g, or an env
  SPRINTBIAS_<KEY>), then docs/sprintbias.local.conf (yours), then
  docs/sprintbias.conf (the team's), then docs/sprintbias/default.conf, key
  by key; a MODEL_<ROLE> pin beats MODEL_DEFAULT, and the tier default (opus / grok-4.5) fills an empty result.

Examples:
  ./sprint.sh config set FAST on                 # fast mode for this machine
  ./sprint.sh config set MODEL_WORK opus         # pin the model work uses
  ./sprint.sh config set MODEL_WORK ""           # clear the pin
  ./sprint.sh config set TEST_SUITE "npm test"   # the team's full suite
  ./sprint.sh work --model sonnet                # one model for one run

Fast mode:
  Agents skip the AI CLI's permission prompts, work and polish run
  independent tasks 4 at a time (--jobs N sets the count, --steady runs one
  at a time), and a subagent may build a missing piece the goal needs.
  Commit, push, release and sign-off stay yours. Every AI banner ends with
  `· fast: on|off`, as does status. Fast is safest on a dev server or a
  clean git tree.

Notes:
  - docs/sprintbias.local.conf is gitignored: a key you put there by hand
    wins over the team's; KEY= (empty) clears the team's value here.
  - On Claude Code, `opus` follows the CLI's latest Opus; pin a full id (e.g.
    claude-opus-5-5) for one generation. A provider-foreign pin (opus on
    Grok) is remapped, and `show` prints what the CLI gets.
  - Every other key is in docs/sprintbias/default.conf with its default;
    set the team's value in docs/sprintbias.conf by hand (default.conf is
    replaced on update). Example: STALL_MIN (default 15) is the minutes a
    doing/ task may sit unchanged, with no live run and no Outcome stamp,
    before it reads stalled; work resumes it once and plan check names it.
  - BREAK: `plan` (default) lands each plan task on its proof and checks,
    then polish breaks the whole plan once every member lands (a task in no
    plan keeps the per-task breaker); `on` runs the breaker after every
    task, and its dependents wait for it; `off` runs none. `work --no-break`
    or `ship --no-break` turns it off for one run.
  - CREW_HANDOFF_TOKENS is the context mark where a Claude Code session is
    told to hand off. Empty (the default) means half the model's window:
    500000 for a 1M-window model (opus, or an id ending in [1m]), else
    100000. A number pins it; 0 turns the count off.
