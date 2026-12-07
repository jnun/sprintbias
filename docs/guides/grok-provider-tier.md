# Grok Provider Tier (as built)

How SprintBias runs when the AI provider is **Grok Build** — a peer to the
Claude tier, not a generic passthrough. Capability matrix:
`docs/sprintbias/guides/provider-capabilities.md`. Claude peer:
`docs/guides/claude-provider-tier.md`. Living KK/KU inventory (tools, emit,
models, install): `docs/guides/provider-reality.md`.

Ship truth for flags and gates lives in code; this guide is the human/agent map.

## Identity

| Field | Value |
|-------|-------|
| Tier name | `grok-build` |
| CLI binary | `grok` |
| Profile | `docs/sprintbias/cli/grok.sh` |
| Config | `CLI=grok` and `PROVIDER=grok-build` |
| Setup pick | Grok Build (`g` at the first `setup.sh` question) |
| Session detect | `GROK_AGENT=1` → emit mode |
| Default model (tier) | `grok-4.5` when `MODEL_*` empty (`sprintbias_tier_model`) |

## Goal

| User outcome | Meaning |
|--------------|---------|
| One switch | Pick Grok at setup the same way you pick Claude |
| Live chat | `./sprint.sh chat` opens a Grok TUI from a plain terminal |
| Emit in-session | Inside Grok Build, prompts land here — no nested CLI |
| Parallel cycles | `work` / `polish` / `plan start` use fresh subagents |
| Honest maps | Flags and tool names match real `grok --help`, or are dropped with a warning |

## Two modes (same product rule as Claude)

| Mode | When | What happens |
|------|------|--------------|
| emit | Inside Grok Build (`GROK_AGENT` set, or `MODE=emit`) | Print the prompt into this session. Driver uses `spawn_subagent` for parallel work. |
| exec | `MODE=exec`, or `MODE` empty, no agent env and `grok` on PATH | Spawn `grok` via `cli/grok.sh`. Interactive or `-p` headless. |

## Neutral interface

Scripts call `sprintbias_run` / `sprintbias_run_interactive`, as on Claude; the
profile and the tier gates carry every Grok difference. Scripts pass neutral flags; `cli/grok.sh` alone
writes `grok` flags. Fast mode adds `--skip-permissions` to every run, which
maps to `--always-approve`.

## Flag map (neutral → Grok)

| Neutral flag | Grok flag | Notes |
|--------------|-----------|-------|
| `-p PROMPT` | `-p` / `--single PROMPT` | Headless; prints and exits |
| positional prompt | positional | Interactive TUI open message |
| `--model` | `--model` | Always passed; empty → `grok-4.5` |
| `--max-turns` | `--max-turns` | Headless-oriented; cap long jobs |
| `--tools` | **`--tools`** | Grok **internal** tool IDs. **Not** `--allowedTools` |
| `--permissions` | `--permission-mode` | `default`, `acceptEdits`, `auto`, `dontAsk`, `bypassPermissions`, `plan` |
| `--skip-permissions` | `--always-approve` | Unattended batch / loop |
| `--output-format` | `--output-format` | `plain`, `json`, `streaming-json`, `streaming-messages-json`. **Alias:** Claude `stream-json` → `streaming-messages-json` (Anthropic Messages NDJSON; keeps `work.sh` progress filter working) |
| `--verbose` | (drop) | Claude-only (required for Claude `stream-json`); Grok rejects the flag |
| `--budget` | (drop) | No verified USD budget flag. Call sites gate on `sprintbias_budget_capable`, so this never arrives on the primary path; the drop-and-warn-once stays as fallback |
| `--name` | (drop) | No direct equivalent; dropped with the same once-per-session warning as `--budget` |
| `--append-system-prompt` | `--rules` | Append rules to system prompt |

**JSON session field:** the headless result names its session `sessionId`
(camelCase); the profile reads no session from it (Grok resume is unproven,
KU-30). Native `streaming-json` events are ACP-shaped (`text` /
`thought` / `end`). Callers that pass Claude `stream-json` get
`streaming-messages-json` instead so the shared work progress filter still
parses `assistant` / `result` events.

The interactive TUI drops `--tools` and `--name`, and consumes the headless-only
`--max-turns`, `--output-format` and `--budget`.

## Results and turn limits

| Concern | Grok behavior |
|---------|---------------|
| Result reader | `profile_interpret_run`: a stream `result` event's `is_error` / `subtype` decide; else buffered `json` `stopReason` (`cancelled` → `max_turns`; `end_turn`, `stop_sequence`, `max_tokens` → `finished`; other → `error`); result text is `text` |
| Turn-limit stop | With `--max-turns`, the profile tees output and sets `SPRINTBIAS_EXEC_STOP=max_turns` from the result or a "max turns reached" stderr line |
| Continuation | No proven resume (KU-30), so `_sprintbias_continue` (lib.sh) starts up to two fresh passes told the earlier edits stand; a pass still at its limit after both returns non-zero, though Grok itself exits 0 |
| Not ported from Claude | Transient retry loop, silence watchdog, live tool narration, budget caps, context-handoff hook |

## Tool names

Claude allowlists are mapped in `cli/grok.sh` for headless `--tools`. Unmapped
names fail open (omit allowlist).

| Claude-style | Grok tool ID |
|--------------|--------------|
| Read | `read_file` |
| Edit / Write | `search_replace` / `write` |
| Bash | `bash` |
| Grep | `grep` |
| Glob | `list_dir` |
| Task / Agent (subagent) | prompt language `spawn_subagent` (not a `--tools` entry) |

**Verified shell id:** Grok Build **1.0.92** takes `bash` for the shell in
`--tools`. It warns `--tools "run_terminal_command" names no tool, so other
tools stay available` for the old ids and then drops the whole allowlist, so
the session gets every tool. We emit `bash`; the map turns `Bash`,
`run_terminal_command` and `run_terminal_cmd` into it. Verified 2026-11-27 (the
full work list `read_file,search_replace,write,bash,grep,list_dir` runs with no
warning); re-check on the next Grok minor.

## Subagents (Grok native)

| Concept | Grok |
|---------|------|
| Spawn child | `spawn_subagent` |
| Default worker | `general-purpose` |
| Read-only research | `explore` |
| Planning only | `plan` |
| Nesting | depth one — children cannot spawn children |

**Role → `subagent_type`.** The wording helpers source the Grok type from one
seam, `sprintbias_subagent_type_for <role>`. Every role resolves to
`general-purpose` today, and the mapping records why:

| Role | Caller | Type | Why |
|------|--------|------|-----|
| `work` | `work-emit.sh` | `general-purpose` | implements product code — full toolset |
| `gate` | `gate-lib.sh` (`sprintbias_subagent_parallel_dispatch`) | `general-purpose` | must Edit/Write the task file **and** `git mv` it (shell); no restricted mode grants both (read-write = edits, no shell; execute = shell, no edits), so `explore` / `read-write` / `execute` all break the contract |
| `polish` | `polish.sh` (`polish --break` fan-out) | `general-purpose` | runs the breaker: fixes code and tests and runs `./sprint.sh proof`, so it needs edits and shell |
| `chain` | `chat.sh`, `sprintbias_next_dep_resolution` | `general-purpose` | hands a task toward READY in a fresh context — defines/edits task files |

A future specialization is a one-line change in `sprintbias_subagent_type_for`, not
edits across the call sites.

Emit prompts get wording from `sprintbias_subagent_*` helpers in `lib.sh` so Claude
says "Task tool" and Grok says `spawn_subagent`. Because nesting is depth-one,
every spawned worker's instruction carries `sprintbias_subagent_no_nest` — a
tier-worded line telling the worker it is a worker, not an orchestrator, and must
not re-spawn. It rides in the `work` fan-out (worker and breaker), the
gate fan-out (`work`, `plan start`) and the `polish --break` fan-out.

## Orchestration

Shared helper: `sprintbias_orchestration_capable` is true for `claude-code` and
`grok-build`. Used by:

- `work-emit.sh` emit multi-task (worker and breaker subagents)
- `work.sh`, `gate-lib.sh`, `plan-start.sh` parallel gate (`sprintbias_gate_parallel`)
- `polish.sh` multi-task breaker (`polish --break`)
- `chat.sh` continue-the-chain
- `chat-folder.sh` via `sprintbias_next_dep_resolution` Path A

## Models

| Source | Behavior |
|--------|----------|
| `MODEL_*` config | Honored via `--model` after coerce |
| Empty + tier model | Every AI command uses `sprintbias_tier_model` → `grok-4.5` |
| Claude-only pins (`opus`/`sonnet`/`haiku`/`claude*`) | A model the person pinned is coerced to `grok-4.5` with a one-time warning (lib + `cli/grok.sh`) |
| Default install | `default.conf` pins no model, so a Grok setup and a one-run `-g` switch both resolve `grok-4.5` with no warning |
| Switching | `setup.sh` clears every `MODEL_*` pin that belongs to the other provider; `./sprint.sh config` sets `MODEL_DEFAULT` to a model of the chosen provider |
| Grok profile exec/interactive | Always passes `--model` (never omits; default `grok-4.5`) |
| Per-script pins | `MODEL_CHAT` / `MODEL_WORK` / `MODEL_GATE` / … |
| Per-run model | `--model <id>` on work / chat / polish / plan |
| Model list | `./sprint.sh config models` runs `grok models` when `grok` is on PATH |
| Per-run provider | `./sprint.sh -g …` → `CLI=grok` + `PROVIDER=grok-build` for that run |

## Setup

1. Install Grok Build so `grok` is on PATH
2. `./setup.sh` → type `g` for **Grok Build** → writes `CLI=grok` `PROVIDER=grok-build`
   (or run `./sprint.sh config`, or edit `docs/sprintbias.local.conf`; no reinstall needed to switch)
3. Optional: pin `MODEL_DEFAULT=grok-4.5` (or leave empty for tier default)
4. Inside Grok: `./sprint.sh chat` / `work` / `polish` → emit
5. Terminal: same commands → exec launches `grok`
6. Parallel: `./sprint.sh work --fast`
7. Per-run override (does not rewrite config): `./sprint.sh -g work` or
   `./sprint.sh --grok chat 12` (peer: `-c` / `--claude`)

Grok auto-loads `AGENTS.md` / `CLAUDE.md` when present. `setup.sh` writes the
pointer into both, and prompts name `AGENTS.md` as the instruction file on
`grok-build`.

## Capability matrix row

See `docs/sprintbias/guides/provider-capabilities.md` (single source of truth).

## Out of scope (follow-ups)

Claude's live tool narration and silence watchdog, Grok resume (KU-30),
invented budget caps, Grok `workflow` as orchestrator (prefer `spawn_subagent`
for Claude parity), Gemini/Mistral profiles.

## Related

| Path | Role |
|------|------|
| `docs/guides/dual-provider-smoke.md` | Live smoke for both hosts (one command) |
| `docs/guides/claude-provider-tier.md` | As-built peer tier |
| `docs/guides/command-matrix.md` | Live command names |
| `docs/guides/provider-reality.md` | KK/KU inventory |
| `docs/sprintbias/cli/grok.sh` | Profile |
| `docs/sprintbias/help/chat.md` | chat modes |
