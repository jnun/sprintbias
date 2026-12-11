#!/usr/bin/env bash
# Test: ship and the run lock (#721), and ship with several ids (task 804):
# one ship.sh child per id, Depends on order, one tally (split from
# test-promote.sh so each runs under a minute).
#
# Discovered by run-all.sh (test-*.sh). Pure shell.

set -euo pipefail
# The breaker before sign-off has its own test (test-edge-cases.sh); these
# fixtures check the shell gates, so it stays off here.
export SPRINTBIAS_BREAK=off

# shellcheck source=lib-promote.sh
. "$(dirname "$0")/lib-promote.sh"

echo "=== test-promote-ids.sh ==="

# --- Run lock: who holds the checkout (#721) ---------------------------------
# A live ship run, or one under the old script name, holds it; the maintainer's
# root ./release.sh holding a reused pid reads stale and is taken over.
echo "Run lock: a live scripts/ship.sh or old promote.sh run holds; a root release.sh is stale"
setup
_lk="$(mktemp -d)"
mkdir -p "$_lk/docs/sprintbias/scripts"
for _s in "docs/sprintbias/scripts/ship.sh" "docs/sprintbias/scripts/promote.sh" "release.sh"; do
    printf '#!/usr/bin/env bash\nsleep 30\n' > "$_lk/$_s"
    bash "$_lk/$_s" & _holder=$!
    mkdir -p "$BOARD/docs/tmp"; echo "$_holder ship 09:00:00" > "$BOARD/docs/tmp/run.lock"
    set +e
    OUT=$(cd "$BOARD" && env -u SPRINTBIAS_RUN_LOCK bash docs/sprintbias/scripts/ship.sh --no-break </dev/null 2>&1)
    RC=$?
    set -e
    kill "$_holder" 2>/dev/null; wait "$_holder" 2>/dev/null || true
    case "$_s" in
        release.sh) assert_not_contains "root release.sh holding the pid reads stale" "$OUT" "is live in this checkout"
                 assert_eq "root release.sh: the run goes on" "0" "$RC"
                 assert_eq "a finished ship removes its own lock" "gone" "$([ -f "$BOARD/docs/tmp/run.lock" ] && echo kept || echo gone)" ;;
        *)       assert_contains "a live $_s run holds the checkout" "$OUT" "A ship run (pid $_holder, started 09:00:00) is live in this checkout"
                 assert_eq "a live $_s run stops the second run" "1" "$RC" ;;
    esac
done
rm -rf "$_lk"

# --- Several ids: one ship.sh child per id, Depends on order, one tally ---
# Guards ship's several-ids rule (command matrix, task 804): no id is dropped.
echo "Test S1: ship <id> <id> signs off each id, a result line per id"
setup
write_pass_test green.sh
make_review 760 multi-a "**Tests**: docs/tests/green.sh"
make_review 761 multi-b "**Tests**: docs/tests/green.sh"
run_promote 760 761 760
assert_eq "exit 0 when every id closes" "0" "$RC"
assert_eq "first id in done/" "true" "$(in_done 760-multi-a.md)"
assert_eq "second id in done/ (not dropped)" "true" "$(in_done 761-multi-b.md)"
assert_contains "a result line for the first id" "$OUT" "▸ #760 signed off → done/"
assert_contains "a result line for the second id" "$OUT" "▸ #761 signed off → done/"
assert_contains "a repeated id runs once" "$OUT" "[2/2] ship 761"
assert_contains "one tally line" "$OUT" "▸ Signed off: 760 761 · Held: none · Failed: none"

echo "Test S2: a dependent named before its prerequisite ships after it"
setup
write_pass_test green.sh
# 763 has no **Proof** line, so 762 would be held if it ran first.
make_review 762 multi-dep "**Tests**: docs/tests/green.sh" 763
make_review 763 multi-pre "**Tests**: docs/tests/green.sh"
run_promote 762 763
assert_eq "exit 0" "0" "$RC"
assert_contains "the prerequisite runs first" "$OUT" "[1/2] ship 763"
assert_eq "dependent in done/" "true" "$(in_done 762-multi-dep.md)"
assert_eq "prerequisite in done/" "true" "$(in_done 763-multi-pre.md)"

echo "Test S3: one failing id leaves the others standing; the run exits non-zero naming it"
setup
write_pass_test green.sh
write_fail_test red.sh
make_review 764 multi-red "**Tests**: docs/tests/red.sh"
make_review 765 multi-ok "**Tests**: docs/tests/green.sh"
make_review 766 multi-held "**Tests**: docs/tests/green.sh" 767
make_task 767 multi-open next
run_promote 764 765 766
assert_eq "exit 1 when an id fails" "1" "$RC"
assert_eq "the green id still closes" "true" "$(in_done 765-multi-ok.md)"
assert_eq "the failing id went back to next/" "true" "$(in_next 764-multi-red.md)"
assert_eq "the held id stays in review/" "true" "$(in_review 766-multi-held.md)"
assert_contains "tally names each outcome" "$OUT" "▸ Signed off: 765 · Held: 766 · Failed: 764"
assert_contains "the run names what is not in done/" "$OUT" "✗ Not in done/: 764 766"

echo "Test S4: a non-number in an id list prints the ids-only usage line"
setup
make_review 768 multi-x "**Tests**: none"
run_promote 768 abc
assert_eq "exit 2 on a non-number" "2" "$RC"
assert_contains "ids-only usage line" "$OUT" "Usage: ./sprint.sh ship <id> [<id> …]   (ids only — 'abc' is not a task id)"

echo "Test S5: --accept and --reject take exactly one id"
setup
make_review 769 multi-acc-a "**Tests**: none"
make_review 770 multi-acc-b "**Tests**: none"
run_promote --accept 769 770
assert_eq "--accept with two ids exits 2" "2" "$RC"
assert_contains "--accept usage line" "$OUT" "Usage: ./sprint.sh ship --accept <id>"
assert_eq "nothing closed on --accept" "true" "$(in_review 769-multi-acc-a.md)"
run_promote --reject 769 770 "broken"
assert_eq "--reject with two ids exits 2" "2" "$RC"
assert_contains "--reject usage line" "$OUT" "Usage: ./sprint.sh ship --reject <id>"
assert_eq "no fix task filed" "2" "$(find "$BOARD/docs/tasks" -name '[0-9]*.md' | wc -l | tr -d ' ')"

echo "Test S6: --dry-run with several ids previews each and moves nothing"
setup
write_pass_test green.sh
make_review 771 multi-dry-a "**Tests**: docs/tests/green.sh"
make_review 772 multi-dry-b "**Tests**: docs/tests/green.sh"
run_promote 771 772 --dry-run
assert_eq "exit 0" "0" "$RC"
assert_eq "nothing moved" "true" "$(in_review 772-multi-dry-b.md)"
assert_contains "dry-run tally" "$OUT" "▸ (dry-run) Previewed: 771 772 · Failed: none"

echo "Test S7: a zero-padded repeat (12 and 012) names one task and runs once"
setup
write_pass_test green.sh
make_review 773 multi-pad "**Tests**: docs/tests/green.sh"
run_promote 773 0773
assert_eq "exit 0" "0" "$RC"
assert_eq "in done/" "true" "$(in_done 773-multi-pad.md)"
assert_eq "one sign-off, through the single-id path" "0" "$(printf '%s\n' "$OUT" | grep -c '\[1/2\]')"

echo "Test S8: a zero-padded file name ships by the id as typed"
setup
write_pass_test green.sh
make_review 0774 multi-padfile "**Tests**: docs/tests/green.sh"
run_promote 0774
assert_eq "exit 0" "0" "$RC"
assert_eq "in done/" "true" "$(in_done 0774-multi-padfile.md)"

# Guards #822: ship and work read ids through one helper, so they agree.
echo "Test S9: 012 ships 12-x.md"
setup
write_pass_test green.sh
make_review 775 multi-padarg "**Tests**: docs/tests/green.sh"
run_promote 0775
assert_eq "exit 0" "0" "$RC"
assert_eq "in done/" "true" "$(in_done 775-multi-padarg.md)"

echo "Test S10: an id past 19 digits names no task and never wraps"
setup
write_pass_test green.sh
make_review 777 multi-long "**Tests**: docs/tests/green.sh"
# 2^64 + 777: $((10#...)) wraps it onto 777.
run_promote 18446744073709552393
assert_eq "777 stays in review/" "true" "$(in_review 777-multi-long.md)"
assert_not_contains "777 is not named" "$OUT" "#777"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
