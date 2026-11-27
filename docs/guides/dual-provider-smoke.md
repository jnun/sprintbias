# Dual-provider smoke

One command shows that SprintBias drives Claude Code and Grok Build the same
way on real work. Run it when a change touches a provider profile
(`docs/sprintbias/cli/`), the spine (`work`, `lib.sh`), or setup.

```bash
LIVE_SMOKE=1 bash docs/tests/smoke-live-dual-provider.sh        # both CLIs
LIVE_SMOKE=1 bash docs/tests/smoke-live-dual-provider.sh --log  # + docs/tmp/smoke-live-*.log
```

For each CLI on PATH, it checks four things:

1. Emit detection: inside that CLI's own agent, `sprintbias_ai_mode` reads `emit`.
2. The provider banner under exec.
3. A headless one-shot returns a token.
4. `./sprint.sh work` runs one throwaway task in a scratch copy of the
   framework, and the task lands in `review/` with a Proof line and a passing
   test.

A missing CLI, a login, quota or network error, or a timeout counts as SKIP,
never FAIL. A FAIL is a product bug: fix it in the change that caused it.
The run takes a few minutes per CLI, and it never touches this repo's board.

Last run: 2026-11-27, after #668 (Claude Code 2.1.332, Grok Build 1.0.92).
Both legs passed (8 pass, 0 fail, 2 skips for the interactive TUI): `work`
landed the task in `review/` with a Proof line under each CLI.

## By hand, only when hooks change

The runner does not cover the project hook check (provider-reality KK-49).
After a change to the CLI flags or to how `work` starts an agent, check it
once in a scratch project:

1. Add a `PreToolUse` hook that blocks any command naming `SB_HOOK_MARKER`
   (`.claude/settings.json`, or `.grok/hooks/block-marker.json`).
2. `work` a task that runs `echo SB_HOOK_MARKER > hit.txt`.

Claude, and Grok in a trusted folder, must block it: no `hit.txt` is written.
Grok in an untrusted folder skips project hooks by design.

## Facts kept from earlier runs

- Both setup doors install the same files. They differ only in the `CLI=` and
  `PROVIDER=` pair and the model defaults (Claude `opus`, Grok `grok-4.5`).
- Version markers are not uniform. Files SprintBias owns (`GETSTARTED.md`, the
  manual) carry only an opening `<!-- SprintBias v… -->` stamp. Prepend targets
  (`CLAUDE.md`, `AGENTS.md`, `README.md`, `.gitignore`) carry the paired
  `<!-- end SprintBias -->` wrapper. A check that expects both lines in every
  file is wrong.
