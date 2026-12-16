#!/usr/bin/env bash
# lib-proof-command.sh — shared setup for test-proof-command.sh and
# test-proof-command-lock.sh: counters and asserts (ok, bad, has, lacks, eq,
# note), a sandboxed install-shaped board at $B with ok.sh, bad.sh and
# flaky.sh test scripts and the bug template, and the task / f / proof /
# proven / nproof / runs / bugs / setcfg helpers. Source it inside the
# script's counted ( … ) section. fixes / nfix read the fix tasks the fix pass
# files. Dev-only (does not ship).
# shellcheck disable=SC2034  # PASS, FAIL and TODAY are read by the caller
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test


ROOT="$REPO"
PASS=0; FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()  { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (expected '$3' in: $2)"; fi; }
lacks(){ if grep -qF -- "$3" <<<"$2"; then bad "$1 (did not expect '$3')"; else ok "$1"; fi; }
# note NAME FIX — FIX's ## Test log holds one dated "again" note from the fix pass.
note() { if sed -n '/^## Test log/,$p' "$2" | grep -qE "^- $TODAY · fix pass: \`.*\` flaky: .* again:\$"; then ok "$1"; else bad "$1 (no dated note in: $(sed -n '/^## Test log/,$p' "$2"))"; fi; }
eq()   { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (got '$2', want '$3')"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
B="$TMP/board"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done} "$B/docs/plans" "$B/docs/tests" "$B/sub/dir"
cp -R "$SB_SRC/docs/sprintbias" "$B/docs/sprintbias"
rm -f "$B/docs/sprintbias.local.conf"
cp "$SB_SRC/sprint.sh" "$B/sprint.sh"
git -C "$B" init -q
printf '#!/usr/bin/env bash\necho green "$@"\n' > "$B/docs/tests/ok.sh"
printf '#!/usr/bin/env bash\nfor i in $(seq 1 30); do echo line$i; done\necho "\\`\\`\\`"\nexit 7\n' > "$B/docs/tests/bad.sh"
TODAY="$(date +%Y-%m-%d)"
mkdir -p "$B/docs/bugs"; cp "$SB_SRC/docs/bugs/.TEMPLATE-bug.md" "$B/docs/bugs/"
# Fix tasks the fix pass files take ids far above the fixtures' own.
cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$B/docs/tasks/"; printf 'TASK_ID=900\n' > "$B/docs/sprintbias.state"
# flaky.sh NAME N [vary]: fails (exit 4) its first N runs, counted in docs/tmp/NAME, with the
# same failure lines each run; vary adds the run number, so each failure differs.
printf '#!/usr/bin/env bash\nmkdir -p docs/tmp; n=$(cat docs/tmp/$1 2>/dev/null || echo 0); echo $((n+1)) > docs/tmp/$1\nif [ "$n" -lt "$2" ]; then for i in $(seq 1 25); do echo "flake$i"; done; [ -n "${3:-}" ] && echo "run $n"; exit 4; fi\necho steady\n' > "$B/docs/tests/flaky.sh"
runs() { cat "$B/docs/tmp/$1" 2>/dev/null || echo 0; }
bugs() { ls "$B"/docs/bugs/[0-9]*.md 2>/dev/null | grep -c . || true; }
# fixes ID -> the fix tasks filed on #ID, one path per line; nfix ID counts them.
fixes() { ls "$B"/docs/tasks/*/[0-9]*-fix-"$1"-*.md 2>/dev/null || true; }
nfix() { fixes "$1" | grep -c . || true; }
setcfg() { printf '%s\n' "$1" > "$B/docs/sprintbias.local.conf"; }

task() {  # task FOLDER ID TESTS [BODY]
    printf '# Task %s: t\n\n**Depends on**: none\n**Tests**: %s\n\n## Done when (automated)\n\n- [ ] x\n%s' \
        "$2" "$3" "${4:-}" > "$B/docs/tasks/$1/$2-t.md"
}
f() { printf '%s' "$B/docs/tasks/$1/$2-t.md"; }
proof() { (cd "$B/sub/dir" && bash ../../sprint.sh proof "$@" </dev/null 2>&1); }
proven() { (cd "$B" && source docs/sprintbias/lib.sh && sprintbias_has_proof "$1"); }
nproof() { grep -c '^\*\*Proof\*\*:' "$1" || true; }
