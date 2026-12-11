#!/usr/bin/env bash
# Test: release.sh prints the maintainer's tag and push.
#
# The closing lines name the commit, then `git tag v<VERSION>` and
# `git push origin main v<VERSION>`, so installs can pin the release tag.
# `./release.sh --dry-run` prints the same lines with the previewed version
# from the one closing_lines function the real run calls, and changes no file.
# Guards: a release with no pushed tag left every install calling @main.
#
# The release gates (suite, install) run on a fixture copy of the repo with a
# stub docs/tests/run-all.sh, never on this checkout: this script runs inside
# run-all.sh, and a real release here would recurse into the suite and rewrite
# src/. Guards: 0.0.169 shipped with four red suite scripts.
#
# On this checkout it runs ./release.sh --dry-run only. No network, no AI.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

PASS=0
FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

# the lines after "Review and commit:", in order
closing() { sed -n '/Review and commit:/,$p' <<<"$1" | sed -n 's/^    //p'; }
snapshot() { cksum src/VERSION CHANGELOG.md; find src -type f | LC_ALL=C sort | xargs cksum; }

CUR="$(cat src/VERSION)"
IFS='.' read -r MA MI PA <<<"$CUR"
before="$(snapshot)"

echo "=== --dry-run prints the tag and push for the previewed version ==="
out="$(./release.sh --dry-run 2>&1)"
NEXT="$MA.$MI.$((PA + 1))"
check "the closing lines name commit, tag and push in order" "$(closing "$out")" \
"git add -A && git status
git commit -m \"release: v$NEXT\"
git tag v$NEXT
git push origin main v$NEXT"

echo "=== a minor bump previews its own version ==="
out="$(./release.sh minor --dry-run 2>&1)"
NEXT="$MA.$((MI + 1)).0"
check "the tag line names v$NEXT" "$(closing "$out" | grep '^git tag')" "git tag v$NEXT"
check "the push line names v$NEXT" "$(closing "$out" | grep '^git push')" "git push origin main v$NEXT"

echo "=== --no-bump tags the current version ==="
out="$(./release.sh --dry-run --no-bump 2>&1)"
check "the tag line names v$CUR" "$(closing "$out" | grep '^git tag')" "git tag v$CUR"

echo "=== the real run prints the same lines ==="
check "the real run calls closing_lines with src/VERSION" \
    "$(grep -c '^closing_lines "$(cat src/VERSION)"$' release.sh)" "1"

echo "=== a dry run changes no file ==="
check "src/, src/VERSION and CHANGELOG.md are unchanged" "$(snapshot)" "$before"

echo "=== a dry run reports both gates ==="
out="$(./release.sh --dry-run 2>&1)"
check "the dry run names the suite gate" "$(grep -c 'Suite gate: ' <<<"$out")" "1"
check "the dry run names the install gate" "$(grep -c 'Install gate: would install' <<<"$out")" "1"

echo "=== the docs say release.sh runs both gates ==="
for doc in CONTRIBUTING.md docs/guides/running-tests.md; do
    if grep -q 'release.sh' "$doc" && grep -qi 'suite gate' "$doc" && grep -qi 'install gate' "$doc"; then
        ok "$doc names the suite and install gates"
    else bad "$doc names the suite and install gates"; fi
    check "$doc has no manual install commands" "$(grep -c 'setup.sh /tmp/test-sprint' "$doc")" "0"
done

# ── The real-run gates, on a fixture copy ──────────────────────────────
# shellcheck source=lib-release-src.sh
source "$ROOT/docs/tests/lib-release-src.sh"
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
F="$W/repo"
sb_release_src "$F"
cp release.sh .gitignore sprint.sh DOCUMENTATION.md GETSTARTED.md "$F/"
mkdir -p "$F/docs/tests"
cp -R docs/sprintbias "$F/docs/sprintbias"; rm -rf "$F/docs/sprintbias/tmp"
for t in docs/*/.TEMPLATE-*; do mkdir -p "$F/${t%/*}"; cp "$t" "$F/$t"; done
for d in src/docs/*/; do d="${d%/}"; mkdir -p "$F/docs/${d##*/}"; done
cp docs/tests/lib-release-src.sh "$F/docs/tests/"
printf '# Changelog\n\n## Unreleased\n\n- a note\n' > "$F/CHANGELOG.md"
# The stub suite: green writes the stamp as run-all.sh does, red removes it.
cat > "$F/docs/tests/run-all.sh" <<'STUB'
#!/usr/bin/env bash
source "$(dirname "$0")/lib-release-src.sh"
echo ran >> suite-ran
if [ "${STUB_SUITE:-pass}" = pass ]; then
  mkdir -p docs/tmp && sb_release_fingerprint "$PWD" > docs/tmp/run-all.pass
  echo "  All selected scripts green."; exit 0
fi
rm -f docs/tmp/run-all.pass
echo "▸ Suite: 1 passed, 1 failed (of 2 scripts)"
echo "  Failed:"
echo "    - test-broken.sh"
echo "        FAIL: broken"
echo "  See docs/tests"
exit 1
STUB
git -C "$F" init -q
fixed_fp() { (cd "$F" && sb_release_fingerprint "$F"); }
fresh_stamp() { mkdir -p "$F/docs/tmp"; fixed_fp > "$F/docs/tmp/run-all.pass"; }
# rel [ENV…] [-- ARG…] — run the fixture's release.sh; sets OUT, RC.
rel() {
    local envs=() args=()
    while [ $# -gt 0 ] && [ "$1" != -- ]; do envs+=("$1"); shift; done
    [ $# -gt 0 ] && { shift; args=("$@"); }
    rm -f "$F/suite-ran"; mkdir -p "$W/tmpd"
    RC=0; OUT="$(cd "$F" && env TMPDIR="$W/tmpd" ${envs[@]+"${envs[@]}"} ./release.sh ${args[@]+"${args[@]}"} </dev/null 2>&1)" || RC=$?
}
fsnap() { (cd "$F" && cksum src/VERSION CHANGELOG.md && find src -type f | LC_ALL=C sort | xargs cksum); }

echo "=== fixture dry run: stamp green, then would run; runs neither gate ==="
fresh_stamp; before="$(fsnap)"
rel -- --dry-run
check "a fresh stamp reads as green" "$(grep -c 'Suite gate: green' <<<"$OUT")" "1"
echo stale > "$F/docs/tmp/run-all.pass"
rel -- --dry-run
check "a stale stamp reads as would run" "$(grep -c 'Suite gate: would run bash docs/tests/run-all.sh' <<<"$OUT")" "1"
check "the dry run ran no suite" "$([ -e "$F/suite-ran" ] && echo ran || echo none)" "none"
check "the dry run left no temp install" "$(ls "$W/tmpd" | wc -l | tr -d ' ')" "0"
check "the dry run changes no file" "$(fsnap)" "$before"

echo "=== red suite: stops before the mirror, names the script ==="
echo "new" > "$F/docs/sprintbias/release-gate-new.md"
before="$(fsnap)"
rel STUB_SUITE=fail
check "a red suite exits 1" "$RC" "1"
check "the suite ran" "$([ -e "$F/suite-ran" ] && echo ran || echo none)" "ran"
check "the failing script is named" "$(grep -c '^    - test-broken.sh$' <<<"$OUT")" "1"
check "src/, src/VERSION and CHANGELOG.md are unchanged" "$(fsnap)" "$before"
check "nothing was mirrored" "$([ -e "$F/src/docs/sprintbias/release-gate-new.md" ] && echo yes || echo no)" "no"

echo "=== stale stamp: the suite runs, goes green, the release ships ==="
V0="$(cat "$F/src/VERSION")"
echo stale > "$F/docs/tmp/run-all.pass"
rel
check "the release exits 0" "$RC" "0"
check "the suite ran" "$([ -e "$F/suite-ran" ] && echo ran || echo none)" "ran"
check "the fresh install passed" "$(grep -c 'Fresh install works' <<<"$OUT")" "1"
check "the version was bumped" "$(cat "$F/src/VERSION")" "$(echo "$V0" | awk -F. '{print $1"."$2"."$3+1}')"
check "the new file was mirrored" "$([ -e "$F/src/docs/sprintbias/release-gate-new.md" ] && echo yes || echo no)" "yes"
check "the temp install was removed" "$(ls "$W/tmpd" | wc -l | tr -d ' ')" "0"

echo "=== fresh stamp: taken as green with one line, the suite does not rerun ==="
fresh_stamp; V0="$(cat "$F/src/VERSION")"
rel -- --no-bump
check "the release exits 0" "$RC" "0"
check "one green line for the stamp" "$(grep -c 'Full suite green on these files' <<<"$OUT")" "1"
check "the suite did not run" "$([ -e "$F/suite-ran" ] && echo ran || echo none)" "none"
check "--no-bump runs the install gate too" "$(grep -c 'Fresh install works' <<<"$OUT")" "1"
check "--no-bump keeps the version" "$(cat "$F/src/VERSION")" "$V0"

echo "=== broken install: stops before the bump, prints the output ==="
{ head -1 sprint.sh; echo '[ "${1:-}" = status ] && { echo "broken status here"; exit 3; }'; tail -n +2 sprint.sh; } > "$F/sprint.sh"
chmod +x "$F/sprint.sh"
fresh_stamp; V0="$(cat "$F/src/VERSION")"; C0="$(cksum < "$F/CHANGELOG.md")"
rel
check "a broken install exits 1" "$RC" "1"
check "the install output is printed" "$(grep -c 'broken status here' <<<"$OUT")" "1"
check "the failing step is named" "$(grep -c 'sprint.sh status failed in the fresh install' <<<"$OUT")" "1"
check "src/VERSION is unchanged" "$(cat "$F/src/VERSION")" "$V0"
check "CHANGELOG.md is unchanged" "$(cksum < "$F/CHANGELOG.md")" "$C0"
check "the temp install was removed" "$(ls "$W/tmpd" | wc -l | tr -d ' ')" "0"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
