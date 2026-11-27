#!/usr/bin/env bash
# Test: the trimmed manual (task 517) stays lean, positive and accurate.
#
#   1. Budget: at most 3,900 words; "never/do not/don't" only on the kept
#      invariant lines; no maintainer-only text.
#   2. Retired ideas stay gone: --why, the old live plan-state words.
#   3. Pointers resolve: every docs/ path the manual names exists, every
#      `help <cmd>` it sends a reader to has a page, every config key it
#      names is in config.
#   4. Moved rules are still reachable on the page the manual names.
#   5. Costly invariants the person owns (commit, push, sync, secrets) stay
#      in the manual's rules.
#   6. Prose reads: no sentence left broken by a trim.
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
if [ "$words" -le 3900 ]; then ok "manual is $words words (<= 3900)"; else bad "manual is $words words (> 3900)"; fi
nevers=$(grep -ciE '\bnever\b|\bdo not\b|\bdon.t\b' "$MAN" || true)
if [ "$nevers" -le 2 ]; then ok "never-lines: $nevers (<= 2 listed)"; else bad "never-lines: $nevers (> 2)"; fi
if grep -nE 'ship\.sh|CONTRIBUTING|this repo' "$MAN" >/dev/null; then bad "maintainer text in manual"; else ok "no maintainer text"; fi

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
  if grep -qE "^#? ?$k=" "$SRC/config"; then ok "config key: $k"; else bad "config key missing from config: $k"; fi
done

echo "4. Moved rules reachable"
file_has "help work: the stages to sign-off"  "$SRC/help/work.md"    'look again'
file_has "help work: --hours"                "$SRC/help/work.md"    '--hours'
file_has "help work: --jobs"                 "$SRC/help/work.md"    '--jobs'
file_has "help work: --max"                  "$SRC/help/work.md"    '--max'
file_has "help work: breaker limits"         "$SRC/help/work.md"    'BREAK_MAX_TURNS|BREAK_TIMEOUT|limit'
file_has "help work: worker time limit"      "$SRC/help/work.md"    'ran past WORK_TIMEOUT'
file_has "config: worker time limit"         "$SRC/config"          '^WORK_TIMEOUT=7200$'
file_has "help status: edges scorecard"      "$SRC/help/status.md"  'status --edges'
file_has "help promote: held shows"          "$SRC/help/promote.md" 'held: fix'
file_has "help promote: Known edges"         "$SRC/help/promote.md" 'Known edges'
file_has "help profile: Known edges prune"   "$SRC/help/profile.md" 'Known edges'
file_has "help fast: --jobs"                 "$SRC/help/fast.md"    '--jobs'
file_has "help work: --parallel"             "$SRC/help/work.md"    '--parallel'
file_has "help fast: banner"                 "$SRC/help/fast.md"    'banner'
file_has "help fast: dev server advice"      "$SRC/help/fast.md"    'dev\s+server|clean git'
file_has "help crew: tmux session names"     "$SRC/help/crew.md"    'plan-N'
file_has "guide crew: orcha read-back"       "$SRC/guides/crew.md"  'online'
file_has "guide crew: fast-on takeover"      "$SRC/guides/crew.md"  'take(s)? (the task )?over|takeover'
file_has "help chat: folder-sweep card"      "$SRC/help/chat.md"    'NEEDS UPDATE'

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
# leaves a READY Owner: human task in backlog/), and promote plan:N closes the
# human test with the plan. Each rule keeps one home in the manual.
has_flat() { if grep -qiE -- "$2" <<<"$flat"; then ok "$1"; else bad "$1 (missing /$2/)"; fi; }
has_flat "Owner: the gate keeps person work out of next/" 'gate keeps it out of `next/`'
has_flat "human test closes with promote plan:N"          '`promote plan:N` closes it with the plan'
has_flat "human test: --test-later closes it by --accept" '--test-later.{0,60}`promote --accept <id>` closes the test'
has_flat "doing/ row keeps the stop-short resume"         'stopped short .{0,40}the next `work` resumes it'
has_flat "project map keeps settled corrections"          'a correction settled in chat becomes a line there'
has_flat "project map keeps Check: lines"                 '`Check:` lines name fast commands'
# Owner's pointer must land: Words used here defines both close paths.
words_used="$(awk '/^\*\*Words used here:\*\*/{f=1} f&&/^## /{exit} f' "$MAN" | tr '\n' ' ')"
for t in '\*\*human test\*\*' '\*\*person-only task\*\*'; do
  if grep -qE "$t.{0,250}promote" <<<"$words_used"; then ok "Words used here closes $t"; else bad "Words used here lacks a close for $t"; fi
done

echo
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
