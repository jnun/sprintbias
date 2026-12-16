#!/usr/bin/env bash
# Each check is a string run by eval, so its $vars expand at check time.
# shellcheck disable=SC2016
# lib-work-parallel.sh — the sections of the parallel work pool suite, run by
# test-work-parallel.sh and test-work-parallel-plan.sh, each section a function
# that runs on a board from lib-work-stub.sh. run_groups GROUP… runs each group
# (sections in a quoted list; "plan" sets STUB_PAUSE=0 for the rest of it) on
# its own board, all at once, prints their output in order and the Results
# line, and exits non-zero on any failure. Dev-only (does not ship).
#
# Test: the parallel work pool keeps moving, keeps tasks apart, and runs plan
# work. Sections run in concurrent groups, each on its own board from
# lib-work-stub.sh; output prints in section order.
#   1. Post-landing runs in the background: while one task's slow breaker runs,
#      another task finishes, lands in review/, and frees its slot for a third.
#      A dependent of the slow task still waits for its breaker to finish, even
#      when the worker moved the task to review/ with proof itself.
#   2. Touching overlap: two tasks that declare the same file never run at once;
#      the later one waits (one progress line) and runs once the other lands. A
#      task that declares nothing runs alongside.
#  2b. (#757) Uses: a task waits while a running task changes a file it uses,
#      or uses a file it changes; tasks that only use the same file, a Uses:
#      none task and a shared file (CHANGELOG.md) run side by side.
#      2b, 2c, 2d, 9's held pair and 17's holds call the deciding functions
#      (sprintbias_task_overlap, sprintbias_doing_hold, sprintbias_hold_why,
#      the --dry-run launch order); section 2 proves the pool honors a hold.
#  2c. (#760) A task's own Tests scripts naming a file another task changes
#      count as a use (path or file name); a missing or folder Tests path,
#      and a task with no lines, run as before. A task whose Tests script is
#      missing is held in doing/ by the harness proof (#888).
#  2d. (#857) A task folder (where newtask files) and the state files hold
#      nothing: three audit-shaped tasks launch together. A task file matches
#      by id whatever folder it names, and each task holds its own file.
#   3. The path reader and overlap rule (sourced from work.sh and lib.sh by
#      name): only **Touching:** (and **Uses:**) count, links keep their
#      target, prose is not a path.
#   4. TERM during a background post-landing job kills it, leaves no scratch
#      files, and leaves the task in doing/.
#   6. A dependent waits while its prerequisite's worker keeps running after
#      moving its task to review/ with proof.
#   7. A breaker past BREAK_TIMEOUT is killed; the task lands with a note and
#      its dependent runs. 7b: a worker past WORK_TIMEOUT is stopped in its
#      slot alone; another slot started later runs on to its own end.
#   8. Speed: the pool wakes when a job ends (no fixed 3 s poll). Measured on
#      this stub (one-second tasks): 6 independent at --jobs 2 took 19.3 s
#      before, 4.5 s after; a chain of 4 took 25.9 s, then 6.1 s; 10 tasks on one
#      shared file took 33.0 s with 45 "waits" lines, then 12.5 s with 9. The
#      check times the chain's handoffs against the run's own start-up, not
#      wall time, so a loaded machine still passes. Its 6-task run also proves
#      (#590) each pool job's SPRINTBIAS_SLOT.
#   9. (#589) Launch order: the task with the longest chain behind it first;
#      (#757) then the one whose Touching files other queued tasks use.
#  10. (#584) The runner proves a task that landed with no Proof line inside
#      its job slot: green lands proven, **Tests**: none lands unproven with
#      the recap's proof line, and a slow proof never stalls other launches.
#  11. (#593) A split task's follow-on (**Parent**: the task) prints a ↳ line;
#      in a plan run it joins (sequential and --jobs) and runs once its parent
#      lands; another plan's, a failed worker's or a plain run's waits.
#  12. (#911) A plan member gets its own breaker at landing, by default and
#      under an old BREAK=plan, and no AI audit; --no-break skips it.
#  13. (#590) Each pool job runs with SPRINTBIAS_SLOT, the lowest free from 1
#      to --jobs (pool slots: section 8); its proof run sees the same number; sequential work and promote run with it unset.
#      (#961) Slots hold across the machine: sprintbias_slot_claim's cases
#      (default, beside a live holder, jobs, a child, a dead pid, no folder),
#      a sequential run beside a default holder on 1, two parallel runs apart.
#  14. One run owns the checkout; a task moved out of next/ mid-run is skipped.
#  15. (#686) Small tasks (**Size**: small) that share a **Touching:** file run
#      in one worker session, sequential and --jobs; each lands with its own
#      Proof line and shares one journal batch key. A failing member stays in
#      doing/ with its resume line while the others land. Edges, proved by
#      calling _batchable and _batch_from: no small task, one, six (4 then 2),
#      Size blank or another word, a member that depends on another, a small
#      task resumed from doing/, one on another file, and a batch inside
#      `work count N`.
#  17. (#785) A doing/ task a live crew member holds (its **Crew** names a
#      member with a live session here) holds a queued task sharing its file:
#      the wait line names the task and the member, the run polls on, and the
#      task starts once the member's task leaves doing/. A task with no lines
#      runs alongside; a dead member's claim holds nothing.
#  19. (#774) A landed task's undeclared changed file that a running task
#      declares under Touching gets one repair round naming the file and that
#      task; the Files line after it reads what is left. An undeclared file
#      no other task declares reads findings with no repair round.
#  18. (#786) A next/ task whose **Crew** names a member is that member's:
#      work and work plan N never claim it and name it, with its member, at
#      run end; Crew: none stays work's. work plan N keeps polling while a plan
#      task waits on a routed one and starts it once the member lands it in
#      review/; plan check then names ship plan N.
#  20. (#801) work takes several ids: the named tasks (and their prerequisite
#      chains) run as one queue through the same scheduler, disjoint files in
#      parallel and a shared file in sequence; a held id gets its own result
#      line while the others run, and the run exits non-zero; a repeat runs
#      once; a non-number or plan N after an id prints its usage line; the
#      dry run previews each id, then the launch order; pipeline.sh names
#      every id in its header, re-runs only ids short of review/, and tallies.
#  21. (#806) A named run claims each task as it moves it into doing/: a
#      second work run during a slow readiness check leaves the claimed task
#      to it; a named run killed mid-resolve leaves its task resumable; ids
#      run in Depends on order, so `work 13 12` and `work 12 13` agree.
#  16. (#776) A worker that prints its success result and stays up is stopped;
#      its task lands, and a task sharing its Touching file starts in the freed
#      slot while the other slot is still busy.
# Timing checks compare event order (at: the event's line in $STUB_EVENTS);
# only 8 measures a duration (sec), against a wide fixed margin.
# Each wait is on an event, through wait_for (lib-work-stub.sh) or a stub's
# STUB_UNTIL_<id>; a test step the stub cannot see (a file moved by hand,
# a timed-out stop) logs its own event ("moved ID", "stopped ID") for a worker
# to wait on and a check to compare order against.
#
# Discovered by run-all.sh (test-*.sh). Stub CLI, no live AI.
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test


LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh"

# Helpers for the plan sections (11-13); they run inside a group, after the lib.
plan() { printf '# Plan 5: probe\n\n## Member tasks\n\n' > "$B/docs/plans/5-probe.md"
    for m in "$@"; do printf -- '- #%s — Thing %s\n' "$m" "$m" >> "$B/docs/plans/5-probe.md"; done; }
plantask() { task "$@"; f="$B/docs/tasks/next/$1-thing-$1.md"
    awk 'NR == 2 { print ""; print "**Plan**: 5" } { print }' "$f" > "$f.t" && mv "$f.t" "$f"; }
# uses ID PATHS — add a **Uses:** line to task ID's ## Grounding.
uses() { f="$(ls "$B"/docs/tasks/next/"$1"-*.md)"
    awk -v u="$2" '/^## Questions/ { print "**Uses:** " u; print "" } { print }' "$f" > "$f.t" && mv "$f.t" "$f"; }
# tests ID PATH [TEXT] — give task ID a **Tests** line; with TEXT, write PATH as a script holding it.
tests() { f="$(ls "$B"/docs/tasks/next/"$1"-*.md)"
    awk -v t="$2" 'NR == 2 { print ""; print "**Tests**: " t } { print }' "$f" > "$f.t" && mv "$f.t" "$f"
    if [ -n "${3:-}" ]; then mkdir -p "$B/${2%/*}"; printf '%s\nexit 0\n' "$3" > "$B/$2"; fi; }
# overlap A B -> 0 when A's and B's work runs overlapped in time
overlap() { [ "$(at work-start "$1")" -lt "$(at work-end "$2")" ] && [ "$(at work-start "$2")" -lt "$(at work-end "$1")" ]; }
# seen EVENT ID -> 0 once the stub has logged EVENT for ID: the event a wait_for waits on.
seen() { [ -n "$(at "$1" "$2")" ]; }

# The pool's decisions, made by the functions that make them, with no work run
# (test.md: prove a decision at the smallest unit that makes it). A section
# keeps a whole run only for what the pool itself does: slots, landing, waking,
# stopping, and honoring a hold (section 2).
# lb CMD… -> CMD with lib.sh loaded, on the board
lb() { (cd "$B" && . docs/sprintbias/lib.sh && "$@"); }
# tf ID -> task ID's file, from the board's root
tf() { (cd "$B" && ls docs/tasks/*/"$1"-*.md 2>/dev/null | head -1); }
# ov A B -> 0 when queued task A is held by running task B (sprintbias_task_overlap,
# the rule _try_launch applies); prints "<shares|uses|changes> PATH"
ov() { lb sprintbias_task_overlap "$(tf "$1")" "$(tf "$2")"; }
# why A B -> the reason in A's wait line while B runs ("#A waits: <why>")
why() { local h; h="$(ov "$1" "$2")" || return 1; lb sprintbias_hold_why "${h%% *}" "${h#* }" "running #$2"; }
# apart A B -> 0 when both tasks exist and neither holds the other: they run
# side by side. Guards (breaker): a missing task file read as "apart", so a
# typo'd id passed.
apart() { [ -n "$(tf "$1")" ] && [ -n "$(tf "$2")" ] && ! ov "$1" "$2" >/dev/null && ! ov "$2" "$1" >/dev/null; }
# order -> the launch order work --dry-run prints (_rank_tasks), space-joined
order() { work --dry-run | sed -n "s/^    #\([0-9]*\) .*/\1/p" | tr "\n" " "; }

# ── 1. A slow breaker does not stall the pool ─────────────────────────
s1() {
    echo "Post-landing runs in the background"
    : > "$STUB_EVENTS"
    task 101; task 102; task 103; task 104 101
    # 101's breaker holds until 103 starts (60 s at most), not for a fixed
    # time, so a loaded machine's slow landings cannot outlast it.
    out="$(STUB_SELF_MOVE=101 STUB_BREAK_UNTIL_101="work-start 103" STUB_PAUSE_102=2 work --jobs 2)"
    check "101 hands its breaker to the background" \
        '[[ "$out" == *"Landing steps running in the background"* ]]'
    check "102 lands while 101's breaker runs" \
        '[ "$(line_of "Complete → docs/tasks/review/102-thing-102.md")" -lt "$(line_of "Landing steps done: 101-thing-101.md")" ]'
    check "103 launches before 101's breaker ends" \
        '[ "$(at work-start 103)" -lt "$(at break-end 101)" ]'
    check "104 (depends on 101) waits for 101's breaker, though 101 moved itself with proof" \
        '[ "$(at work-start 104)" -ge "$(at break-end 101)" ]'
    check "101's breaker output is shown when it lands" \
        '[[ "$out" == *"✓ Breaker: pass — 1 cases tried · 0 fixed · 0 filed"* ]]'
    check "all four land in review/" \
        '[ "$(ls "$B/docs/tasks/review" | grep -c "^10[1-4]-")" -eq 4 ]'
    check "summary counts all four" '[[ "$out" == *"▸ Done: 4 completed, 0 failed, 0 incomplete"* ]]'
    check "no post-landing scratch files left" '[ -z "$(ls -A "$B/docs/tmp" | grep "^\.post-land" || true)" ]'
}

# ── 2. Touching overlap keeps tasks apart ─────────────────────────────
s2() {
    echo "Tasks that share files never run at once"
    rm -f "$B"/docs/tasks/*/1*.md; : > "$STUB_EVENTS"
    task 201 none "src/app.sh, docs/a.md"
    task 202 none "\`src/app.sh\` (the main loop)"
    task 203
    # 201 runs until 203 starts (60 s at most), so 203 always runs alongside it.
    out="$(STUB_UNTIL_201="work-start 203" work --jobs 3 --no-break)"
    check "202 waits on 201's file (one line)" \
        '[ "$(printf "%s\n" "$out" | grep -cF "#202 waits: shares src/app.sh with running #201")" -eq 1 ]'
    check "202 starts after 201 ends" '[ "$(at work-start 202)" -ge "$(at work-end 201)" ]'
    check "203 (declares nothing) runs alongside 201" '[ "$(at work-start 203)" -lt "$(at work-end 201)" ]'
    check "all three land" '[[ "$out" == *"▸ Done: 3 completed, 0 failed, 0 incomplete"* ]]'
    check "no 'cap reached' or 'not runnable' report" \
        '[[ "$out" != *"launch cap reached"* && "$out" != *"no tasks are currently runnable"* ]]'
}

# ── 2b. Uses holds a task apart from one changing that file (#757) ─────
s2b() {
    echo "A task waits while a running task changes a file it uses"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 231 none "src/lib.sh"
    task 232; uses 232 "src/lib.sh"
    task 233; uses 233 "src/cfg.sh"; task 234; uses 234 "src/cfg.sh"
    task 235 none "docs/b.md"; uses 235 none
    task 236 none "CHANGELOG.md, docs/c.md"; task 237; uses 237 "CHANGELOG.md"
    check "232 waits on the file it uses, said in its wait line" \
        '[ "$(why 232 231)" = "uses src/lib.sh, which running #231 changes" ]'
    check "233 and 234 (both use src/cfg.sh) run side by side" 'apart 233 234'
    check "235 (Uses: none) runs alongside 231" 'apart 235 231'
    check "236 and 237 (a shared file) run side by side" 'apart 236 237'
    check "apart needs both tasks: a missing id is no pair" '! apart 231 999'
    rm -f "$B"/docs/tasks/*/[0-9]*.md
    task 241; uses 241 "src/core.sh"; task 242 none "src/core.sh"; task 243 241
    ord="$(order)"
    check "241 launches first: its chain outranks 242's users ($ord)" '[ "${ord%% *}" = 241 ]'
    check "242 waits on the file 241 uses, said in its wait line" \
        '[ "$(why 242 241)" = "changes src/core.sh, which running #241 uses" ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md
}

# ── 2c. A task's own Tests scripts count as uses (#760) ───────────────
s2c() {
    echo "A task waits while a running task changes a file its Tests script names"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 261 none "src/lib.sh, src/cfg.sh"
    task 262; tests 262 docs/tests/t262.sh 'source src/lib.sh'
    task 263; tests 263 docs/tests/t263.sh '. "$ROOT/cfg.sh"'
    task 264; tests 264 docs/tests/nope-264.sh
    task 265; tests 265 docs/tests/
    task 266; tests 266 docs/tests/t266.sh 'source src/other.sh'
    task 267
    check "262 waits: its Tests script names src/lib.sh (reads as a Uses hold)" \
        '[ "$(why 262 261)" = "uses src/lib.sh, which running #261 changes" ]'
    check "263 waits: its Tests script names cfg.sh by file name" \
        '[ "$(why 263 261)" = "uses src/cfg.sh, which running #261 changes" ]'
    check "264 (missing Tests path) runs alongside 261" 'apart 264 261'
    check "265 (a folder as Tests) runs alongside 261" 'apart 265 261'
    check "266 (its script names another file) runs alongside 261" 'apart 266 261'
    check "267 (no Touching, Uses or Tests) runs alongside 261" 'apart 267 261'
    # 264's **Tests** script does not exist: the harness proof holds it in doing/ (#888).
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 264; tests 264 docs/tests/nope-264.sh
    out="$(work --jobs 2 --no-break)"
    check "264 (missing Tests script) is held in doing/" \
        '[ -f "$B/docs/tasks/doing/264-thing-264.md" ] && [[ "$out" == *"▸ Done: 0 completed, 1 failed, 0 incomplete"* ]]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md
    task 271; tests 271 docs/tests/t271.sh 'bash src/x.sh'; task 272 none "src/x.sh"
    ord="$(order)"
    check "272 launches first: 271's Tests script uses its file ($ord)" '[ "${ord%% *}" = 272 ]'
    check "271 waits on the file its Tests script names" \
        '[ "$(why 271 272)" = "uses src/x.sh, which running #272 changes" ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md
    task 281; tests 281 docs/tests/t281.sh 'bash src/y.sh'; task 282 none "src/y.sh"; task 283 281
    check "282 waits while running 281's Tests script names its file" \
        '[ "$(why 282 281)" = "changes src/y.sh, which running #281 uses" ]'
    # The helper alone (lib.sh): a word match, so homework.sh does not name work.sh.
    printf '**Tests**: `docs/tests/t9.sh`\n' > "$B/docs/tmp/t9.md"; printf 'bash homework.sh\n' > "$B/docs/tests/t9.sh"
    tu() { lb sprintbias_tests_use docs/tmp/t9.md "$1"; }
    check "helper: a longer name holding the file name is no match" '! tu docs/scripts/work.sh'
    check "helper: the full name matches, printed as given" '[ "$(tu "a.sh
docs/x/homework.sh")" = docs/x/homework.sh ]'
    check "helper: no paths, no match" '! tu ""'
}

# ── 2d. Filing tasks holds nothing; a task file is held by its id (#857) ──
s2d() {
    echo "Filing tasks never holds tasks apart; a task file is matched by its id"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    local i
    for i in 251 252 253; do
        task "$i" none "docs/tasks/backlog/, docs/tasks/next/$i-thing-$i.md, docs/sprintbias.state, docs/sprintbias/DOC_STATE.md"
    done
    check "three audit-shaped tasks (backlog folder, own file, state files) launch together" \
        'apart 251 252 && apart 251 253 && apart 252 253'
    rm -f "$B"/docs/tasks/*/[0-9]*.md
    task 254 none "src/z.sh"
    task 255 none "docs/tasks/backlog/254-thing-254.md"
    task 256 none "docs/tasks/next/256-thing-256.md, docs/tasks/backlog/"
    check "255 waits on #254's file, named from another folder" \
        '[ "$(why 255 254)" = "shares task file #254 with running #254" ]'
    check "256 (its own file and the backlog folder) runs alongside 254" 'apart 254 256'
    check "255 waits only on 254" 'apart 255 256'
    # The reader and the rule alone (lib.sh).
    printf '**Touching:** docs/tasks/backlog/, docs/tasks/next, docs/tasks/, docs/sprintbias.state, docs/sprintbias/DOC_STATE.md, docs/tasks/.TEMPLATE-task.md, docs/tasks/next/9-x.md\n' > "$B/docs/tasks/next/8-own.md"
    printf '**Touching:** docs/tasks/review/8-own.md\n' > "$B/docs/tasks/next/7-edit.md"
    printf '**Touching:** docs/tasks/next/6-alone.md, src/q.sh\n' > "$B/docs/tasks/next/6-alone.md"
    check "reader: task folders and state files drop; the template stays; a task file reads by its id" \
        '[ "$(lb sprintbias_declared_files docs/tasks/next/8-own.md | tr "\n" "|")" = "docs/tasks/.TEMPLATE-task.md|task file #9|" ]'
    check "reader: all mode keeps the task file's path (Files changed checks)" \
        'lb sprintbias_declared_files docs/tasks/next/8-own.md all | grep -qx "T	docs/tasks/next/9-x.md"'
    check "rule: a task file matches by id across folders" \
        '[ "$(lb sprintbias_task_overlap docs/tasks/next/7-edit.md docs/tasks/next/8-own.md)" = "shares task file #8" ]'
    check "rule: a task's own file holds nothing from a task that leaves it alone" \
        '! lb sprintbias_task_overlap docs/tasks/next/6-alone.md docs/tasks/next/7-edit.md && ! lb sprintbias_task_overlap docs/tasks/next/7-edit.md docs/tasks/next/6-alone.md'
    rm -f "$B"/docs/tasks/*/[0-9]*.md
}

# ── 17. The hold runs both ways: a crew member's doing/ task (#785) ───
# held_by_member ID PATHS -> a doing/ task ID touching PATHS, **Crew**: dill.
held_by_member() { local f="$B/docs/tasks/doing/$1-thing-$1.md"; task "$1" none "$2"
    awk 'NR == 3 { print "**Crew**: dill" } { print }' "$B/docs/tasks/next/$1-thing-$1.md" > "$f"; rm "$B/docs/tasks/next/$1-thing-$1.md"; }
s17() {
    echo "A crew member's doing/ task holds a queued task sharing its file"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    local reg="$TMP/claude-17" here spid out17="$TMP/out17"
    mkdir -p "$reg/sessions"; here="$(cd "$B" && pwd -P)"
    sleep 60 >/dev/null 2>&1 & spid=$!
    printf '{"pid":%s,"cwd":"%s","name":"dill"}\n' "$spid" "$here" > "$reg/sessions/$spid.json"
    export CLAUDE_CONFIG_DIR="$reg"
    wait_for 10 lb sprintbias_crew_live dill || true
    held_by_member 290 "src/hold.sh"
    task 291 none "src/hold.sh"; task 292
    check "the hold names the task and the member" \
        '[ "$(lb sprintbias_doing_hold "$(tf 291)")" = "shares 290 crew:dill src/hold.sh" ]'
    check "292 (no lines) is held by nothing" '! lb sprintbias_doing_hold "$(tf 292)" >/dev/null'
    # The pool polls on while dill holds 290 and starts 291 once 290 leaves doing/.
    (work --jobs 2 --no-break > "$out17") &
    local wpid=$!
    wait_for 60 seen work-end 292 || true
    wait_for 30 grep -qF "#291 waits" "$out17" || true
    mv "$B/docs/tasks/doing/290-thing-290.md" "$B/docs/tasks/review/"
    echo "moved 290 $(date +%s)" >> "$STUB_EVENTS"
    wait_for 300 eval '! kill -0 "$wpid" 2>/dev/null' || true
    out="$(cat "$out17")"
    check "the wait line names the task and the member (one line)" \
        '[ "$(printf "%s\n" "$out" | grep -cF "#291 waits: shares src/hold.sh with #290 (crew: dill)")" -eq 1 ]'
    check "292 (no lines) runs while dill holds 290" '[ -n "$(at work-end 292)" ] && [ "$(at work-end 292)" -lt "$(at moved 290)" ]'
    check "291 runs only once 290 leaves doing/" '[ -n "$(at work-start 291)" ] && [ "$(at work-start 291)" -gt "$(at moved 290)" ]'
    check "both land" '[[ "$out" == *"▸ Done: 2 completed, 0 failed, 0 incomplete"* ]]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    kill "$spid" 2>/dev/null; wait "$spid" 2>/dev/null || true
    held_by_member 293 "src/hold.sh"; task 294 none "src/hold.sh"
    check "a dead member's claim holds nothing: 294 runs" '! lb sprintbias_doing_hold "$(tf 294)" >/dev/null'
    out="$(work --dry-run)"
    check "…and the claim stays with its member (#786)" \
        '[[ "$out" == *"#293 is routed to a crew member (crew: dill)"* ]] && [[ "$out" != *"#293  Thing 293"* ]]'
    unset CLAUDE_CONFIG_DIR
    rm -f "$B"/docs/tasks/*/[0-9]*.md; rm -rf "$reg"
}

# ── 19. Undeclared changed files at landing (#774) ───────────────────
s19() {
    echo "A landed task's undeclared file that a running task declares gets one repair round"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    local hook="$TMP/hook19" STUB="$TMP/stub19"
    # The repair resume adds the file to the task's Touching line.
    cat > "$hook" <<'HOOK'
case "$prompt" in *"running task declares them under"*)
    _stub_log "files-repair $id"; printf '%s' "$prompt" > "$STUB_EVENTS.files-$id"
    sed -i.b "s|^\*\*Touching:\*\* .*|&, src/w-$id.sh|" "$f" && rm -f "$f.b"
    stub_end REVIEW "declared it" ;;
esac
HOOK
    stub_cli "$STUB" "$hook"
    task 501 none "src/a501.sh"; task 502 none "src/w-501.sh"
    # 502 runs until 501's repair round starts, so 501 always lands while 502
    # declares the file (a fixed pause lost that race on a loaded machine).
    out="$(STUB_WORK_FILES=1 STUB_PAUSE=0 STUB_UNTIL_502=files-repair work --jobs 2 --no-break)"
    check "501 gets one repair round" '[ "$(grep -c "^files-repair 501" "$STUB_EVENTS")" -eq 1 ]'
    check "…whose nudge names the file and the task" \
        'grep -qF -- "- src/w-501.sh (#502)" "$STUB_EVENTS.files-501"'
    check "…after a findings line naming the overlap" \
        '[[ "$out" == *"⚠ Files: findings — not declared: src/w-501.sh (#502 Touching)"* ]]'
    check "…and the Files line after it passes" \
        '[[ "$out" == *"✓ Files: pass — every changed file is declared"* ]]'
    check "502's own extra file (no other task declares it) reads findings, no repair" \
        '[[ "$out" == *"⚠ Files: findings — not declared: src/w-502.sh"* ]] && ! grep -q "^files-repair 502" "$STUB_EVENTS"'
    check "both land" '[[ "$out" == *"▸ Done: 2 completed, 0 failed, 0 incomplete"* ]]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md
}

# ── 18. A task routed to a crew member is the member's (#786) ─────────
# route ID NAME -> set next/ task ID's **Crew** to NAME.
route() { f="$B/docs/tasks/next/$1-thing-$1.md"
    awk -v c="$2" 'NR == 3 { print "**Crew**: " c } { print }' "$f" > "$f.t" && mv "$f.t" "$f"; }
s18() {
    echo "A task routed to a crew member stays with it; a plan run waits on it"
    mkdir -p "$B/docs/plans"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 401; route 401 dill; task 402; task 403; route 403 none
    out="$(work --jobs 2 --no-break)"
    check "work never claims a routed task" '[ -f "$B/docs/tasks/next/401-thing-401.md" ] && [ -z "$(at work-start 401)" ]'
    check "its end-of-run lines name the task and the member" \
        '[[ "$out" == *"task(s) in docs/tasks/next/ left to the crew member each names:"* && "$out" == *"#401  Thing 401  (crew: dill)"* ]]'
    check "Crew: none and no Crew stay work's" '[ -n "$(at work-end 402)" ] && [ -n "$(at work-end 403)" ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 404; route 404 dill
    out="$(work)"
    check "a queue of only routed tasks names them and claims none" \
        '[[ "$out" == *"No tasks to work"* && "$out" == *"#404  Thing 404  (crew: dill)"* ]] && [ -z "$(at work-start 404)" ]'

    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 411; route 411 dill; plantask 412 411; plantask 413; plan 411 412 413
    local out18="$TMP/out18" wpid
    (SPRINTBIAS_BREAK=off work plan 5 > "$out18") & wpid=$!
    wait_for 60 grep -qF "#412 waits on #411 (crew: dill)" "$out18" || true
    wait_for 60 seen work-end 413 || true
    check "plan run: 412 waits, named with the routed task and its member" 'grep -qF "#412 waits on #411 (crew: dill)" "$out18"'
    check "plan run: still running while 411 sits with dill" 'kill -0 "$wpid" 2>/dev/null'
    check "plan run: never claims 411" '[ -f "$B/docs/tasks/next/411-thing-411.md" ]'
    # dill lands 411 by hand: review/ with a proof line.
    printf '\n## Completed\n\n**Proof**: 2026-12-04 · bash t.sh · PASS\n' >> "$B/docs/tasks/next/411-thing-411.md"
    mv "$B/docs/tasks/next/411-thing-411.md" "$B/docs/tasks/review/"
    echo "moved 411 $(date +%s)" >> "$STUB_EVENTS"
    # The cap only bounds a hung run: the wait ends when the run does.
    wait_for 300 eval '! kill -0 "$wpid" 2>/dev/null' || true
    out="$(cat "$out18")"
    check "plan run: 412 starts only once 411 lands, and the run ends" \
        '[ -n "$(at work-end 412)" ] && [ "$(at work-start 412)" -gt "$(at moved 411)" ] && ! kill -0 "$wpid" 2>/dev/null && [ -f "$B/docs/tasks/review/412-thing-412.md" ]'
    check "plan run: both of work's tasks land" '[[ "$out" == *"▸ Done: 2 completed, 0 failed, 0 incomplete"* ]]'
    out="$(cd "$B" && bash docs/sprintbias/scripts/plan-check.sh 5 </dev/null 2>&1 || true)"
    check "plan check names ship plan:5 once work lands the last task" '[[ "$out" == *"./sprint.sh ship plan:5"* ]]'
    kill "$wpid" 2>/dev/null || true
    rm -f "$B"/docs/tasks/*/[0-9]*.md
}

# ── 3. Path reader and overlap rule ───────────────────────────────────
s3() {
    echo "_declared_files and _paths_overlap"
    fns="$(awk '/^(_declared_files|_uses_files)\(\) \{/{g=1} g{print} g&&/^\}/{g=0}' "$WORK")"
    eval "$fns"
    # Task 554: _declared_files uses lib.sh's shared fence function; take its one definition.
    eval "$(awk '/^SPRINTBIAS_AWK_FENCE=/{g=1} g{print} g&&/^'\''$/{exit}' "$SB_SRC/docs/sprintbias/lib.sh")"
    # Task 591: the path reader lives once in lib.sh (sprintbias_declared_files).
    eval "$(awk '/^(sprintbias_shared_files_init|sprintbias_declared_files|sprintbias_paths_overlap|sprintbias_files_overlap)\(\) \{/{g=1} g{print} g&&/^\}/{g=0}' "$SB_SRC/docs/sprintbias/lib.sh")"
    _paths_overlap() { sprintbias_paths_overlap "$@"; }; _files_overlap() { sprintbias_files_overlap "$@"; }
    SPRINTBIAS_SHARED_SET=1 SPRINTBIAS_SHARED_FILES="CHANGELOG.md"
    # touching LINE -> the paths _declared_files reads from a **Touching:** LINE, space-joined
    touching() { printf '## Grounding\n\n**Touching:** %s\n' "$1" > "$TMP/t.md"; _declared_files "$TMP/t.md" | tr '\n' ' '; }
    printf '# T\n\n## References\n\nmigrations/\nREADME.md\n\n## Notes\n\nx/y.md\n' > "$TMP/ref.md"
    check "References alone declare nothing (they are reads)" '[ -z "$(_declared_files "$TMP/ref.md")" ]'
    check "a References-only task conflicts with nothing" \
        '! _files_overlap "$(_declared_files "$TMP/ref.md")" "migrations/ README.md"'
    check "Touching: none declares nothing" '[ -z "$(touching none)" ]'
    printf '## Grounding\n\n**Touching:** src/a.sh\n**Uses:** `src/lib.sh`, CHANGELOG.md\n' > "$TMP/u.md"
    check "Uses reads its own line, apart from Touching" \
        '[ "$(_uses_files "$TMP/u.md")" = "src/lib.sh" ] && [ "$(_declared_files "$TMP/u.md")" = "src/a.sh" ]'
    printf '**Uses:** none\n' > "$TMP/un.md"
    check "Uses: none, or no Uses line, uses nothing" '[ -z "$(_uses_files "$TMP/un.md")" ] && [ -z "$(_uses_files "$TMP/ref.md")" ]'
    # Breaker (#757): the forms an agent writes, and prose that only looks like the field.
    printf '**Touching:** a/b.sh\n**Uses:** none (self-contained)\n' > "$TMP/un2.md"
    check "Uses: none with a note, or N/A, uses nothing" \
        '[ -z "$(_uses_files "$TMP/un2.md")" ] && printf "**Uses:** N/A\n" > "$TMP/un3.md" && [ -z "$(_uses_files "$TMP/un3.md")" ]'
    printf '## Grounding\n\n**Touching:**\n- src/a.sh\n- src/b.sh\n**Uses:**\n- src/lib.sh\n- docs/tests/\n\n**Sources:** x.md\n' > "$TMP/ul.md"
    check "list-form Touching then list-form Uses read apart" \
        '[ "$(_declared_files "$TMP/ul.md" | tr "\n" " ")" = "src/a.sh src/b.sh " ] && [ "$(_uses_files "$TMP/ul.md" | tr "\n" " ")" = "src/lib.sh docs/tests/ " ]'
    printf '## Notes\n\n- Uses: the old cfg.sh loader\n\n## Grounding\n\n**Touching:** a.sh\n**Uses:** src/lib.sh\n' > "$TMP/us.md"
    check "a plain 'Uses:' bullet in ## Notes is prose; the bold Grounding line counts" \
        '[ "$(_uses_files "$TMP/us.md")" = "src/lib.sh" ]'
    check "a Uses directory holds against a file changed under it" '_files_overlap "docs/tests/" "docs/tests/test-x.sh" >/dev/null'
    # Polish (#757): the manual and help keep telling agents to write Uses beside Touching.
    check "manual rule 8 and help/work.md name **Uses:** beside **Touching:**" \
        'grep -qF "**Uses:**" "$SB_SRC/DOCUMENTATION.md" && grep -qF "**Touching:**" "$SB_SRC/DOCUMENTATION.md" && grep -qF "**Uses:**" "$SB_SRC/docs/sprintbias/help/work.md"'
    printf '## Grounding\n\n**Touching**: `./lib/x.sh` (helpers), lib/y.sh.\n' > "$TMP/alt.md"
    check "**Touching**: form, backticks, ./ and trailing dot" '[ "$(_declared_files "$TMP/alt.md" | tr "\n" " ")" = "lib/x.sh lib/y.sh " ]'
    check "a markdown link keeps its target"     '[ "$(touching "[the loop](src/loop.sh) and [x](docs/a.md)")" = "src/loop.sh docs/a.md " ]'
    check "a plain parenthetical is a note"      '[ "$(touching "src/a.sh (not src/b.sh)")" = "src/a.sh " ]'
    check "line numbers :N and :N-M drop"        '[ "$(touching "src/a.sh:12, lib/b.sh:3-40")" = "src/a.sh lib/b.sh " ]'
    check "quotes drop"                          "[ \"\$(touching \"\\\"src/a.sh\\\" 'lib/b.sh'\")\" = \"src/a.sh lib/b.sh \" ]"
    brace='docs/x/{a,b}.md, c.sh'   # in a variable: bash would brace-expand it inside "$(...)"
    check "braces expand to each path"           '[ "$(touching "$brace")" = "docs/x/a.md docs/x/b.md c.sh " ]'
    check "e.g. and i.e. are prose"              '[ "$(touching "e.g. i.e. src/a.sh")" = "src/a.sh " ]'
    check "Node.js is prose"                     '[ "$(touching "Node.js src/a.sh")" = "src/a.sh " ]'
    check "v2.0 is prose (digit extension)"      '[ "$(touching "v2.0 src/a.sh")" = "src/a.sh " ]'
    check "URLs are not paths"                   '[ "$(touching "http://x.com/a https://y.org/b src/a.sh")" = "src/a.sh " ]'
    check "plain words are not paths"            '[ "$(touching "the main loop")" = "" ]'
    check "a bare file name with a letter extension counts" '[ "$(touching "work.sh README.md a.c")" = "work.sh README.md a.c " ]'
    check "exact match overlaps"            '_paths_overlap src/a.sh src/a.sh'
    check "directory covers files under it" '_paths_overlap migrations/ migrations/001.sql && _paths_overlap migrations/001.sql migrations'
    check "sibling prefix does not overlap" '! _paths_overlap migrations/ migrations2/x.sql'
    check "different files do not overlap"  '! _files_overlap "a.sh" "b.sh"'
    check "a bare name overlaps a path ending in it" '_paths_overlap work.sh docs/sprintbias/scripts/work.sh && _paths_overlap docs/sprintbias/scripts/work.sh work.sh'
    check "a bare name does not overlap a longer name" '! _paths_overlap work.sh docs/scripts/homework.sh'
    check "a partial path overlaps a full path ending in it" '_paths_overlap help/chat.md docs/sprintbias/help/chat.md && _paths_overlap docs/sprintbias/help/chat.md help/chat.md'
    check "a partial path does not overlap a longer segment" '! _paths_overlap help/chat.md docs/myhelp/chat.md'
    check "./ and // collapse before comparing" '_paths_overlap src/./a.sh src/a.sh && _paths_overlap src//a.sh src/a.sh'
    check "an absolute path overlaps its repo-relative form" '_paths_overlap /home/me/proj/src/a.sh src/a.sh'
    crlf="$(printf 'src/a.sh, src/b.sh\r')"
    check "CRLF keeps the last path"             '[ "$(touching "$crlf")" = "src/a.sh src/b.sh " ]'
    sp='src/{a.sh, b.sh}'; open='src/{a.sh,b.sh'; nest='{a,{b,c}}/x.sh'
    check "a space inside braces still expands"  '[ "$(touching "$sp")" = "src/a.sh src/b.sh " ]'
    check "an unclosed brace closes at the word end" '[ "$(touching "$open")" = "src/a.sh src/b.sh " ]'
    check "nested braces expand"                 '[ "$(touching "$nest")" = "a/x.sh b/x.sh c/x.sh " ]'
    big=""; for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do big="$big{a,b}"; done; big="src/$big.sh"
    check "brace expansion caps at 64 paths"     '[ "$(touching "$big" | wc -w | tr -d " ")" -eq 64 ]'
    check "dotless names and dotfiles count"     '[ "$(touching "Makefile Dockerfile LICENSE .env .gitignore")" = "Makefile Dockerfile LICENSE .env .gitignore " ]'
    check "a non-ASCII path counts"              '[ "$(touching "docs/café.md")" = "docs/café.md " ]'
    check "prose with a slash is not a path"     '[ "$(touching "N/A and/or I/O read/write 24/7 client/server")" = "" ]'
    check "e.g without its dot and Ph.D are prose" '[ "$(touching "e.g Ph.D src/a.sh")" = "src/a.sh " ]'
    check "the repo root is stripped"            '[ "$(touching "$PWD/src/a.sh ./src//b.sh")" = "src/a.sh src/b.sh " ]'
    printf '## Grounding\n\n- **Touching:** src/a.sh\n' > "$TMP/t.md"
    check "a bulleted label counts"              '[ "$(_declared_files "$TMP/t.md")" = "src/a.sh" ]'
    printf '## Grounding\n\nTouching: src/a.sh\n' > "$TMP/t.md"
    check "a plain label counts"                 '[ "$(_declared_files "$TMP/t.md")" = "src/a.sh" ]'
    printf '## Grounding\n\n**Touching:**\n\n- src/a.sh\n- `src/b.sh`\n\nProse after.\n' > "$TMP/t.md"
    check "a list under the label counts"        '[ "$(_declared_files "$TMP/t.md" | tr "\n" " ")" = "src/a.sh src/b.sh " ]'
    printf '## Example\n\n```\n**Touching:** example/x.sh\n```\n\n## Grounding\n\n**Touching:** src/a.sh\n' > "$TMP/t.md"
    check "a Touching line in a code fence is skipped" '[ "$(_declared_files "$TMP/t.md")" = "src/a.sh" ]'
    printf '**Touching:** src/a.sh, CHANGELOG.md\n' > "$TMP/shared.md"
    check "shared file (CHANGELOG.md) never holds tasks apart" '[ "$(_declared_files "$TMP/shared.md" | tr "\n" " ")" = "src/a.sh " ]'
    SPRINTBIAS_SHARED_FILES=""
    check "PARALLEL_SHARED_FILES=none keeps the changelog as a conflict" '[ "$(_declared_files "$TMP/shared.md" | tr "\n" " ")" = "src/a.sh CHANGELOG.md " ]'
    printf 'PARALLEL_SHARED_FILES=none\n' > "$B/docs/sprintbias.local.conf"
    check "config PARALLEL_SHARED_FILES=none turns the exemption off" \
        '[ "$(cd "$B" && bash -c ". docs/sprintbias/lib.sh; sprintbias_cfg PARALLEL_SHARED_FILES")" = "none" ]'
    rm -f "$B/docs/sprintbias.local.conf"
}

# ── 4. Ctrl-C during a background post-landing job ────────────────────
s4() {
    echo "TERM during post-landing kills the job and leaves the task in doing/"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 401; task 402
    (cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 STUB_BREAK_PAUSE_401=60 STUB_BREAK_PAUSE_402=60 \
        exec bash docs/sprintbias/scripts/work.sh --jobs 2 </dev/null > "$TMP/term.out" 2>&1) &
    wpid=$!
    wait_for 30 eval 'seen break-start 401 && seen break-start 402' || true
    kill -TERM "$wpid" 2>/dev/null || true
    wait "$wpid" 2>/dev/null || true
    # The 60 s pause outlasts any wait for both to start on a loaded machine, so
    # a break-end means the run let a breaker finish. Wait for the stubs to go;
    # one still alive means the TERM missed it.
    wait_for 10 eval '! pgrep -f "$STUB" >/dev/null' || true
    out="$(cat "$TMP/term.out")"
    check "the breaker had started in the background" '[[ "$out" == *"Landing steps running in the background"* ]]'
    check "the run says it was interrupted" '[[ "$out" == *"Interrupted — killing background tasks"* ]]'
    check "the breaker jobs were killed (they never finished)" '[ -z "$(at break-end 401)$(at break-end 402)" ]'
    check "no breaker stub left running" '[ -z "$(pgrep -f "$STUB" || true)" ]'
    check "no post-landing or temp files left in docs/tmp" \
        '[ -z "$(ls -A "$B/docs/tmp" | grep -E "^\.post-land|\.tmp$" || true)" ]'
    check "no wake pipe left in docs/tmp" '[ -z "$(ls -A "$B/docs/tmp" | grep "^\.work-wake" || true)" ]'
    check "the tasks are left in doing/" '[ -f "$B/docs/tasks/doing/401-thing-401.md" ] && [ -f "$B/docs/tasks/doing/402-thing-402.md" ]'
}

# ── 6. A self-moved prerequisite that keeps running holds its dependent ──
s6() {
    echo "A dependent waits for a prerequisite that moved itself and keeps running"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 601; task 602; task 603 601
    # 601 moves itself only once 602 ends, so its linger is the window where a
    # slot is free and 603's prerequisite already sits in review/.
    out="$(STUB_SELF_MOVE=601 STUB_UNTIL_601="work-end 602" STUB_LINGER_601=5 work --jobs 2)"
    check "603 starts only after 601's run and breaker end" \
        '[ "$(at work-start 603)" -ge "$(at work-end 601)" ] && [ "$(at work-start 603)" -ge "$(at break-end 601)" ]'
    check "all three land" '[[ "$out" == *"▸ Done: 3 completed, 0 failed, 0 incomplete"* ]]'
}

# ── 7. A hung breaker is stopped at BREAK_TIMEOUT ─────────────────────
s7() {
    echo "A breaker past BREAK_TIMEOUT is stopped and the task lands"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 701; task 702 701
    t0=$SECONDS
    out="$(SPRINTBIAS_BREAK_TIMEOUT=2 STUB_BREAK_PAUSE_701=600 work --jobs 2)"
    check "the run does not wait for the hung breaker" '[ $((SECONDS - t0)) -lt 300 ]'
    check "the timeout is reported" '[[ "$out" == *"· Breaker: skipped — timed out after 2s and was stopped"* ]]'
    check "the hung breaker never finished (killed)" '[ -z "$(at break-end 701)" ]'
    check "the task gets a not-run note" \
        'grep -qF "**Breaker**: not run (timed out after 2s" "$B/docs/tasks/review/701-thing-701.md"'
    check "its dependent runs and both land" '[[ "$out" == *"▸ Done: 2 completed, 0 failed, 0 incomplete"* ]]'
}

# ── 7b. Each slot gets its own WORK_TIMEOUT (#636) ────────────────────
s7b() {
    echo "A worker past WORK_TIMEOUT is stopped; the other slots run to their end"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    # 711 hangs until its 20 s WORK_TIMEOUT; 712 runs 5 s and frees its slot;
    # 713 starts there and runs until the stop is logged (711's task file
    # reads timed out). Load stretches both 712's landing (713 starts later)
    # and the stop's stamp (713 waits longer) by up to ~10 s, so 713 starts
    # 6-17 s into 711's 20 s and sees the stop inside its own 20 s. 713 waits
    # on the stop, so its end always follows it; the check reads its start.
    task 711; task 712; task 713
    ( wait_for 60 grep -qsF "**Reason**: timed out" "$B/docs/tasks/doing/711-thing-711.md" \
        && echo "stopped 711 $(date +%s)" >> "$STUB_EVENTS" ) &
    out="$(SPRINTBIAS_KILL_GRACE=1 SPRINTBIAS_WORK_TIMEOUT=20 STUB_PAUSE_711=600 STUB_PAUSE_712=5 \
        STUB_UNTIL_713="stopped 711" work --jobs 2 --no-break)"; wait
    check "the hung slot is stopped and named once" \
        '[ "$(grep -c "#711 timed out (WORK_TIMEOUT 20s) and was stopped" <<<"$out")" -eq 1 ]'
    check "the hung worker never finished (killed)" '[ -z "$(at work-end 711)" ]'
    check "it stays in doing/, failed" \
        'grep -qF "**Reason**: timed out (WORK_TIMEOUT 20s)" "$B/docs/tasks/doing/711-thing-711.md"'
    check "713 was still running when 711 stopped, and ran to its end" \
        '[ -n "$(at stopped 711)" ] && [ -n "$(at work-end 713)" ] && [ "$(at work-start 713)" -lt "$(at stopped 711)" ]'
    check "the other slots land" '[ -f "$B/docs/tasks/review/712-thing-712.md" ] && [ -f "$B/docs/tasks/review/713-thing-713.md" ]'
    check "no stub worker is left running" '[ -z "$(pgrep -f "$STUB" || true)" ]'
}

# ── 16. A session ends at its result (#776) ───────────────────────────
s16() {
    echo "A worker that reports its result and stays up frees its slot and files"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    # 761 reports its result at once, then sleeps 90 s; 762 shares its file;
    # 763 holds the other slot until 762 starts (60 s at most), so a loaded
    # machine still passes. 761's sleep outlasts 763's cap, so a slot that is
    # never reused lets 763 end first and the order check fails.
    task 761 none "src/x.sh"; task 762 none "src/x.sh"; task 763
    out="$(SPRINTBIAS_KILL_GRACE=1 STUB_AFTER_761=90 STUB_UNTIL_763="work-start 762" work --jobs 2 --no-break)"
    check "761 lands in review/" '[ -f "$B/docs/tasks/review/761-thing-761.md" ]'
    check "761's session was stopped before its sleep ended" '[ -z "$(at after-end 761)" ]'
    # Order, not seconds: 763 holds the other slot until 762 starts, so 762
    # starting before 763 ends, in 761's slot, proves the freed slot was reused.
    check "762 starts after 761's result, before 763 ends, in 761's slot" \
        '[ -n "$(at work-start 762)" ] && [ "$(at work-start 762)" -gt "$(at work-end 761)" ] \
         && [ "$(at work-start 762)" -lt "$(at work-end 763)" ] && [ "$(slot_at work-start 762)" = "$(slot_at work-start 761)" ]'
    check "all three land" '[[ "$out" == *"▸ Done: 3 completed, 0 failed, 0 incomplete"* ]]'
    check "no stub worker is left running" '[ -z "$(pgrep -f "$STUB" || true)" ]'
}

# ── 8. The pool wakes when a job ends ─────────────────────────────────
s8() {
    echo "The pool wakes when a job ends, and a wait is said once"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    for i in 1 2 3 4 5 6; do task 80$i; done
    # One 3 s task staggers the others, so slots free and refill out of order.
    out="$(SPRINTBIAS_SLOT=9 STUB_PAUSE_801=3 work --jobs 2)"
    check "6 one-second tasks at --jobs 2 with the breaker all land" \
        '[[ "$out" == *"▸ Done: 6 completed, 0 failed, 0 incomplete"* ]]'
    # Pool slots (task 590): each job gets the lowest free SPRINTBIAS_SLOT.
    slots="$(for i in 1 2 3 4 5 6; do slot_at work-start 80$i; done | tr '\n' ' ')"
    check "every --jobs 2 worker sees slot 1 or 2, never the caller's 9: $slots" \
        '[ -z "$(printf "%s" "$slots" | tr -d "12 ")" ] && [ "$(printf "%s" "$slots" | wc -w | tr -d " ")" -eq 6 ]'
    check "the first two launches take 1 and 2" \
        '[ "$(awk "\$1 == \"work-start\" { print \$4 }" "$STUB_EVENTS" | head -2 | sort | tr "\n" " ")" = "1 2 " ]'
    clash=""
    for a in 801 802 803 804 805 806; do for b in 801 802 803 804 805 806; do
        [ "$a" -lt "$b" ] && overlap "$a" "$b" && [ "$(slot_at work-start "$a")" = "$(slot_at work-start "$b")" ] && clash="$clash $a/$b"
    done; done
    check "two jobs that run at once never share a slot${clash:+:$clash}" '[ -z "$clash" ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 811; task 812 811; task 813 812; task 814 813
    # The chain's pool polls every 120 s, not 3 s, so a pool that is never
    # woken loses ~2 minutes a handoff, which no machine load can hide.
    cp "$B/docs/sprintbias/scripts/work.sh" "$TMP/work.sh.orig"
    sed 's/&& _wait_wake 3$/\&\& _wait_wake 120/' "$TMP/work.sh.orig" > "$B/docs/sprintbias/scripts/work.sh"
    check "the chain's pool falls back to a 120 s poll" \
        'grep -q "&& _wait_wake 120$" "$B/docs/sprintbias/scripts/work.sh"'
    t0="$(date +%s)"
    out="$(work --jobs 2 --no-break)"
    cp "$TMP/work.sh.orig" "$B/docs/sprintbias/scripts/work.sh"
    check "a chain of 4 all lands" \
        '[[ "$out" == *"▸ Done: 4 completed, 0 failed, 0 incomplete"* ]]'
    # The wake itself: each prerequisite's end to its dependent's start, on the
    # stub's clock, against a fixed 120 s. Woken, the three handoffs took 2-5 s,
    # and 11-17 s under heavy load; jobs that never wake the pool wait out the
    # 120 s poll each time (~6 minutes), so 120 s sits far from both whatever
    # the load (#987). Start-up (work called → first worker started) shows in the line
    # for reading a failure; load can leave it at 2 s. The breaker's landing
    # steps would add to the gaps, so this chain runs --no-break (section 1
    # proves a dependent waits on its breaker).
    gaps=0; up=0
    for p in 811:812 812:813 813:814; do
        e="$(sec work-end "${p%:*}")"; s="$(sec work-start "${p#*:}")"
        if [ -n "$e" ] && [ -n "$s" ]; then gaps=$((gaps + s - e)); else gaps=999; fi
    done
    [ -n "$(sec work-start 811)" ] && up=$(( $(sec work-start 811) - t0 ))
    check "each handoff in the chain wakes the pool (3 handoffs ${gaps}s, start-up ${up}s)" \
        '[ "$gaps" -lt 120 ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    for i in 1 2 3 4 5 6; do task 82$i none src/app.sh; done
    out="$(work --jobs 4 --no-break)"
    check "6 tasks on one file print one wait line each (5), not one per blocker" \
        '[ "$(printf "%s\n" "$out" | grep -c " waits: shares src/app.sh")" -eq 5 ]'
    check "a run ends with the result line, the cost line, then Next" \
        '[ "$(printf "%s\n" "$out" | tail -3 | head -1 | cut -d, -f1)" = "▸ Done: 6 completed" ] \
         && [[ "$(printf "%s\n" "$out" | tail -2 | head -1)" == "▸ Cost: "* ]] \
         && [ "$(printf "%s\n" "$out" | tail -1)" = "Next: ./sprint.sh ship   # sign off what is in review, after the checklist above" ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md
    out="$(work)"
    check "an empty queue says so, then Next: status" \
        '[ "$(printf "%s\n" "$out" | tail -2 | head -1)" = "▸ No tasks to work in docs/tasks/next." ] && [ "$(printf "%s\n" "$out" | tail -1)" = "Next: ./sprint.sh status   # see what to start or sign off" ]'
    check "no wake pipe left after a run" '[ -z "$(ls -A "$B/docs/tmp" | grep "^\.work-wake" || true)" ]'
}

# ── 9. Launch order: longest chain first (task 589) ───────────────────
s9() {
    echo "The task with the longest chain behind it launches first"
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 910; task 911; task 912; task 913 912; task 914 913
    out="$(work --dry-run)"
    check "--dry-run lists launch order: 912 first, then 913, 910, 911, 914" \
        '[ "$(printf "%s\n" "$out" | sed -n "s/^    #\([0-9]*\) .*/\1/p" | tr "\n" " ")" = "912 913 910 911 914 " ]'
    check "--dry-run shows each task's chain" \
        '[[ "$out" == *"#912  Thing 912  (READY, chain 2)"* && "$out" == *"#913  Thing 913  (READY, waits on 912, chain 1)"* && "$out" == *"#910  Thing 910  (READY, chain 0)"* ]]'
    check "--dry-run moves nothing" '[ "$(ls "$B/docs/tasks/next" | grep -c "^91")" -eq 5 ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 920 none "src/x.sh"; task 921 none "src/x.sh"; task 922 921
    ord="$(order)"
    check "the chain head (921) launches first; 920 waits on its shared file ($ord)" \
        '[ "${ord%% *}" = 921 ] && [ "$(why 920 921)" = "shares src/x.sh with running #921" ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    task 950; task 951 none "src/a.sh src/b.sh"; uses 951 "src/z.sh"; task 952 none "src/z.sh"; task 953 950
    out="$(work --dry-run)"
    check "--dry-run: the chain (950) first, then 952 (951 uses its file), then 951, 953" \
        '[ "$(printf "%s\n" "$out" | sed -n "s/^    #\([0-9]*\) .*/\1/p" | tr "\n" " ")" = "950 952 951 953 " ]'
}

# ── 10. The runner's proof runs in the job (task 584) ──────────────────
s10() {
    echo "The runner proves unproven landings inside the job slot"
    rm -f "$B"/docs/tasks/*/*.md; : > "$STUB_EVENTS"
    mkdir -p "$B/docs/tests"
    # The proof runs until 203 has started (at most 30 s), not for a fixed time.
    printf '#!/usr/bin/env bash\necho "proof-start 201 $(date +%%s)" >> "%s"\nfor _ in $(seq 1 300); do grep -q "^work-start 203 " "%s" && break; sleep 0.1; done\necho "proof-end 201 $(date +%%s)" >> "%s"\n' \
        "$STUB_EVENTS" "$STUB_EVENTS" "$STUB_EVENTS" > "$B/docs/tests/slow-ok.sh"
    task 201; task 202; task 203
    for i in 201 202; do
        f="$B/docs/tasks/next/$i-thing-$i.md"
        t=none; [ "$i" = 201 ] && t=docs/tests/slow-ok.sh
        awk -v t="$t" 'NR == 2 { print ""; print "**Tests**: " t } { print }' "$f" > "$f.t" && mv "$f.t" "$f"
    done
    out="$(SPRINTBIAS_BREAK=off STUB_NOPROOF_201=1 STUB_NOPROOF_202=1 STUB_PAUSE_203=1 work --jobs 2)"
    r201="$B/docs/tasks/review/201-thing-201.md"; r202="$B/docs/tasks/review/202-thing-202.md"
    check "201 lands in review/ proven by its Tests" 'grep -q "· bash docs/tests/slow-ok.sh · pass" "$r201"'
    check "202 (Tests none) lands in review/ unproven" '[ -f "$r202" ] && ! grep -q "^\*\*Proof\*\*" "$r202"'
    check "the recap names 202 with the <cmd> proof line" '[[ "$out" == *"#202 in review, unproven → ./sprint.sh proof 202 \"<cmd>\""* ]]'
    check "the recap does not name proven 201" '[[ "$out" != *"#201 in review, unproven"* ]]'
    check "the proof ran in a background job" '[[ "$out" == *"Landing steps running in the background"* ]]'
    check "203 launched while 201's proof ran" '[ -n "$(at work-start 203)" ] && [ "$(at work-start 203)" -le "$(at proof-end 201)" ]'
    check "the run drains" '[[ "$out" == *"▸ Done: 3 completed, 0 failed, 0 incomplete"* ]]'
}

# ── 11. A split task's follow-on joins the run (task 593) ─────────────
# s11 MODE: every follow-on case, run sequential or at --jobs 2.
s11() {
    local mode="$1" jobs=()
    echo "A worker that splits its task hands the rest on as a follow-on ($mode)"
    mkdir -p "$B/docs/plans"
    # A plan run is parallel by default (#960): sequential mode asks for --steady.
    if [ "$mode" = parallel ]; then jobs=(--jobs 2); else jobs=(--steady); fi
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 301; plantask 302; plan 301 302
    out="$(SPRINTBIAS_BREAK=off work plan 5 ${jobs[@]+"${jobs[@]}"})"
    check "$mode: no follow-on, no ↳ line" '[[ "$out" != *"↳"* && "$out" == *"▸ Done: 2 completed, 0 failed"* ]]'
    # guards: the default turning parallel (#960) left this sequential case running in parallel.
    check "$mode: the run is the mode it names" \
        'if [ "$mode" = parallel ]; then [[ "$out" == *"▸ Launched"* ]]; else [[ "$out" == *"▸ Task 1/2"* && "$out" != *"▸ Launched"* ]]; fi'

    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 311; plantask 312; plan 311 312
    out="$(SPRINTBIAS_BREAK=off STUB_SPLIT_311="315:5:backlog" work plan 5 ${jobs[@]+"${jobs[@]}"})"
    check "$mode: one follow-on prints ↳ #311 continued as #315" '[[ "$out" == *"↳ #311 continued as #315"* ]]'
    check "$mode: …it joins and lands after its parent" \
        '[ -f "$B/docs/tasks/review/315-rest-315.md" ] && [ "$(at work-start 315)" -ge "$(at work-end 311)" ]'
    check "$mode: …311 lands on its proof as usual" 'grep -q "^\*\*Proof\*\*" "$B/docs/tasks/review/311-thing-311.md"'
    check "$mode: …the plan lists it" 'grep -q "^- #315 " "$B/docs/plans/5-probe.md"'
    check "$mode: …and the run counts it" '[[ "$out" == *"▸ Done: 3 completed, 0 failed"* ]]'

    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 321; plan 321
    out="$(SPRINTBIAS_BREAK=off STUB_SPLIT_321="325:5:next 326:5:backlog" work plan 5 ${jobs[@]+"${jobs[@]}"})"
    check "$mode: two follow-ons both print" '[[ "$out" == *"↳ #321 continued as #325"* && "$out" == *"↳ #321 continued as #326"* ]]'
    check "$mode: …and both join" '[ -f "$B/docs/tasks/review/325-rest-325.md" ] && [ -f "$B/docs/tasks/review/326-rest-326.md" ]'

    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 331; plan 331
    out="$(SPRINTBIAS_BREAK=off STUB_SPLIT_331="335:9:next" work plan 5 ${jobs[@]+"${jobs[@]}"})"
    check "$mode: a follow-on in another plan prints" '[[ "$out" == *"↳ #331 continued as #335 (plan 9, not this run"* ]]'
    check "$mode: …and waits in next/" '[ -f "$B/docs/tasks/next/335-rest-335.md" ] && [ -z "$(at work-start 335)" ]'

    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 341; plan 341
    out="$(SPRINTBIAS_BREAK=off STUB_SPLIT_341="345:5:next" STUB_FAIL_341=1 work plan 5 ${jobs[@]+"${jobs[@]}"})"
    check "$mode: a failed worker's follow-on does not join" '[[ "$out" != *"↳"* ]] && [ -z "$(at work-start 345)" ]'
    check "$mode: …the failure routes as today" \
        '[[ "$out" == *"Stopped: run ended"* ]] && [ -f "$B/docs/tasks/doing/341-thing-341.md" ]'

    # Breaker cases (#593): **Parent** also groups chat and split children, so a
    # child that existed before the run is not a follow-on; a follow-on without
    # READY stays put; a **Plan** written "#5(probe)" still matches.
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 361; plantask 362; plan 361 362
    printf '# Task 363: Child of 361\n\n**Plan**: 5\n**Parent**: 361\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n' \
        > "$B/docs/tasks/backlog/363-child-363.md"
    out="$(SPRINTBIAS_BREAK=off work plan 5 ${jobs[@]+"${jobs[@]}"})"
    check "$mode: a child filed before the run is no follow-on" \
        '[[ "$out" != *"↳"* ]] && [ -f "$B/docs/tasks/backlog/363-child-363.md" ] && ! grep -q "#363" "$B/docs/plans/5-probe.md"'

    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 371; plan 371
    out="$(SPRINTBIAS_BREAK=off STUB_SPLIT_371="375:5:backlog" STUB_UNREADY=1 work plan 5 ${jobs[@]+"${jobs[@]}"})"
    check "$mode: a follow-on without READY is gated and joins this run" \
        '[[ "$out" == *"↳ #371 continued as #375 — gating it to join this run"* ]] && [ -n "$(at gate 375-rest-375.md)" ] && [ -f "$B/docs/tasks/review/375-rest-375.md" ] && [ "$(at work-start 375)" -ge "$(at work-end 371)" ]'
    check "$mode: …the plan lists it" 'grep -q "^- #375 " "$B/docs/plans/5-probe.md"'

    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 391; plan 391
    out="$(SPRINTBIAS_BREAK=off STUB_SPLIT_391="395:5:backlog" STUB_UNREADY=1 STUB_GATE=BLOCKED work plan 5 ${jobs[@]+"${jobs[@]}"})"
    # A follow-on the gate stops stays in backlog/ and
    # never starts this run.
    check "$mode: a follow-on the gate stops stays out of the run" \
        '[ -f "$B/docs/tasks/backlog/395-rest-395.md" ] && [ -z "$(at work-start 395)" ]'

    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 396; plan 396
    out="$(SPRINTBIAS_BREAK=off STUB_SPLIT_396="397:5:backlog" STUB_UNREADY=1 STUB_OWNER_HUMAN=1 work plan 5 ${jobs[@]+"${jobs[@]}"})"
    check "$mode: a person's-step follow-on is not gated and stays in backlog/" \
        '[[ "$out" == *"↳ #396 continued as #397 (a person'"'"'s step"* ]] && [ -z "$(at gate 397-rest-397.md)" ] && [ -f "$B/docs/tasks/backlog/397-rest-397.md" ]'

    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 381; plan 381
    out="$(SPRINTBIAS_BREAK=off STUB_SPLIT_381="385:#5(probe):next" work plan 5 ${jobs[@]+"${jobs[@]}"})"
    check "$mode: a **Plan** written '#5(probe)' joins" '[ -f "$B/docs/tasks/review/385-rest-385.md" ]'
}
s11_sequential() { s11 sequential; }
s11_parallel() { s11 parallel; }
s11_plain() {
    echo "Outside a plan run a follow-on waits"
    rm -f "$B"/docs/tasks/*/[0-9]*.md "$B"/docs/plans/*.md; : > "$STUB_EVENTS"
    task 351
    out="$(SPRINTBIAS_BREAK=off STUB_SPLIT_351="355:none:backlog" work)"
    check "outside a plan run the follow-on prints and waits in next/" \
        '[[ "$out" == *"↳ #351 continued as #355 (waits in next/"* ]] && [ -f "$B/docs/tasks/next/355-rest-355.md" ] && [ -z "$(at work-start 355)" ]'
}

# ── 12. A plan member gets its own breaker at landing (task 911) ─────
s12() {
    echo "A plan member gets its own breaker at landing; BREAK=plan reads as on"
    mkdir -p "$B/docs/plans"; cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$B/docs/tasks/"
    rm -f "$B"/docs/tasks/*/[0-9]*.md "$B"/docs/plans/*.md; : > "$STUB_EVENTS"
    plantask 401; plantask 402 401; plantask 403 402; task 404; plan 401 402 403
    out="$(STUB_WORK_FILES=1 work --jobs 3)"
    # guards: with polish retired, plan members landed with no adversarial pass at all.
    check "the default runs the breaker on each plan member" \
        '[ -n "$(at break-start 401)" ] && [ -n "$(at break-start 402)" ] && [ -n "$(at break-start 403)" ]'
    check "…and no AI audit" '[[ "$out" != *"Read-only audit"* ]] && [[ "$out" != *"Audit: running"* ]]'
    check "402 (depends on 401) launches once 401's breaker ends" '[ "$(at work-start 402)" -ge "$(at break-end 401)" ]'
    check "404 (no plan) keeps the per-task breaker" '[ -n "$(at break-start 404)" ]'
    check "the whole chain lands" '[[ "$out" == *"▸ Done: 4 completed, 0 failed"* ]]'

    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 411; plantask 412 411; plan 411 412
    out="$(SPRINTBIAS_BREAK=plan STUB_WORK_FILES=1 STUB_BREAK_PAUSE_411=3 work --jobs 3)"
    # guards: a project config still holding BREAK=plan lost the breaker on upgrade.
    check "BREAK=plan reads as on: a plan member gets the breaker, its dependent waits" \
        '[ -n "$(at break-start 411)" ] && [ "$(at work-start 412)" -ge "$(at break-end 411)" ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    plantask 421; plan 421
    out="$(STUB_WORK_FILES=1 work --no-break)"
    check "--no-break: no breaker" '[ -z "$(at break-start 421)" ]'
    rm -rf "$B"/docs/tasks/*/[0-9]*.md "$B"/docs/plans/*.md "$B/src" "$B/docs/tasks/.TEMPLATE-task.md"
}

# ── 13. SPRINTBIAS_SLOT per pool job (task 590) ───────────────────────
s13() {
    echo "A job's proof keeps its SPRINTBIAS_SLOT"
    mkdir -p "$B/docs/tests"
    # Pool slots: section 8. Here: the proof run and sequential runs.
    # The proof run (in the post-landing job) sees its worker's slot; the slot
    # stays held until that job ends, so a task launched meanwhile gets the other.
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    # The proof holds its slot until 513 has started (at most 30 s), not for a
    # fixed time, so a loaded machine cannot end it before 513 launches.
    printf '#!/usr/bin/env bash\necho "proof-start 511 $(date +%%s) ${SPRINTBIAS_SLOT:-}" >> "%s"\nfor _ in $(seq 1 300); do grep -q "^work-start 513 " "%s" && break; sleep 0.1; done\necho "proof-end 511 $(date +%%s)" >> "%s"\n' \
        "$STUB_EVENTS" "$STUB_EVENTS" "$STUB_EVENTS" > "$B/docs/tests/slot-proof.sh"
    task 511; task 512; task 513
    f="$B/docs/tasks/next/511-thing-511.md"
    awk 'NR == 2 { print ""; print "**Tests**: docs/tests/slot-proof.sh" } { print }' "$f" > "$f.t" && mv "$f.t" "$f"
    out="$(SPRINTBIAS_BREAK=off STUB_NOPROOF_511=1 STUB_PAUSE_512=2 STUB_PAUSE_513=1 work --jobs 2)"
    check "511's proof run sees 511's worker slot ($(slot_at work-start 511))" \
        '[ -n "$(slot_at proof-start 511)" ] && [ "$(slot_at proof-start 511)" = "$(slot_at work-start 511)" ]'
    check "513, launched while 511's proof ran, gets the other slot" \
        '[ "$(at work-start 513)" -le "$(at proof-end 511)" ] && [ "$(slot_at work-start 513)" != "$(slot_at work-start 511)" ]'

    # Sequential work and promote run with SPRINTBIAS_SLOT unset, even when set.
    : > "$STUB_EVENTS"
    task 531
    out="$(SPRINTBIAS_SLOT=3 work --no-break)"
    check "sequential work runs its worker with SPRINTBIAS_SLOT unset" \
        '[ -n "$(at work-start 531)" ] && [ -z "$(slot_at work-start 531)" ]'
    printf '#!/usr/bin/env bash\necho "promote-test 531 $(date +%%s) ${SPRINTBIAS_SLOT:-}" >> "%s"\n' "$STUB_EVENTS" > "$B/docs/tests/slot-promote.sh"
    r="$B/docs/tasks/review/531-thing-531.md"
    awk 'NR == 2 { print ""; print "**Tests**: docs/tests/slot-promote.sh" } { print }' "$r" > "$r.t" && mv "$r.t" "$r"
    (cd "$B" && SPRINTBIAS_SLOT=3 SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" bash docs/sprintbias/scripts/ship.sh 531 </dev/null >/dev/null 2>&1 || true)
    check "promote runs a task's Tests with SPRINTBIAS_SLOT unset" \
        '[ -n "$(at promote-test 531)" ] && [ -z "$(slot_at promote-test 531)" ]'
    check "the lone runs leave no slot lock behind" '[ -z "$(ls "$SPRINTBIAS_SLOT_DIR")" ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md "$B/docs/tests/slot-"*.sh

    # (#961) One claim for the whole machine: sprintbias_slot_claim, called
    # directly, each case on its own lock folder. A live holder is a sleep.
    sleep 300 & live=$!
    sh -c 'exit 0' & dead=$!; wait "$dead" || true
    d="$TMP/su1"
    r="$(sc "$d" 'sprintbias_slot_claim default; echo "[$_sb_slot] [${SPRINTBIAS_SLOT:-}] [$SPRINTBIAS_SLOT_PID] $(cat "$d/default")"')"
    check "a lone sequential run or ship gets the default, its lock holding its pid: $r" '[ "$r" = "[] [] [$$] $$" ]'
    d="$TMP/su2"; mkdir -p "$d"; echo "$live" > "$d/default"
    r="$(sc "$d" 'sprintbias_slot_claim default; echo "$_sb_slot ${SPRINTBIAS_SLOT:-} $(cat "$d/1")"')"
    check "a sequential run beside a live default holder gets slot 1: $r" '[ "$r" = "1 1 $$" ]'
    d="$TMP/su3"; mkdir -p "$d"; echo "$live" > "$d/1"
    r="$(sc "$d" 'sprintbias_slot_claim job; a=$_sb_slot; sprintbias_slot_claim job; b=$_sb_slot
        sprintbias_slot_release "$a"; sprintbias_slot_claim job; echo "$a $b $_sb_slot ${SPRINTBIAS_SLOT:-unset} $([ -f "$d/default" ] && echo default)"')"
    check "parallel jobs take the lowest free numbers from 1 past another run's, a released one is reused, and none is exported: $r" \
        '[ "$r" = "2 3 2 unset " ]'
    d="$TMP/su4"; mkdir -p "$d"; echo "$live" > "$d/default"
    r="$(sc "$d" 'sprintbias_slot_claim default; c="$(bash -c ". docs/sprintbias/lib.sh; sprintbias_slot_claim default; echo \$_sb_slot")"; echo "$c $(ls "$d" | tr "\n" " ")"')"
    check "a child of a claimer keeps its parent's slot and claims none: $r" '[ "$r" = "1 1 default " ]'
    r="$(SPRINTBIAS_SLOT=3 SPRINTBIAS_SLOT_PID="$dead" sc "$TMP/su5" 'sprintbias_slot_claim default; echo "[$_sb_slot] [${SPRINTBIAS_SLOT:-}]"')"
    check "a slot inherited from a dead claimer is dropped: $r" '[ "$r" = "[] []" ]'
    d="$TMP/su6"; mkdir -p "$d"; echo "$dead" > "$d/default"; echo "$dead" > "$d/1"
    r="$(sc "$d" 'sprintbias_slot_claim default; a="[$_sb_slot]"; sprintbias_slot_claim job; echo "$a $_sb_slot $(cat "$d/default") $(ls "$d" | wc -l | tr -d " ")"')"
    check "a lock left by a dead pid is free: default and 1 are taken over: $r" '[ "$r" = "[] 1 $$ 2" ]'
    # Guards (#973): the reaper removed a lock it read empty, which could be a claim linked in that instant.
    d="$TMP/su6e"; mkdir -p "$d"; : > "$d/default"
    r="$(sc "$d" 'sprintbias_slot_claim default; echo "$_sb_slot $([ -f "$d/default" ] && [ ! -s "$d/default" ] && echo empty-kept)"')"
    check "a lock with no pid stays and the claimer moves on to the next slot: $r" '[ "$r" = "1 empty-kept" ]'
    # Breaker (#961): runs starting together after a crash both won one dead holder's slot.
    # Guards (#973 breaker): a claimer that died holding a reap lock left it for the next
    # reapers to clear, and two reapers then removed each other's fresh claims: default and 1
    # carry dead reap locks, old (.reap) and new (.reap.PID) names.
    d="$TMP/su7"; mkdir -p "$d"; for s in default 1 2 3; do echo "$dead" > "$d/$s"; done
    for s in default 1; do echo "$dead" > "$d/$s.reap"; echo "$dead" > "$d/$s.reap.$dead"; done
    # Each claimer holds its slot by blocking on the go fifo, and one line per
    # claimer written to fd 3 releases them all, so no claimer polls or sleeps.
    # fd 3 stays open until every claimer exits. Guards (breaker): closing fd 3
    # to release them left a claimer slower than the 30 s cap blocked opening
    # the fifo with no writer, and the suite hung on wait in place of failing.
    cl=(); mkfifo "$TMP/go"; exec 3<> "$TMP/go"
    for k in 1 2 3 4 5 6 7 8 9 10 11 12; do
        (cd "$B" && SPRINTBIAS_SLOT_DIR="$d" bash -c '. docs/sprintbias/lib.sh; sprintbias_slot_claim default
            exec 4< "$1/go"; echo "${_sb_slot:-default}" >> "$1/out"; read -r -t 60 _ <&4' _ "$TMP" 2>> "$TMP/su7.err") 3>&- &
        cl+=("$!")
    done
    wait_for 30 sh -c '[ "$(wc -l < "$1/out" 2>/dev/null)" -ge 12 ]' _ "$TMP" || true
    printf '\n%.0s' "${cl[@]}" >&3; wait "${cl[@]}" 2>/dev/null || true; exec 3>&-
    r="$(sort "$TMP/out" | uniq -d | tr '\n' ' ')"
    check "claimers starting together over dead holders' locks never share a slot: ${r:-none shared}" \
        '[ "$(wc -l < "$TMP/out" | tr -d " ")" -eq 12 ] && [ -z "$r" ] && [ ! -s "$TMP/su7.err" ]'
    : > "$TMP/afile"
    r="$(sc "$TMP/afile/slots" 'sprintbias_slot_claim default; a="[$_sb_slot]"; sprintbias_slot_claim job; b=$_sb_slot; sprintbias_slot_claim job; echo "$a $b $_sb_slot"' 2> "$TMP/su.err")"
    check "an unwritable lock folder falls back to per-run numbering: $r" '[ "$r" = "[] 1 2" ]'
    check "... with one ⚠ line" '[ "$(grep -c "⚠" "$TMP/su.err")" -eq 1 ] && [ "$(wc -l < "$TMP/su.err" | tr -d " ")" -eq 1 ]'

    # A sequential run started while another run holds the default tests on 1,
    # and frees it at exit.
    : > "$STUB_EVENTS"; echo "$live" > "$SPRINTBIAS_SLOT_DIR/default"
    task 532
    out="$(work --no-break)"
    check "a sequential run beside a live default holder runs its worker on slot 1" \
        '[ "$(slot_at work-start 532)" = 1 ] && [ ! -e "$SPRINTBIAS_SLOT_DIR/1" ]'
    rm -f "$SPRINTBIAS_SLOT_DIR/default" "$B"/docs/tasks/*/[0-9]*.md

    # Two parallel runs at once, in two checkouts, share no number: each
    # worker waits until all four have started, so all four run together.
    : > "$STUB_EVENTS"
    B2="$TMP/board2"; rm -rf "$B2"; cp -R "$B" "$B2"; rm -f "$B2/docs/tmp/run.lock"
    task 571; task 572; mv "$B"/docs/tasks/next/57[12]-*.md "$TMP/"
    task 573; task 574; mv "$B"/docs/tasks/next/57[34]-*.md "$B2/docs/tasks/next/"; mv "$TMP"/57[12]-*.md "$B/docs/tasks/next/"
    all="work-start 571,work-start 572,work-start 573,work-start 574"
    export STUB_UNTIL_571="$all" STUB_UNTIL_572="$all" STUB_UNTIL_573="$all" STUB_UNTIL_574="$all"
    work --jobs 2 --no-break > "$TMP/run-a.out" & pa=$!
    out="$(B="$B2" work --jobs 2 --no-break)"; wait "$pa" || true
    unset STUB_UNTIL_571 STUB_UNTIL_572 STUB_UNTIL_573 STUB_UNTIL_574
    slots="$(for i in 571 572 573 574; do slot_at work-start "$i"; done | sort | tr '\n' ' ')"
    check "two parallel runs at once never share a number: $slots" '[ "$slots" = "1 2 3 4 " ]'
    check "both runs land their tasks" '[[ "$out" == *"▸ Done: 2 completed"* ]] && grep -q "▸ Done: 2 completed" "$TMP/run-a.out"'
    check "... and free every slot at exit" '[ -z "$(ls "$SPRINTBIAS_SLOT_DIR")" ]'
    { kill "$live"; wait "$live"; } 2>/dev/null || true
    rm -rf "$B2" "$B"/docs/tasks/*/[0-9]*.md

    check "help work says runs at once never share a slot and a lone run uses the default" \
        'grep -q "runs at once on one machine never share" "$B/docs/sprintbias/help/work.md" && grep -q "lone run uses the default test setup" "$B/docs/sprintbias/help/work.md"'
}
# sc DIR SCRIPT -> SCRIPT run with lib.sh loaded on the board, slot locks in DIR
sc() { local d="$1"; shift; (cd "$B" && . docs/sprintbias/lib.sh && export SPRINTBIAS_SLOT_DIR="$d" && d="$d" && eval "$1"); }

# ── 14. One run owns the checkout; a task moved out mid-run is skipped ─
s14() {
    echo "One run per checkout, and a task that leaves the queue is skipped"
    : > "$STUB_EVENTS"
    printf '#!/usr/bin/env bash\nsleep 30\n' > "$TMP/work.sh"
    bash "$TMP/work.sh" & holder=$!
    echo "$holder work 09:00:00" > "$B/docs/tmp/run.lock"
    task 541
    out="$(work --no-break)"
    check "a second run stops while the holder is live" \
        '[[ "$out" == *"A work run (pid $holder, started 09:00:00) is live in this checkout"* ]] && [ -f "$B/docs/tasks/next/541-thing-541.md" ]'
    out="$(work --dry-run)"
    check "a --dry-run preview runs beside a live run" '[[ "$out" != *"is live in this checkout"* ]]'
    out="$(work 541 --no-break)"
    check "one task (work <id>) runs beside a live run" '[ -f "$B/docs/tasks/review/541-thing-541.md" ]'
    kill "$holder" 2>/dev/null; wait "$holder" 2>/dev/null || true
    task 542
    out="$(work --no-break)"
    check "a dead holder's lock is taken over" '[ -f "$B/docs/tasks/review/542-thing-542.md" ]'
    check "a finished run removes its own lock" '[ ! -f "$B/docs/tmp/run.lock" ]'
    rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    for mode in "--jobs 2" ""; do
        task 551; task 552 551
        # The move lands once 551 runs, and 551 runs until the move is logged.
        ( wait_for 20 seen work-start 551 || true
          mv "$B/docs/tasks/next/552-thing-552.md" "$B/docs/tasks/backlog/"
          echo "moved 552 $(date +%s)" >> "$STUB_EVENTS" ) &
        out="$(STUB_UNTIL_551="moved 552" work --no-break $mode)"; wait
        check "${mode:-sequential}: a task moved to backlog/ mid-run is skipped, not launched" \
            '[[ "$out" == *"#552 left the queue (now in docs/tasks/backlog/); skipped"* ]] && [ -z "$(at work-start 552)" ] && [ -f "$B/docs/tasks/backlog/552-thing-552.md" ]'
        rm -f "$B"/docs/tasks/*/[0-9]*.md; : > "$STUB_EVENTS"
    done
}
# ── 15. Small tasks that share a file run in one session ─────────────
# small ID [DEPENDS] [TOUCHING] [SIZE] -> task() with **Size**: SIZE (small)
small() { task "$1" "${2:-none}" "${3:-src/one.sh}"; f="$B/docs/tasks/next/$1-thing-$1.md"
    awk -v s="${4-small}" 'NR == 2 { print ""; print "**Size**: " s } { print }' "$f" > "$f.t" && mv "$f.t" "$f"; }
# sessions -> each worker session's task ids (sorted), in run order, |-joined
sessions() { grep '^session ' "$STUB_EVENTS" | while read -r _ ids; do printf '%s\n' $ids | sort | paste -sd' ' -; done | paste -sd'|' -; }
landed() { local i; for i; do [ -f "$B/docs/tasks/review/$i-thing-$i.md" ] && grep -q '^\*\*Proof\*\*:' "$B/docs/tasks/review/$i-thing-$i.md" || return 1; done; }
bkeys() { cat "$B"/docs/tmp/run-work-*.jsonl | grep '"event":"task_started"' | sed -n 's/.*"batch":"\([^"]*\)".*/\1/p' | while read -r k; do printf '%s\n' "$k" | tr + '\n' | sort | paste -sd+ -; done | sort | uniq -c | awk '{print $1 "x" $2}' | paste -sd' ' -; }
clean() { rm -f "$B"/docs/tasks/*/[0-9]*.md "$B"/docs/tmp/run-*.jsonl; : > "$STUB_EVENTS"; }
s15() {
    echo "Small tasks that share a file run in one session"
    for mode in "" "--jobs 2"; do
        m="${mode:-sequential}"; clean
        small 601; small 602; small 603 none "\`src/one.sh\` (the loop), docs/x.md"
        out="$(work --no-break $mode)"
        check "$m: three small tasks on one file run in one session" '[ "$(sessions)" = "601 602 603" ]'
        check "$m: each lands in review/ with its own Proof line" 'landed 601 602 603'
        check "$m: every member's task_started carries one batch key" '[ "$(bkeys)" = "3x601+602+603" ]'
        check "$m: the journal holds one session for the batch" \
            '[ "$(cat "$B"/docs/tmp/run-work-*.jsonl | grep -c "\"event\":\"session_started\"")" = 1 ]'
        check "$m: the run says it" '[[ "$out" == *"in one session (small, sharing files)"* ]] && [[ "$out" == *"▸ Done: 3 completed, 0 failed, 0 incomplete"* ]]'
        check "$m: no batch scratch files left" '[ -z "$(ls -A "$B/docs/tmp" | grep -E "^\.(batch|post-land)" || true)" ]'
        clean
        small 611; small 612; small 613
        out="$(STUB_FAIL_612=1 work --no-break $mode)"
        check "$m: a failing member does not hold back the others" 'landed 611 613'
        check "$m: it stays in doing/ with its resume line" \
            '[ -f "$B/docs/tasks/doing/612-thing-612.md" ] && [[ "$out" == *"Resume: ./sprint.sh work 612"* ]]'
        clean
        small 621; small 622
        out="$(STUB_SKIP_622=1 work --no-break $mode)"
        check "$m: a member left without ## Completed resumes once, alone" '[ "$(sessions)" = "621 622|622" ] && landed 621'
        check "$m: …then stays in doing/ with its resume line" \
            '[ -f "$B/docs/tasks/doing/622-thing-622.md" ] && [[ "$out" == *"Resume: ./sprint.sh work 622"* ]]'
    done
}
# The batch edges, decided by _batchable and _batch_from themselves (no work
# run; test.md ## Proving work): s15 keeps the pool's whole runs.
BATCH_FNS="_is_runnable _declared_files _batchable _batch_from"
# batch [IDX] [LAUNCHED] [COUNT] -> the ids _batch_from puts in one session
# with the lead at IDX, over the board's doing/ then next/ files in id order,
# space-joined; empty when the lead runs alone. COUNT defaults to the queue
# length; WORKING_DIR and BATCH_MAX are s15b's, read from work.sh's own lines.
batch() { lb _bf "$@"; }
_bf() {
    local TASK_FILES _BATCH LAUNCHED="${2:-0}" COUNT k out
    TASK_FILES=($(ls docs/tasks/doing/*.md docs/tasks/next/*.md 2>/dev/null))
    COUNT="${3:-${#TASK_FILES[@]}}"
    _open() { return 0; }
    _batch_from "${1:-0}" _open
    [ "${#_BATCH[@]}" -gt 0 ] || return 0
    out="$(task_id "${TASK_FILES[${1:-0}]}")"
    for k in "${_BATCH[@]}"; do out="$out $(task_id "${TASK_FILES[$k]}")"; done
    printf '%s' "$out"
}
s15b() {
    echo "Batch edges: empty, one, many, malformed, dependent, again, count"
    local fn missing="" WORKING_DIR="" BATCH_MAX=""
    unset -f $BATCH_FNS
    # A one-liner's closing } ends it on its first line; s3's /^\}/ alone runs on.
    eval "$(awk '/^(_is_runnable|_declared_files|_batchable|_batch_from)\(\) \{/ { g = 1; print; if (/\}$/) g = 0; next }
        g { print } g && /^\}/ { g = 0 }' "$WORK")"
    # fail (breaker, #951): a copied BATCH_MAX=4 passed while work.sh batched 3 or 8.
    eval "$(grep -E '^(WORKING_DIR|BATCH_MAX)=' "$WORK")"
    for fn in $BATCH_FNS; do declare -F "$fn" >/dev/null || missing="$missing $fn"; done
    for fn in WORKING_DIR BATCH_MAX; do [ -n "${!fn}" ] || missing="$missing $fn"; done
    if [ -n "$missing" ]; then
        check "work.sh defines the batch functions (missing:$missing)" false; return 0
    fi
    clean; task 631 none src/one.sh; task 632 none src/one.sh
    check "empty: no small task forms no batch" '[ -z "$(batch)" ]'
    clean; small 641
    check "one: a lone small task runs alone" '[ -z "$(batch)" ]'
    clean; for i in 651 652 653 654 655 656; do small $i; done
    check "many: six small tasks on one file batch as 4, then 2" \
        '[ "$(batch)" = "651 652 653 654" ] && [ "$(batch 4 4)" = "655 656" ]'
    clean; small 661; small 662 none src/one.sh ""; small 663 none src/one.sh medium; small 664 none src/one.sh " Small "
    check "malformed: Size blank or another word is not small; ' Small ' is" '[ "$(batch)" = "661 664" ]'
    clean; small 671; small 672 671; small 673
    check "a member that depends on another is left for a later session" '[ "$(batch)" = "671 673" ]'
    clean; small 681; small 682; small 683
    mv "$B/docs/tasks/next/681-thing-681.md" "$B/docs/tasks/doing/"
    check "again: a small task in doing/ resumes alone; the queued ones batch" \
        '[ -z "$(batch)" ] && ! lb _batchable docs/tasks/doing/681-thing-681.md && lb _batchable docs/tasks/next/682-thing-682.md && [ "$(batch 1)" = "682 683" ]'
    clean; small 691; small 692; small 693 none src/other.sh
    check "a small task on another file is not batched" '[ "$(batch)" = "691 692" ] && [ -z "$(batch 2)" ]'
    clean; for i in 701 702 703 704; do small $i; done
    check "count: under COUNT=2 a batch holds one member beside the lead" '[ "$(batch 0 0 2)" = "701 702" ]'
    check "no worker session started" '! grep -qE "^(session|work-start) " "$STUB_EVENTS"'
}
# ── 20. Several named ids run as one queue (#801) ─────────────────────
s20() {
    echo "work takes several task ids"
    rm -f "$B"/docs/tasks/*/*.md; : > "$STUB_EVENTS"
    # fail: `work 12 13` stopped with "work takes one task id".
    task 801 none src/a.sh; task 802 none src/b.sh; task 803 none src/a.sh; task 804
    # 801 runs until 802 starts (60 s at most), so the two always overlap.
    out="$(STUB_UNTIL_801="work-start 802" work 801 802 803 801 --jobs 3 --no-break)"
    check "two named ids with disjoint Touching run together" 'overlap 801 802'
    check "two named ids sharing a file run in sequence" '[ "$(at work-start 803)" -ge "$(at work-end 801)" ]'
    check "a repeated id runs once" '[ "$(grep -c "^work-start 801 " "$STUB_EVENTS")" -eq 1 ]'
    check "an unnamed next/ task is left alone" '[ -f "$B/docs/tasks/next/804-thing-804.md" ] && [ -z "$(at work-start 804)" ]'
    check "a result line per named id" \
        '[[ "$out" == *"#801 → review/"* && "$out" == *"#802 → review/"* && "$out" == *"#803 → review/"* ]]'
    check "one tally line" '[[ "$out" == *"▸ In review: 801 802 803 · Not in review: none"* ]]'

    # fail: a named dependent ran before its unnamed prerequisite.
    rm -f "$B"/docs/tasks/*/*.md; : > "$STUB_EVENTS"
    task 811; task 812 811; task 813
    out="$(work 812 813 --jobs 3 --no-break)"
    check "an unnamed prerequisite comes in and runs first" '[ "$(at work-start 812)" -ge "$(at work-end 811)" ]'
    check "all three land" '[ "$(ls "$B/docs/tasks/review" | grep -c "^81[1-3]-")" -eq 3 ]'

    # fail: one held id stopped the whole list, or passed silently.
    rm -f "$B"/docs/tasks/*/*.md; : > "$STUB_EVENTS"
    task 821; task 822 821; task 823
    mv "$B/docs/tasks/next/821-thing-821.md" "$B/docs/tasks/review/"
    rc=0; out="$(cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 bash docs/sprintbias/scripts/work.sh 822 823 --no-break </dev/null 2>&1)" || rc=$?
    check "the held id's line says why" '[[ "$out" == *"#822 → next/ — held: waiting on 821"* ]]'
    check "the other id still runs" '[ -f "$B/docs/tasks/review/823-thing-823.md" ] && [[ "$out" == *"#823 → review/"* ]]'
    check "the held id stays in next/" '[ -f "$B/docs/tasks/next/822-thing-822.md" ]'
    check "the run exits non-zero naming it" '[ "$rc" -eq 1 ] && [[ "$out" == *"✗ Not in review/: 822"* ]]'

    # fail: an id list swallowed a stray word or a plan.
    out="$(work 823 foo)"
    check "a non-number after an id prints the ids-only usage line" \
        '[[ "$out" == *"Usage: ./sprint.sh work <id> [<id> …]   (ids only — '"'"'foo'"'"' is not a task id)"* ]]'
    out="$(work 822 823 plan 3)"
    check "ids with plan N print the not-both line" '[[ "$out" == *"work takes task ids or plan N, not both"* ]]'
    out="$(work 822 823 count 2)"
    check "count after an id prints the ids-only usage line" '[[ "$out" == *"(ids only — '"'"'count'"'"' is not a task id)"* ]]'
    # fail: `work count 2 822 823` dropped the count without a word (polish, plan 55).
    out="$(work count 2 822 823)"
    check "count before the ids prints the ids-only usage line" '[[ "$out" == *"(ids only — '"'"'count'"'"' is not a task id)"* ]]'

    # fail: --dry-run with several ids moved files or skipped an id.
    rm -f "$B"/docs/tasks/*/*.md; : > "$STUB_EVENTS"
    task 831; task 832 831; task 833
    mv "$B/docs/tasks/next/831-thing-831.md" "$B/docs/tasks/backlog/"
    out="$(work 832 833 --dry-run)"
    check "dry run previews each id's chain" \
        '[[ "$out" == *"would work prerequisites 831, then #832"* && "$out" == *"would work #833 from next/"* ]]'
    check "dry run prints the launch order, prerequisite first" \
        '[ "$(line_of "#831  Thing 831")" -lt "$(line_of "#832  Thing 832")" ]'
    check "dry run moves nothing" '[ -f "$B/docs/tasks/backlog/831-thing-831.md" ] && [ -z "$(cat "$STUB_EVENTS")" ]'

    # fail: pipeline.sh kept only the last bare number.
    rm -f "$B"/docs/tasks/*/*.md; : > "$STUB_EVENTS"
    task 841; task 842; task 843 841; task 844
    mv "$B/docs/tasks/next/841-thing-841.md" "$B/docs/tasks/review/"
    rc=0; out="$(cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 \
        bash docs/sprintbias/scripts/pipeline.sh 842 843 --no-break </dev/null 2>&1)" || rc=$?
    check "pipeline header names every id" '[[ "$out" == *"▸ Work: tasks #842, #843 → sign-off"* ]]'
    check "pipeline works the named id, not the rest of next/" \
        '[ -f "$B/docs/tasks/review/842-thing-842.md" ] && [ -f "$B/docs/tasks/next/844-thing-844.md" ]'
    check "pipeline tallies and exits non-zero on the held id" \
        '[ "$rc" -eq 1 ] && [[ "$out" == *"▸ In review: 842 · Not in review: 843"* ]]'
    check "pipeline sign-off lists only named ids" \
        '[[ "$out" == *"#842 Thing 842"* && "$out" != *"#841 Thing 841 →"* ]]'

    # fail: work read ids with $((10#...)), so 012 lost its file and a long id wrapped (#822).
    rm -f "$B"/docs/tasks/*/*.md; : > "$STUB_EVENTS"
    task 851; task 0852; task 855
    out="$(work 0851 851 --no-break)"
    check "012 then 12 names one task and runs it once" \
        '[ "$(grep -c "^work-start 851 " "$STUB_EVENTS")" -eq 1 ] && [ -f "$B/docs/tasks/review/851-thing-851.md" ]'
    out="$(work 0852 --dry-run)"
    check "a zero-padded file resolves by the id as typed" '[[ "$out" == *"would work #0852 from next/"* ]]'
    # 2^64 + 855: $((10#...)) wraps it onto 855.
    out="$(work 18446744073709552471 --dry-run)"
    check "an id past 19 digits names no task and never wraps" \
        '[[ "$out" == *"No task 18446744073709552471 found"* && "$out" != *"#855"* ]]'
    out="$(work 18446744073709552471 855 --dry-run)"
    check "a long id and its wrapped twin stay two ids" \
        '[[ "$out" == *"▸ #18446744073709552471"* && "$out" == *"▸ #855"* ]]'
}
# ── 21. A named run claims its tasks; ids run in Depends on order (#806) ──
# hold ID -> a stub hook that holds task ID's readiness check until $B/release.
hold() { printf '%s\n' "if [ \"\$step\" = gate ] && [ \"\${g##*/}\" = $1-thing-$1.md ]; then" \
    "  _stub_log \"gate-hold $1 \$(date +%s)\"" \
    "  for _ in \$(seq 1 600); do [ -f \"$B/release\" ] && break; sleep 0.1; done" \
    "fi" > "$TMP/hold-$1.sh"; printf '%s' "$TMP/hold-$1.sh"; }
s21() {
    echo "A named run claims each task before a slow readiness check"
    # fail: work 861 862 moved 861 into doing/, then a second run resumed it
    # while 862's readiness check ran (no claim until launch).
    rm -f "$B"/docs/tasks/*/*.md "$B/release"; : > "$STUB_EVENTS"
    task 861; task 862; task 863
    mv "$B/docs/tasks/next/861-thing-861.md" "$B/docs/tasks/review/"
    mv "$B/docs/tasks/next/862-thing-862.md" "$B/docs/tasks/backlog/"
    STUB_HOOK="$(hold 862)" work 861 862 --no-break > "$TMP/s21a.out" &
    bg=$!
    wait_for 30 seen gate-hold 862 || true
    out="$(work 861)"
    check "a named id another run claimed reads as in flight" '[[ "$out" == *"861 is in flight"* ]]'
    out="$(work --no-break)"
    check "a queue run leaves the claimed doing/ task to its run" \
        '[[ "$out" == *"#861 is in flight in another work run"* ]] && [ -f "$B/docs/tasks/review/863-thing-863.md" ]'
    touch "$B/release"; wait "$bg" || true
    check "the claiming run works its task once" \
        '[ "$(grep -c "^work-start 861 " "$STUB_EVENTS")" -eq 1 ] && [ -f "$B/docs/tasks/review/861-thing-861.md" ]'

    # fail: a claim outlived its run and held the task forever.
    rm -f "$B"/docs/tasks/*/*.md "$B/release"; : > "$STUB_EVENTS"
    task 871; task 872
    mv "$B/docs/tasks/next/871-thing-871.md" "$B/docs/tasks/review/"
    mv "$B/docs/tasks/next/872-thing-872.md" "$B/docs/tasks/backlog/"
    (cd "$B" && STUB_HOOK="$(hold 872)" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 \
        exec bash docs/sprintbias/scripts/work.sh 871 872 --no-break </dev/null >/dev/null 2>&1) &
    bg=$!
    wait_for 30 seen gate-hold 872 || true
    kill -9 "$bg" 2>/dev/null || true; wait "$bg" 2>/dev/null || true
    touch "$B/release"
    check "the killed run left its task in doing/" '[ -f "$B/docs/tasks/doing/871-thing-871.md" ]'
    out="$(work 871 --no-break)"
    check "the next run resumes a task its dead run claimed" \
        '[[ "$out" == *"its last run is over — resuming"* ]] && [ -f "$B/docs/tasks/review/871-thing-871.md" ]'

    # fail: work 883 882 held 883 (882 unproven in review/) while work 882 883 ran both.
    for order in "883 882" "882 883"; do
        rm -f "$B"/docs/tasks/*/*.md; : > "$STUB_EVENTS"
        task 882; task 883 882
        mv "$B/docs/tasks/next/882-thing-882.md" "$B/docs/tasks/review/"
        # shellcheck disable=SC2086
        out="$(work $order --jobs 2 --no-break)"
        check "work $order: both land in review/" \
            '[ -f "$B/docs/tasks/review/882-thing-882.md" ] && [ -f "$B/docs/tasks/review/883-thing-883.md" ]'
        check "work $order: the prerequisite runs first, once" \
            '[ "$(grep -c "^work-start 882 " "$STUB_EVENTS")" -eq 1 ] && [ "$(at work-start 883)" -ge "$(at work-end 882)" ]'
    done
}

# ── Runner: each group on its own board, all at once ──────────────────
# Sections 9-15 and 20-21 run after "plan", with STUB_PAUSE=0: workers there
# end at once unless a case sets its own pause, and no check in them times the
# default pause.
run_groups() {
    local n g s i p f
    OUT="$(mktemp -d)"
    trap 'kill $(jobs -p) 2>/dev/null || true; rm -rf "$OUT"' EXIT
    GROUPS_RUN=("$@")
    n=0
    for g in "${GROUPS_RUN[@]}"; do
        n=$((n + 1))
        (
            . "$LIB"
            for s in $g; do
                if [ "$s" = plan ]; then export STUB_PAUSE=0; else "$s"; fi
            done
            echo "$PASS $FAIL" > "$OUT/$n.count"
        ) > "$OUT/$n.log" 2>&1 &
    done
    wait || true

    PASS=0; FAIL=0
    for i in $(seq 1 "$n"); do
        cat "$OUT/$i.log"
        if [ -f "$OUT/$i.count" ]; then
            read -r p f < "$OUT/$i.count"; PASS=$((PASS + p)); FAIL=$((FAIL + f))
        else
            echo "  FAIL: group $i (${GROUPS_RUN[$((i - 1))]}) died before its last check"; FAIL=$((FAIL + 1))
        fi
    done

    echo ""
    echo "Results: $PASS passed, $FAIL failed"
    [ "$FAIL" -eq 0 ]
}
