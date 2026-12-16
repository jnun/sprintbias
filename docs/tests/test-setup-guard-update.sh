#!/usr/bin/env bash
# Test: setup.sh prunes and updates safely:
#   9. A fresh install prints no pruning and leaves no .gitkeep in
#      docs/sprintbias/; an upgrade removes the old ai/ and scripts/ ones (task 734).
#  10. An update renames each file into place, so a script held open keeps its
#      old bytes; a live run stops the update with the project unchanged;
#      --force and a stale lock go ahead; modes stay and no temp file is left,
#      even when a rename fails (task 850).
#  11. install.sh with no SPRINT_REF installs the latest GitHub release, falls
#      back to main when the lookup fails, and makes no lookup with SPRINT_REF;
#      a curl install's unreleased refusal names a release ref and
#      --unreleased, never release.sh (task 1006).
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
SCR="$LR/docs/sprintbias/scripts/proof.sh"
printf 'OLD-BYTES\n' > "$SCR"
exec 7<"$SCR"
rc=0; bash "$SETUP_SH" "$LR" </dev/null >/dev/null 2>&1 || rc=$?
check "an update over an open script exits 0" "$rc" "0"
check "the open script still reads the old bytes" "$(cat <&7)" "OLD-BYTES"
exec 7<&-
check "the path reads the new bytes" "$(cmp -s "$SCR" "$TMP/rel/src/docs/sprintbias/scripts/proof.sh" && echo new || echo old)" "new"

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
case "$last" in */scripts/proof.sh|scripts/proof.sh) exit 1 ;; esac
exec /bin/mv "$@"
STUB
chmod +x "$TMP/mvbin/mv"
printf 'OLD-BYTES\n' > "$SCR"
rc=0; out="$(PATH="$TMP/mvbin:$PATH" bash "$SETUP_SH" "$LR" </dev/null 2>&1)" || rc=$?
has   "a failed rename is named" "$out" "Failed to copy docs/sprintbias/scripts/proof.sh"
check "a failed rename keeps the old file" "$(cat "$SCR")" "OLD-BYTES"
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
printf 'OLD-BYTES\n' > "$SCR"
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
check "--force after the path installs over a live run" "$rc$(cmp -s "$SCR" "$TMP/rel/src/docs/sprintbias/scripts/proof.sh" && echo new)" "0new"
printf 'OLD-BYTES\n' > "$SCR"
rc=0; bash "$SETUP_SH" --force "$LR" </dev/null >/dev/null 2>&1 || rc=$?
check "--force before the path installs over a live run" "$rc$(cmp -s "$SCR" "$TMP/rel/src/docs/sprintbias/scripts/proof.sh" && echo new)" "0new"
kill "$LIVE" 2>/dev/null; wait "$LIVE" 2>/dev/null || true; LIVE=""
printf 'OLD-BYTES\n' > "$SCR"
rc=0; bash "$SETUP_SH" "$LR" </dev/null >/dev/null 2>&1 || rc=$?
check "a stale lock (dead pid) never stops an install" "$rc$(cmp -s "$SCR" "$TMP/rel/src/docs/sprintbias/scripts/proof.sh" && echo new)" "0new"

# ── 11. the curl one-liner installs the latest release (task 1006) ────
echo "=== install.sh looks up the latest release; the curl refusal names a release ==="
# A curl stub first on PATH stands in for GitHub: CURL_API picks the release
# lookup's answer (tag, notag, odd: a tag with shell characters, fail); the archive of refs/tags/v9.9.9 or
# refs/heads/main is the fixture release; every URL asked goes to CURL_LOG.
mkdir -p "$TMP/arch"; cp -R "$TMP/rel" "$TMP/arch/sprintbias-v9.9.9"
tar -czf "$TMP/rel.tgz" -C "$TMP/arch" sprintbias-v9.9.9
mkdir -p "$TMP/curlbin"
cat > "$TMP/curlbin/curl" <<STUB
#!/usr/bin/env bash
out=; url=
while [ \$# -gt 0 ]; do
    case "\$1" in -o) out="\$2"; shift ;; http*) url="\$1" ;; esac; shift
done
echo "\$url" >> "\$CURL_LOG"
case "\$url" in
    */releases/latest)
        case "\${CURL_API:-}" in
            tag)   printf '{\n  "url": "x",\n  "tag_name": "v9.9.9",\n  "name": "v9.9.9"\n}\n' ;;
            notag) printf '{\n  "message": "Not Found"\n}\n' ;;
            odd)   printf '{\n  "tag_name": "v1;touch x"\n}\n' ;;
            *)     exit 22 ;;
        esac ;;
    */refs/tags/v9.9.9.tar.gz|*/refs/heads/main.tar.gz) cp "$TMP/rel.tgz" "\$out" ;;
    *) exit 22 ;;
esac
STUB
chmod +x "$TMP/curlbin/curl"
export CURL_LOG="$TMP/curl.log"
# inst MODE [ENV…] — install.sh into a fresh folder, no terminal; sets OUT, RC, URLS
inst() {
    local mode="$1"; shift
    IP="$TMP/curl-$mode"; rm -rf "$IP"; mkdir -p "$IP"; : > "$CURL_LOG"
    RC=0; OUT="$(env PATH="$TMP/curlbin:$PATH" CURL_API="$mode" "$@" bash "$ROOT/install.sh" "$IP" </dev/null 2>&1)" || RC=$?
    URLS="$(cat "$CURL_LOG")"
}
inst tag
check "the latest release installs (exit 0)" "$RC" "0"
has   "the latest release's tag prints as the Ref" "$OUT" "Ref:    v9.9.9"
check "install.sh asks GitHub for the latest release first" "$(sed -n 1p "$CURL_LOG")" "https://api.github.com/repos/jnun/sprintbias/releases/latest"
has   "install.sh downloads the tag's archive" "$URLS" "/archive/refs/tags/v9.9.9.tar.gz"
check "install.sh never downloads main" "$(grep -c 'refs/heads/main' "$CURL_LOG" || true)" "0"
check "the release lands in the project" "$([ -f "$IP/docs/sprintbias/lib.sh" ] && echo yes)" "yes"
for m in fail notag odd; do
    inst "$m"
    check "a lookup that answers $m installs main (exit 0)" "$RC" "0"
    check "a lookup that answers $m says so in one line" "$(grep -c 'Could not find the latest release of jnun/sprintbias; installing main.' <<<"$OUT")" "1"
    has   "a lookup that answers $m prints main as the Ref" "$OUT" "Ref:    main"
    has   "a lookup that answers $m downloads main" "$URLS" "/archive/refs/heads/main.tar.gz"
done
inst tag SPRINT_REF=main
check "SPRINT_REF set installs (exit 0)" "$RC" "0"
check "SPRINT_REF set makes no release lookup" "$(grep -c 'releases/latest' "$CURL_LOG" || true)" "0"
has   "SPRINT_REF set installs that ref" "$URLS" "/archive/refs/heads/main.tar.gz"

# An unreleased src/: the curl path names a release ref and --unreleased only.
UR="$TMP/unrel"; sb_release_src "$UR"; printf '# unreleased edit\n' >> "$UR/src/docs/sprintbias/lib.sh"
UP="$TMP/unrel-proj"; mkdir -p "$UP"
CMD="curl -fsSL https://raw.githubusercontent.com/jnun/sprintbias/main/install.sh | bash -s --"
rc=0; out="$(SPRINTBIAS_SETUP_CMD="$CMD" bash "$UR/setup.sh" "$UP" </dev/null 2>&1)" || rc=$?
check "a curl install of unreleased src/ refuses (exit 1)" "$rc" "1"
has   "the curl refusal names the latest release as the one-liner as is" "$out" "rerun the one-liner as is for the latest"
has   "the curl refusal names SPRINT_REF=<tag>" "$out" "curl -fsSL https://raw.githubusercontent.com/jnun/sprintbias/main/install.sh | SPRINT_REF=<tag> bash -s -- $UP"
has   "the curl refusal names --unreleased" "$out" "rerun with $CMD --unreleased $UP"
check "the curl refusal names no release.sh" "$(grep -c 'release.sh' <<<"$out" || true)" "0"
rc=0; out="$(bash "$UR/setup.sh" "$UP" </dev/null 2>&1)" || rc=$?
check "a clone install of unreleased src/ refuses (exit 1)" "$rc" "1"
# A user's clone (GETSTARTED: ./setup.sh from a clone) has tags, not a release to make.
has   "the clone refusal names a release tag to check out" "$out" "Install a release: git -C $(printf '%q' "$UR") checkout <tag> (git -C $(printf '%q' "$UR") tag lists them), then rerun;"
has   "the clone refusal keeps naming ./release.sh" "$out" "or release them with ./release.sh; or rerun with ./setup.sh --unreleased $UP"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
