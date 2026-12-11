#!/usr/bin/env bash
# Test: when work reads a doing/ task as stalled mid-run (split from
# test-work-resume-stall.sh so each runs under a minute).
#
#   5f-5h. STALL_MIN comes from config, an env value wins, a config line as
#      people write it reads its number, a malformed value reads 15 (task
#      586); the check waits a minute; STALL_MIN past 9 digits reads never; a
#      second run gives a stalled-twice task one fresh try; a hand claim moved
#      in mid-run reads fresh (#602: the claim clock).
#
# Sandboxed in a temp dir with a stub CLI; no live AI. Shared setup:
# lib-work-resume.sh. Discovered by run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-resume.sh"

echo "=== test-work-resume-stall-config.sh ==="

export _SPRINTBIAS_STALL_EVERY=0
# touch -t backdates the modified time only; the claim clock also reads the
# changed time (now), so the stall fixtures read the modified time alone.
export _SPRINTBIAS_CLAIM_MTIME=1

echo "Test 5f: STALL_MIN — config key, env override, malformed reads 15"
setup; mkstall_lib
task next 100; task next 101
printf 'STALL_MIN=30\n' > "$SANDBOX/cfg"
out="$(STUB_AFTER="$(mid 'stall 300 20')" SPRINTBIAS_CONFIG_FILE="$SANDBOX/cfg" run_work)"
is  "config STALL_MIN=30: 20m is not stalled" "$(ncalls 300)" "0"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300 20')" SPRINTBIAS_CONFIG_FILE="$SANDBOX/cfg" SPRINTBIAS_STALL_MIN=10 run_work)"
is  "env SPRINTBIAS_STALL_MIN=10 wins: resumed" "$(ncalls 300)" "1"
# Round trips: a config line as people write it still reads 30 (#586 breaker).
for cfg_min in '30 # minutes' $'30\r' '"30"'; do
    setup; mkstall_lib
    task next 100; task next 101
    printf 'STALL_MIN=%s\n' "$cfg_min" > "$SANDBOX/cfg"
    out="$(STUB_AFTER="$(mid 'stall 300 20')" SPRINTBIAS_CONFIG_FILE="$SANDBOX/cfg" run_work)"
    is  "config STALL_MIN=$(printf '%q' "$cfg_min") reads 30: 20m is not stalled" "$(ncalls 300)" "0"
done
for bad_min in 1d ""; do
    setup; mkstall_lib
    task next 100; task next 101
    printf 'STALL_MIN=%s\n' "$bad_min" > "$SANDBOX/cfg"
    out="$(STUB_AFTER="$(mid 'stall 300 20')" SPRINTBIAS_CONFIG_FILE="$SANDBOX/cfg" run_work)"
    is  "STALL_MIN='$bad_min' reads 15: 20m resumed" "$(ncalls 300)" "1"
done

echo "Test 5g: the check runs at most once a minute"
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300')" _SPRINTBIAS_STALL_EVERY=60 run_work)"
is  "a run under a minute never checks" "$(ncalls 300)" "0"
unset _SPRINTBIAS_STALL_EVERY

echo "Test 5h: breaker (#586) — huge STALL_MIN, a second run, a hand claim"
export _SPRINTBIAS_STALL_EVERY=0
setup; mkstall_lib
task next 100; task next 101
out="$(STUB_AFTER="$(mid 'stall 300')" SPRINTBIAS_STALL_MIN=99999999999999999999 run_work)"
lacks "STALL_MIN past 9 digits: no shell error" "$out" "integer expression expected"
is  "…and reads never: left" "$(ncalls 300)" "0"
# Again: the next run gives a stalled-twice task one fresh start-of-run try.
setup; mkstall_lib
task next 100
stall 300
strip='awk "/^## Outcome/{s=1;next} s&&/^## /{s=0} !s" docs/tasks/doing/300-item.md > t.tmp && mv t.tmp docs/tasks/doing/300-item.md && touch -t 202601010000 docs/tasks/doing/300-item.md'
STUB_300=silent STUB_AFTER="100:$strip" run_work >/dev/null
out="$(run_work)"
has "second run resumes it at the start" "$out" "(failed: stalled twice"
is  "…and lands it" "$(where 300)" "review"
lacks "…with no stale stamp" "$(cat "$SANDBOX/docs/tasks/review/300-item.md")" "**Result**: failed"
# A hand claim: an old task moved into doing/ mid-run (mv keeps its mtime,
# the move sets its ctime), read on the real claim clock (#602).
setup; mkstall_lib
task next 100; task next 101
task backlog 300; touch -t 202601010000 "$SANDBOX/docs/tasks/backlog/300-item.md"
out="$(STUB_AFTER="100:mv docs/tasks/backlog/300-item.md docs/tasks/doing/" _SPRINTBIAS_CLAIM_MTIME= run_work)"
is  "hand claim moved in mid-run is not resumed" "$(ncalls 300)" "0"
lacks "…and never reads stalled" "$out" "#300 stalled"
is  "…left in doing/ for its claimer" "$(where 300)" "doing"
unset _SPRINTBIAS_CLAIM_MTIME
unset _SPRINTBIAS_STALL_EVERY

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
