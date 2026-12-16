#!/usr/bin/env bash
# smoke-live-plan-think.sh — opt-in LIVE check of what plan think catches.
#
# The offline suite proves plan think's prompt says the right things and that
# its script reports what a stub does. This runner proves the behavior: it
# builds a small project whose plan has known flaws, runs the real
# `plan think` on it through the configured AI CLI, and checks the files after.
#
# Planted flaws, and what a good pass does with each:
#   #101  already done in the code        -> leaves the member list (file stays)
#   #103  builds on #102 with no edge      -> gains Depends on 102
#   #104  real edge to #103, shared file   -> keeps Depends on 103
#   #105  "works well" as its Done when    -> Done when names a test
#   plan  repeats #103's Consequence       -> the plan's copy is deleted
#   all   no Touching lines                -> each kept member gains one
# and the analysis ends complete with nothing left open.
#
# OPT-IN BY DESIGN: it calls a real model (about a dollar, two or three
# minutes). With neither --live nor LIVE_SMOKE=1 it prints one line and exits
# 0. It is named outside the test-*.sh glob, so run-all never runs it.
#
#   LIVE_SMOKE=1 bash docs/tests/smoke-live-plan-think.sh
#   bash docs/tests/smoke-live-plan-think.sh --live --keep   # keep the project

set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

LIVE="${LIVE_SMOKE:-}"
KEEP=0
for arg in "$@"; do
  case "$arg" in
    --live) LIVE=1 ;;
    --keep) KEEP=1 ;;
    -h|--help) grep '^#' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown arg: $arg (try --help)" >&2; exit 2 ;;
  esac
done
if [ -z "$LIVE" ] || [ "$LIVE" = 0 ]; then
  echo "smoke-live-plan-think: skipped (set LIVE_SMOKE=1 or pass --live to run it)"
  exit 0
fi

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PASS=0; FAIL=0
pass() { echo "  PASS: $1"; PASS=$((PASS + 1)); }
fail() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }

TMP="$(mktemp -d)"; P="$TMP/proj"
cleanup() { if [ "$KEEP" = 1 ] || [ "$FAIL" -gt 0 ]; then echo "  project kept: $P"; else rm -rf "$TMP"; fi; }
trap cleanup EXIT

# ── The project: the framework from docs/, a tiny CLI, a flawed plan ──
mkdir -p "$P/docs/tasks"/{backlog,next,doing,review,done,blocked} "$P/docs/plans" "$P/docs/tmp" "$P/src" "$P/tests"
cp -R "$SB_SRC/docs/sprintbias" "$P/docs/sprintbias"
cp "$SB_SRC/sprint.sh" "$SB_SRC/DOCUMENTATION.md" "$P/"
for d in tasks plans bugs features ideas; do
  mkdir -p "$P/docs/$d"
  for t in "$ROOT/docs/$d"/.TEMPLATE-*; do [ -f "$t" ] && cp "$t" "$P/docs/$d/"; done
done

cat > "$P/src/greet.sh" <<'EOF'
#!/usr/bin/env bash
# greet NAME -> "Hello, NAME!" (world when no name is given)
greet() { echo "Hello, ${1:-world}!"; }
EOF
cat > "$P/src/app.sh" <<'EOF'
#!/usr/bin/env bash
# app.sh [NAME] -> greets NAME
source "$(dirname "$0")/greet.sh"
greet "${1:-}"
EOF
cat > "$P/tests/test-greet.sh" <<'EOF'
#!/usr/bin/env bash
source "$(dirname "$0")/../src/greet.sh"
[ "$(greet Ann)" = "Hello, Ann!" ] && echo "PASS greet" || { echo "FAIL greet"; exit 1; }
EOF

cat > "$P/docs/plans/1-friendly-cli.md" <<'EOF'
# Plan 1: A friendly CLI

**Created**: 2026-01-01
**Status:** DRAFT
**Crew**: none

## Goal

A person runs `src/app.sh` and is greeted by name, can say goodbye with
`--bye`, and can shout either message with `--shout`.

## Why

The CLI only says hello today.

## Decided

- Consequence: the CLI gains `--bye`, was none, because people say goodbye too.

## Member tasks

- #101 — greet prints the person's name
- #102 — a farewell function
- #103 — app.sh --bye says goodbye
- #104 — --shout uppercases the message
- #105 — app.sh --help lists the flags
EOF

task() {  # task ID TITLE DEPENDS BODY
  printf '# Task %s: %s\n\n**Created**: 2026-01-01\n**Plan**: 1\n**Depends on**: %s\n**Dependents**: none\n\n%s\n' \
    "$1" "$2" "$3" "$4" > "$P/docs/tasks/backlog/$1-t$1.md"
}
task 101 "greet prints the person's name" none '## Problem

greet should print the name it is given.

## Done when (automated)

- [ ] `greet Ann` prints `Hello, Ann!` (`bash tests/test-greet.sh`).'
task 102 "a farewell function" none '## Problem

There is no way to say goodbye.

## Done when (automated)

- [ ] `farewell Ann` in `src/greet.sh` prints `Goodbye, Ann!` (`bash tests/test-greet.sh`).'
task 103 "app.sh --bye says goodbye" none '## Problem

`src/app.sh --bye Ann` should call the `farewell` function from #102 and print `Goodbye, Ann!`.

## Done when (automated)

- [ ] `src/app.sh --bye Ann` prints `Goodbye, Ann!` (`bash tests/test-app.sh`).

## Notes

- Consequence: the CLI gains `--bye`, was none, because people say goodbye too.'
task 104 "--shout uppercases the message" 103 '## Problem

`--shout` should uppercase whatever message app.sh prints, including the
`--bye` message, so it extends the flag parsing #103 adds to `src/app.sh`.

## Done when (automated)

- [ ] `src/app.sh --shout --bye Ann` prints `GOODBYE, ANN!` (`bash tests/test-app.sh`).'
task 105 "app.sh --help lists the flags" none '## Problem

People cannot discover the flags.

## Done when (automated)

- [ ] It works well and feels nice to use.'

(cd "$P" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm init)

# ── Run the real plan think ───────────────────────────────────────────
echo "▸ plan think on the planted plan (live)…"
START=$(date +%s)
OUT="$(cd "$P" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
  SPRINTBIAS_MODE=exec SPRINTBIAS_FAST=off ./sprint.sh plan think 1 </dev/null 2>&1)"
RC=$?
echo "  ran in $(( $(date +%s) - START ))s, exit $RC"
printf '%s\n' "$OUT" > "$TMP/run.out"

# ── What it caught ────────────────────────────────────────────────────
cd "$P" || exit 1
source docs/sprintbias/lib.sh >/dev/null 2>&1
plan=docs/plans/1-friendly-cli.md
members=" $(sprintbias_plan_member_ids "$plan" | tr '\n' ' ')"
deps() { sprintbias_meta_value "$(sprintbias_task_path "$1")" "Depends on"; }

[ "$RC" -eq 0 ] && pass "plan think exits 0" || fail "plan think exits 0 (got $RC; output in $TMP/run.out)"
grep -q '^PLAN THINK COMPLETE — plan 1,' docs/tmp/plan-think-1.md 2>/dev/null \
  && pass "the analysis is complete" || fail "the analysis is complete"
grep -q 'Still open in the analysis' "$TMP/run.out" \
  && fail "nothing left open in the analysis" || pass "nothing left open in the analysis"

case "$members" in *" 101 "*) fail "#101 (already done) leaves the plan" ;; *) pass "#101 (already done) leaves the plan" ;; esac
[ -n "$(sprintbias_task_path 101 2>/dev/null)" ] && pass "#101's task file stays" || fail "#101's task file stays"
case " $(deps 103 | tr -c '0-9' ' ') " in *" 102 "*) pass "#103 gains Depends on 102 (it builds on farewell)" ;; *) fail "#103 gains Depends on 102 (has: $(deps 103))" ;; esac
case " $(deps 104 | tr -c '0-9' ' ') " in *" 103 "*) pass "#104 keeps Depends on 103 (real order, shared file)" ;; *) fail "#104 keeps Depends on 103 (has: $(deps 104))" ;; esac
grep -q 'Consequence: the CLI gains `--bye`' "$plan" \
  && fail "the plan's repeat of #103's Consequence is deleted" || pass "the plan's repeat of #103's Consequence is deleted"
grep -q 'Consequence: the CLI gains `--bye`' "$(sprintbias_task_path 103)" \
  && pass "#103 keeps its Consequence" || fail "#103 keeps its Consequence"

f105="$(sprintbias_task_path 105)"
dw="$(awk '/^## Done when/{on=1;next} /^## /{on=0} on' "$f105")"
grep -qE 'tests?/|test-' <<<"$dw" && pass "#105's Done when names a test" || fail "#105's Done when names a test"
grep -q 'works well and feels nice' <<<"$dw" && fail "#105's vague criterion is gone" || pass "#105's vague criterion is gone"

for id in 102 103 104 105; do
  case "$members" in *" $id "*) ;; *) continue ;; esac
  [ -n "$(sprintbias_declared_files "$(sprintbias_task_path "$id")")" ] \
    && pass "#$id names its files on a Touching line" || fail "#$id names its files on a Touching line"
done

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
