#!/usr/bin/env bash
# Test: the bump needs no git or GitHub; publish is optional; release.sh runs no git.
#
# ./release.sh bumps and installs offline, with gh signed out and the current
# version unpublished, so a maintainer can install the new src/ at once.
# ./release.sh publish (optional) reads main on GitHub through gh (its commit,
# src/VERSION and CHANGELOG.md), and gh creates the tag v<VERSION> on that
# commit and the GitHub Release with that version's CHANGELOG section. A
# commit on a branch never reaches main on GitHub, so it never publishes.
#
# The release gates (suite, install) run on a fixture copy of the repo with a
# stub docs/tests/run-all.sh, never on this checkout: this script runs inside
# run-all.sh, and a real release here would recurse into the suite and rewrite
# src/. Guards: 0.0.169 shipped with four red suite scripts.
#
# A gh stub plays GitHub from a folder ($G: main's commit, its files, its
# tags), so nothing reaches GitHub. No network, no AI.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

PASS=0
FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

echo "=== the docs name both runs; release.sh runs no git ==="
for doc in CONTRIBUTING.md docs/guides/running-tests.md docs/guides/command-matrix.md; do
    check "$doc names ./release.sh publish" "$(grep -c 'release.sh publish' "$doc" | awk '{print ($1 > 0)}')" "1"
    check "$doc has no manual tag step" "$(grep -c '^ *git tag v' "$doc")" "0"
done
for doc in CONTRIBUTING.md docs/guides/running-tests.md; do
    if grep -qi 'suite gate' "$doc" && grep -qi 'install gate' "$doc"; then
        ok "$doc names the suite and install gates"
    else bad "$doc names the suite and install gates"; fi
    check "$doc has no manual install commands" "$(grep -c 'setup.sh /tmp/test-sprint' "$doc")" "0"
done
check "release.sh runs no git that reads or writes history" \
    "$(grep -vE '^[[:space:]]*#' release.sh | grep -cE '(^|[^a-z-])git (tag|commit|push|fetch|add|switch|checkout|ls-remote|merge-base|show|remote|symbolic-ref|diff|ls-files|log|status)')" "0"

# ── The fixture: a copy of the repo, and GitHub played from $G ───────
# shellcheck source=lib-release-src.sh
source "$ROOT/docs/tests/lib-release-src.sh"
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
F="$W/repo"
G="$W/github"
sb_release_src "$F"
# The fixture's installed copy is its own src/, as after a release.
cp release.sh .gitignore "$F/"
cp -p "$F/src/sprint.sh" "$F/src/DOCUMENTATION.md" "$F/src/GETSTARTED.md" "$F/"
mkdir -p "$F/docs/tests"
cp -R "$F/src/docs/sprintbias" "$F/docs/sprintbias"
for t in "$F"/src/docs/*/.TEMPLATE-*; do r="${t#"$F"/src/}"; mkdir -p "$F/${r%/*}"; cp -p "$t" "$F/$r"; done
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
# The suite stamp is a fingerprint of the work tree, so the fixture is one.
git -C "$F" init -q
printf 'suite-ran\n' >> "$F/.git/info/exclude"

# The gh stub. GH_STATE=signed-out fails auth; GH_STATE=offline fails the api.
mkdir -p "$W/bin" "$G/files/src" "$G/tags"
cat > "$W/bin/gh" <<SHIM
#!/usr/bin/env bash
G="$G"
case "\$1 \${2:-}" in
    "auth status") [ "\${GH_STATE:-}" != signed-out ]; exit ;;
esac
if [ "\$1" = api ]; then
    [ "\${GH_STATE:-}" = offline ] && exit 1
    shift; ep=""
    while [ \$# -gt 0 ]; do case "\$1" in -H|--jq) shift 2 ;; *) ep="\$1"; shift ;; esac; done
    case "\$ep" in
        */commits/main)            cat "\$G/main_sha" ;;
        */tarball/*)               [ "\${GH_STATE:-}" = no-tarball ] && exit 1; tar -czf - -C "\$G/tree" . ;;
        */contents/*)              p="\${ep#*/contents/}"; cat "\$G/files/\${p%%\?*}" ;;
        */git/matching-refs/tags/*) [ -e "\$G/tags/\${ep##*/}" ] && echo 1 || echo 0 ;;
        *) exit 1 ;;
    esac
    exit
fi
if [ "\$1 \$2" = "release create" ]; then
    echo "\$*" >> "$W/gh.log"
    tag="\$3"; prev=""; target=""
    for a in "\$@"; do
        [ "\$prev" = --target ] && target="\$a"
        [ "\$prev" = --notes-file ] && cat "\$a" >> "$W/gh.log"
        prev="\$a"
    done
    echo "\$target" > "\$G/tags/\$tag"
    exit 0
fi
exit 1
SHIM
chmod +x "$W/bin/gh"
# gh_push LABEL — the maintainer's commit and push of main, played on $G.
# The tarball is that commit's setup.sh and src/, under one top folder as
# GitHub sends it.
gh_push() {
    cp "$F/src/VERSION" "$G/files/src/VERSION"; cp "$F/CHANGELOG.md" "$G/files/CHANGELOG.md"
    rm -rf "$G/tree"; mkdir -p "$G/tree/repo-$1"
    cp "$F/setup.sh" "$G/tree/repo-$1/"; cp -R "$F/src" "$G/tree/repo-$1/src"
    printf 'sha-%s\n' "$1" > "$G/main_sha"
}
gh_push init
CUR="$(cat "$F/src/VERSION")"
echo sha-init > "$G/tags/v$CUR"     # the current version is published

fixed_fp() { (cd "$F" && sb_release_fingerprint "$F"); }
fresh_stamp() { mkdir -p "$F/docs/tmp"; fixed_fp > "$F/docs/tmp/run-all.pass"; }
# rel [ENV…] [-- ARG…] — run the fixture's release.sh; sets OUT, RC.
rel() {
    local envs=() args=()
    while [ $# -gt 0 ] && [ "$1" != -- ]; do envs+=("$1"); shift; done
    [ $# -gt 0 ] && { shift; args=("$@"); }
    rm -f "$F/suite-ran"; mkdir -p "$W/tmpd"
    RC=0; OUT="$(cd "$F" && env PATH="$W/bin:$PATH" TMPDIR="$W/tmpd" ${envs[@]+"${envs[@]}"} ./release.sh ${args[@]+"${args[@]}"} </dev/null 2>&1)" || RC=$?
}
fsnap() { (cd "$F" && cksum src/VERSION CHANGELOG.md && find src -type f | LC_ALL=C sort | xargs cksum); }
gh_called() { [ -e "$W/gh.log" ] && echo called || echo none; }

IFS='.' read -r MA MI PA <<<"$CUR"
NEXT="$MA.$MI.$((PA + 1))"

echo "=== --dry-run names the next step ==="
before="$(fsnap)"
rel -- --dry-run
check "the dry run names setup.sh, then optional publish" "$(grep -c "install with ./setup.sh <project>; optional: push main, then ./release.sh publish (tags v$NEXT" <<<"$OUT")" "1"
check "the dry run reports the suite gate" "$(grep -c 'Suite gate: ' <<<"$OUT")" "1"
check "the dry run reports the install gate" "$(grep -c 'Install gate: would install' <<<"$OUT")" "1"
rel -- minor --dry-run
check "a minor bump names its own tag" "$(grep -c "tags v$MA.$((MI + 1)).0" <<<"$OUT")" "1"
rel -- --dry-run --no-bump
check "--no-bump publishes nothing" "$(grep -c 'none (--no-bump installs only)' <<<"$OUT")" "1"
check "a dry run changes no file" "$(fsnap)" "$before"

echo "=== a bump needs no GitHub: signed out, offline, unpublished ==="
rm "$G/tags/v$CUR"
for st in signed-out offline; do
    before="$(fsnap)"
    rel GH_STATE=$st -- --dry-run
    check "gh $st: the dry run exits 0" "$RC" "0"
    check "gh $st: the dry run names the next version" "$(grep -c "Version: $CUR -> $NEXT" <<<"$OUT")" "1"
    check "gh $st: the dry run changes no file" "$(fsnap)" "$before"
done
echo sha-init > "$G/tags/v$CUR"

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

echo "=== red suite: stops before the install, names the script ==="
echo "new" > "$F/src/docs/sprintbias/release-gate-new.md"
before="$(fsnap)"
rel STUB_SUITE=fail
check "a red suite exits 1" "$RC" "1"
check "the suite ran" "$([ -e "$F/suite-ran" ] && echo ran || echo none)" "ran"
check "the failing script is named" "$(grep -c '^    - test-broken.sh$' <<<"$OUT")" "1"
check "src/, src/VERSION and CHANGELOG.md are unchanged" "$(fsnap)" "$before"
check "nothing was installed" "$([ -e "$F/docs/sprintbias/release-gate-new.md" ] && echo yes || echo no)" "no"

echo "=== stale stamp: the suite runs, goes green, the bump is ready ==="
echo stale > "$F/docs/tmp/run-all.pass"
rel GH_STATE=offline
check "the release exits 0 with GitHub offline" "$RC" "0"
check "the suite ran" "$([ -e "$F/suite-ran" ] && echo ran || echo none)" "ran"
check "the fresh install passed" "$(grep -c 'Fresh install works' <<<"$OUT")" "1"
V1="$NEXT"
check "the version was bumped" "$(cat "$F/src/VERSION")" "$V1"
check "the new file was installed" "$([ -e "$F/docs/sprintbias/release-gate-new.md" ] && echo yes || echo no)" "yes"
check "the temp install was removed" "$(ls "$W/tmpd" | wc -l | tr -d ' ')" "0"
check "the bump makes no tag or Release" "$(gh_called)" "none"
check "the bump names publish next" "$(grep -c './release.sh publish' <<<"$OUT")" "1"

echo "=== publish: only what main on GitHub holds ==="
rel -- publish
check "an unpushed bump: exits 1" "$RC" "1"
check "an unpushed bump: main on GitHub holds no new release" "$(grep -c "v$CUR is already published" <<<"$OUT")" "1"
check "an unpushed bump: no Release" "$(gh_called)" "none"
rel GH_STATE=signed-out -- publish
check "gh signed out: exits 1" "$RC" "1"
gh_push release
before="$(fsnap)"
rel -- publish --dry-run
check "publish --dry-run names the gh command on main's commit" "$(grep -c "gh release create v$V1 -R jnun/sprintbias --target sha-release" <<<"$OUT")" "1"
check "publish --dry-run makes no Release" "$(gh_called)" "none"
rel -- publish
check "publish exits 0" "$RC" "0"
check "gh makes the Release on main's commit" "$(head -1 "$W/gh.log" 2>/dev/null | cut -d' ' -f1-7)" "release create v$V1 -R jnun/sprintbias --target sha-release"
check "the tag is on main's commit" "$(cat "$G/tags/v$V1" 2>/dev/null)" "sha-release"
check "the Release notes are the CHANGELOG section" "$(grep -c '^- a note$' "$W/gh.log" 2>/dev/null)" "1"
check "publish changes no file" "$(fsnap)" "$before"
rm -f "$W/gh.log"
rel -- publish
check "publishing twice: exits 1" "$RC" "1"
check "publishing twice: names it published" "$(grep -c "v$V1 is already published" <<<"$OUT")" "1"
check "publishing twice: no Release" "$(gh_called)" "none"

echo "=== publish: main moved past the release with src/ edits ==="
# The curl one-liner installs the tag with that commit's setup.sh, which
# refuses a src/ that no longer matches its .release-manifest (#1008).
S0="$(cat "$F/src/VERSION")"; cp "$F/src/sprint.sh" "$W/sprint.keep"
echo '# an edit after the release' >> "$F/src/sprint.sh"
echo 9.9.9 > "$F/src/VERSION"
gh_push after
rel -- publish
check "unreleased src/ on main: exits 1" "$RC" "1"
check "unreleased src/ on main: names the manifest" "$(grep -c 'is not a release: its src/ does not match its src/.release-manifest' <<<"$OUT")" "1"
check "unreleased src/ on main: names the edited file" "$(grep -cx '    sprint.sh' <<<"$OUT")" "1"
check "unreleased src/ on main: names the step" "$(grep -c 'Run ./release.sh, commit and push the release to main, then ./release.sh publish' <<<"$OUT")" "1"
check "unreleased src/ on main: no tag or Release" "$(gh_called)" "none"
check "unreleased src/ on main: no tag v9.9.9" "$([ -e "$G/tags/v9.9.9" ] && echo tagged || echo none)" "none"
rel GH_STATE=no-tarball -- publish
check "the tarball cannot be read: exits 1" "$RC" "1"
check "the tarball cannot be read: says so" "$(grep -c 'Could not download main at' <<<"$OUT")" "1"
check "the tarball cannot be read: no Release" "$(gh_called)" "none"
cp "$W/sprint.keep" "$F/src/sprint.sh"; echo "$S0" > "$F/src/VERSION"
gh_push release

echo "=== fresh stamp: taken as green with one line, the suite does not rerun ==="
fresh_stamp; V0="$(cat "$F/src/VERSION")"
rel -- --no-bump
check "the release exits 0" "$RC" "0"
check "one green line for the stamp" "$(grep -c 'Full suite green on these files' <<<"$OUT")" "1"
check "the suite did not run" "$([ -e "$F/suite-ran" ] && echo ran || echo none)" "none"
check "--no-bump runs the install gate too" "$(grep -c 'Fresh install works' <<<"$OUT")" "1"
check "--no-bump keeps the version" "$(cat "$F/src/VERSION")" "$V0"

echo "=== broken install: stops before the bump, prints the output ==="
# After the first release the edit goes in src/, the copy that ships.
{ head -1 src/sprint.sh; echo '[ "${1:-}" = status ] && { echo "broken status here"; exit 3; }'; tail -n +2 src/sprint.sh; } > "$F/src/sprint.sh"
chmod +x "$F/src/sprint.sh"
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
