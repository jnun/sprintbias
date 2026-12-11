#!/usr/bin/env bash
# Test: a stale project map warns once per ./sprint.sh work run (split from
# test-work-pipeline.sh so each runs under a minute). Stub CLI, no live AI; a
# throwaway board per case (lib-work-pipeline.sh).
#
#   7. (#783) A stale project map warns once per run, before the first stage;
#      work count N and plan start N alone warn once each; a current map, never.
#
# Discovered by run-all.sh (test-*.sh). Dev-only (does not ship).

set -euo pipefail
source "$(cd "$(dirname "$0")" && pwd)/lib-work-pipeline.sh"

echo "=== test-work-pipeline-map.sh ==="

echo "Test 7: (#783) the map check prints once per run"
# map EDGES -> docs/project.md listing t/bug.sh with EDGES ## Known edges lines,
# stamped current; stale_map makes the stamp's fingerprint stale.
map() {
  { printf '# Map\n\n## Sources of truth\n**Tests:** `t/bug.sh`\n\n## Known edges\n'
    for i in $(seq 1 "$1"); do echo "- edge $i"; done
    printf '\n**Checked:** 2026-01-01\n'; } > "$B/docs/project.md"
  (cd "$B" && bash -c 'source docs/sprintbias/lib.sh >/dev/null 2>&1; sprintbias_map_stamp docs/project.md')
}
stale_map() { map 16; echo "# changed" >> "$B/t/bug.sh"; }
once() {  # once LABEL OUT -> each map warning once, every one naming ./sprint.sh profile
  eq  "$1: the Known edges warning prints once" "$(grep -c 'Known edges lines' <<<"$2" || true)" "1"
  eq  "$1: the out-of-date warning prints once" "$(grep -c 'may be out of date' <<<"$2" || true)" "1"
  eq  "$1: each map line names ./sprint.sh profile" "$(grep 'Project map' <<<"$2" | grep -vc './sprint.sh profile' || true)" "0"
}
board; stale_map
out="$(run work --no-break)"
once "bare work" "$out"
board; stale_map
out="$(run work plan 2 --no-break)"
once "work plan 2" "$out"
has "work plan 2 starts its backlog/ members through plan start" "$out" "Plan 2 has members in backlog/ — starting it first."
has "…which lands them in review/" "$(ls "$B/docs/tasks/review")" "301-thing-301.md"
_w="$(grep -n 'may be out of date' <<<"$out" | head -1 | cut -d: -f1)"
_s="$(grep -n 'starting it first' <<<"$out" | head -1 | cut -d: -f1)"
[ -n "$_w" ] && [ -n "$_s" ] && [ "$_w" -lt "$_s" ] && ok "…before the first stage" || bad "…before the first stage (warning line ${_w:-none}, stage line ${_s:-none})"
board; stale_map
once "work count 1 on its own" "$(run work count 1)"
board; stale_map
once "plan start 2 on its own" "$(run plan start 2)"
board; map 3
out="$(run work --no-break)"
hasnt "a current map: bare work prints no map line" "$out" "Project map"
hasnt "…work count 1 none" "$(run work count 1)" "Project map"
board; map 3
hasnt "…plan start 2 none" "$(run plan start 2)" "Project map"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
