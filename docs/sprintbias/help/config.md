The one place to change a setting: provider, models and fast mode. No AI is
invoked (keep family).

Usage:
  ./sprint.sh config                    # walk through provider + default model
  ./sprint.sh config show               # each setting, its value and its source
  ./sprint.sh config set <KEY> <value>  # write one setting
  ./sprint.sh config models             # model ids this provider offers
  ./sprint.sh config --help             # this help

What it does:
  (bare)  — Walks you through the two everyday choices in a terminal:
            Provider: [c] Claude Code (CLI=claude, PROVIDER=claude-code) or
            [g] Grok Build (CLI=grok, PROVIDER=grok-build); a bare Enter keeps
            the current one. Default model: that provider's common ids plus
            `custom id…`; [k] keeps the current model while the provider is
            unchanged. Writes CLI, PROVIDER and MODEL_DEFAULT to
            docs/sprintbias.local.conf.
  show    — One line per setting: CLI, PROVIDER, FAST, MODEL_DEFAULT and each
            MODEL_<ROLE>, with its effective value and where it comes from
            (environment, sprintbias.local.conf, sprintbias.conf, default,
            tier default or CLI default).
  set     — Writes one key to docs/sprintbias.local.conf: every key it takes
            is yours (agent, provider, models, fast mode), never the team's.
            FAST takes on or off. An empty value ("") clears the key, so the
            provider's default applies. An unknown key exits 1 and lists the
            valid keys.
  models  — On grok-build, runs `grok models` when the CLI is on PATH, else
            shows known aliases. On claude-code, shows opus, sonnet, haiku and
            the model-docs URL.

Keys:
  CLI             the AI CLI binary: claude or grok
  PROVIDER        claude-code, grok-build, cursor, openai or generic ("" = from CLI)
  FAST            on: agents decide and keep going at high throughput; off: steady
  MODEL_DEFAULT   the model every role uses unless a role pin is set
  MODEL_<ROLE>    one role's model; roles: WORK CHAT GATE FEATURE IDEA PROFILE
                  BREAK TRIAGE PLAN_THINK CREW

Precedence:
  The environment (a run's --model, --fast, --steady, -c, -g, or an env
  SPRINTBIAS_<KEY>), then docs/sprintbias.local.conf (yours), then
  docs/sprintbias.conf (the team's), then docs/sprintbias/default.conf, key
  by key; a MODEL_<ROLE> pin beats MODEL_DEFAULT,
  and the tier default (opus / grok-4.5) fills an empty result.

Examples:
  ./sprint.sh config set FAST on                 # fast mode for this machine
  ./sprint.sh config set MODEL_DEFAULT grok-4.5  # every role's model
  ./sprint.sh config set MODEL_WORK opus         # pin the model work uses
  ./sprint.sh config set MODEL_WORK ""           # clear the pin
  ./sprint.sh --fast chat 12                     # fast mode for one run
  ./sprint.sh work --model sonnet                # one model for one run

Fast mode:
  Agents skip the AI CLI's permission prompts, work and polish run
  independent tasks 4 at a time (--jobs N sets the count, --steady runs one at
  a time), and chat, crew and work agents gain reach: a subagent may build a
  missing piece the goal needs. Commit, push, release and sign-off approval
  stay yours. Every AI banner ends with `· fast: on|off`; status shows it too.
  Fast is safest on a dev server or a clean git tree.

Notes:
  - docs/sprintbias.local.conf is gitignored: put any key there by hand for
    a personal pin; it wins over the team's docs/sprintbias.conf. A key
    written empty there (KEY=) clears the team's value on this machine.
  - On Claude Code, `opus` follows the CLI's latest Opus; pin a full id (e.g.
    claude-opus-5-5) for one generation. A provider-foreign pin (opus on
    Grok) is remapped when it resolves, and `show` prints what the CLI gets.
  - Every other key is listed, with its default, in
    docs/sprintbias/default.conf; set the team's value in
    docs/sprintbias.conf (that file is replaced on update, this one is not). One example: STALL_MIN (default 15) is how many minutes a
    doing/ task may sit unchanged, with no live run or session and no Outcome
    stamp, before it reads stalled: work resumes it once and plan check names
    it. env SPRINTBIAS_STALL_MIN overrides it for one run.
  - BREAK picks when the breaker runs: `plan` (default) lands each plan task
    on its proof and checks, and polish breaks the whole plan once every member
    lands, while a task in no plan keeps the per-task breaker; `on` runs the
    breaker after every task, and its dependents wait for it; `off` runs none. env SPRINTBIAS_BREAK overrides
    it for one run, and `work --no-break` or `ship --no-break` turns it off.
  - CREW_HANDOFF_TOKENS is the context mark where a Claude Code session
    SprintBias starts is told to hand off. Empty (the default) follows the
    window of the model the session runs: half of it, 500000 for a 1M-window
    model (opus, or an id ending in [1m]), 100000 for a 200k one or an
    unknown model. A number pins the mark for every model; 0 turns the count
    off. The note a session gets names the mark and where it came from.
