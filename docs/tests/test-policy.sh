#!/usr/bin/env bash
# Test: policy docs (task 540). The framework ships three short guides (how we
# build, test and audit); the project map's ## Policy section names the
# project's own; sprintbias_policy prints the one pointer line each phase's
# prompt carries. A prompt carries pointers, never the rule text.
#
# Pure text checks plus prompt renders in a sandbox; no live AI. Discovered by
# run-all.sh.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$ROOT/docs/sprintbias"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
eq()    { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }
count() { grep -oF -- "$2" <<<"$1" | wc -l | tr -d ' '; }

SBX="$(mktemp -d)"
trap 'rm -rf "$SBX"' EXIT
# A run's own settings never reach the renders: a worker or a --fast run
# exports SPRINTBIAS_* (FAST, RUN_LOCK, CALLER_DIR, …) to the tests it runs.
while IFS= read -r v; do unset "$v"; done < <(compgen -e | grep '^SPRINTBIAS_' || true)

echo "=== test-policy.sh ==="

# ── The three guides ──────────────────────────────────────────────────
echo "Shipped guides"
for g in build test audit; do
    f="$SB/guides/$g.md"
    if [ -f "$f" ]; then ok "$g.md exists"; else bad "$g.md exists"; continue; fi
    n="$(wc -l < "$f" | tr -d ' ')"
    if [ "$n" -le 60 ]; then ok "$g.md at most 60 lines ($n)"; else bad "$g.md at most 60 lines ($n)"; fi
    if grep -nE 'ship\.sh|src/|CONTRIBUTING|this repo' "$f" >/dev/null; then bad "$g.md ship grep clean"; else ok "$g.md ship grep clean"; fi
done
BUILD="$(cat "$SB/guides/build.md")"; TEST="$(cat "$SB/guides/test.md")"; AUDIT="$(cat "$SB/guides/audit.md")"
# The five steps open build.md: they are the first five bullets, in order.
steps="$(grep -m5 '^- ' "$SB/guides/build.md" | cut -c1-25)"
eq "build.md opens with the five steps" "$(printf '%s\n' "$steps" | tr '\n' '|')" \
   "- Question the requiremen|- Delete the part or step|- Simplify only what surv|- Speed it up only after |- Automate last, and only|"
has "build.md: the requirement names its owner" "$BUILD" "Question the requirement, and name its owner"
# Guards: grounding reads the project's standards choice from the map (#837):
# a layer named under Sources of truth is the rule; a layer left out grounds
# in the shipped standard, named on the task's **Standards:** line.
has "build.md: a mapped layer is the rule" "$BUILD" "A layer the map names under ## Sources of truth (an adopted guide or the team's own document) is the rule for that layer."
has "build.md: Touching lists new tasks with no folder path (#857)" "$BUILD" "new tasks are listed as \`new tasks via ./sprint.sh newtask\`, with no folder path"
has "build.md: an unmapped layer names its standard" "$BUILD" "or the map leaves the layer out: name docs/sprintbias/standards/<layer>/ on the **Standards:** line"
GL="$(cat "$SB/scripts/gate-lib.sh")"
GR="$(sed -n '/^sprintbias_grounding_rule() {/,/^}/p' "$SB/scripts/gate-lib.sh")"
has "the gate's grounding rule points at build.md ## Grounding" "$GR" "## Grounding"
has "…in build.md" "$GR" "build.md"
if grep -qF "docs/sprintbias/standards/<layer>/" <<<"$GL"; then bad "gate-lib.sh holds no copy of the layer rule"; else ok "gate-lib.sh holds no copy of the layer rule"; fi
has "test.md says how work is proven" "$TEST" "How work is proven."
has "test.md: wait on a long command inside the session" "$TEST" "Wait on a long command inside the session: run it in the foreground with a long enough timeout, or start it in the background and check its output in a short loop."
for item in "migrations" "Configuration and secrets" "values never appear" "Existing users" "Person steps" "moves into the plan's human test"; do
    has "audit.md checks: $item" "$AUDIT" "$item"
done
has "audit.md: before review/" "$AUDIT" "## Before review"
has "audit.md: before a release" "$AUDIT" "## Before release"

# ── Code line caps: the big scripts stop growing by default ───────────
# Caps are fixed ceilings, set below the size they replaced. Over a cap,
# delete or move code out; the cap is not the thing to change.
echo "Code line caps"
line_cap() {   # line_cap FILE CAP: 0 at or under, 1 over, missing or unreadable (message on stdout)
    if [ ! -f "$1" ]; then echo "$1 missing"; return 1; fi
    if [ ! -r "$1" ]; then echo "$1 unreadable"; return 1; fi
    local n; n="$(awk 'END { print NR }' "$1")"   # NR counts a last line without its newline
    if [ "$n" -le "$2" ]; then echo "$n/$2"; return 0; fi
    echo "$1 is $n lines, over its cap of $2: delete or move code out instead of raising the cap"; return 1
}
for pair in "lib.sh:6000" "scripts/work.sh:2750"; do
    f="$SB/${pair%%:*}"; cap="${pair##*:}"
    if msg="$(line_cap "$f" "$cap")"; then ok "${pair%%:*} at most $cap lines ($msg)"; else bad "$msg"; fi
done
LC="$SBX/linecap.sh"; : > "$LC"; for _ in 1 2 3; do echo x >> "$LC"; done
if line_cap "$LC" 3 >/dev/null; then ok "line cap: a file at its cap passes"; else bad "line cap: a file at its cap passes"; fi
echo x >> "$LC"
msg="$(line_cap "$LC" 3)" && bad "line cap: one over fails" || has "line cap: one over fails, says delete or move" "$msg" "4 lines, over its cap of 3: delete or move code out"
printf 'x\nx\nx\nx' > "$LC"   # one over, last line unterminated
msg="$(line_cap "$LC" 3)" && bad "line cap: one over without a final newline fails" || has "line cap: one over without a final newline fails" "$msg" "4 lines, over its cap of 3"
msg="$(line_cap "$SBX/nope.sh" 3)" && bad "line cap: a missing file fails" || has "line cap: a missing file fails, path named" "$msg" "$SBX/nope.sh missing"

# fail: a test author reads the Unit Script Contract, finds no timing rule, and
# writes another "under 2 s" check that fails on a busy machine (task 792).
contract="$(awk '/^## Unit Script Contract/{f=1;next} /^## /{f=0} f' "$ROOT/docs/guides/running-tests.md")"
has "running-tests.md: the Unit Script Contract carries the Timing row" "$contract" "Timing		Assert event order"
has "running-tests.md: the Timing row names speed as a count of work" "$contract" "speed is a count of work done"

# lib.sh comments are 1-3 line contracts: a run of more than 3 full-line
# comments past the file header fails, named file:line (heredoc bodies skipped).
echo "Comment contracts"
comment_runs() {   # comment_runs FILE -> "FILE:LINE N" for each run of 4+ comment lines
    awk -v f="$1" '
        function flush() { if (r > 3 && hdr) print f ":" s " " r; r = 0 }
        doc != "" { t = $0; sub(/^[\t ]+/, "", t); if (t == doc) doc = ""; next }
        /^[[:space:]]*#/ { if (!r) s = NR; r++; next }
        { if (!hdr) { hdr = 1; r = 0 } else flush()
          if (match($0, /<<-?[ ]*["\047]?[A-Za-z_]+/)) { d = substr($0, RSTART, RLENGTH); gsub(/<<-?[ ]*|["\047]/, "", d); doc = d } }
        END { flush() }' "$1"
}
CR="$(comment_runs "$SB/lib.sh")"
eq "lib.sh comment blocks are 1-3 line contracts" "${CR:-none}" "none"
CF="$SBX/comments.sh"
printf '# header\n# header\n# header\n# header\nx=1\n# a\n# b\n# c\ny=2\n' > "$CF"
eq "comment runs: a header and a 3-line block pass" "$(comment_runs "$CF")" ""
printf '# header\nx=1\n# a\n# b\n# c\n# d\ny=2\n' > "$CF"
eq "comment runs: a 4-line block fails, named" "$(comment_runs "$CF")" "$CF:3 4"
printf '# header\nx=1\ncat <<EOF\n# a\n# b\n# c\n# d\nEOF\ny=2\n' > "$CF"
eq "comment runs: heredoc lines are not comments" "$(comment_runs "$CF")" ""

# One parse, one reader (task 719): `--model` is read in sprintbias_plan_args
# and a task's Tests in sprintbias_task_tests, both in lib.sh. A copy outside
# lib.sh drifts, so a code line holding a `--model)` arm or a Tests/Proven by
# reader fails here, named file:line.
one_home() {   # one_home FILE… -> the code lines (comments skipped) holding a copy
    grep -HnE -- '(^|[[:space:]|])--model\)|sprintbias_meta_value[^|;]*[" ](Tests|Proven by)"?([[:space:]);|]|$)|\\\*\\\*(Tests|Proven by)\\\*\\\*:' "$@" 2>/dev/null \
        | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' || true
}
OH="$(one_home "$ROOT/sprint.sh" "$SB"/scripts/*.sh)"
eq "one --model parse and one Tests reader, in lib.sh" "${OH:-none}" "none"
printf '  --jobs|--model) shift ;;\n' > "$SBX/arm.sh"
printf 'v=$(grep -m1 %s "$1")\n' "'^\\*\\*Tests\\*\\*:'" > "$SBX/grep.sh"
printf 'v="$(sprintbias_meta_value "$f" "Proven by")"\n' > "$SBX/meta.sh"
printf '# --model) in a comment\nsprintbias_task_tests "$f"\n' > "$SBX/fine.sh"
for f in arm grep meta; do
    [ -n "$(one_home "$SBX/$f.sh")" ] && ok "one-home guard catches a $f copy" || bad "one-home guard catches a $f copy"
done
eq "one-home guard passes a comment and the shared reader" "$(one_home "$SBX/fine.sh")" ""
if [ "$(id -u)" != 0 ]; then   # root reads a mode-000 file, so the case only holds for a normal user
    printf 'x\n' > "$SBX/noread.sh"; chmod 000 "$SBX/noread.sh"
    msg="$(line_cap "$SBX/noread.sh" 3 2>&1)" && bad "line cap: an unreadable file fails" || eq "line cap: an unreadable file fails, path named, no delete advice" "$msg" "$SBX/noread.sh unreadable"
    chmod 600 "$SBX/noread.sh"
fi

# ── Rule format: one home, one example of each ────────────────────────
echo "Rule format"
FMT="A rule
with neither is judged"
homes=0
for g in build test audit; do
    grep -qF "with neither is judged" "$SB/guides/$g.md" && homes=$((homes + 1))
    grep -qF '`Check:`, a' "$SB/guides/$g.md" && [ "$g" != test ] && bad "format text only in test.md ($g.md has it)"
done
eq "format text lives in exactly one guide" "$homes" "1"
has "test.md holds the format" "$TEST" "with neither is judged"
EX="$(awk '/^```/{f=!f; next} f' "$SB/guides/test.md")"
eq "test.md: one Check: example" "$(grep -c '^ *Check:' <<<"$EX")" "1"
eq "test.md: one Break: example" "$(grep -c '^ *Break:' <<<"$EX")" "1"
has "Check: example is about SQL parameters" "$EX" "parameters"
has "Break: example is about route access" "$EX" "route"
# The Check: command is the line's first backticked span (what #541 reads).
cl="$(grep -m1 '^ *Check:' <<<"$EX")"
case "$cl" in *'Check: `'*'`'*) ok "Check: line opens its command as the first backticked span" ;;
    *) bad "Check: line opens its command as the first backticked span ($cl)" ;; esac
cmd="${cl#*\`}"; cmd="${cmd%%\`*}"
has "Check: span is a command" "$cmd" "grep"
# Each Check:/Break: line sits under a top-level rule bullet.
under="$(awk '/^- /{r=1; next} /^ +(Check|Break):/{ if (!r) print "orphan: " $0; next } {r=0}' <<<"$EX")"
eq "Check:/Break: lines sit under a top-level rule bullet" "$under" ""

# ── sprintbias_policy and the map's ## Policy section ─────────────────
echo "sprintbias_policy"
mkdir -p "$SBX/p/docs/guides"
pol() { (cd "$SBX/p" && SPRINTBIAS_PROJECT_MAP=docs/project.md bash -c "source '$SB/lib.sh'; sprintbias_policy $1"); }
FW_B='We build by `docs/sprintbias/guides/build.md`; read it before you start.'
eq "no map: framework guide only" "$(pol build)" "$FW_B"
printf '# Project Profile\n\n## Commands\n**Build:** `make`\n**Test:** `make test`\n' > "$SBX/p/docs/project.md"
touch "$SBX/p/make"
eq "map without Policy: Commands Build line is not policy" "$(pol build)" "$FW_B"
eq "map without Policy: Commands Test line is not policy" "$(pol test)" 'We test by `docs/sprintbias/guides/test.md`; read it before you start.'
touch "$SBX/p/docs/guides/build.md" "$SBX/p/docs/guides/test.md" "$SBX/p/docs/guides/audit.md"
cat >> "$SBX/p/docs/project.md" <<'EOF'

## Policy
**Build:** `docs/guides/build.md` — how we build
**Test:** `docs/guides/test.md` — how we prove work
**Audit:** `docs/guides/audit.md` — what we check
EOF
for ph in build test audit; do
    eq "map Policy $ph line" "$(pol $ph)" "We $ph by \`docs/sprintbias/guides/$ph.md\`, then the project's \`docs/guides/$ph.md\`; read both before you start, and the project's doc wins where they differ."
done
rm "$SBX/p/docs/guides/audit.md"
eq "a line naming a missing file: framework only" "$(pol audit)" 'We audit by `docs/sprintbias/guides/audit.md`; read it before you start.'
printf '# P\n\n## Sources of truth\n**Invariants:** `CLAUDE.md` (## Rules) — rules every change keeps\n' > "$SBX/p/docs/project.md"
touch "$SBX/p/CLAUDE.md"
eq "old Invariants-only map reads as build, section kept" "$(pol build)" "We build by \`docs/sprintbias/guides/build.md\`, then the project's \`CLAUDE.md\` (## Rules); read both before you start, and the project's doc wins where they differ."
eq "old Invariants map: no test doc from it" "$(pol test)" 'We test by `docs/sprintbias/guides/test.md`; read it before you start.'
printf '# P\r\n\r\n## Policy\r\n**Test:** `CLAUDE.md` (## Testing) — how we prove work\r\n' > "$SBX/p/docs/project.md"
eq "CRLF map with a section-form pointer" "$(pol test)" "We test by \`docs/sprintbias/guides/test.md\`, then the project's \`CLAUDE.md\` (## Testing); read both before you start, and the project's doc wins where they differ."
rc=0; out="$(pol deploy)" || rc=$?
eq "unknown phase prints nothing" "$out" ""
eq "unknown phase returns non-zero" "$([ "$rc" -ne 0 ] && echo nonzero)" "nonzero"
rc=0; out="$(pol '')" || rc=$?
eq "empty phase prints nothing, non-zero" "$out:$rc" ":1"
eq "run twice gives the same line" "$(pol test)" "$(pol test)"

# Breaker cases (task 540): forms an agent or a person writes into the map.
echo "Breaker: map forms"
touch "$SBX/p/docs/guides/build.md"
PB="We build by \`docs/sprintbias/guides/build.md\`, then the project's"
printf '# P\n\n## Policy\n- **Build:** `docs/guides/build.md` — how we build\n' > "$SBX/p/docs/project.md"
eq "a bulleted Policy line still reads" "$(pol build)" "$PB \`docs/guides/build.md\`; read both before you start, and the project's doc wins where they differ."
printf '# P\n\n## Policy\n**Build:** `./docs/guides/build.md`\n' > "$SBX/p/docs/project.md"
eq "a ./ prefix is dropped" "$(pol build)" "$PB \`docs/guides/build.md\`; read both before you start, and the project's doc wins where they differ."
mkdir -p "$SBX/p/docs/sprintbias/guides"; touch "$SBX/p/docs/sprintbias/guides/test.md"
printf '# P\n\n## Policy\n**Test:** `docs/sprintbias/guides/test.md` — how we prove work\n' > "$SBX/p/docs/project.md"
eq "a map naming the framework guide adds no second pointer to it" "$(pol test)" 'We test by `docs/sprintbias/guides/test.md`; read it before you start.'
printf '# P\n\n## Policy\n**Build:** `CLAUDE.md` (## Rules (core)) — rules (all of them)\n' > "$SBX/p/docs/project.md"
eq "a section name with parentheses stays whole" "$(pol build)" "$PB \`CLAUDE.md\` (## Rules (core)); read both before you start, and the project's doc wins where they differ."
printf '# P\n\n## Sources of truth\n- **Invariants:** `CLAUDE.md` (## Rules)\n' > "$SBX/p/docs/project.md"
eq "a bulleted old Invariants line reads as build" "$(pol build)" "$PB \`CLAUDE.md\` (## Rules); read both before you start, and the project's doc wins where they differ."
PC="$(cd "$SBX/p" && SPRINTBIAS_PROJECT_MAP=docs/project.md bash -c "source '$SB/lib.sh'; sprintbias_profile_check" 2>&1 || true)"
has "a bulleted Invariants map gets the refresh nudge" "$PC" "uses **Invariants:**"
printf '# P\n\n## Sources of truth\n**Invariants:** `CLAUDE.md`\n\n## Policy\n- **Build:** `CLAUDE.md`\n' > "$SBX/p/docs/project.md"
PC="$(cd "$SBX/p" && SPRINTBIAS_PROJECT_MAP=docs/project.md bash -c "source '$SB/lib.sh'; sprintbias_profile_check" 2>&1 || true)"
lacks "a bulleted Policy Build line ends the nudge" "$PC" "uses **Invariants:**"

# ── Policy docs are governing sources ─────────────────────────────────
echo "Doc sync"
printf '# P\n\n## Policy\n**Build:** `docs/guides/build.md`\n**Test:** `docs/guides/test.md`\n' > "$SBX/p/docs/project.md"
DS="$(cd "$SBX/p" && SPRINTBIAS_PROJECT_MAP=docs/project.md bash -c "source '$SB/lib.sh'; eval \"\$(sed -n '/^sprintbias_doc_sync_rule() {/,/^}/p' '$SB/scripts/work.sh')\"; sprintbias_doc_sync_rule")"
has "doc sync: policy docs are governing" "$DS" "and the
policy docs:"
has "doc sync: lists the framework guides" "$DS" '`docs/sprintbias/guides/build.md`, `test.md`, `audit.md`'
has "doc sync: lists the map's Build doc" "$DS" '`docs/guides/build.md`'
has "doc sync: lists the map's Test doc" "$DS" '`docs/guides/test.md`'
has "doc sync: governing changes go to Doc follow-ups" "$DS" "Doc follow-up"

# ── Each caller's prompt holds its own lines exactly once ─────────────
echo "Prompts"
L_B='We build by `docs/sprintbias/guides/build.md`'
L_T='We test by `docs/sprintbias/guides/test.md`'
L_A='We audit by `docs/sprintbias/guides/audit.md`'
# Task 570: two test.md ## Test loop sentences mark the loop's judgment; a
# prompt names the steps and points at test.md, never copies them.
MARKERS=("If about one deletion in ten never comes back" "with neither is judged by the reviewer" "runs forward on a copy of real data"
         "smallest testable outcome" "this task's or not")
eq "test.md holds 'smallest testable outcome' once" "$(count "$TEST" "smallest testable outcome")" "1"
eq "test.md holds 'this task's or not' once" "$(count "$TEST" "this task's or not")" "1"
# expect LABEL BODY B T A — each phase line's count, and no guide text.
expect() {
    local label="$1" body="$2"
    eq "$label: build line x$3" "$(count "$body" "$L_B")" "$3"
    eq "$label: test line x$4"  "$(count "$body" "$L_T")" "$4"
    eq "$label: audit line x$5" "$(count "$body" "$L_A")" "$5"
    local m bad_m=""
    for m in "${MARKERS[@]}"; do grep -qF -- "$m" <<<"$body" && bad_m="$bad_m [$m]"; done
    eq "$label: no guide text" "$bad_m" ""
}
# Renders run in a copy of the framework, the project map and the project
# guides, so a file another run rewrites in the live checkout mid-test never
# changes what they read, and they render the full project form.
LP="$SBX/lib"; mkdir -p "$LP/docs"; cp -R "$SB" "$LP/docs/sprintbias"; rm -f "$LP/docs/sprintbias.local.conf"
[ -f "$ROOT/docs/project.md" ] && cp "$ROOT/docs/project.md" "$LP/docs/project.md"
[ -d "$ROOT/docs/guides" ] && cp -R "$ROOT/docs/guides" "$LP/docs/guides"
if [ -f "$ROOT/docs/project.md" ]; then
    lacks_map="$(cd "$LP" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_orient' | grep -c 'Project map: none yet' || true)"
    eq "renders see the project map" "$lacks_map" "0"
fi
lib() { (cd "$LP" && bash -c "source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh; $1"); }
expect "orient"       "$(lib sprintbias_orient)" 0 0 0
expect "proof rule"   "$(lib sprintbias_proof_rule)" 0 1 0
# The worker's test rule stays within the 181 words it had before #781.
n="$(lib sprintbias_proof_rule | wc -w | tr -d ' ')"
if [ "${n:-0}" -gt 0 ] && [ "$n" -le 181 ]; then ok "proof rule at most 181 words ($n)"; else bad "proof rule at most 181 words (${n:-none})"; fi
# Task 782: each test case names the real failure or user step it guards; the
# rule lives once in test.md ## Proving work, and the prompts that add tests point at it.
has "test.md: each test case names what it guards" "$TEST" "Each test case names, in one line, the real failure or user scenario it guards"
has "test.md: a step a person takes counts" "$TEST" "or a step a person takes), never a guess about what might break"
eq "test.md holds the naming rule once" "$(count "$TEST" "user scenario it guards")" "1"
has "proof rule points at test.md ## Proving work" "$(lib sprintbias_proof_rule)" "Name what each new test guards (test.md ## Proving work)"
# Task 859: tests stay few and fast. The speed and safety rules live once in
# test.md ## Proving work; polish and the breaker try attacks by running and add
# a test only to lock in a fixed defect; worker and readiness point at the section.
has "test.md: fewest, fastest checks" "$TEST" "with the fewest, fastest checks that answer it"
has "test.md: a new test runs in seconds on one function or command" "$TEST" "A new test runs in seconds and drives one function or command"
has "test.md: a whole run only when the outcome is the whole run" "$TEST" "a whole run only when the outcome is the whole run"
has "test.md: a check fails when its behavior breaks" "$TEST" "Each check fails when the behavior it proves breaks; a fast check that cannot fail proves nothing"
eq "test.md holds the speed rule once" "$(count "$TEST" "fewest, fastest checks")" "1"
for f in lib.sh scripts/gate-lib.sh; do
    eq "$f: no prompt copies the speed rule" "$(grep -cF "fewest, fastest checks" "$SB/$f" || true)" "0"
done
PL="$(lib "sprintbias_polish_rule 'plan 1' docs/x R.txt 0 1 '' T.md U.md" | tr '\n' ' ' | tr -s ' ')"
has "polish lane: tries attacks by running the changed code" "$PL" "by running the changed code"
has "polish lane: adds a test only to lock in a fixed defect, in seconds" "$PL" "Add a test only to lock in a real defect you fixed, sized to run in seconds"
has "polish lane rule points at test.md ## Proving work" "$PL" "name what it guards (test.md ## Proving work)"
lacks "polish lane: no tests designed to fail" "$PL" "designed to fail"
has "breaker: adds a test only to lock in a fixed defect" "$(lib 'sprintbias_break_rule T.md' | tr '\n' ' ' | tr -s ' ')" "Add a test only to lock in a real defect you fixed"
eq "proof rule points at ## Proving work once" "$(count "$(lib sprintbias_proof_rule)" "## Proving work")" "1"
RC="$(cd "$LP" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/gate-lib.sh
    SPRINTBIAS_GATE_ORIENT=""; SPRINTBIAS_GATE_SPRINT_BLOCK=""; sprintbias_gate_contract T.md' 2>/dev/null | tr '\n' ' ' | tr -s ' ')"
eq "readiness prompt points at ## Proving work once" "$(count "$RC" "test.md ## Proving work")" "1"
expect "breaker rule" "$(lib 'sprintbias_break_rule T.md')" 0 1 1
expect "polish lane rule" "$(lib "sprintbias_polish_rule 'plan 1' docs/x R.txt 0 1 '' T.md U.md")" 0 1 1
GC="$(cd "$LP" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/gate-lib.sh
    SPRINTBIAS_GATE_ORIENT=""; SPRINTBIAS_GATE_SPRINT_BLOCK=""; sprintbias_gate_contract T.md' 2>/dev/null)"
expect "gate contract" "$GC" 1 1 1

# A sandbox project: the framework, a stub CLI that saves each prompt.
P="$SBX/proj"
mkdir -p "$P/docs/tasks"/{backlog,next,doing,review,done,blocked} "$P/docs/plans" "$P/docs/crew" "$P/docs/tmp"
cp -R "$SB" "$P/docs/sprintbias"; cp "$ROOT/sprint.sh" "$P/"
cp "$ROOT/docs/crew/.TEMPLATE-crew.md" "$P/docs/crew/"
rm -f "$P/docs/sprintbias.local.conf"
(cd "$P" && git init -q)
cat > "$P/stub" <<'STUB'
#!/usr/bin/env bash
p=""; while [ $# -gt 0 ]; do case "$1" in -p) p="$2"; shift 2 ;; *) shift ;; esac; done
n=$(ls docs/tmp/p.*.txt 2>/dev/null | wc -l | tr -d ' '); printf '%s' "$p" > "docs/tmp/p.$n.txt"
. "$STUB_LIB" --stub; stub_end
STUB
chmod +x "$P/stub"
seed() { rm -f "$P"/docs/tasks/*/*.md; printf '# Task 100: Thing\n\n**Plan**: 1\n\nDo it.\n\n## Questions\n\n**Status: READY**\n' > "$P/docs/tasks/$1/100-thing.md"; }
emit() {
    (cd "$P" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
        SPRINTBIAS_FAST="${FASTV:-off}" SPRINTBIAS_MODE=emit SPRINTBIAS_CLI=claude NO_COLOR=1 ./sprint.sh "$@" </dev/null 2>&1) || true
}
seed next
rm -f "$P"/docs/tmp/p.*.txt
(cd "$P" && SPRINTBIAS_BREAK=off SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$P/stub" NO_COLOR=1 \
    bash docs/sprintbias/scripts/work.sh </dev/null >/dev/null 2>&1) || true
expect "work exec" "$(cat "$P/docs/tmp/p.0.txt" 2>/dev/null || true)" 1 1 0
# Prompt size (task 544): the judgment lives in the guides, so the work prompt
# for this fixture stays at most 70% of its 1676-word baseline (2026-11-12).
words="$(wc -w < "$P/docs/tmp/p.0.txt" 2>/dev/null | tr -d ' ')"
if [ "${words:-0}" -gt 0 ] && [ "$words" -le $((1676 * 70 / 100)) ]; then ok "work prompt at most 70% of 1676 words ($words)"
else bad "work prompt at most 70% of 1676 words (${words:-none})"; fi
# Task 570 dropped the loop prose and edge-case classes: below its 1155 words.
if [ "${words:-0}" -gt 0 ] && [ "$words" -lt 1155 ]; then ok "work prompt below 1155 words ($words)"
else bad "work prompt below 1155 words (${words:-none})"; fi
# The split rule (#593): past half its context with Done when items open, a
# work worker proves what is done and files the rest as a follow-on.
W0="$(cat "$P/docs/tmp/p.0.txt" 2>/dev/null || true)"
for frag in "past half your context window" "With Done when items open, finish the current item" \
    "prove it with ./sprint.sh proof <id>" "file the rest with ./sprint.sh newtask" \
    "(**Parent** and **Depends on**: <id>, this **Plan**, the open items word for word) and end"; do
    if grep -qF -- "$frag" <<<"$W0"; then ok "work prompt: split rule ($frag)"; else bad "work prompt: split rule ($frag)"; fi
done
# The test-set rule (#631, #781): the worker runs the task's **Tests**; the full
# suite runs at plan close, which meets a Done when line naming it; a task in no
# plan runs it. Named generally, never run-all.sh.
for frag in "Run the task's **Tests** until they pass" \
    "the full suite runs at plan close (ship plan:N), which meets a Done when line naming it" "In no plan, run it."; do
    if grep -qF -- "$frag" <<<"$W0"; then ok "work prompt: full-suite rule ($frag)"
    else bad "work prompt: full-suite rule ($frag)"; fi
done
has "work prompt: new test cases point at test.md ## Proving work" "$W0" "Name what each new test guards (test.md ## Proving work)"
if grep -qF "run-all.sh" <<<"$W0"; then bad "work prompt: no run-all.sh"; else ok "work prompt: no run-all.sh"; fi
if [ "$(grep -c '^Handoff:' <<<"$W0")" = 1 ]; then ok "work prompt: one handoff line"; else bad "work prompt: one handoff line"; fi
if grep -qF "With Done when items open" <<<"$(lib sprintbias_orient)"; then bad "orient for other commands: no split rule"
else ok "orient for other commands: no split rule"; fi
# Emit hands the breaker's own prompt to a subagent, with its own test line.
seed next
expect "work emit" "$(SPRINTBIAS_BREAK=off emit work)" 1 1 0
seed next
expect "work emit + breaker subagent" "$(emit work)" 1 2 1
seed next
expect "work emit (generic)" "$(cd "$P" && SPRINTBIAS_BREAK=off SPRINTBIAS_FAST=off SPRINTBIAS_MODE=emit SPRINTBIAS_PROVIDER=generic NO_COLOR=1 bash docs/sprintbias/scripts/work.sh </dev/null 2>&1 || true)" 1 1 0

printf '# Plan 1: P\n\n**Status:** ACTIVE\n\n## Goal\n\nG\n\n## Member tasks\n\n- #100 — Thing\n' > "$P/docs/plans/1-p.md"
(cd "$P" && ./sprint.sh crew add dill "Finds and fixes bugs" >/dev/null 2>&1; ./sprint.sh crew add lead "Orchestrates" --lead >/dev/null 2>&1) || true
seed backlog
expect "crew member" "$(emit crew dill 100)" 1 1 0
expect "crew lead"  "$(emit crew lead plan:1)" 0 0 1
FASTV=on expect "crew lead (fast)" "$(FASTV=on emit crew lead plan:1)" 1 1 1

seed review
echo 'x' > "$P/thing.sh"
printf '\n## Completed\n\n**Summary**: did it\n\n### Files changed\nthing.sh\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' >> "$P/docs/tasks/review/100-thing.md"
expect "polish pass emit"     "$(emit polish)" 0 1 1
expect "polish <id> emit"     "$(emit polish 100)" 0 1 1

# The breaker carries the test and audit lines itself (#545), so a sign-off
# run before promote adds no second audit line.
rm -f "$P"/docs/tmp/p.*.txt
(cd "$P" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$P/stub" bash -c 'source docs/sprintbias/lib.sh; sprintbias_break_run docs/tasks/review/100-thing.md docs/tmp/b.log audit' >/dev/null 2>&1) || true
expect "break sign-off run" "$(cat "$P/docs/tmp/p.0.txt" 2>/dev/null || true)" 0 1 1
rm -f "$P"/docs/tmp/p.*.txt
(cd "$P" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$P/stub" bash -c 'source docs/sprintbias/lib.sh; sprintbias_break_run docs/tasks/review/100-thing.md docs/tmp/b.log' >/dev/null 2>&1) || true
expect "break run (work, polish --break)" "$(cat "$P/docs/tmp/p.0.txt" 2>/dev/null || true)" 0 1 1
has "sign-off passes audit to the breaker" "$(sed -n '/^sprintbias_break_signoff()/,/^}/p' "$SB/lib.sh")" ')" audit </dev/null'

# ── Baseline (task 546): audit.md states it; profile and chat offer it once ──
echo "Baseline audit"
eq "audit.md states the baseline task once" "$(count "$AUDIT" 'file one task, "Audit the code against our policy docs."')" "1"
has "audit.md: baseline runs every Check: line first" "$AUDIT" 'Its first step runs every `Check:` line over the whole tree'
has "audit.md: baseline done = fix tasks under one plan" "$AUDIT" "each finding is a fix task naming a \`file:line\` and the rule it breaks, all grouped under one plan"
CONV="$(cat "$SB/ai/conversation.md")"
eq "conversation.md offers the baseline task once" "$(count "$CONV" './sprint.sh newtask "Audit the code against our policy docs"')" "1"
has "conversation.md: offer only on the first ## Policy" "$CONV" "adds the map's first \`## Policy\` section"
BP="$SBX/baseline"
mkdir -p "$BP/docs/tasks"/{backlog,next,doing,review,done,blocked} "$BP/docs/sprintbias"
cp -R "$SB/scripts" "$SB/cli" "$BP/docs/sprintbias/"; cp "$SB/lib.sh" "$BP/docs/sprintbias/lib.sh"
prof() { (cd "$BP" && SPRINTBIAS_MODE=emit bash docs/sprintbias/scripts/profile.sh 2>&1) || true; }
OFFER='./sprint.sh newtask "Audit the code against our policy docs"'
OFFER_TITLE="Audit the code against our policy docs"
out="$(prof)"
eq "no map yet: the profile prompt offers the baseline once" "$(count "$out" "$OFFER")" "1"
printf '# Project Profile\n**Language:** Bash\n\n**Checked:** 2026-01-01\n' > "$BP/docs/project.md"
out="$(prof)"
eq "map without ## Policy: offer in the profile prompt" "$(count "$out" "$OFFER")" "1"
eq "same prompt built twice: same offer" "$(count "$(prof)" "$OFFER")" "1"
printf '# Project Profile\r\n\r\n## Policy\r\n**Build:** `CLAUDE.md`\r\n\r\n**Checked:** 2026-01-01\r\n' > "$BP/docs/project.md"
lacks "map with ## Policy (CRLF): no offer" "$(prof)" "$OFFER"
# Task 856: a recorded adopted or pointed layer brings the offer back, filled in.
printf '# Project Profile\n\n## Sources of truth\n**Auth:** `docs/guides/auth.md` — adopted from the auth standard.\n\n## Policy\n**Build:** `CLAUDE.md`\n\n**Checked:** 2026-01-01\n' > "$BP/docs/project.md"
out="$(prof)"
eq "map with ## Policy and an adopted layer: offer once" "$(count "$out" "$OFFER")" "1"
lacks "the offer carries no body (newtask writes it)" "$out" 'Adopted layers:'
# Task 866: newtask files the baseline body from the map, for chat and profile alike.
cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$BP/docs/tasks/"
nt() { (cd "$BP" && NO_COLOR=1 /bin/bash docs/sprintbias/scripts/create-task.sh "$1" >/dev/null 2>&1) || true
       f="$(ls "$BP"/docs/tasks/backlog/*-"$2".md 2>/dev/null | head -1)"; [ -n "$f" ] && cat "$f"; rm -f "$f"; }
t="$(nt "$OFFER_TITLE" audit-the-code-against-our-policy-docs)"
has "baseline newtask: Problem names the adopted layer" "$t" 'Adopted layers: Auth (`docs/guides/auth.md`).'
has "baseline newtask: Done when names ## Baseline" "$t" '`docs/sprintbias/guides/audit.md` ## Baseline'
has "baseline newtask: Done when names ## Standards" "$t" '`docs/sprintbias/guides/audit.md` ## Standards routine'
has "baseline newtask: dated report" "$t" '`docs/history/<YYYY-MM-DD>-standards-audit.md`'
has "baseline newtask: profile check" "$t" '`./sprint.sh profile check`'
printf '%s\n' "$t" > "$BP/docs/tasks/backlog/90-baseline.md"
rc=0; (cd "$BP" && source docs/sprintbias/lib.sh && source docs/sprintbias/scripts/gate-lib.sh \
    && sprintbias_done_when_testable docs/tasks/backlog/90-baseline.md) >/dev/null 2>&1 || rc=$?
eq "baseline newtask passes sprintbias_done_when_testable" "$rc" "0"
rm -f "$BP/docs/tasks/backlog/90-baseline.md"
# Polish (plan 65): audit.md quotes the title with its closing period; that form
# (and any case or spacing) filed the empty stub instead of the filled task.
t="$(nt " audit the code  against our policy docs. " audit-the-code-against-our-policy-docs)"
has "baseline title as audit.md quotes it: body filled" "$t" 'Adopted layers: Auth (`docs/guides/auth.md`).'
eq "baseline title as audit.md quotes it: one exact title" "$(sed -n '1s/^# Task [0-9]*: //p' <<<"$t")" "$OFFER_TITLE"
t="$(nt "Audit the code against our policy docs, again" audit-the-code-against-our-policy-docs-again)"
has "other title: plain template" "$t" "<!-- sb:hint  2-5 plain sentences at user-story height. -->"
lacks "other title: no baseline body" "$t" "Adopted layers:"
mv "$BP/docs/project.md" "$BP/docs/project.md.off"
t="$(nt "$OFFER_TITLE" audit-the-code-against-our-policy-docs)"
has "no map: adopted reads none" "$t" "Adopted layers: none."
has "no map: pointed reads none" "$t" "Layers pointed at the team's own document: none."
mv "$BP/docs/project.md.off" "$BP/docs/project.md"
printf '# Project Profile\n\n## Sources of truth\n**Auth:** later — not adopted yet\n\n## Policy\n**Build:** `CLAUDE.md`\n\n**Checked:** 2026-01-01\n' > "$BP/docs/project.md"
lacks "map with ## Policy and only a later layer: no offer" "$(prof)" "$OFFER"
printf '# Project Profile\n**Language:** Bash\n\n**Checked:** 2026-01-01\n' > "$BP/docs/project.md"
printf '# Task 7: Audit the code against our policy docs\n' > "$BP/docs/tasks/backlog/7-audit-the-code.md"
lacks "baseline task in backlog/: no offer" "$(prof)" "$OFFER"
mv "$BP/docs/tasks/backlog/7-audit-the-code.md" "$BP/docs/tasks/done/"
lacks "baseline task in done/: no offer" "$(prof)" "$OFFER"
printf '# Task 7: Audit the code against our policy docs, again\n' > "$BP/docs/tasks/done/7-audit-the-code.md"
eq "a longer title is another task: offer stays" "$(count "$(prof)" "$OFFER")" "1"
# Breaker (#546): sed line numbers run across files, so only the first task's
# title was read; the baseline behind another task file must still count.
printf '# Task 7: Audit the code against our policy docs\n' > "$BP/docs/tasks/done/7-audit-the-code.md"
printf '# Task 3: Something earlier\n\nbody\n' > "$BP/docs/tasks/backlog/3-earlier.md"
printf '# Task 5: Another\n' > "$BP/docs/tasks/done/5-another.md"
lacks "baseline task behind other task files: no offer" "$(prof)" "$OFFER"
printf '# Task 7: Audit the code against our policy docs\r\n' > "$BP/docs/tasks/done/7-audit-the-code.md"
lacks "baseline task with a CRLF title: no offer" "$(prof)" "$OFFER"
rm -f "$BP/docs/tasks/done/7-audit-the-code.md"
eq "only other tasks: offer stays" "$(count "$(prof)" "$OFFER")" "1"

# ── Standards audit (task 838): audit.md compares a project with its layers ──
echo "Standards audit"
has "audit.md has a ## Standards section" "$AUDIT" "## Standards"
eq "audit.md: ## Standards follows ## Baseline" "$(grep -E '^## (Baseline|Standards)$' <<<"$AUDIT" | tr '\n' ' ')" "## Baseline ## Standards "
has "audit.md: layers come from Sources of truth" "$AUDIT" 'each layer `docs/project.md` ## Sources of truth names'
has "audit.md: one newtask per gap, rule, source, choice, files, one plan" "$AUDIT" 'file one task per gap with `./sprint.sh newtask`, each naming the rule, its source, the current choice and the files, all grouped under one plan'
has "audit.md: standard vs project guide is a team decision" "$AUDIT" "the gap is filed as a decision for the team naming both, and the project guide stays the rule until the team changes it"
has "audit.md: no recorded layer offers adoption, files nothing" "$AUDIT" 'offer `./sprint.sh profile` or "adopt the <layer> standard" first, and file nothing'
has "manual names how to ask for a standards audit" "$(cat "$ROOT/DOCUMENTATION.md")" '`./sprint.sh chat` → "audit us against our standards"'

echo "Grounding gaps"
GM="$SBX/gm"; mkdir -p "$GM"
gm() { printf "$1" > "$GM/t.md"; (source "$ROOT/docs/sprintbias/lib.sh"; source "$ROOT/docs/sprintbias/scripts/gate-lib.sh"; sprintbias_grounding_missing "$GM/t.md"); }
FULL='# T\n\n## Grounding\n\n**Touching:** x.sh\n**Uses:** none\n**Sources:** a\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n'
eq "full section: nothing" "$(gm "$FULL")" ""
eq "no section: names it" "$(gm '# T\n\n## Notes\n\nx\n')" "## Grounding"
eq "one line missing" "$(gm '# T\n\n## Grounding\n\n**Touching:** x.sh\n**Uses:** none\n**Sources:** a\n**Standards:** b\n**Conflicts:** d\n')" "**Terms:**"
eq "all lines missing" "$(gm '# T\n\n## Grounding\n\ntext\n')" "**Touching:**, **Uses:**, **Sources:**, **Standards:**, **Terms:**, **Conflicts:**"
eq "CRLF file reads as full" "$(gm '# T\r\n\r\n## Grounding\r\n\r\n**Touching:** x.sh\r\n**Uses:** none\r\n**Sources:** a\r\n**Standards:** b\r\n**Terms:** c\r\n**Conflicts:** d\r\n')" ""
eq "lines under another heading do not count" "$(gm '# T\n\n## Grounding\n\n**Touching:** x.sh\n**Uses:** none\n**Sources:** a\n\n## Notes\n\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n')" "**Standards:**, **Terms:**, **Conflicts:**"
eq "heading with trailing spaces" "$(gm '# T\n\n## Grounding   \n\n**Touching:** x.sh\n**Uses:** none\n**Sources:** a\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n')" ""
eq "run twice: same output" "$(gm '# T\n\n## Grounding\n\ntext\n')" "$(gm '# T\n\n## Grounding\n\ntext\n')"
# Breaker (#544): a task that quotes the contract in a fence has no grounding yet.
eq "fenced example is not the section" "$(gm '# T\n\n## Notes\n\n```\n## Grounding\n\n**Sources:** a\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n```\n')" "## Grounding"
eq "fenced ## heading inside the section does not end it" "$(gm '# T\n\n## Grounding\n\n**Touching:** x.sh\n**Uses:** none\n**Sources:** a\n```\n## Example\n```\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n')" ""
# #760: a READY task names its Touching and Uses lines; none counts, so does a list or bullet form.
G6='**Sources:** a\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n'
eq "no Touching or Uses: both named" "$(gm "# T\n\n## Grounding\n\n$G6")" "**Touching:**, **Uses:**"
eq "Touching only: Uses named" "$(gm "# T\n\n## Grounding\n\n**Touching:** a.sh\n$G6")" "**Uses:**"
eq "Uses only: Touching named" "$(gm "# T\n\n## Grounding\n\n**Uses:** lib.sh\n$G6")" "**Touching:**"
eq "Touching: none and Uses: none count as present" "$(gm "# T\n\n## Grounding\n\n**Touching:** none\n**Uses:** none\n$G6")" ""
eq "list form and **Touching**: spelling count" "$(gm "# T\n\n## Grounding\n\n**Touching**:\n- a.sh\n- **Uses:** b.sh\n$G6")" ""
eq "Touching under ## Notes does not count" "$(gm "# T\n\n## Notes\n\n**Touching:** a.sh\n\n## Grounding\n\n**Uses:** none\n$G6")" "**Touching:**"
eq "empty file: names the section" "$(gm '')" "## Grounding"
eq "### subsection keeps the section open" "$(gm '# T\n\n## Grounding\n\n**Touching:** x.sh\n**Uses:** none\n**Sources:** a\n### Detail\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n')" ""

# The gate resumes once on a gap, then warns; the verdict stands. The stub
# stamps READY; on the resume prompt (saved to docs/tmp/resume) it fills
# ## Grounding unless STUB_G=none, and with STUB_G=stamp|blocked|question it
# also stamps READY again, restamps BLOCKED, or adds an unanswered question.
GP="$SBX/gate"; mkdir -p "$GP/docs/tasks/next" "$GP/docs/tmp"
cat > "$GP/cli" <<'STUB'
#!/usr/bin/env bash
prompt=""; while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f=docs/tasks/next/9-thing.md
echo call >> docs/tmp/calls
case "$prompt" in
  *"left ## Grounding incomplete"*)
    printf '%s' "$prompt" > docs/tmp/resume
    case "${STUB_G:-}" in
      stamp) printf '\n**Status: READY**\n' >> "$f" ;;
      blocked) perl -pi -e 's/^\*\*Status: READY\*\*/**Status: BLOCKED**/' "$f" ;;
      question) printf '\n### Questions for the developer\n- Which color should it be?\n' >> "$f" ;;
    esac
    [ "${STUB_G:-}" = none ] || printf '\n## Grounding\n\n**Touching:** a.sh\n**Uses:** none\n**Sources:** a\n**Standards:** b\n**Terms:** None.\n**Conflicts:** None found.\n' >> "$f" ;;
  *) printf '\n## Questions\n\n**Status: READY**\n' >> "$f" ;;
esac
. "$STUB_LIB" --stub; stub_end READY
STUB
chmod +x "$GP/cli"
gate() {
    rm -f "$GP/docs/tmp/calls"
    printf '# Task 9: Thing\n\n## Done when (automated)\n\n- [ ] `bash t.sh`\n' > "$GP/docs/tasks/next/9-thing.md"
    (cd "$GP" && STUB_G="$1" SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$GP/cli" NO_COLOR=1 bash -c '
        source "$1/docs/sprintbias/lib.sh"; source "$1/docs/sprintbias/scripts/gate-lib.sh"
        sprintbias_gate_init gate >/dev/null 2>&1
        sprintbias_gate_review docs/tasks/next/9-thing.md; echo "verdict=$SPRINTBIAS_GATE_VERDICT"' _ "$ROOT" 2>&1) || true
}
out="$(gate fill)"
eq "gap filled on resume: two runs" "$(wc -l < "$GP/docs/tmp/calls" | tr -d ' ')" "2"
has "gap filled on resume: READY" "$out" "verdict=READY"
lacks "gap filled on resume: no warning" "$out" "still lacks"
out="$(gate none)"
eq "gap left: one resume only" "$(wc -l < "$GP/docs/tmp/calls" | tr -d ' ')" "2"
has "gap left: warns with the lines" "$out" "9-thing.md: ## Grounding still lacks ## Grounding after one resume; verdict stands"
has "gap left: verdict stands" "$out" "verdict=READY"
# The resume asks only for the missing lines: the grounding contract, not the review.
RESUME="$(cat "$GP/docs/tmp/resume")"
has "resume: names the gap" "$RESUME" "missing: ## Grounding"
has "resume: carries the grounding contract" "$RESUME" "**Sources:**"
has "resume: carries the build policy line the contract cites" "$RESUME" 'We build by `docs/sprintbias/guides/build.md`'
lacks "resume: no review contract" "$RESUME" "Verdicts:"
lacks "resume: no stamp instruction" "$RESUME" "keep the stamp"
T9="$GP/docs/tasks/next/9-thing.md"
out="$(gate stamp)"
eq "resume stamps again: one stamp" "$(grep -c '^\*\*Status:' "$T9")" "1"
has "resume stamps again: READY" "$out" "verdict=READY"
out="$(gate blocked)"
eq "resume restamps BLOCKED: stamp reads READY" "$(grep '^\*\*Status:' "$T9")" "**Status: READY**"
has "resume restamps BLOCKED: routes READY" "$out" "verdict=READY"
eq "resume restamps BLOCKED: two runs" "$(wc -l < "$GP/docs/tmp/calls" | tr -d ' ')" "2"
# Breaker (#544): re-gating a task that is already grounded runs the review once.
cat > "$GP/cli2" <<'STUB'
#!/usr/bin/env bash
echo call >> docs/tmp/calls
printf '\n## Questions\n\n**Status: READY**\n' >> docs/tasks/next/9-thing.md
. "$STUB_LIB" --stub; stub_end READY
STUB
chmod +x "$GP/cli2"
rm -f "$GP/docs/tmp/calls"
printf '# Task 9: Thing\n\n## Done when (automated)\n\n- [ ] `bash t.sh`\n\n## Grounding\n\n**Touching:** t.sh\n**Uses:** none\n**Sources:** a\n**Standards:** b\n**Terms:** None.\n**Conflicts:** None found.\n' > "$GP/docs/tasks/next/9-thing.md"
out="$(cd "$GP" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$GP/cli2" NO_COLOR=1 bash -c '
    source "$1/docs/sprintbias/lib.sh"; source "$1/docs/sprintbias/scripts/gate-lib.sh"
    sprintbias_gate_init gate >/dev/null 2>&1
    sprintbias_gate_review docs/tasks/next/9-thing.md; echo "verdict=$SPRINTBIAS_GATE_VERDICT"' _ "$ROOT" 2>&1 || true)"
eq "already grounded: one run, no resume" "$(wc -l < "$GP/docs/tmp/calls" | tr -d ' ')" "1"
lacks "already grounded: no warning" "$out" "still lacks"
# A question with no suggestion is the person's decision (task 715): filed as
# an Owner: human task the task Depends on, the verdict READY.
mkdir -p "$GP/docs/tasks/backlog" "$GP/docs/sprintbias"
cp "$ROOT/docs/tasks/.TEMPLATE-task.md" "$GP/docs/tasks/"
printf 'TASK_ID=40\nPLAN_ID=1\n' > "$GP/docs/sprintbias.state"
out="$(gate question)"
has "resume adds a question: verdict READY" "$out" "verdict=READY"
has "resume adds a question: held on the decision" "$out" "held on #41"
eq "resume adds a question: the decision task is the person's" "$(grep -c '^\*\*Owner\*\*: human' "$GP"/docs/tasks/backlog/41-*.md 2>/dev/null)" "1"
has "resume adds a question: the task Depends on it" "$(cat "$GP/docs/tasks/next/9-thing.md")" "**Depends on**: 41"

# Only whole stamp lines count: prose that quotes the stamp stays as written (#571).
echo "Stamp rewrite"
T571="$SBX/571.md"
printf '# Task 1: X\n\n## Questions\n\nEarlier round: **Status: READY** was the stamp.\n**Status: READY** was right; kept.\n\n**Status: BLOCKED**\n\n**Status: READY**\n' > "$T571"
(source "$SB/lib.sh"; source "$SB/scripts/gate-lib.sh"; sprintbias_set_review_status "$T571" COMPLETE)
eq "stamp mid-line above: one stamp line" "$(grep -cE '^\*\*Status: [A-Z]+\*\*[[:space:]]*$' "$T571")" "1"
eq "stamp mid-line above: reads the new status" "$(source "$SB/lib.sh"; sprintbias_review_verdict "$T571")" "COMPLETE"
has "prose with the stamp mid-line kept" "$(cat "$T571")" "Earlier round: **Status: READY** was the stamp."
has "prose that begins with the stamp kept" "$(cat "$T571")" "**Status: READY** was right; kept."

# The settable model roles are the roles the code resolves (#705): config.sh's
# KNOWN_ROLES, config's MODEL_* keys and setup.sh's _model_keys each equal it.
echo "Model roles"
resolved="$(grep -rhoE 'sprintbias_(tier|resolve)_model [A-Z_]+' "$SB/lib.sh" "$SB/scripts" \
    | awk '{print $2}' | sort -u | tr '\n' ' ')"
known="$(grep -m1 '^KNOWN_ROLES=' "$SB/scripts/config.sh" | sed 's/^KNOWN_ROLES="//; s/"$//' | tr ' ' '\n' | sort -u | tr '\n' ' ')"
cfg="$(grep -oE '^MODEL_[A-Z_]+=' "$SB/default.conf" | sed 's/^MODEL_//; s/=$//' | grep -vx DEFAULT | sort -u | tr '\n' ' ')"
keys="$(grep -m1 '_model_keys="' "$ROOT/setup.sh" | sed 's/.*_model_keys="//; s/".*//' | tr ' ' '\n' \
    | sed 's/^MODEL_//' | grep -vx DEFAULT | sort -u | tr '\n' ' ')"
if [ -n "$resolved" ]; then ok "resolved roles found ($resolved)"; else bad "resolved roles found"; fi
eq "config.sh KNOWN_ROLES = resolved roles" "$known" "$resolved"
eq "config MODEL_* keys = resolved roles" "$cfg" "$resolved"
eq "setup.sh _model_keys = DEFAULT + resolved roles" "$keys" "$resolved"
# help/config.md's role list and config.sh's Keys: usage.
help_roles="$(awk '/MODEL_<ROLE> .*roles:/,/^$/' "$SB/help/config.md" | sed 's/.*roles://' \
    | tr ' ' '\n' | grep -E '^[A-Z_]+$' | sort -u | tr '\n' ' ')"
usage_roles="$(awk '/^Personal keys/,/^Team keys/' "$SB/scripts/config.sh" | tr ' ' '\n' | grep -E '^MODEL_' \
    | sed 's/^MODEL_//' | grep -vx DEFAULT | sort -u | tr '\n' ' ')"
eq "help/config.md roles = resolved roles" "$help_roles" "$resolved"
eq "config.sh usage roles = resolved roles" "$usage_roles" "$resolved"
# One rule per call (task 704). Missing access is built to a stub (build.md
# ## Every change), so no prompt gives it as a reason to block; the orient line
# keeps each source of truth accurate; idea prompts draft first.
access_hits="$(grep -rnE ', or (it )?needs? (your )?access|reading, or access' "$SB" || true)"
if [ -z "$access_hits" ]; then ok "no prompt gives missing access as a blocked reason"
else bad "no prompt gives missing access as a blocked reason (found: $access_hits)"; fi
has "build.md ## Every change: the missing-access rule" "$(cat "$SB/guides/build.md")" "Missing access or credentials: build to a stub"
ORIENT="$(lib sprintbias_orient)"
lacks "orient: sources of truth kept accurate, not frozen" "$ORIENT" "never change one"
has "orient: points to build.md ## Docs in step" "$ORIENT" "build.md ## Docs in step"
idea_hits="$(grep -rnF 'at least one question per section' "$SB" || true)"
if [ -z "$idea_hits" ]; then ok "idea prompts draft first"; else bad "idea prompts draft first (found: $idea_hits)"; fi

# ── Shorter prompts (task 712): one home per rule, a word budget, and the
# handoff line only where a session runs long ─────────────────────────────
echo "Prompt budgets and homes"
# The chat <id> prompt, as emitted in a project with a map, for a next/ task
# (the longest form): at most 1,100 words besides the shared Conversation
# Method (ai/conversation.md, loaded by every chat session).
CH="$SBX/chat"; mkdir -p "$CH/docs/tasks"/{backlog,next,doing,review,done} "$CH/docs/tmp"
cp -R "$SB" "$CH/docs/sprintbias"; rm -f "$CH/docs/sprintbias.local.conf"; git -C "$CH" init -q
printf '# Project map\n\n## Known edges\n\n- a case\n' > "$CH/docs/project.md"
printf '# Task 12: login\n\n**Refined**: 0\n\n## Problem\n\nUsers cannot log in.\n' > "$CH/docs/tasks/next/12-login.md"
CHAT_OUT="$(cd "$CH" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
    SPRINTBIAS_CLI=claude SPRINTBIAS_MODE=emit NO_COLOR=1 bash docs/sprintbias/scripts/chat.sh 12 </dev/null 2>&1 || true)"
chat_words="$(CHAT_OUT="$CHAT_OUT" python3 -c '
import os, sys
out = os.environ["CHAT_OUT"]; m = open(sys.argv[1]).read().strip()
if m not in out or "── SprintBias: run" not in out: print(0); sys.exit()
out = out[out.index("── SprintBias: run"):].replace(m, "")
print(len(" ".join(l for l in out.split("\n") if not l.startswith("──")).split()))' "$SB/ai/conversation.md")"
if [ "${chat_words:-0}" -gt 0 ] && [ "$chat_words" -le 1100 ]; then ok "chat <id> prompt at most 1,100 words besides the method ($chat_words)"
else bad "chat <id> prompt at most 1,100 words besides the method (${chat_words:-none})"; fi
has "chat <id> prompt: the four modes" "$(grep -c '═══ MODE: ' <<<"$CHAT_OUT")" "4"

# The gate carries the shared finishing rule once and no copy of its lines.
GO="$(cd "$LP" && bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/gate-lib.sh
    sprintbias_gate_init gate >/dev/null 2>&1; sprintbias_gate_contract T.md' 2>/dev/null)"
AR="$(lib sprintbias_assume_rule)"
gate_dup=""
while IFS= read -r l; do
    l="${l#"${l%%[![:space:]]*}"}"; [ -n "$l" ] || continue
    [ "$(count "$GO" "$l")" = 1 ] || gate_dup="$gate_dup [$l: $(count "$GO" "$l")]"
done <<<"$AR"
eq "gate prompt: each finishing-rule line once" "$gate_dup" ""
for frag in "Within policy and permission" "Decided: X, because Y" "Consequence: <what changes for people>" "Commit, push"; do
    eq "gate prompt: '$frag' once" "$(count "$GO" "$frag")" "1"
done

# One home: the Consequence rule's text lives in lib.sh alone; other files point.
CR_LINE="A call is a Consequence when it adds, renames or changes the meaning of a"
cr_homes="$(cd "$ROOT" && grep -rlF --exclude-dir=tmp -- "$CR_LINE" docs/sprintbias DOCUMENTATION.md GETSTARTED.md sprint.sh docs/*/.TEMPLATE-* 2>/dev/null | tr '\n' ' ')"
eq "Consequence rule: one home (lib.sh)" "$cr_homes" "docs/sprintbias/lib.sh "
eq "Consequence rule: lib.sh states it once" "$(grep -cF -- "$CR_LINE" "$SB/lib.sh")" "1"
# The doc-sync pointer reaches the work prompt once (orient carries it).
eq "work prompt, no map: one build.md ## Docs in step pointer" "$(count "$W0" "build.md ## Docs in step")" "1"
DSM="$(cd "$LP" && bash -c "source docs/sprintbias/lib.sh; eval \"\$(sed -n '/^sprintbias_doc_sync_rule() {/,/^}/p' docs/sprintbias/scripts/work.sh)\"; sprintbias_orient work; sprintbias_doc_sync_rule")"
eq "work prompt, with a map: one build.md ## Docs in step pointer" "$(count "$DSM" "build.md ## Docs in step")" "1"

# The handoff line rides only long sessions (chat, plan, crew, work); one-shot
# headless passes carry neither it nor the split rule.
HO="past half your context window"
has   "handoff: chat <id>"        "$CHAT_OUT" "$HO"
has   "handoff: plan think"       "$(grep -F 'sprintbias_orient' "$SB/scripts/plan-think.sh")" "sprintbias_orient session"
has   "handoff: crew setup"       "$(grep -F 'sprintbias_orient' "$SB/scripts/crew.sh")" "sprintbias_orient session"
has   "handoff: chat plan"        "$(grep -F 'sprintbias_orient' "$SB/scripts/chat-plan.sh")" "sprintbias_orient session"
has   "handoff: work exec (split rule)" "$W0" "$HO"
lacks "no handoff: gate"          "$GO" "$HO"
lacks "no handoff: polish emit"   "$(emit polish 100)" "$HO"
rm -f "$P"/docs/tmp/p.*.txt
(cd "$P" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$P/stub" bash -c 'source docs/sprintbias/lib.sh; sprintbias_break_run docs/tasks/review/100-thing.md docs/tmp/b.log audit' >/dev/null 2>&1) || true
lacks "no handoff: audit (breaker sign-off)" "$(cat "$P/docs/tmp/p.0.txt" 2>/dev/null || echo "$HO")" "$HO"
sed -n '/^glean_bug() {/,/^}/p' "$SB/scripts/chat-bugs.sh" > "$SBX/glean.sh"
(cd "$LP" && GF="$SBX/glean.sh" GO_OUT="$SBX/glean.txt" bash -c 'source docs/sprintbias/lib.sh
    sprintbias_run_bounded() { shift 2; "$@"; }; sprintbias_run() { printf "%s" "$2" > "$GO_OUT"; }
    source "$GF"; glean_bug docs/bugs/1-b.md docs/tasks/backlog/1-b.md' >/dev/null 2>&1) || true
GLEAN="$(cat "$SBX/glean.txt" 2>/dev/null || true)"
has   "glean prompt rendered"     "$GLEAN" "Bug report: docs/bugs/1-b.md"
lacks "no handoff: chat bugs glean" "$GLEAN" "$HO"
lacks "orient bare: no handoff"   "$(lib sprintbias_orient)" "$HO"
has   "orient session: handoff"   "$(lib 'sprintbias_orient session')" "$HO"
# ── Help budgets (task 711) ───────────────────────────────────────────
# Each registry summary is one line of 12 words or fewer; the four longest
# pages stay at 1,100 words each; help/*.md plus _registry stay at 11,000.
echo "Help budgets"
REG="$SB/help/_registry"
long="$(awk -F'|' '!/^[[:space:]]*#/ && NF >= 4 { n = split($4, w, " "); if (n > 12) { c = $1; gsub(/ /, "", c); printf "%s(%d) ", c, n } }' "$REG")"
eq "registry: every summary 12 words or fewer" "$long" ""
for pg in work plan chat ship; do
    n="$(wc -w < "$SB/help/$pg.md" | tr -d ' ')"
    if [ "$n" -le 1100 ]; then ok "help/$pg.md at most 1100 words ($n)"; else bad "help/$pg.md at most 1100 words ($n)"; fi
done
n="$(cat "$SB"/help/*.md "$REG" | wc -w | tr -d ' ')"
if [ "$n" -le 11000 ]; then ok "help/*.md + _registry at most 11000 words ($n)"; else bad "help/*.md + _registry at most 11000 words ($n)"; fi

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
