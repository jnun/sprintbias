#!/usr/bin/env bash
# Each check is a string run by eval, so its $vars expand at check time.
# shellcheck disable=SC2016
# Test: work with several tasks in parallel prints, on each pulse, the plain
# lines each task's log gained, a quiet line for a silent task, and one
# provider banner for the run (part 5 of test-live-progress.sh).

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-live-progress.sh"

echo "Parallel tasks print their new lines on a pulse"
rm -f "$B"/docs/tasks/*/1*.md
task 201; task 202
LONG="$(printf 'Long words %.0s' $(seq 1 20))"
# 12 s of silence per session leaves the 5 s quiet mark room under load (the
# poll wakes every 3 s).
out="$(STUB_PAUSE=12 STUB_TEXT="$LONG" SPRINTBIAS_PROGRESS_SECS=1 work --jobs 2 --no-break)"
check "parallel path runs both"                '[[ "$out" == *"Running up to 2 task(s)"* ]]'
check "a pulse has a labelled run-clock header" '[ -n "$(grep -A1 -E "^  · at \+[0-9]+s$" <<< "$out" | grep "^    #20")" ]'
# #844: a Finished line shows the task's own time and AI time; the run's
# clock shows only labelled.
check "Finished shows own time, AI time, labelled run clock" \
    '[ "$(grep -cE "^▸ Finished 20[12]-thing-20[12]\.md \([0-9]+s, [0-9]+s AI · at \+[0-9]+s\)$" <<< "$out")" -eq 2 ]'
# The stub never writes ## Completed, so work resumes each task once: two
# sessions, two edits, each printed once by the pulse after it lands.
check "each session's edit shows once, in plain words" \
    '[ "$(grep -c "^    #201 edited CheckoutForm.tsx$" <<< "$out")" -eq 2 ] && [ "$(grep -c "^    #202 edited CheckoutForm.tsx$" <<< "$out")" -eq 2 ]'
check "a quiet task reads as working"          '[[ "$out" =~ "#201 working (quiet "[0-9]+"s)" ]]'
check "every pulse line fits 100 columns"      '! grep "^    #20" <<< "$out" | awk "length > 100 { bad=1 } END { exit !bad }"'
check "a long line is cut with ..."            '[[ "$out" == *"#201 Long words"*"..."* ]]'
check "no raw command or step guess shows"     '[[ "$out" != *"· #20"* && "$out" != *"starting..."* ]]'
check "one provider banner, above the run"     '[ "$(grep -c "▸ Provider:" <<< "$out")" -eq 1 ] && [[ "${out%%Running up to*}" == *"▸ Provider:"* ]]'

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
