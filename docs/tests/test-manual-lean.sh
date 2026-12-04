#!/usr/bin/env bash
# Test: the trimmed manual (tasks 517, 713) stays lean, positive and accurate.
#
#   1. Budget: at most 2,500 words; "never/do not/don't" on at most 2 lines;
#      no maintainer-only text; one glossary, one line per term, each term
#      defined there once; the deleted sections stay gone.
#   2. Retired ideas stay gone: --why, the old live plan-state words.
#   3. Pointers resolve: every docs/ path the manual names exists, every
#      `help <cmd>` it sends a reader to has a page, every config key it
#      names is in config.
#   4. Moved rules are still reachable on the page the manual names.
#   5. Costly invariants the person owns (commit, push, sync, secrets) stay
#      in the manual's rules.
#   6. Prose reads: no sentence left broken by a trim.
#   9. Config: each key has exactly one comment line above it, and config
#      names no internal function (sprintbias_) and no SPRINTMD_ legacy note.
#
# Read-only on the repo. Discovered by run-all.sh.

set -euo pipefail

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$REPO/docs/sprintbias"
MAN="$REPO/DOCUMENTATION.md"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
file_has() { if grep -qiE -- "$3" "$2"; then ok "$1"; else bad "$1 (missing /$3/ in ${2#$REPO/})"; fi; }

flat="$(tr '\n' ' ' < "$MAN" | tr -s ' ')"

echo "1. Budget"
words=$(wc -w < "$MAN" | tr -d ' ')
if [ "$words" -le 2500 ]; then ok "manual is $words words (<= 2500)"; else bad "manual is $words words (> 2500)"; fi
nevers=$(grep -ciE '\bnever\b|\bdo not\b|\bdon.t\b' "$MAN" || true)
if [ "$nevers" -le 2 ]; then ok "never-lines: $nevers (<= 2 listed)"; else bad "never-lines: $nevers (> 2)"; fi
if grep -nE 'ship\.sh|release\.sh|`src/|CONTRIBUTING|this repo' "$MAN" >/dev/null; then bad "maintainer text in manual"; else ok "no maintainer text"; fi
# One glossary: the Words used here block, one physical line per term, and
# each term it defines is bolded as a definition nowhere else in the manual.
gloss="$(awk '/^\*\*Words used here:\*\*/{f=1;next} f&&/^## /{exit} f' "$MAN")"
if [ "$(grep -c '^\*\*Words used here:\*\*' "$MAN")" = 1 ]; then ok "one glossary block"; else bad "glossary block count is not 1"; fi
wrapped="$(grep -vE '^- \*\*|^$' <<<"$gloss" || true)"
if [ -z "$wrapped" ]; then ok "glossary: one line per term"; else bad "glossary: a term wraps or stray text: $wrapped"; fi
for t in 'lands' 'in review' 'signed off' 'held' 'the readiness check' 'human test' 'person-only task' 'plan states' 'card verdicts'; do
  if grep -qF -- "- **$t**:" <<<"$gloss"; then ok "glossary defines $t"; else bad "glossary lacks $t"; fi
done
out_gloss="$(awk '/^\*\*Words used here:\*\*/{f=1;next} f&&/^## /{f=0} !f' "$MAN")"
for t in 'in review' 'signed off' 'lands' 'held'; do
  if grep -qiE -- "\*\*$t\*\*( ≠|:| \()" <<<"$out_gloss"; then bad "$t defined again outside the glossary"; else ok "$t defined once"; fi
done
for h in '## Principles' '## Solo' '## Creating work' '## The run journal' '## Installing' '## Distinctions'; do
  if grep -qxF -- "$h" "$MAN"; then bad "deleted section is back: $h"; else ok "gone: $h"; fi
done
if grep -qF 'build, test, adjust, resolve, fix, submit, in that order;' "$MAN" \
   && grep -qF '`docs/sprintbias/guides/test.md`' "$MAN" && ! grep -qF '**Edge cases** (' "$MAN"; then
  ok "Test loop / Edge cases is one pointer to test.md"
else bad "Test loop / Edge cases is restated, or its test.md pointer is gone"; fi
if grep -qF 'GETSTARTED.md' "$MAN"; then ok "Installing points at GETSTARTED.md"; else bad "no GETSTARTED.md pointer"; fi

# Task 744: item 2 of How it works names the rule the product rests on, and
# rule 1 keeps the move that passes it to git.
if grep -qF '2. **The file system is the source of truth.**' "$MAN"; then ok "How it works item 2 names the file system as the source of truth"; else bad "How it works item 2 lost its source-of-truth heading"; fi
if grep -qF '`git mv SRC DEST || mv SRC DEST`' "$MAN"; then ok "rule 1 keeps git mv || mv"; else bad "rule 1 lost git mv SRC DEST || mv SRC DEST"; fi
# Item 2 wraps across lines; join it before checking each part of the git split.
item2="$(awk '/^2\. \*\*The file system/{f=1} f&&/^3\. /{exit} f' "$MAN" | tr '\n' ' ' | tr -s ' ')"
for part in 'Git is yours' '`git mv || mv`' '`git rm || rm`' 'when you ask'; do
  if grep -qF -- "$part" <<<"$item2"; then ok "item 2 says: $part"; else bad "item 2 lost: $part"; fi
done
# The opening and item 2 name the state one way (the polish found "filesystem" beside "file system").
if grep -qi 'filesystem' "$MAN"; then bad "manual spells it filesystem beside item 2's file system"; else ok "manual names the file system one way"; fi

echo "2. Retired ideas"
if grep -qF -- '--why' "$MAN"; then bad "--why still named"; else ok "--why gone"; fi
for w in 'LANDED' 'SIGNED OFF' 'latches STARTED' 'not started → STARTED'; do
  if grep -qF -- "$w" "$MAN"; then bad "old plan-state word: $w"; else ok "no '$w'"; fi
done

echo "3. Pointers resolve"
# Backticked repo paths (docs/... or a file ending .md under docs/sprintbias).
while IFS= read -r p; do
  case "$p" in *'<'*|*'N-name'*|*'.TEMPLATE-*'*|*'{'*|docs/tmp/*) continue ;; esac
  # config.local is gitignored and created per machine.
  [ "$p" = "docs/sprintbias/config.local" ] && continue
  # project.md is made by ./sprint.sh profile in the user's project.
  [ "$p" = "docs/project.md" ] && continue
  if [ -e "$REPO/$p" ]; then ok "path exists: $p"; else bad "path missing: $p"; fi
done < <(grep -oE '`docs/[^` ]+`' "$MAN" | tr -d '`' | sed 's/[),.;:]*$//' | sort -u)

while IFS= read -r c; do
  if [ -f "$SRC/help/$c.md" ]; then ok "help page: $c"; else bad "help page missing: $c"; fi
done < <(grep -oE '`help [a-z]+`' "$MAN" | awk '{print $2}' | tr -d '`' | sort -u)

for k in $(grep -oE '\b[A-Z][A-Z0-9]*_[A-Z0-9_]+\b|\bBREAK=' "$MAN" | tr -d '=' | sort -u); do
  # env vars sprint.sh sets (not config keys); a file name; the Rails example
  case "$k" in SPRINTBIAS_MODE|SPRINTBIAS_SLOT|DOC_STATE|TEST_ENV_NUMBER) continue ;; esac
  if grep -qE "^#? ?$k=" "$SRC/default.conf"; then ok "config key: $k"; else bad "config key missing from config: $k"; fi
done

echo "4. Moved rules reachable"
file_has "help work: the stages to sign-off"  "$SRC/help/work.md"    'look again'
file_has "help work: --hours"                "$SRC/help/work.md"    '--hours'
file_has "help work: --jobs"                 "$SRC/help/work.md"    '--jobs'
file_has "help work: --max"                  "$SRC/help/work.md"    '--max'
file_has "help work: breaker limits"         "$SRC/help/work.md"    'BREAK_MAX_TURNS|BREAK_TIMEOUT|limit'
file_has "help work: worker time limit"      "$SRC/help/work.md"    'ran past WORK_TIMEOUT'
file_has "config: worker time limit"         "$SRC/default.conf"          '^WORK_TIMEOUT=7200$'
file_has "help ship: held shows"          "$SRC/help/ship.md" 'held: fix'
file_has "help ship: Known edges"         "$SRC/help/ship.md" 'Known edges'
file_has "help profile: Known edges prune"   "$SRC/help/profile.md" 'Known edges'
file_has "help config: --jobs"               "$SRC/help/config.md"  '--jobs'
file_has "help work: --parallel"             "$SRC/help/work.md"    '--parallel'
file_has "help config: banner"               "$SRC/help/config.md"  'banner'
file_has "help config: dev server advice"    "$SRC/help/config.md"  'dev\s+server|clean git'
file_has "help crew: tmux session names"     "$SRC/help/crew.md"    'plan-N'
file_has "guide crew: lead hands off in place" "$SRC/guides/crew.md"  'resumes from ## Crew'
file_has "guide crew: fast-on takeover"      "$SRC/guides/crew.md"  'take(s)? (the task )?over|takeover'
file_has "help chat: folder-sweep card"      "$SRC/help/chat.md"    'NEEDS UPDATE'
# Task 713 moved these out of the manual.
file_has "help work: shared files and small tasks" "$SRC/help/work.md" 'PARALLEL_SHARED_FILES'
file_has "help work: SPRINTBIAS_SLOT"        "$SRC/help/work.md"    'SPRINTBIAS_SLOT'
file_has "guide build: Consequence calls"    "$SRC/guides/build.md" 'Consequence'
file_has "guide test: loop steps"            "$SRC/guides/test.md"  'Build the smallest testable outcome'
file_has "guide test: edge classes"          "$SRC/guides/test.md"  'Empty, one, many, malformed'
file_has "lib.sh: run journal events"        "$SRC/lib.sh"          "^  \`session_started\`"
file_has "GETSTARTED: install and update"    "$REPO/GETSTARTED.md"  'Run it again any time to update'
file_has "GETSTARTED: status line backup"    "$REPO/GETSTARTED.md"  'sprintbias-bak'
file_has "help crew: emit"                  "$SRC/help/crew.md"    'emit mode'
file_has "help newplan: from: and backlog"   "$SRC/help/newplan.md" 'from:'

echo "5. Person-owned invariants"
rule5="$(awk '/^5\. \*\*You define/{f=1} f&&/^6\. /{exit} f' "$MAN" | tr '\n' ' ')"
for w in commit push sync secret; do
  if grep -qiF -- "$w" <<<"$rule5"; then ok "rule 5 names $w"; else bad "rule 5 drops $w"; fi
done

echo "6. Prose reads"
# A trim that cut "that" from "gives each member [that] the plan's Active: line
# names its own session" left a sentence with two verbs and no subject.
if grep -qE "gives each member the plan's \`Active:\` line names" <<<"$flat"; then
  bad "crew up sentence is broken"
else ok "crew up sentence reads"; fi
# A trim join must not leave doubled words ("the the", "a a").
dups="$(perl -0ne 'while(/\b(the|a|an|to|of|is|and|it)\s+\1\b/gi){print "$&\n"}' "$MAN")"
if [ -z "$dups" ]; then ok "no doubled words"; else bad "doubled words: $dups"; fi

echo "7. Rules a trim keeps (task 563 breaker)"
# The #563 trim pointed the Owner field at Words used here and dropped two
# behaviors a person sees: the gate keeps person work out of next/ (gate-lib.sh
# leaves a READY Owner: human task in backlog/), and ship plan:N closes the
# human test with the plan. Each rule keeps one home in the manual.
has_flat() { if grep -qiE -- "$2" <<<"$flat"; then ok "$1"; else bad "$1 (missing /$2/)"; fi; }
has_flat "Owner: the readiness check keeps person work out of next/" 'readiness check keeps it out of `next/`'
has_flat "human test closes with ship plan:N"          '`ship plan:N` closes it with the plan'
has_flat "human test: --test-later closes it by --accept" '--test-later.{0,60}`ship --accept <id>` closes the test'
has_flat "doing/ row keeps the stop-short resume"         'stopped short .{0,40}the next `work` resumes it'
has_flat "project map keeps settled corrections"          'a correction settled in chat becomes a line there'
has_flat "project map keeps Check: lines"                 '`Check:` lines name fast commands'
# Owner's pointer must land: Words used here defines both close paths.
words_used="$(awk '/^\*\*Words used here:\*\*/{f=1} f&&/^## /{exit} f' "$MAN" | tr '\n' ' ')"
for t in '\*\*human test\*\*' '\*\*person-only task\*\*'; do
  if grep -qE "$t.{0,250}ship" <<<"$words_used"; then ok "Words used here closes $t"; else bad "Words used here lacks a close for $t"; fi
done

echo "8. One vocabulary (task 716)"
# The manual opens with the five states and the owner's actions, under its
# title and before ## How it works, and every action names its command.
top="$(awk '/^## How it works/{exit} {print}' "$MAN")"
for l in 'States: backlog → next → doing → review → done' \
         'Actions: idea → feature → task → plan → work → review → ship'; do
  if grep -qxF -- "$l" <<<"$top"; then ok "manual top: $l"; else bad "manual top lacks: $l"; fi
done
top_flat="$(tr '\n' ' ' <<<"$top" | tr -s ' ')"
for a in 'idea `newidea`' 'feature `newfeature`' 'task `newtask` → `backlog/`' \
         'plan `plan start` → `next/`' 'work `work` → `doing/` → `review/`' \
         'review `status` reads `review/`' 'ship `ship` → `done/`'; do
  if grep -qF -- "$a" <<<"$top_flat"; then ok "action names its command: $a"; else bad "action line missing: $a"; fi
done

echo "9. Config: one comment line per key (task 713)"
CFG="$SRC/default.conf"
cfg_bad="$(awk '
  /^[A-Z][A-Z0-9_]*=/ { if (run != 1) print NR ": " $0 " has " run " comment lines"; run = 0; next }
  /^#/ { run++; next }
  /^[[:space:]]*$/ { run = 0; next }
' "$CFG")"
if [ -z "$cfg_bad" ]; then ok "every config key has exactly one comment line"; else bad "config keys without exactly one comment line: $cfg_bad"; fi
if grep -nE 'sprintbias_|SPRINTMD_' "$CFG" >/dev/null; then bad "config names an internal function or SPRINTMD_ note"; else ok "config names no internal function and no SPRINTMD_ note"; fi
if grep -q 'Precedence' "$CFG"; then ok "config header keeps the precedence line"; else bad "config header lost the precedence line"; fi
# The check catches what it guards: a fixture key with two comment lines fails.
fx="$(printf '# header\n\n# one\n# two\nKEY=1\n')"
if [ -n "$(awk '/^[A-Z][A-Z0-9_]*=/ { if (run != 1) print; run = 0; next } /^#/ { run++; next } /^[[:space:]]*$/ { run = 0 }' <<<"$fx")" ]; then
  ok "the per-key check fails a two-line comment"
else bad "the per-key check misses a two-line comment"; fi

echo
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
