#!/usr/bin/env bash
# Test: work resumes a doing/ task that stalls mid-run (split from
# test-work-resume.sh so each runs under a minute).
#
#   5. Mid-run (task 586): a doing/ task that stalls while the run goes is
#      resumed once (sequential and parallel); one that stalls again is
#      stamped failed "stalled twice"; a crew claim is named, not resumed; a
#      task outside the scope, a person task, a run hold, a fresh file and a
#      task this run is running are left alone.
#
# STALL_MIN, the once-a-minute check and the #586 breaker cases (5f-5h):
# test-work-resume-stall-config.sh.
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Shared setup:
# lib-work-resume.sh. Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-resume.sh"

echo "=== test-work-resume-stall.sh ==="

export _SPRINTBIAS_STALL_EVERY=0
# touch -t backdates the modified time only; the claim clock also reads the
# changed time (now), so the stall fixtures read the modified time alone.
export _SPRINTBIAS_CLAIM_MTIME=1

echo "Test 5: work resumes a doing/ task that stalls mid-run, once"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300')" run_work)"
has "sequential: one stall line" "$out" "↻ #300 stalled (no live run, untouched"
has "…names the resume" "$out" "— resuming"
is  "sequential: run once" "$(ncalls 300)" "1"
is  "sequential: lands in review/" "$(where 300)" "review"
is  "next/ still runs" "$(where 101)" "review"
setup; mkstall_lib
task next 100
out="$(STUB_AFTER="$(mid 'stall 300')" run_work --jobs 2)"
has "parallel: stall line" "$out" "↻ #300 stalled (no live run, untouched"
is  "parallel: run once" "$(ncalls 300)" "1"
is  "parallel: lands in review/" "$(where 300)" "review"

echo "Test 5b: many stalled at once each resume once; ## Completed moves on"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300; stall 301; stall 302; printf "\n## Completed\n\n- done\n" >> docs/tasks/doing/302-item.md; touch -t 202601010000 docs/tasks/doing/302-item.md')" run_work)"
is  "300 run once" "$(ncalls 300)" "1"
is  "301 run once" "$(ncalls 301)" "1"
is  "both land" "$(where 300)$(where 301)" "reviewreview"
is  "302 with ## Completed: never run" "$(ncalls 302)" "0"
is  "302 moves on to review/" "$(where 302)" "review"
has "302 named" "$out" "#302 stalled with ## Completed → docs/tasks/review/"

echo "Test 5c: a task that stalls again is stamped failed, not resumed a third time"
setup; mkstall_lib
task next 100; task next 101
printf '**Depends on**: 300\n' >> "$SANDBOX/docs/tasks/next/101-item.md"
stall 300
# 300 is resumed at the start and stops short (incomplete); 100's run then
# leaves it unstamped and unchanged again, as an abandoned claim would.
strip='awk "/^## Outcome/{s=1;next} s&&/^## /{s=0} !s" docs/tasks/doing/300-item.md > t.tmp && mv t.tmp docs/tasks/doing/300-item.md && touch -t 202601010000 docs/tasks/doing/300-item.md'
out="$(STUB_300=silent STUB_AFTER="100:$strip" run_work)"
is  "run plus its nudge, then never again" "$(ncalls 300)" "2"
has "stalled twice named" "$out" "#300 stalled twice"
has "stamped failed" "$(cat "$SANDBOX/docs/tasks/doing/300-item.md")" "**Result**: failed"
has "…with the reason" "$(cat "$SANDBOX/docs/tasks/doing/300-item.md")" "**Reason**: stalled twice"
has "run summary names it" "$out" "Why:   stalled twice"
is  "one recap entry for it" "$(grep -c '300-item.md  \[' <<<"$out")" "1"
has "its dependent names it as the hold" "$out" "failed: stalled twice"
is  "dependent waits in next/" "$(where 101)" "next"

echo "Test 5d: a crew claim is reported, not resumed"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid "stall 300 '' '**Crew**: nobody586
**Plan**: 7'")" run_work)"
has "crew line" "$out" "▸ #300 stalled (crew: nobody586) — left to the crew; ./sprint.sh plan check 7"
is  "crew line once" "$(grep -c '#300 stalled (crew' <<<"$out")" "1"
is  "never run" "$(ncalls 300)" "0"
is  "left in doing/" "$(where 300)" "doing"

echo "Test 5e: left alone — out of scope, person task, run hold, fresh file, empty"
setup; mkstall_lib
task next 100; task next 101
: > "$SANDBOX/docs/tasks/doing/README.md"
out="$(run_work)"
lacks "empty doing/ (a README): no stall line" "$out" "stalled"
setup; mkstall_lib
task next 100
out="$(STUB_AFTER="$(mid 'stall 300')" run_work 100)"
is  "work N: a task outside its chain is left" "$(ncalls 300)" "0"
lacks "…silently" "$out" "#300 stalled"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid "stall 300 '' '**Owner**: human'")" run_work)"
is  "person task left" "$(ncalls 300)" "0"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300')" _SPRINTBIAS_RUN_HOLD="300-item.md" run_work)"
is  "run hold left" "$(ncalls 300)" "0"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300 5')" run_work)"
is  "untouched 5m (< 15): left" "$(ncalls 300)" "0"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_100=slow run_work --jobs 2)"
is  "a task this run is running is never resumed" "$(ncalls 100)" "1"
lacks "…and never reads stalled" "$out" "#100 stalled"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
