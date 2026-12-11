# Provider reality inventory

Living list of **known knowns** and **known unknowns** for dual-provider
SprintBias (Claude Code + Grok Build): tools, subagents, models, spine, and
install. Later real-project work should not re-derive the same fog.

**This guide lives in `docs/guides/` (repo-only, not mirrored into `src/`).**
It is maintainer / agent truth for *this* repo’s dual-provider edges. Installed
projects never receive it.

Peers: [command-matrix.md](./command-matrix.md) (command catalog),
[grok-provider-tier.md](./grok-provider-tier.md),
[claude-provider-tier.md](./claude-provider-tier.md),
[dual-provider-smoke.md](./dual-provider-smoke.md).

---

## Maintain this file

| When you… | Also… |
|-----------|--------|
| Change provider behavior (CLI profile, tool map, emit, subagents, model resolution, install tier) | Update the matching KK / KU row here — stamp, note, owner |
| Prove or disprove a known unknown (smoke, live probe, unit test) | Stamp it; if still open, keep the owner path |
| Surface something new in smoke or a real project | Append under **Surfaced unknowns** (do not invent a fake catalog of UU) |
| Close a follow-up task that owned a KU | Re-stamp that KU from COVERED → RESOLVED / WONT / DEFER |
| Ship a provider CLI release, prove a KU about sessions / messaging / subagents, or pass 90 days since a **Tuned** date | Re-tune that provider's section of `docs/sprintbias/ai/crew-setup.md` (what `crew setup` recommends) and bump its **Tuned** date. `test-crew.sh` warns when a date is over 90 days old |

Stamps: `RESOLVED — works` | `RESOLVED — does not / WONT` | `COVERED by #N` |
`STILL OPEN` | `DEFER`. Honesty over fake certainty.

Historical first burn (pass 1, 2026-07-30): task **#298**. That task file is
the burn log; **this guide is the living home**.

---

## Classes

| Class | Meaning |
|-------|---------|
| Known knowns (KK) | Established works / does not / out of scope — with evidence or code path |
| Known unknowns (KU) | We know the question; answer not locked |
| Unknown unknowns (UU) | Only smoke and real projects surface them — watchlist + append log only |

---

## Known knowns (KK)

### Host & modes

| ID | Claim | Stamp | Notes |
|----|--------|-------|-------|
| KK-01 | Claude Code and Grok Build are first-class orchestration peers (`claude-code`, `grok-build`) | RESOLVED — works | Generic tiers stay sequential |
| KK-02 | Emit vs exec are different channels: emit prints into the host; exec spawns CLI | RESOLVED — works | Tool flags only affect exec |
| KK-03 | `GROK_AGENT=1` → emit; Claude session markers → emit | RESOLVED — works | Nested CLI avoided inside agents |
| KK-04 | Explicit `MODE=exec` / `MODE=emit` (or `SPRINTBIAS_MODE`) overrides auto-detect | RESOLVED — works | Operators can force path. #852: exec strips the agent-session markers (`SPRINTBIAS_AGENT_MARKERS` + `CLAUDE_CODE_ENTRYPOINT`) from the child CLI in `_sprintbias_session`, so a nested Claude Code starts fresh; `test-ai-stub.sh` |
| KK-05 | Interactive chat needs profile + real TTY | RESOLVED — works | `claude` and `grok` only today |
| KK-06 | Shipping AI pointers stay minimal; Grok loads `CLAUDE.md` / `AGENTS.md` | RESOLVED — works | No mandatory `GROK.md` |
| KK-07 | Dual tree: edit `docs/` → `./release.sh` → `src/` | RESOLVED — works | Hand-copy is wrong |
| KK-08 | `sprintbias_load_profile` sources `cli/<CLI>.sh`, else `cli/default.sh`. The default profile passes `-p` and extra args only, folds `--append-system-prompt` into the `-p` turn (system prompt, blank line, turn), drops model, tools, budget, turn and output-format flags with one warning per shell, and has no interactive mode | RESOLVED — works | Tiers `cursor`, `openai` (`codex`) and `generic` run through it, sequentially |

### Tools (exec)

| ID | Claim | Stamp | Notes |
|----|--------|-------|-------|
| KK-10 | Scripts speak Claude-style tool names (`Read,Edit,Write,Bash,…`) | RESOLVED — works | Profiles map or drop |
| KK-11 | Claude profile maps `--tools` → `--allowedTools` | RESOLVED — works | `cli/claude.sh` |
| KK-12 | Grok profile maps `--tools` → Grok **`--tools`** (internal IDs: `read_file`, `search_replace`, `write`, `bash`, `grep`, `list_dir`) and `--append-system-prompt` → `--rules` | RESOLVED — works | Never use Grok `--allowedTools` for allowlists |
| KK-13 | Unmapped Grok tools **fail open** (omit allowlist) | RESOLVED — works | Wrong empty allowlist is worse than none |
| KK-14 | `Agent` / `Task` are not Grok `--tools` allowlist entries | RESOLVED — works | Subagents controlled separately |
| KK-15 | Grok headless: `--tools` / `--disallowed-tools` / `--max-turns` are headless-only | RESOLVED — works | Interactive TUI ignores them |
| KK-16 | Grok `--disallowed-tools Agent` blocks subagent spawn | RESOLVED — works | Different surface from Claude allowlists |
| KK-17 | Emit mode discards `--tools` / permissions / budget from the printed prompt | RESOLVED — works | Surrounding agent keeps its toolset |
| KK-18 | Budget caps are gated by `sprintbias_budget_capable` (today `claude-code` only) and omitted at source elsewhere; profile drop-with-warning stays as fallback | RESOLVED — works | Do not invent USD flags; add a tier to the capability `case` when it ships a real cap |
| KK-18b | Fast mode skips permission prompts: `sprintbias_run` / `sprintbias_run_interactive` lead with neutral `--skip-permissions` when `sprintbias_fast_on`, which wins over the call site's `--permissions`. Claude → `--dangerously-skip-permissions`; Grok → `--always-approve`; default profile and emit consume it | RESOLVED — works | Fast off keeps `--permission-mode auto`. Human-owned actions stay walled by rule, not prompt. Locked by `test-fast.sh` (2026-10-10) |
| KK-18c | Read-only interactive session (`help` AI fallback, `scripts/help-ask.sh`): `--permissions plan` + `--tools Read,Grep,Glob`, with `SPRINTBIAS_FAST=off` so `--skip-permissions` never outranks plan mode. Claude → `--permission-mode plan` (+ `--allowedTools`, which pre-approves, not restricts); Grok → `--permission-mode plan` (interactive TUI drops `--tools`, so plan mode alone holds read-only) | RESOLVED — works | Both CLIs list `plan` as a `--permission-mode` value (2026-10-10 `--help`). Args locked by `test-help-resolve.sh` with stub CLIs; the live read-only behavior is the task 440 human signoff |
| KK-19 | Shell id in Grok `--tools` is `bash` (Grok Build 1.0.92); `run_terminal_command` / `run_terminal_cmd` map to it. An unknown id drops the whole allowlist | RESOLVED — works (2026-11-27) | Locked by `test-grok-provider.sh` + `grok-provider-tier.md` |
| KK-19b | Neutral `stream-json` contract for headless progress | RESOLVED — works | Call sites (esp. `work`) pass `--output-format stream-json` only. Claude profile: keep `stream-json` and auto-add `--verbose`. Grok profile: map → `streaming-messages-json` (Anthropic Messages NDJSON; work progress filter), drop `--verbose`. Never forward Claude-only flags from call sites. Both profiles pass the stream through live, so a caller's log grows during the run (Claude tees its retry copy instead of replaying at the end). Locked by `test-grok-provider.sh` Test 15 (2026-08-07), `test-live-progress.sh` (2026-10-13) |
| KK-19c | A run's leftover processes are found by an inherited environment mark, not by process group. Proved live on Claude Code (macOS, 2026-11-18): the chain was `bash → gtimeout → claude → zsh` (now `bash → python3 watchdog → claude → zsh`, KK-19d); GNU `timeout` (no `--foreground`) moved itself and the CLI into its own process group; each Bash tool command runs in a shell that leads its own session (`Ss`, pgid = its pid); and Claude Code closes inherited file descriptors when it starts that shell. So a group kill or an fd marker misses what a worker backgrounds (`nohup … &`), while every exec'd descendant keeps the environment. `work` and the breaker export `SPRINTBIAS_RUN_<random>=1` (`sprintbias_run_mark`) and on every end (clean, crash, Ctrl-C/TERM) stop each process carrying it plus its tree (`sprintbias_kill_marked`: TERM, grace, KILL). The same mark sets `CLAUDE_CODE_SHELL_PREFIX` to `scripts/tool-shell.sh` (`sprintbias_mark_env`). Proved live (Claude Code 2.1.331, macOS, 2026-11-25): Claude Code runs every tool command, and every hook, as `PREFIX '<whole command string>'`, one argument, with PREFIX itself leading the new session (`Ss`, pgid = its pid); a prefix path with a space works. The hook appends its group to the run's record (`SPRINTBIAS_RUN_GROUPS`, only when it leads its group), then runs the command through the person's own prefix, if set, else `$SHELL -c`. The cleanup stops the processes still in a recorded group that started since the mark, never its own group (`_sprintbias_group_pids`) | RESOLVED — works | Linux reads `/proc/PID/environ` (every process). macOS `ps -E` shows the environment of every program but Apple's own (SIP: `/bin/bash`, `/bin/sleep`, `/usr/bin/*`, also a copied binary); on Claude those are caught through the group record (a live `claude -p` that backgrounded `/bin/sleep` left nothing, #639). Locked by Test 6 of `test-work-landing.sh`, `test-work-landing-parallel.sh` and `test-work-landing-tools.sh`, macOS and Debian (#629, #639) |
| KK-19d | The Claude per-attempt limit is silence on the stream, not wall clock. `cli/claude.sh` runs each attempt under a python3 watchdog that relays the CLI's stdout and resets its clock on every event (`tool_progress` heartbeats included); `SPRINTBIAS_ATTEMPT_TIMEOUT` seconds (default 1800, 0 = off) with no event stops the attempt and its tree (TERM, `SPRINTBIAS_KILL_GRACE`, KILL) and returns 124, which resumes the session ("no stream event for Ns"). Buffered `json` calls read `stream-json` under the hood so audits and verdicts are watched the same way; GNU `timeout` is no longer used. `WORK_TIMEOUT` stays the outer bound on a whole session. A `work` worker session also ends at its first success `"type":"result"` event: `sprintbias_run_bounded` follows the session's log (`SPRINTBIAS_END_AT_RESULT`), gives the CLI `SPRINTBIAS_KILL_GRACE` seconds to exit, then stops its tree through the run mark and returns 0, provider-neutral (#776; a session that reported at 3 min held its slot to 12 min). An error result (`is_error`, `error_*` subtype) keeps the profile's retry or resume. The Grok profile needs none: `cli/grok.sh` has no per-attempt cap or retry loop, so `WORK_TIMEOUT` alone bounds a Grok session | RESOLVED — works | A python3 that cannot run (the macOS xcode-select stub) counts as none (#650). A healthy worker in one long command was killed at the old 30 min wall-clock cap while still sending heartbeats (#647, 2026-11-19). Without python3 an attempt runs unwatched. Locked by `test-work-landing-attempt.sh` and `test-work-landing-silence.sh` Test 9 (#649); the end at the result by `test-work-parallel.sh` section 16 (#776) |
| KK-19e | A pass that stops at its turn limit continues in the run layer, not the profile. `cli/claude.sh`'s attempt loop still never retries a turn or budget cap; it reports what stopped the pass (`SPRINTBIAS_EXEC_STOP`: `max_turns` from subtype `error_max_turns` or the CLI's own turn-cap line, `budget` from `error_max_budget*`) and its `session_id` (`SPRINTBIAS_EXEC_SESSION`); `cli/grok.sh` reports `max_turns` from `stopReason: cancelled`, a result event's `error_max_turns`, or "max turns reached" on stderr, while the pass still streams as before. `sprintbias_run` (`_sprintbias_continue` in `lib.sh`) then runs up to two continuations with the same arguments and turn limit, journaled as step `continue` (part of its pass in the Cost line: no rerun, no extra session, its seconds in AI time). Claude resumes the same session (`--resume-session ID` → `claude --resume ID -p …`, `SPRINTBIAS_PROVIDER_RESUME=1`); Grok, with no proven resume (KU-30), and a Claude text-mode pass with no session id start a fresh pass whose prompt says the earlier pass hit its turn limit and its edits stand, then repeats the original prompt. Still stopped after two: one `⚠ <command> stopped at its turn limit after 2 continuations: <task or item>; the next run picks it up` line and a non-zero exit on both providers (a Grok pass cut off at its limit exits 0 itself), so every caller reads the pass as unfinished and leaves the work where its next run finds it (#798). A spent budget never continues; emit mode starts no pass; a call with no `--max-turns` or no `-p` prompt (a `work` worker) is never continued. The shared result pick reads the last of several buffered objects, so a continued `json` log reads its final pass | RESOLVED — works (stubbed) | Proved on fake CLIs (`test-turn-limit.sh`, #737; the non-zero exit after two continuations is Test 9, #798); a live `claude --resume` after `error_max_turns` granting a fresh turn budget is the assumption, checked on the next large plan (the task's sign-off) |

### Subagents & orchestration

| ID | Claim | Stamp | Notes |
|----|--------|-------|-------|
| KK-20 | Claude emit multi-task uses **Task tool** language | RESOLVED — works | work / plan start / polish |
| KK-21 | Grok emit multi-task uses **`spawn_subagent`** language | RESOLVED — works | Same story, different host API |
| KK-22 | Shared helpers: `sprintbias_orchestration_capable`, `sprintbias_subagent_*` | RESOLVED — works | No six independent tier forks |
| KK-23 | Grok subagent nesting depth is **one** | RESOLVED — works | A worker does its work itself: every fan-out (work, the gate, `polish --break`, the `chat` chain and the dependency handoff) puts `sprintbias_subagent_no_nest` in its worker instruction (#800); the chain and dependency handoff hand the worker `SPRINTBIAS_WORKER=1 ./sprint.sh chat <id>`, so the `chat` prompt it runs ends with "report the next id back" and fast reach reads "build a missing piece yourself" (work's emitted worker gets the same wording through `sprintbias_fast_rules worker`), and the session that spawned it launches the next link (#808); `test-polish-lanes.sh` fails any spawn site (helper call or prose phrase) whose prompt string lacks the rule |
| KK-24 | Grok types: `general-purpose`, `explore`, `plan` | RESOLVED — works | Type picks capability |
| KK-25 | Grok `capability_mode`: read-only / read-write / execute / all | RESOLVED — works | Optional coarse filter on children |
| KK-26 | Exec `--parallel` is multi-**process**, not host subagents | RESOLVED — works | Subagent uncertainty does not apply |
| KK-27 | Role → type seam is `sprintbias_subagent_type_for`; all roles → `general-purpose` today | RESOLVED — works | #293: gate needs Edit + shell `git mv`; no restricted mode grants both |
| KK-28 | Live multi-task emit dogfood (orchestrator actually spawns N workers) | STILL OPEN | #292 closed with the wording proven (`smoke-grok-spine.sh`, `sprintbias_subagent_no_nest`, carried by every fan-out since #800); a live Grok fan-out was not run |

### Models

| ID | Claim | Stamp | Notes |
|----|--------|-------|-------|
| KK-30 | Resolution: env `SPRINTBIAS_MODEL_<ROLE>` → `--model` (exports `SPRINTBIAS_MODEL_DEFAULT`) → config `MODEL_<ROLE>` → config `MODEL_DEFAULT` → tier default → CLI default. Each config key reads `docs/sprintbias.local.conf` → `docs/sprintbias.conf` → `docs/sprintbias/default.conf` | RESOLVED — works | `sprintbias_resolve_model` / `sprintbias_tier_model` / `config show` |
| KK-31 | Tier defaults when nothing is pinned: Claude → `opus`; Grok → `grok-4.5` | RESOLVED — works | Spine commands use `sprintbias_tier_model`, and each profile fills its own default for an empty model: `cli/claude.sh` passes `--model opus` in exec and interactive, `cli/grok.sh` always passes `--model`, `grok-4.5` when empty. `default.conf` ships `MODEL_DEFAULT` empty and names no provider, so a one-run `-g` or `-c` switch on a default install resolves the tier default with no conversion warning (#803, `test-grok-provider.sh`). A pin equal to the other provider's tier default (`opus` under `-g`, `grok-4.5` under `-c`) counts as no pin: it converts to this provider's tier default with no warning, which covers older installs that carried `MODEL_DEFAULT=opus` and walk-saved values. The `config` walk's "(tier default)" choice saves `MODEL_DEFAULT` empty (#809, `test-config.sh`) |
| KK-32 | `grok models` may list only `grok-4.5` | RESOLVED — works | Re-check often; `config models` shells out |
| KK-33 | First-class `./sprint.sh config` show / set / models | RESOLVED — works | #294, folded into config by #718 — keep family |
| KK-34 | Per-run model overrides discoverable on help / spine | RESOLVED — works | #295: `--model` exports `SPRINTBIAS_MODEL_DEFAULT`; per-role env `SPRINTBIAS_MODEL_<ROLE>` |
| KK-35 | `docs/sprintbias.local.conf` overlay: same keys, wins over `docs/sprintbias.conf` per-key, `KEY=` clears; gitignored and outside the framework folder, so it never ships/commits | RESOLVED — works | `sprintbias_cfg` reads local→tracked; ship-safe personal pin (CLI/PROVIDER/MODE/MODEL_*/budgets) |
| KK-36 | A model pinned for the other provider is coerced, never forwarded: `sprintbias_coerce_model` maps `opus`/`sonnet`/`haiku`/`claude*` → `grok-4.5` on `grok-build` and `grok*` → `opus` on `claude-code`, with one warning per process | RESOLVED — works | Both profiles coerce again when a caller bypasses the resolver. A default install pins no model, and the other provider's tier default converts silently, so the warning fires only for a model the person pinned (KK-31) |
| KK-37 | Claude `--allowedTools` pre-approves and never restricts; `--tools` restricts to the built-in set it names; `--disallowedTools` removes tools even under `--dangerously-skip-permissions` | RESOLVED — works | The exec profile maps a caller's list to `--allowedTools` and always adds `--disallowedTools ScheduleWakeup,CronCreate,CronDelete,CronList,Monitor,RemoteTrigger`: those tools do nothing in `-p` and spent a worker's turns waiting (#862). A `--tools` allowlist would drop tools sessions use (TodoWrite, Task, MCP). Interactive sessions and Grok keep their lines |

### Product spine & process

| ID | Claim | Stamp | Notes |
|----|--------|-------|-------|
| KK-40 | Live spine: `chat` → `plan start` → `work` → `polish` | RESOLVED — works | Retired names must not reappear |
| KK-41 | `plan start` default AI-gates members; `--commit-only` skips gate | RESOLVED — works | READY members can still pay tax |
| KK-42 | Plan status STARTED is one-way; retirement is `plan done` (delete file) | RESOLVED — works | Progress lives in task folders |
| KK-43 | Unit tests cover tier / emit detect / profile / map / helpers | RESOLVED — works | Not a substitute for TUI / emit dogfood |
| KK-44 | Per-AI product instruction trees rejected as default design | RESOLVED — works | Core doctrine + code adapters |
| KK-45 | This repo dogfoods SprintBias; users do not get our tasks/board | RESOLVED — works | Smoke must also use fresh setup |
| KK-46 | Claude Code (2.1.310): a session's context size is the sum of `usage` fields on the last main-thread assistant entry of `projects/<slug>/<sessionId>.jsonl`; `sessions/<pid>.json` maps `--name` to `sessionId`. A subagent writes its own live transcript, `projects/<slug>/<sessionId>/subagents/agent-<agentId>.jsonl` (entries `isSidechain: true`, same `usage` fields), plus `agent-<agentId>.meta.json`. Hooks passed with `claude --settings '<json>'` fire for the session and its subagents and deliver `additionalContext` on `PostToolUse` and `UserPromptSubmit`. A subagent's `PreToolUse`/`PostToolUse` events carry `agent_id` and `agent_type`, but their `transcript_path` is the parent session's; `SubagentStop` adds `agent_transcript_path`. A subagent's `PostToolUse` `additionalContext` reaches that subagent only. `--settings` hooks run alongside a project's own `.claude/settings.json` hooks (both fire) | RESOLVED — works | Every session SprintBias starts on Claude Code (`crew`, `work`, `chat`, `plan think`, `polish`, and any run through `sprintbias_run` / `sprintbias_run_interactive`) gets the `CREW_HANDOFF_TOKENS` count from an inline `--settings` hook, `handoff.py --hook-handoff`, which reads the main session's `transcript_path` from the hook event, so it needs no watcher or `--name` record and works under headless `-p`; one note per launch, a subagent's event gets none. Grok Build, emit mode, a missing `python3` and `CREW_HANDOFF_TOKENS=0` get no hook; the session judges its own window (proven with a stub CLI in `test-session-handoff.sh`; a live headless `-p` hook delivery is the open signoff on #516). A crew lead and member hand off in place on every CLI and terminal (#787): the note names the command that starts the fresh session, and the lead's resumes from the plan's `## Crew`. Proven 2026-10-25 with `claude -p --model haiku` runs: a hook dumping stdin; a subagent transcript read live (14431 tokens) and a note handed to that subagent alone; and a project hook plus a `--settings` hook both firing. A subagent may treat hook text as an untrusted tool result, so the note says it comes from SprintBias. Auto-compaction seen from ~200k to ~385k on opus-5-5. The mark is half the session's window, read at launch from the resolved model id (`sprintbias_context_window` / `sprintbias_handoff_mark`, #619): a `[1m]` suffix or a table id (`opus`, `claude-opus-5`, `claude-opus-5-*`) is 1M, everything else (empty and unknown included) 200k; a number in `CREW_HANDOFF_TOKENS` pins it. The hook event and the transcript carry no window; the run's `result` event does (`contextWindow`), too late to set the mark. Proven 2026-11-17: #618's `opus` worker reported `contextWindow: 1000000`, so `opus` sits in the table at 1M; other Claude ids stay 200k until a run proves more. Unproven: merge with hooks in the user's own `~/.claude/settings.json` (project-level merge is proven) |
| KK-47 | Claude Code (opus-5-5): a headless read-only fan-out runs. `claude -p` with `--permission-mode plan` and `--allowedTools Read,Grep,Glob,Task,Agent` launches parallel `Agent` subagents that read and return; nothing is written. The claude profile's exec builder passes `--append-system-prompt` beside `-p`, so a headless caller may split its brief between the two, and every `sprintbias_run_interactive` command's one-shot fallback with no TTY (`chat`, `start`, `crew`, the `help` AI fallback, and the rest) still sends its opening message (#799, `test-turn-limit.sh`) | RESOLVED — works | Proven with `plan-why.sh` (deleted in #710: no caller once `plan check` went passive in task 505); a future headless read-only fan-out starts from this row. Proven 2026-11-09 on a fixture: one hang-up diagnosed from its work log in 23s; two hang-ups ran as two subagent transcripts (`subagents/agent-*.jsonl`) and both causes came back proven. Grok Build: a headless read-only fan-out is unproven |
| KK-48 | Claude Code status line and Stop hook: `statusLine` `{type: command, command}` in `~/.claude/settings.json` (or `$CLAUDE_CONFIG_DIR`) pipes JSON with `session_id`, `cwd`, `workspace.*`, `model.*`, `cost.total_cost_usd`, `context_window.used_percentage` (a float, absent before the first call), and no session name; the name comes from `sessions/<pid>.json` matched by `sessionId` (KK-46). A `Stop` hook's stdin carries `session_id` | RESOLVED — works | `./setup.sh` offers it (`shell/statusline.sh`, `shell/reply-done.sh`, `scripts/shell_ai.py`). Proven by the maintainer's own Claude-only scripts in daily use; the shipped pair is unit-tested on fixtures (`test-shell.sh`). Install merges with the user's `~/.claude/settings.json` keys and hooks |
| KK-49 | A harness-started agent obeys the project's `PreToolUse` hook. Claude Code (2.1.322) under `claude -p --dangerously-skip-permissions` loads `.claude/settings.json` hooks; exit 2 blocks the tool call. Grok Build (1.0.77) under `grok -p --always-approve` skips project hooks (`.grok/hooks/*.json`) in an untrusted folder and runs them once the folder is trusted (`--trust` or `/hooks-trust`) | RESOLVED — works | Proven 2026-11-12 through `sprintbias_run --skip-permissions` in scratch sandboxes: a `"*"` matcher hook that blocks commands naming `SB_HOOK_MARKER`. Claude (haiku): blocked. Grok untrusted: allowed, hook never fired. Grok `--trust` (passed through the profile): blocked; the trust grant lands in `~/.grok/trusted_folders.toml`. The profiles never add `--trust` (it also turns on repo MCP, LSP, instructions); `audit.md` tells Grok users to trust the folder; `test-cli-hooks.sh` fails any flag that drops hooks. Unproven: the same through `./sprint.sh work` and `crew` (task 543 Signoff) |

---

## Known unknowns (KU)

Prefer mapping open items to a task or smoke step. When resolved, re-stamp and
shorten the note — keep the row for grep stability.

### Tools & IDs

| ID | Question | Stamp | Owner / notes |
|----|----------|-------|---------------|
| KU-01 | Live shell tool id | RESOLVED — works | `bash` on Grok Build 1.0.92 (2026-11-27); the old ids warn and drop the allowlist |
| KU-02 | Core Claude-name → Grok-id map for Read/Edit/Write/Bash/Grep/Glob | RESOLVED — works | #291 + unit tests |
| KU-03 | Do MCP meta-tools remain available under `--tools` allowlist? | STILL OPEN | Probe in smoke or dedicated note |
| KU-04 | Does interactive Grok honor tool restriction? | RESOLVED — works | Headless-only per product docs |
| KU-05 | Permission-rule prefixes vs neutral `permissions` string | RESOLVED — works | #296 (`smoke-grok-spine.sh`): `--skip-permissions` → `--always-approve`, else `--permission-mode <value>` (KK-18b) |
| KU-06 | Is fail-open / soft-fail on bad allowlist too loud? | RESOLVED — works | Invalid ids can still allow shell; document, don’t assume strict |

### Subagents & emit

| ID | Question | Stamp | Owner / notes |
|----|----------|-------|---------------|
| KU-10 | Real Grok session: multi-task emit calls `spawn_subagent` N times? | STILL OPEN | #292 proved the wording only; needs a live Grok dogfood (KK-28) |
| KU-11 | Fan-out parallel vs serialized? | STILL OPEN | Throughput; live Grok dogfood (KK-28) |
| KU-12 | Can gate workers use pure `explore`? | RESOLVED — does not / WONT | Gate needs Edit + `git mv`; stay GP (#293) |
| KU-13 | Does `capability_mode: read-write` allow shell for moves? | RESOLVED — does not / WONT | No mode grants edit+shell; seam documents this |
| KU-14 | Do children inherit parent MCP / project rules? | STILL OPEN | Live Grok dogfood (KK-28) |
| KU-15 | Worker calls `spawn_subagent` anyway — depth error text? | STILL OPEN | Every fan-out's worker instruction carries `sprintbias_subagent_no_nest` (#292, #800); the depth error text is unseen |
| KU-16 | Is `plan` subagent type useful for plan think / authoring? | DEFER | All roles stay `general-purpose` (KK-27) |
| KU-17 | Claude still passes `Agent` in TOOLS=; Grok map strips it | RESOLVED — works | Emit ignores tools |
| KU-18 | Unsolicited child spawn on single headless work? | STILL OPEN | #296 checked argv only; not observed live |
| KU-19 | Can parallel agents message each other? Claude Code interactive: `ListAgents` / `SendMessage`. Headless exec workers: TOOLS has no messaging tool, and a `-p` session's visibility to `ListAgents` is unproven. Grok Build: no inter-session messaging found; `--name` is dropped | STILL OPEN | `sprintbias_parallel_rule` coordinates through doing/ task files (**Touching:**) and asks for messages only "when your tools can". Prove before adding messaging tools to work's TOOLS |
| KU-19a | Can bare `./sprint.sh crew` see a Grok Build member as running outside tmux? `sprintbias_crew_live` and `handoff.py` read Claude Code session records only: `~/.claude/sessions/<pid>.json` (or `$CLAUDE_CONFIG_DIR/sessions`) plus the matching transcript under `projects/`. Whether Grok Build writes a comparable per-session record is unknown | STILL OPEN | Claude Code: works (#396, #717). A Grok Build member reads running only from its live `crew up` tmux window. Lead: Grok writes `~/.grok/sessions/<url-encoded cwd>/<id>/signals.json` with `contextTokensUsed` and `contextWindowTokens`; unproven whether it updates live, and `--name` is dropped, so no session→member match yet. Crew handoff falls back to the self-estimate on Grok |
| KU-19b | Can plan check see a live Grok Build crew member? `sprintbias_crew_live` (`lib.sh`, read by `sprintbias_task_held_live`) matches a member by name, cwd and live pid in Claude Code's session registry only: `$CLAUDE_CONFIG_DIR/sessions` or `~/.claude/sessions`. A Grok Build member's `doing/` claim with no live `work` run journal therefore reads `stalled` once the file sits untouched past `STALL_MIN` (config key, 15 minutes; env `SPRINTBIAS_STALL_MIN` for one run), and its plan reads blocked, while the member is still working. `work` reports a stalled claim with **Crew** set and never resumes it, so a live Grok member never gets a second worker | STILL OPEN | Ties to KU-19a: needs a Grok per-session record with a name match. A `work` run is unaffected (its run journal holds the claim). Until then on Grok: the member saves its task file (a `## Notes` line) within `STALL_MIN` (15) minutes, or the lead raises `STALL_MIN` (or `SPRINTBIAS_STALL_MIN` for one plan check); read a Grok `stalled` against the plan's `## Crew` board before acting. Found by the plan 38 checker gating #507 (#523). A `work` run's journal (`session_started`, #689) holds its claim on any provider; a member started by hand outside a harness command, and plan check's `stalled`, stay open here |

### Models

| ID | Question | Stamp | Owner / notes |
|----|----------|-------|---------------|
| KU-20 | More than `grok-4.5` soon; list reliability | RESOLVED — works (today) | `config models` → `grok models` |
| KU-21 | Cheap Claude model list from CLI? | RESOLVED — does not / WONT | Known aliases + see provider |
| KU-22 | Strongest tier defaults for all roles vs cheap work? | RESOLVED — works | Spine uses tier_model (strong default) |
| KU-23 | Which spine commands get per-invocation `--model`? | RESOLVED — works | `chat`, `plan`, `work`, `polish` (`help/_registry`); #295 |
| KU-24 | Empty `MODEL_WORK` gets tier default? | RESOLVED — works | `work` (WORK), the plan start gate (GATE) and the breaker (BREAK) use `sprintbias_tier_model` |

### Reliability & exec parity

| ID | Question | Stamp | Owner / notes |
|----|----------|-------|---------------|
| KU-30 | Grok resume on transient failure | DEFER | `cli/grok.sh` has no resume loop; open it when a smoke fails |
| KU-31 | Streaming-json progress narration for parity | RESOLVED — works (via messages stream) | Grok maps neutral `stream-json` → `streaming-messages-json`; work filter already understands assistant/result. One narrator (`sprintbias_stream_filter`) serves the sequential path and the parallel pulse (#691), and reads Grok's tool names (`search_replace`, `write`, `bash`) as Claude's (`Edit`, `Write`, `Bash`); unit-checked on both shapes in `test-live-progress.sh` (2026-11-28), live Grok run not yet observed. Native ACP `streaming-json` still unused for work |
| KU-32 | Wall-clock timeout for wedged Grok exec | DEFER | Grok has no per-attempt cap or retry loop, so `WORK_TIMEOUT` alone bounds a Grok session (KK-19d) |
| KU-33 | always-approve / permission-mode deny interactions | STILL OPEN | #296 proved the argv (`smoke-grok-spine.sh`); a live deny under each flag is unobserved |
| KU-34 | Leftover processes neither the run mark nor a recorded group reaches: on macOS an Apple binary whose marked parent has exited and that left its tool shell's group (`setsid`), any program that clears its environment and leaves its group, and every Grok Build leftover of that kind: Grok Build's tool-shell process shape (group, session, fds, a prefix hook) is unproven. On Claude, a `CLAUDE_CODE_SHELL_PREFIX` the person set in a settings file's `env` replaces the run's (proved live 2026-11-25: settings `env` wins over the process environment), which turns the group record off for them | STILL OPEN | KK-19c holds what is proved for Claude (#639) |

### Setup, install, dual project

| ID | Question | Stamp | Owner / notes |
|----|----------|-------|---------------|
| KU-40 | Fresh setup → Grok: profile + tier correct every time? | COVERED by the 2026-08-10 install smoke (#362) | dual-provider-smoke.md → Facts kept |
| KU-41 | Flip Claude ↔ Grok mid-life without re-setup (config only)? | RESOLVED — works | `config set CLI` or `-g`/`-c` per run (#294); foreign pins coerce (KK-36); `smoke-live-dual-provider.sh` |
| KU-42 | plan start (now inside `work`) parity emit vs emit | RESOLVED — works | #296 (`smoke-grok-spine.sh`): the Grok gate fan-out names `spawn_subagent`, never the Task tool |
| KU-43 | plan start without `--commit-only` hang/cost under either provider | RESOLVED — works (process) | Use `--commit-only` when members READY |
| KU-44 | Grok Build status line and Stop hook, live: `[ui.status_line]` `type = "command"`, `command = "…"` in `~/.grok/config.toml` only (a project config cannot set it; read at startup), stdin JSON with `session_id`, `session_name`, `cwd`, `workspace.*`, `context_window.used_percentage` (whole number), `cost.total_cost_usd` (absent until priced). `Stop` hooks load from `~/.grok/hooks/*.json`, project `.grok/hooks/`, `config.toml` `[[hooks.Stop]]`, and `~/.claude/settings.json` (`[compat.claude] hooks`, on by default); hook stdin has camelCase keys plus snake_case `session_id`; user hooks run only in trusted folders. Sessions live under `~/.grok/sessions/<url-encoded-cwd>/<id>/summary.json` | STILL OPEN | From Grok's own docs (`~/.grok/docs/user-guide/25-status-line.md`, `10-hooks.md`) in the 2026-11-11 Grok check; live pipe unproven, including whether the status line's `session_id` equals the Stop hook's. The `./setup.sh` status line offer (`shell_ai.py install`) writes the Grok hook file (`~/.grok/hooks/sprintbias-reply-done.json`) only when the Claude one is not in `~/.claude/settings.json` or `[compat.claude] hooks = false`, so the hook never runs twice. Prove in #395's Signoff |

### Product & process for real projects

| ID | Question | Stamp | Owner / notes |
|----|----------|-------|---------------|
| KU-50 | Minimum smoke gate before a future plan ships both providers | COVERED | `smoke-live-dual-provider.sh`: a real `work` run per CLI (dual-provider-smoke.md) |
| KU-51 | Both CLIs on maintainer machine vs sequential smokes | RESOLVED — works (process) | Sequential OK |
| KU-52 | Tag Grok-only vs core product bugs | DEFER | Convention later |
| KU-53 | Week of `CLI=grok` dogfood after plan 11 | DEFER | Human |
| KU-54 | Hard-coded Claude-only user-facing strings left? | RESOLVED — works | Interactive copy dual-named; re-grep on renames |

---

## Unknown unknowns (UU) — watchlist only

We cannot list them. We list **where** they usually appear. Append under
**Surfaced unknowns** when smoke or real projects hit them.

| Where | What often hides there |
|-------|------------------------|
| First interactive `chat` on Grok TUI | Prompt size, rules load, permissions prompts, quit/save |
| First multi-task emit `work` | Orchestrator ignoring spawn; partial moves; context blowups |
| First headless long `work` run | Hang, auth expiry, rate limits, partial writes |
| Fresh `setup.sh` on empty repo | Missing profile, PATH, config defaults, instruction offer |
| Switching models mid-session | Stale env, wrong tier default |
| Gate on messy real tasks | False BLOCKED, tool denial, dependency edges |
| Subagent + MCP + permissions combo | Child missing tools parent had |
| Git mv / dirty tree under agent | Move failures, partial lifecycle |

---

## Surfaced unknowns

- 2026-08-07 — Grok `work` exec died immediately: `invalid value 'stream-json'` and (next) unexpected `--verbose`. Root cause: `work.sh` hardcoded Claude CLI flags; Grok profile passed them through. Fix: neutral `stream-json` contract + profile maps (KK-19b); unit Test 15.

- 2026-10-13 — Claude `work` runs looked hung: the profile buffered raw stream-json until the CLI exited, so `docs/tmp/log-work-*.json` stayed 0 bytes and only dots showed. Fix: live pass-through via `tee` (KK-19b); work samples each log for status lines.

Append as smoke and real projects hit them.

Format: `- YYYY-MM-DD — short description — disposition (NEW TASK / DEFER / fixed / documented)`

- 2026-07-30 — Grok `--tools` with **invalid** tool id still allowed shell (soft fail). Disposition: documented in #291 / KK-13 / KU-06.
- 2026-07-30 — Product docs disagree on shell id (`run_terminal_cmd` vs `run_terminal_command`); both work live. Disposition: #291 pinned both aliases; Grok Build 1.0.92 takes `bash`, and both now map to it (KK-19).
- 2026-08-10 — Easy Button install smoke (#362, v0.0.81) found **no** provider-tier divergence beyond the intended model defaults: both doors install identically (109 files, `All Checks Passed`) and differ only in the `CLI=`/`PROVIDER=` pair. Offline spine confirmed the pair *resolves*: Claude tree → all roles **`opus`** (tier default); Grok tree → all roles **`grok-4.5`** (tier default). `newtask`/`status` output is identical across doors. Scaffold branches (user-owned `DOCUMENTATION.md` → `SPRINTDOCUMENTATION.md`, silent prepend, same-version re-run) are provider-independent. Disposition: documented in `dual-provider-smoke.md` → Last dry run; nothing new to open.
- 2026-08-10 — Marker shape is not uniform and that is intentional: SprintBias-owned files (`GETSTARTED.md`, the manual) carry an opening `<!-- SprintBias v… -->` stamp only, while prepend targets (`CLAUDE.md`, `AGENTS.md`, `README.md`, `.gitignore`) carry the paired `<!-- end SprintBias -->` wrapper. A marker check that expects both lines everywhere will false-positive. Disposition: documented in `dual-provider-smoke.md`.
- 2026-08-20 — `promote --audit` (#373) adds a new AI *acceptance* pass: one judge per `review/` task (Success-criteria sign-off → `done/` with `--move`), riding the same emit fan-out family as `work`/`gate`/`polish` (KK-20/21 wording, `sprintbias_subagent_*` helpers) and a new **`ACCEPT`** model role registered in `model.sh` `KNOWN_ROLES`. Read-only judge (no Edit tool). Provider-independent by construction — no new tier fork. Disposition: documented here + `claude-`/`grok-provider-tier.md`; nothing to open.
- 2026-09-03 — **A Claude exec crash was laundered into a "badly defined task" and parked in `blocked/`** (real-project failure, one task worked via a SprintBias install). Chain: the Claude CLI exited **0** while its result JSON reported `is_error:true, subtype:error_during_execution` (the mid-response-drop signature). `cli/claude.sh` detected `failed=1` but its retry gate was an **allowlist** — `error_during_execution` matched no transient pattern, so it neither retried nor surfaced; the terminal `return "$rc"` handed back **0**. `work.sh:_route_result` saw rc=0 + no `## Completed` and took the only remaining branch — stamped `incomplete`, moved to `blocked/` — which reads as "a human owes a decision" and caused a misdiagnosis. A **second, independent** hazard killed the rest of that queue: a resumed session finished its own move to `review/`, then `_route_result` (assuming `doing/`) called `move_file` on the vanished path and aborted the whole run under `set -e` (the call site was unguarded, unlike `_run_task`). Fixes: (1) claude.sh never returns 0 when `failed=1` — a 0-exit `is_error` is promoted to non-zero so it routes as the failure it is; (2) retry is now a **denylist** — resume unless fatal (KK/auth) or a deterministic cap (`_SPRINTBIAS_NONRETRY_RE`: turn/budget/flag), so a novel crash string retries once instead of dying silently; (3) `_route_result` is location-aware and crash-safe — it resolves where the file actually is, trusts a terminal folder the run already reached, never moves onto a missing path, and always returns 0; (4) a crash stays in `doing/` (the resumable state) stamped `failed` with a resume command instead of `blocked/`; (5) a run-level JSONL journal (`docs/tmp/run-work-*.jsonl`) records the plan and every task transition. Claude-profile-specific: Grok omits the resume loop and has no `is_error` key, so nothing to port there. Disposition: fixed (docs/); unit-tested (classification + `_route_result` crash-safety under `set -e` + journal JSON validity). The journal's use is closed by #382 (2026-10-27 entry); `loop` is retired into `work`.
- 2026-08-27 — **Grok buffered `--output-format json` is NOT Claude-shaped** (resolves the audit-364 known unknown). Verified against a real captured log: the result object carries `text` (the answer, where Claude uses `result`), `stopReason` (`end_turn` on clean completion, `cancelled` on max-turns exhaustion — where Claude uses `is_error` + `subtype`), and Claude-compatible `num_turns` / `total_cost_usd`. **There is no `is_error`/`subtype` key**, so the old Claude-shaped fallback read *every* Grok run — including a max-turns abort — as `finished`. Max-turns surfaces as `stopReason: cancelled` plus `Error: max turns reached` on stderr (which every SprintBias call site suppresses via `2>/dev/null`), so the log's `stopReason` is the only surviving signal; a genuine mid-run error shape was not observed (still a minor UU). Fix (#368): Grok owns `profile_interpret_run` in `cli/grok.sh` — maps `cancelled → max_turns`, normal stops → `finished`, other non-empty stops → `error`, reads verdict from `text`. Locked live: `grok -p … --output-format json` returns `{text, stopReason, num_turns, total_cost_usd, …}`. Disposition: documented; `cancelled`-vs-real-error disambiguation deferred (rc not threaded to the interpreter today).
- 2026-11-27 — **A deciding session ends with one fenced JSON result** (#684). The gate, breaker, promote's done check and polish audits ask for `{"verdict": …, "summary": …}` as the final message's last fenced block (build.md ## Session result); `sprintbias_session_result` (lib.sh, its pick in `scripts/session-result.py`) reads it from `SPRINTBIAS_RUN_VERDICT_TEXT`, which each profile fills from its own result object: Claude's `result`, Grok's `text` (buffered) or `result` (stream), and for an unknown CLI the default profile now unwraps the last JSON line carrying `result` or `text`, else the raw stdout. The `VERDICT:` greps (`sprintbias_parse_verdict`, promote's NOT-DONE scrape) and the `## Summary` scrape in `cli/claude.sh` / `cli/grok.sh` are gone. Unproven: a live run under each CLI routing by its JSON result (the signoff on #684). Disposition: built (docs/); unit-tested with stub CLIs (`test-session-result.sh`).
- 2026-12-02 — **The worker ends with the shared JSON result too** (#694). `work.sh` asks for `REVIEW` or `DECISION` (`sprintbias_result_contract`) and reads it with `sprintbias_session_result` from the worker's stream-json log, so both providers' result objects route a task the same way. Each solo session's verdict is noted per run (`docs/tmp/.result-<task>-<pid>`); a missing one in doing/ gets one resume, then `incomplete`; a task in review/ lands without one (journal `result_missing`); a batch member routes by its file unless its solo resume returns a result. Unproven: a live `work` under each CLI routing by its JSON result (the signoff on #694). Disposition: built (docs/); unit-tested with stub CLIs (`test-session-result.sh`, `test-work-landing.sh`, `test-work-pipeline.sh`).
- 2026-12-11 — **One python3 start reads a session result** (#882). Each profile's read (Claude, Grok, the default) ends in `emit()` in `scripts/result_pick.py`, which also picks the final message's fenced JSON result (`session_pick`), so `sprintbias_session_result` reads it from the profile's read without its own start; `scripts/session-result.py` stays for a text that did not come from that read. `sprintbias_interpret_run` saves each read beside its log (`.read-<log name>`, keyed by the log's size and the run's exit code), so the session's own journal line, the job and the scheduler share one read; a new session on the log drops it. Claude's retry classifier (`_SPRINTBIAS_RESULT_PARSE_PY`) starts only for a failed exit or a log holding `"is_error": true`. On macOS a leftover sweep reads one process list, shared by every mark and the tool-shell group record, and reads the environment of the young orphans only (parent launchd or gone): a swept run has ended, so whatever it left is such an orphan or under one. Disposition: built (docs/); unit-tested with stub CLIs (`test-session-result.sh`, `test-work-landing.sh`, `test-work-parallel.sh`).
- 2026-11-29 — **`plan-why.sh`, `ai/plan-why.md` and the `AUDIT` model role deleted** (#710). Nothing called plan-why after `plan check` went passive; `MODEL_AUDIT` joins setup.sh's dead-key strip. KK-47 stays as proven Claude behavior. No tier fork changes. Disposition: documented here; nothing to open.
- 2026-11-29 — **`gate`, `polish --code` and `promote --audit` retired** (#708). The `CODE_AUDIT` and `ACCEPT` model roles and the `accept` subagent role go with them; `work <id>` gates an unvetted next/ task through gate-lib.sh, the same fan-out family as `plan start`. No tier fork changes. Disposition: documented here + `claude-`/`grok-provider-tier.md`; nothing to open.
- 2026-10-27 — **`work` and `loop` route off the structured run outcome, not exit code + grep** (#382). Root cause: `_SPRINTBIAS_INTERPRET_PY` (claude) and the `lib.sh` fallback ran `json.loads` on the whole log, and `work` writes a multi-line stream-json log, so every `work` run read as `finished`; `work` therefore routed on rc + a `## Completed` grep, which cannot tell a crash from a turn cap, a spent budget, or a clean run that forgot its write-up. Verified live: a spent `--max-budget-usd` run ends with `{"type":"result","subtype":"error_max_budget_usd","is_error":true,"result":null,"errors":["Reached maximum budget ($…)"],"terminal_reason":"budget_exhausted"}` and exit 1 — and the old `_SPRINTBIAS_NONRETRY_RE` (`max-budget`, hyphen) missed it, so a spent budget was retried. Grok's `streaming-messages-json` (what `work` asks Grok for) also ends in a Claude-shaped `"type":"result"` event with `is_error`/`subtype` (seen live on a not-logged-in run: `subtype: error_during_execution`; a logged-in Grok stream result was not observed — Grok was not signed in on the test machine). Fixes: (1) one shared pick, `_SPRINTBIAS_RESULT_PICK_PY` in `lib.sh`: the LAST `"type":"result"` event of a stream (so a retried run reads its final attempt), else the buffered object; a stream with no result event → `error`; plain text → `finished`; subtype `error_max_budget*` → new outcome `budget`; the claude, grok and fallback readers and claude's retry parse all use it; (2) the retry gate decides "do not retry" from the result's `subtype` when there is one (`error_max_turns`, `error_max_budget*`), so an `error_during_execution` whose text mentions "budget" is still resumed; the text pattern now covers only runs that died with no result; (3) `work` routes on `SPRINTBIAS_RUN_OUTCOME`: finished + `## Completed` → `review/`; finished without it → one inline resume with a nudge, then `doing/` stamped `incomplete`; worker `**Result**: blocked` → `blocked/`; `budget` → `blocked/` stamped `budget` (never resumed); `error`/`no_start`/`max_turns` → `doing/` stamped `failed`, queue stops. `blocked/` now means only "a person owes a decision"; (4) every `work` run resumes dead-run `doing/` tasks first; liveness comes from the run journal (`pid` on the `run` event, `run_end` on exit; a live pid that is not a `work.sh` counts as dead), so two overlapping runs never take each other's task, and `work <id>` resumes a dead-run task without `--force`; (5) `loop` lost both `doing/` handlers (startup re-queue, per-pass sweep to `blocked/`): it scores each pass from the journal it hands `work`, and holds a task that stops short twice in one loop run (a second `failed` also stops the loop). Note: under `work`, the log also holds the provider banner line, so a CLI that exits before streaming reads `error`, not `no_start`; both route the same. Disposition: fixed (docs/); unit-tested (`test-run-interpret.sh`, `test-proof.sh` sequential + parallel, `test-work-resume.sh`, `test-dep-work.sh`); live budget route proven on Claude. `loop` is since retired into `work`.

- 2026-11-18 — A `work` run (#478) ended with exit 124 and left a full suite running 74 minutes later. The 124 came from `cli/claude.sh`'s per-attempt wall-clock cap (`SPRINTBIAS_ATTEMPT_TIMEOUT`, 1800 s, GNU `timeout`): the worker started the suite with `nohup bash -c '…' &` and then waited on it, so the stream never ended; each attempt hit the cap, was resumed, and the third returned 124 (log: "Attempt exceeded 1800s wall-clock cap (wedged stream) (attempt 2/3)"). The suite survived because its shell left the CLI's process group and session (KK-19c). Disposition: fixed (#629: run mark + cleanup on every end); a 124 from `work` can mean this cap as well as a work time limit. The cap is now silence on the stream (KK-19d, #649).
- 2026-11-19 — A healthy `work` session (#647, 6e41b9aa) was killed at 30:00 by the per-attempt wall-clock cap mid five-run test loop, while its stream still sent `tool_progress` heartbeats every 30 s; the kill read as transient and the resumed session lost the command. Disposition: fixed (#649: the limit is silence on the stream, KK-19d).

- 2026-11-10 — plan check's `stalled` reading (`sprintbias_crew_live`) sees Claude Code sessions only, so a Grok Build crew member's claim reads `stalled` after `SPRINTBIAS_STALL_MIN` and its plan blocked while it works. Found by the plan 38 checker gating #507. Disposition: documented (KU-19b, #523); open with KU-19a.

---

## Related code & tests

| Area | Path |
|------|------|
| Grok profile / tool map | `docs/sprintbias/cli/grok.sh` |
| Claude profile | `docs/sprintbias/cli/claude.sh` |
| Fallback profile | `docs/sprintbias/cli/default.sh` |
| Shared helpers | `docs/sprintbias/lib.sh` |
| Run-mark tool shell | `docs/sprintbias/scripts/tool-shell.sh` |
| Session JSON result pick | `docs/sprintbias/scripts/result_pick.py` (`session_pick`, `emit`), `docs/sprintbias/scripts/session-result.py` |
| Handoff hook | `docs/sprintbias/scripts/handoff.py` |
| Capability matrix | `docs/sprintbias/guides/provider-capabilities.md` |
| Model CLI | `docs/sprintbias/scripts/config.sh` |
| Unit tests | `docs/tests/test-grok-provider.sh` |
| Grok spine smoke (stub CLI) | `docs/tests/smoke-grok-spine.sh` |
| Emit / matrix smoke | `docs/tests/test-command-matrix-smoke.sh` |
| Dual-provider smoke | `docs/guides/dual-provider-smoke.md`, `docs/tests/smoke-live-dual-provider.sh` |
| First burn log | `docs/tasks/done/298-inventory-known-knowns-and-known-unknowns-for-dual.md` |
