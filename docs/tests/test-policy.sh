#!/usr/bin/env bash
# Test: policy docs (task 540). The framework ships three short guides (how we
# build, test and audit); the project map's ## Policy section names the
# project's own; sprintbias_policy prints the one pointer line each phase's
# prompt carries. A prompt carries pointers, never the rule text.
#
# Pure text checks plus prompt renders in a sandbox; no live AI. Discovered by
# run-all.sh.

set -euo pipefail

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
has "test.md says how work is proven" "$TEST" "How work is proven."
for item in "migrations" "Configuration and secrets" "values never appear" "Existing users" "Person steps" "joins the plan's human test"; do
    has "audit.md checks: $item" "$AUDIT" "$item"
done
has "audit.md: before review/" "$AUDIT" "## Before review"
has "audit.md: before a release" "$AUDIT" "## Before release"

# ── Code line caps: the big scripts stop growing by default ───────────
# Caps are the size on the day the check landed, rounded up. Over a cap,
# delete or move code out; the cap is not the thing to change.
echo "Code line caps"
line_cap() {   # line_cap FILE CAP: 0 at or under, 1 over, missing or unreadable (message on stdout)
    if [ ! -f "$1" ]; then echo "$1 missing"; return 1; fi
    if [ ! -r "$1" ]; then echo "$1 unreadable"; return 1; fi
    local n; n="$(awk 'END { print NR }' "$1")"   # NR counts a last line without its newline
    if [ "$n" -le "$2" ]; then echo "$n/$2"; return 0; fi
    echo "$1 is $n lines, over its cap of $2: delete or move code out instead of raising the cap"; return 1
}
for pair in "lib.sh:6500" "scripts/work.sh:2900"; do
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
LP="$SBX/lib"; mkdir -p "$LP/docs"; cp -R "$SB" "$LP/docs/sprintbias"; rm -f "$LP/docs/sprintbias/config.local"
[ -f "$ROOT/docs/project.md" ] && cp "$ROOT/docs/project.md" "$LP/docs/project.md"
[ -d "$ROOT/docs/guides" ] && cp -R "$ROOT/docs/guides" "$LP/docs/guides"
if [ -f "$ROOT/docs/project.md" ]; then
    lacks_map="$(cd "$LP" && bash -c 'source docs/sprintbias/lib.sh; sprintbias_orient' | grep -c 'Project map: none yet' || true)"
    eq "renders see the project map" "$lacks_map" "0"
fi
lib() { (cd "$LP" && bash -c "source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/polish-lib.sh; $1"); }
expect "orient"       "$(lib sprintbias_orient)" 0 0 0
expect "proof rule"   "$(lib sprintbias_proof_rule)" 0 1 0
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
rm -f "$P/docs/sprintbias/config.local"
(cd "$P" && git init -q)
cat > "$P/stub" <<'STUB'
#!/usr/bin/env bash
p=""; while [ $# -gt 0 ]; do case "$1" in -p) p="$2"; shift 2 ;; *) shift ;; esac; done
n=$(ls docs/tmp/p.*.txt 2>/dev/null | wc -l | tr -d ' '); printf '%s' "$p" > "docs/tmp/p.$n.txt"
printf '{"type":"result","subtype":"success","num_turns":1,"duration_ms":1,"total_cost_usd":0}\n'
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
# The full-suite rule (#631): a plan member's full-suite Done when line is met
# at plan close; a task in no plan runs it. Named generally, never run-all.sh.
for frag in "A Done when line naming the project's full suite: in a plan, plan close (promote plan:N) meets it" \
    "run the task's **Tests** and targeted tests" "In no plan, run it."; do
    if grep -qF -- "$frag" <<<"$W0"; then ok "work prompt: full-suite rule ($frag)"
    else bad "work prompt: full-suite rule ($frag)"; fi
done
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
(cd "$P" && ./sprint.sh crew add dill "Finds and fixes bugs" >/dev/null 2>&1; ./sprint.sh crew add orcha "Orchestrates" --orcha >/dev/null 2>&1) || true
seed backlog
expect "crew member" "$(emit crew dill 100)" 1 1 0
expect "crew orcha"  "$(emit crew orcha plan:1)" 0 0 1
FASTV=on expect "crew orcha (fast)" "$(FASTV=on emit crew orcha plan:1)" 1 1 1

seed review
echo 'x' > "$P/thing.sh"
printf '\n## Completed\n\n**Summary**: did it\n\n### Files changed\nthing.sh\n\n**Proof**: 2026-11-12 · bash t.sh · pass\n' >> "$P/docs/tasks/review/100-thing.md"
expect "promote --audit emit" "$(emit promote --audit)" 0 0 1
expect "polish pass emit"     "$(emit polish)" 0 1 1
expect "polish <id> emit"     "$(emit polish 100)" 0 1 1
expect "polish --code emit" "$(emit polish --code 100)" 0 0 1

# The breaker carries the test and audit lines itself (#545), so a sign-off
# run before promote adds no second audit line.
rm -f "$P"/docs/tmp/p.*.txt
(cd "$P" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$P/stub" bash -c 'source docs/sprintbias/lib.sh; sprintbias_break_run docs/tasks/review/100-thing.md docs/tmp/b.log audit' >/dev/null 2>&1) || true
expect "break sign-off run" "$(cat "$P/docs/tmp/p.0.txt" 2>/dev/null || true)" 0 1 1
rm -f "$P"/docs/tmp/p.*.txt
(cd "$P" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$P/stub" bash -c 'source docs/sprintbias/lib.sh; sprintbias_break_run docs/tasks/review/100-thing.md docs/tmp/b.log' >/dev/null 2>&1) || true
expect "break run (work, polish --break)" "$(cat "$P/docs/tmp/p.0.txt" 2>/dev/null || true)" 0 1 1
has "sign-off passes audit to the breaker" "$(sed -n '/^sprintbias_break_signoff()/,/^}/p' "$SB/lib.sh")" ')" audit </dev/null'

# Exec-only prompts (polish verifier, auditor, salvage; promote
# --audit exec): each prompt body splices the audit line once.
for site in 'PROMPT="Code verifier (READ-ONLY).' 'PROMPT="Code auditor with FRESH EYES.' 'SALVAGE_PROMPT="Code verifier (READ-ONLY).'; do
    body="$(awk -v s="$site" 'index($0, s) { f=1 } f { print } f && /^\$\(sprintbias_policy/ { exit }' "$SB/scripts/polish.sh" | head -6)"
    eq "polish $site carries audit once" "$(count "$body" 'sprintbias_policy audit')" "1"
done
eq "promote accept prompt carries audit" "$(sed -n '/_accept_prompt() {/,/^  }/p' "$SB/scripts/promote.sh" | grep -c 'sprintbias_policy audit')" "1"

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
out="$(prof)"
eq "no map yet: the profile prompt offers the baseline once" "$(count "$out" "$OFFER")" "1"
printf '# Project Profile\n**Language:** Bash\n\n**Checked:** 2026-01-01\n' > "$BP/docs/project.md"
out="$(prof)"
eq "map without ## Policy: offer in the profile prompt" "$(count "$out" "$OFFER")" "1"
eq "same prompt built twice: same offer" "$(count "$(prof)" "$OFFER")" "1"
printf '# Project Profile\r\n\r\n## Policy\r\n**Build:** `CLAUDE.md`\r\n\r\n**Checked:** 2026-01-01\r\n' > "$BP/docs/project.md"
lacks "map with ## Policy (CRLF): no offer" "$(prof)" "$OFFER"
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

echo "Grounding gaps"
GM="$SBX/gm"; mkdir -p "$GM"
gm() { printf "$1" > "$GM/t.md"; (source "$ROOT/docs/sprintbias/lib.sh"; source "$ROOT/docs/sprintbias/scripts/gate-lib.sh"; sprintbias_grounding_missing "$GM/t.md"); }
FULL='# T\n\n## Grounding\n\n**Sources:** a\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n'
eq "full section: nothing" "$(gm "$FULL")" ""
eq "no section: names it" "$(gm '# T\n\n## Notes\n\nx\n')" "## Grounding"
eq "one line missing" "$(gm '# T\n\n## Grounding\n\n**Sources:** a\n**Standards:** b\n**Conflicts:** d\n')" "**Terms:**"
eq "all lines missing" "$(gm '# T\n\n## Grounding\n\ntext\n')" "**Sources:**, **Standards:**, **Terms:**, **Conflicts:**"
eq "CRLF file reads as full" "$(gm '# T\r\n\r\n## Grounding\r\n\r\n**Sources:** a\r\n**Standards:** b\r\n**Terms:** c\r\n**Conflicts:** d\r\n')" ""
eq "lines under another heading do not count" "$(gm '# T\n\n## Grounding\n\n**Sources:** a\n\n## Notes\n\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n')" "**Standards:**, **Terms:**, **Conflicts:**"
eq "heading with trailing spaces" "$(gm '# T\n\n## Grounding   \n\n**Sources:** a\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n')" ""
eq "run twice: same output" "$(gm '# T\n\n## Grounding\n\ntext\n')" "$(gm '# T\n\n## Grounding\n\ntext\n')"
# Breaker (#544): a task that quotes the contract in a fence has no grounding yet.
eq "fenced example is not the section" "$(gm '# T\n\n## Notes\n\n```\n## Grounding\n\n**Sources:** a\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n```\n')" "## Grounding"
eq "fenced ## heading inside the section does not end it" "$(gm '# T\n\n## Grounding\n\n**Sources:** a\n```\n## Example\n```\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n')" ""
eq "empty file: names the section" "$(gm '')" "## Grounding"
eq "### subsection keeps the section open" "$(gm '# T\n\n## Grounding\n\n**Sources:** a\n### Detail\n**Standards:** b\n**Terms:** c\n**Conflicts:** d\n')" ""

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
    [ "${STUB_G:-}" = none ] || printf '\n## Grounding\n\n**Sources:** a\n**Standards:** b\n**Terms:** None.\n**Conflicts:** None found.\n' >> "$f" ;;
  *) printf '\n## Questions\n\n**Status: READY**\n' >> "$f" ;;
esac
echo '{"type":"result","subtype":"success"}'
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
echo '{"type":"result","subtype":"success"}'
STUB
chmod +x "$GP/cli2"
rm -f "$GP/docs/tmp/calls"
printf '# Task 9: Thing\n\n## Done when (automated)\n\n- [ ] `bash t.sh`\n\n## Grounding\n\n**Sources:** a\n**Standards:** b\n**Terms:** None.\n**Conflicts:** None found.\n' > "$GP/docs/tasks/next/9-thing.md"
out="$(cd "$GP" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$GP/cli2" NO_COLOR=1 bash -c '
    source "$1/docs/sprintbias/lib.sh"; source "$1/docs/sprintbias/scripts/gate-lib.sh"
    sprintbias_gate_init gate >/dev/null 2>&1
    sprintbias_gate_review docs/tasks/next/9-thing.md; echo "verdict=$SPRINTBIAS_GATE_VERDICT"' _ "$ROOT" 2>&1 || true)"
eq "already grounded: one run, no resume" "$(wc -l < "$GP/docs/tmp/calls" | tr -d ' ')" "1"
lacks "already grounded: no warning" "$out" "still lacks"
out="$(gate question)"
has "resume adds a question: verdict BLOCKED" "$out" "verdict=BLOCKED"
has "resume adds a question: overridden" "$out" "overriding stamp to BLOCKED"

# Only whole stamp lines count: prose that quotes the stamp stays as written (#571).
echo "Stamp rewrite"
T571="$SBX/571.md"
printf '# Task 1: X\n\n## Questions\n\nEarlier round: **Status: READY** was the stamp.\n**Status: READY** was right; kept.\n\n**Status: BLOCKED**\n\n**Status: READY**\n' > "$T571"
(source "$SB/lib.sh"; source "$SB/scripts/gate-lib.sh"; sprintbias_set_review_status "$T571" COMPLETE)
eq "stamp mid-line above: one stamp line" "$(grep -cE '^\*\*Status: [A-Z]+\*\*[[:space:]]*$' "$T571")" "1"
eq "stamp mid-line above: reads the new status" "$(source "$SB/lib.sh"; sprintbias_review_verdict "$T571")" "COMPLETE"
has "prose with the stamp mid-line kept" "$(cat "$T571")" "Earlier round: **Status: READY** was the stamp."
has "prose that begins with the stamp kept" "$(cat "$T571")" "**Status: READY** was right; kept."

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
