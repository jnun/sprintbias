# Claude Provider Tier (as built)

How SprintBias runs at full strength when the AI provider is **Claude Code**.
This is one of two first-class orchestration tiers (peer: **Grok Build** —
`docs/guides/grok-provider-tier.md`). Other providers degrade from these designs,
not the other way around. Living KK/KU inventory:
`docs/guides/provider-reality.md`.

Ship truth for flags and gates lives in code; this guide is the human/agent map
of that design. Capability matrix: `docs/sprintbias/guides/provider-capabilities.md`.

## Identity

| Field | Value |
|-------|-------|
| Tier name | `claude-code` |
| CLI binary | `claude` |
| Profile | `docs/sprintbias/cli/claude.sh` |
| Config | `CLI=claude` and `PROVIDER=claude-code` in `docs/sprintbias.conf` or `docs/sprintbias.local.conf` (defaults: `docs/sprintbias/default.conf`) |
| Setup pick | Claude Code (`[Enter]` at the first `setup.sh` question) |
| Session detect | `CLAUDECODE` or `CLAUDE_CODE_SESSION_ID` → emit mode |
| Default model (tier) | `opus`: `default.conf` leaves `MODEL_DEFAULT` empty, and `sprintbias_tier_model` and the profile fill an empty model with `opus` |
| Instruction file | `CLAUDE.md` (setup prepends a short pointer, or creates the file) |

## Two modes

| Mode | When | What happens |
|------|------|--------------|
| emit | Inside Claude Code (`CLAUDECODE` / `CLAUDE_CODE_SESSION_ID` set), or `MODE=emit` | Print the prompt into this session. The driver agent runs it. No nested `claude` process. |
| exec | `MODE=exec`, or `MODE` empty, no agent env and `claude` on PATH | Spawn `claude` via the profile. One-shot or interactive depending on the command. |

`sprintbias_ai_mode` decides once per process: `SPRINTBIAS_MODE`, then config
`MODE`, then detection. With no agent env and no `claude` on PATH it emits.

## Neutral interface

Scripts call one of these; the profile maps the flags to `claude`.

| Call | Use |
|------|-----|
| `sprintbias_run` | One-shot job (work, gate, breaker, plan think, …) |
| `sprintbias_run_interactive` | Live dialogue (chat, start, profile, crew, conversational creates) |
| `sprintbias_ai_tier` | Returns `claude-code` so scripts can branch |
| `sprintbias_tier_model SFX` | Model for a role; an empty result becomes `opus` on this tier |
| `sprintbias_interactive_ok` | True when exec mode, the profile sets `SPRINTBIAS_PROVIDER_INTERACTIVE=1`, and stdin and stdout are TTYs |

Both run calls print a one-line banner first (`▸ Provider: claude (claude-code) ·
mode: … · model: … · fast: …`, from `sprintbias_announce_provider`). Fast mode
(`FAST=on` or `--fast`) adds `--skip-permissions` to every run.

## Flag map (neutral → Claude)

| Neutral flag | Claude flag | Notes |
|--------------|-------------|-------|
| `-p PROMPT` | `-p PROMPT` | Headless print mode; one response, then exit |
| positional prompt | positional | Interactive only; starts the REPL on that message |
| `--model` | `--model` | From `SPRINTBIAS_MODEL_*`, `--model`, `MODEL_*` config, or the tier default; empty → `opus`; a `grok*` id is coerced to `opus` |
| `--max-turns` | `--max-turns` | Caps agent turns on long jobs |
| `--tools` | `--allowedTools` | Claude tool names: Read, Edit, Write, Bash, Grep, Glob, … |
| `--permissions` | `--permission-mode` | e.g. `auto`, `plan` |
| `--skip-permissions` | `--dangerously-skip-permissions` | Fast mode, unattended loops and batch |
| `--output-format` | `--output-format` | `json` reads `stream-json` under the hood (see below); Grok names `streaming-json` / `streaming-messages-json` map to `stream-json`; `stream-json` adds `--verbose` |
| `--budget` | `--max-budget-usd` | Spend cap when set. Claude is the only budget-capable tier (`sprintbias_budget_capable`), so call sites send it only here |
| `--name` | `--name` | Session label |
| `--append-system-prompt` | `--append-system-prompt` | Extra system rules. A one-shot run carries it beside `-p PROMPT`, so the one-shot fallback of an interactive command (no TTY) still sends its opening message |
| `--resume-session ID` | `--resume ID -p …` | Turn-limit continuation from the run layer |
| `--verbose` | (consumed) | The profile adds it itself for `stream-json` |

## Profile extras (exec only)

These live in `cli/claude.sh`. Other tiers do not get them.

| Extra | What it does |
|-------|--------------|
| Live progress | With python3, a `json` run reads `stream-json` and hands back the one result line; when stderr is a TTY it narrates each tool call there. `SPRINTBIAS_STREAM`: unset = auto, `1` = on, `0` = off |
| Transient retry | Resume the same session after a dropped connection or unclassified crash; fresh rerun when no session id. `SPRINTBIAS_RETRIES` (default 2), `SPRINTBIAS_RETRY_WAIT` (default 60 s) |
| Failure classes | Auth, expired token or spent balance surfaces at once; turn cap, budget cap and bad flags never retry; everything else resumes. Classification reads only the last `result` event and the CLI's stderr |
| Silence watchdog | Stop and resume an attempt that sends no stream event for `SPRINTBIAS_ATTEMPT_TIMEOUT` seconds (default 1800, 0 = off); `SPRINTBIAS_KILL_GRACE` (default 2 s) between TERM and KILL |
| Interactive gate | `SPRINTBIAS_PROVIDER_INTERACTIVE=1`, so chat can host a live REPL |
| Turn-limit resume | `SPRINTBIAS_PROVIDER_RESUME=1`: a pass stopped at `--max-turns` reports `SPRINTBIAS_EXEC_STOP` and its session id, and `_sprintbias_continue` (lib.sh) resumes that session up to twice; a pass still at its limit after both returns non-zero |
| Result reader | `profile_interpret_run` maps the last result event to `finished`, `max_turns`, `budget`, `no_start` or `error` |
| Context handoff | `sprintbias_handoff_counted` is true only here: exec runs that pass `--handoff` get an inline `--settings` hook that sends one handoff note at `CREW_HANDOFF_TOKENS`, or half the model's context window when empty |

## Orchestration (why Claude is fast)

The product idea is simple: **one fresh context per unit of work**, orchestrated
from a thin driver session. Unrelated tasks do not share a prompt window.

| Command | Emit on claude-code | Exec on claude-code |
|---------|---------------------|---------------------|
| `work` | Driver prompt (`work-emit.sh`): one Task-tool subagent per task, plus a fresh breaker subagent; parallel with `--fast` / `--parallel` | One `claude` process per task (parallel jobs = parallel processes) |
| `work` gate | Unvetted `next/` tasks gate in parallel via `sprintbias_gate_parallel` | Per-file gate via `sprintbias_run` |
| `plan start` (many) | Same parallel gate (`sprintbias_gate_parallel`) for the members | Per-file gate via `sprintbias_run` |
| `ship <id>` breaker (many) | One breaker subagent per task | One headless breaker per task in parallel lanes (`--jobs N`, 4 in fast mode, else 2) |
| `chat` chain | After READY, spawn a NEW subagent for `./sprint.sh chat <next-id>` | Print the next chat command; the person continues |
| `chat next` dependency | Fresh Task subagent for the most-upstream backlog dependency (`_next_dep_resolution` in `chat-folder.sh`) | Command to run in a fresh window |
| `plan think` | Prompt runs in this session | Product Owner and Chief Platform Architect passes via `sprintbias_run` |

Every fan-out worker's instruction (work, breaker, gate, the `ship <id>` breaker)
carries `sprintbias_subagent_no_nest`, so it does the work itself. The orchestrator moves files and dispatches; subagents do
the work; contexts never pile into one mega-session.

## Models

| Source | Behavior |
|--------|----------|
| `SPRINTBIAS_MODEL_<ROLE>` env | Wins outright for that role |
| `--model <id>` on work / chat / plan | Exports `SPRINTBIAS_MODEL_DEFAULT`; pins every role in that run |
| `MODEL_<ROLE>` / `MODEL_DEFAULT` config | Role pin beats `MODEL_DEFAULT`; `default.conf` ships every model key empty |
| Empty result | `sprintbias_tier_model` → `opus`; every AI command resolves through it, and `cli/claude.sh` fills `opus` for a caller that passes none |
| Grok ids (`grok*`) | Coerced to `opus` with a one-time warning (`sprintbias_coerce_model`, lib and profile) |

`./sprint.sh config show` prints each role's model and its source;
`./sprint.sh config models` lists the Claude choices.

## Gates in the scripts

`sprintbias_orchestration_capable` is true for `claude-code` and `grok-build`;
generic tiers get the honest sequential path. Claude-only gates are budget and
handoff.

| Script | Gate |
|--------|------|
| `work-emit.sh` | Subagent fan-out vs one-at-a-time driver prompt |
| `work.sh` | Parallel gate of unvetted tasks; `--budget` when `sprintbias_budget_capable` |
| `gate-lib.sh` | `sprintbias_gate_parallel`, shared by work and plan start |
| `plan-start.sh` | Multi-member emit gate |
| `signoff-lib.sh` | `ship <id>` parallel breaker fan-out in emit |
| `chat.sh` | Continue-the-chain subagent wording |
| `chat-folder.sh` | `_next_dep_resolution` subagent path |
| `lib.sh` | Breaker `--budget`; `sprintbias_handoff_counted`; `sprintbias_tier_model` opus default |

## User path (Claude)

| Step | Action |
|------|--------|
| 1 | Install Claude Code so `claude` is on PATH |
| 2 | `./setup.sh` → press Enter for Claude Code (writes `CLI=claude` `PROVIDER=claude-code`), or `./sprint.sh config` |
| 3 | Inside Claude Code: `./sprint.sh chat` / `work` / `ship` run in emit mode |
| 4 | From a plain terminal: the same commands launch `claude` (exec) |
| 5 | Parallel batch: `./sprint.sh work --fast` (or `--parallel --jobs N`) |
| 6 | Per-run override (no config rewrite): `./sprint.sh -c work` or `--claude` (peer: `-g` / `--grok`) |

## Related

| Path | Role |
|------|------|
| `docs/guides/dual-provider-smoke.md` | Live smoke for both hosts (one command) |
| `docs/guides/grok-provider-tier.md` | As-built peer tier |
| `docs/guides/provider-reality.md` | KK/KU inventory |
| `docs/sprintbias/cli/claude.sh` | Profile implementation |
| `docs/sprintbias/lib.sh` | Mode, tier, model, run and handoff helpers |
| `docs/sprintbias/guides/provider-capabilities.md` | Matrix source of truth |
| `docs/sprintbias/help/chat.md` | chat emit vs exec vs degraded |
