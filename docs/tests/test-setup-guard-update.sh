#!/usr/bin/env bash
# Test: setup.sh prunes and updates safely:
#   9. A fresh install prints no pruning and leaves no .gitkeep in
#      docs/sprintbias/; an upgrade removes the old ai/ and scripts/ ones (task 734).
#  10. An update renames each file into place, so a script held open keeps its
#      old bytes; a live run stops the update with the project unchanged;
#      --force and a stale lock go ahead; modes stay and no temp file is left,
#      even when a rename fails (task 850).
# Every setup.sh run targets a mktemp folder. No AI.

set -euo pipefail

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-setup-guard.sh"

echo "=== a fresh install prunes nothing and leaves no .gitkeep in docs/sprintbias/ (task 734) ==="
FI="$TMP/fresh-install"; mkdir -p "$FI"
rc=0; out="$(cd "$FI" && bash "$SETUP_SH" . </dev/null 2>&1)" || rc=$?
check "a fresh install exits 0" "$rc" "0"
check "a fresh install prints no Removed retired or Pruned line" "$(printf '%s\n' "$out" | grep -cE 'Removed retired|Pruned' || true)" "0"
check "a fresh install leaves no .gitkeep under docs/sprintbias/" "$(find "$FI/docs/sprintbias" -name .gitkeep | wc -l | tr -d ' ')" "0"
: > "$FI/docs/sprintbias/scripts/.gitkeep"; mkdir -p "$FI/docs/sprintbias/ai"; : > "$FI/docs/sprintbias/ai/.gitkeep"
rc=0; out="$(cd "$FI" && bash "$SETUP_SH" . </dev/null 2>&1)" || rc=$?
check "an upgrade over stray .gitkeep files exits 0" "$rc" "0"
check "an upgrade removes docs/sprintbias/ai/.gitkeep" "$([ -e "$FI/docs/sprintbias/ai/.gitkeep" ] && echo there || echo gone)" "gone"
check "an upgrade removes docs/sprintbias/scripts/.gitkeep" "$([ -e "$FI/docs/sprintbias/scripts/.gitkeep" ] && echo there || echo gone)" "gone"
has   "the upgrade names the removed file" "$out" "Removed retired docs/sprintbias/scripts/.gitkeep"

# ── 10. an update never rewrites a script a live run reads ────────────
echo "=== an update renames into place and waits for a live run ==="
LR="$TMP/live-run"; mkdir -p "$LR"
bash "$SETUP_SH" "$LR" </dev/null >/dev/null 2>&1
POL="$LR/docs/sprintbias/scripts/polish.sh"
printf 'OLD-BYTES\n' > "$POL"
exec 7<"$POL"
rc=0; bash "$SETUP_SH" "$LR" </dev/null >/dev/null 2>&1 || rc=$?
check "an update over an open script exits 0" "$rc" "0"
check "the open script still reads the old bytes" "$(cat <&7)" "OLD-BYTES"
exec 7<&-
check "the path reads the new bytes" "$(cmp -s "$POL" "$TMP/rel/src/docs/sprintbias/scripts/polish.sh" && echo new || echo old)" "new"

# no_temps DIR — files named <an existing file>.XXXXXX (a mktemp left behind)
no_temps() {
    find "$1" -type f | while IFS= read -r f; do
        suf="${f##*.}"; [ "${#suf}" -eq 6 ] && [ -f "${f%.*}" ] && echo "$f"
    done | wc -l | tr -d ' '
}
check "an update makes every .sh and .py executable" \
    "$(find "$LR/docs/sprintbias" "$LR/sprint.sh" -type f \( -name '*.sh' -o -name '*.py' \) ! -perm -u+x | wc -l | tr -d ' ')" "0"
check "an update keeps every framework file readable by group and others" \
    "$(find "$LR/docs/sprintbias" "$LR/sprint.sh" "$LR/DOCUMENTATION.md" -type f \( ! -perm -g+r -o ! -perm -o+r \) | wc -l | tr -d ' ')" "0"
check "an update leaves no temp file" "$(no_temps "$LR")" "0"

# A rename that fails leaves the old file and no temp file.
mkdir -p "$TMP/mvbin"
cat > "$TMP/mvbin/mv" <<'STUB'
#!/usr/bin/env bash
for a in "$@"; do last="$a"; done
case "$last" in */scripts/polish.sh|scripts/polish.sh) exit 1 ;; esac
exec /bin/mv "$@"
STUB
chmod +x "$TMP/mvbin/mv"
printf 'OLD-BYTES\n' > "$POL"
rc=0; out="$(PATH="$TMP/mvbin:$PATH" bash "$SETUP_SH" "$LR" </dev/null 2>&1)" || rc=$?
has   "a failed rename is named" "$out" "Failed to copy docs/sprintbias/scripts/polish.sh"
check "a failed rename keeps the old file" "$(cat "$POL")" "OLD-BYTES"
check "a failed rename leaves no temp file" "$(no_temps "$LR")" "0"
bash "$SETUP_SH" "$LR" </dev/null >/dev/null 2>&1

# A live work run (a script named work.sh) holds docs/tmp/run.lock.
cat > "$TMP/work.sh" <<'STUB'
#!/usr/bin/env bash
while :; do sleep 1; done
STUB
bash "$TMP/work.sh" & LIVE=$!
mkdir -p "$LR/docs/tmp"
echo "$LIVE work 09:15:00 plan 7" > "$LR/docs/tmp/run.lock"
printf 'OLD-BYTES\n' > "$POL"
before="$(fingerprint "$LR")"
rc=0; out="$(bash "$SETUP_SH" "$LR" </dev/null 2>&1)" || rc=$?
check "a live run stops the update (exit 1)" "$rc" "1"
has   "the refusal names the run" "$out" "A work plan 7 run (pid $LIVE, started 09:15:00) is live in this checkout."
has   "the refusal names how to go ahead" "$out" "rerun with ./setup.sh --force $LR"
check "a refused update leaves the project byte-for-byte unchanged" "$(fingerprint "$LR")" "$before"
# A curl update has no ./setup.sh: the hint names the command install.sh passes.
out="$(SPRINTBIAS_SETUP_CMD="curl -fsSL X/install.sh | bash -s --" bash "$SETUP_SH" "$LR" </dev/null 2>&1)" || true
has   "a curl update's refusal names the curl command" "$out" "rerun with curl -fsSL X/install.sh | bash -s -- --force $LR"
has   "install.sh passes its own command to setup.sh" "$(cat "$ROOT/install.sh")" 'export SPRINTBIAS_SETUP_CMD="curl -fsSL https://raw.githubusercontent.com/${REPO}/${REF}/install.sh | bash -s --"'
rc=0; bash "$SETUP_SH" "$LR" --force </dev/null >/dev/null 2>&1 || rc=$?
check "--force after the path installs over a live run" "$rc$(cmp -s "$POL" "$TMP/rel/src/docs/sprintbias/scripts/polish.sh" && echo new)" "0new"
printf 'OLD-BYTES\n' > "$POL"
rc=0; bash "$SETUP_SH" --force "$LR" </dev/null >/dev/null 2>&1 || rc=$?
check "--force before the path installs over a live run" "$rc$(cmp -s "$POL" "$TMP/rel/src/docs/sprintbias/scripts/polish.sh" && echo new)" "0new"
kill "$LIVE" 2>/dev/null; wait "$LIVE" 2>/dev/null || true; LIVE=""
printf 'OLD-BYTES\n' > "$POL"
rc=0; bash "$SETUP_SH" "$LR" </dev/null >/dev/null 2>&1 || rc=$?
check "a stale lock (dead pid) never stops an install" "$rc$(cmp -s "$POL" "$TMP/rel/src/docs/sprintbias/scripts/polish.sh" && echo new)" "0new"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
