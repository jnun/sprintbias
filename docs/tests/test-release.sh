#!/usr/bin/env bash
# Test: ./release.sh installs src/ into this repo the way setup.sh installs a
# project (task 990). Guards: in plan 76 a run proved two tasks with the lib.sh
# and work.sh a third task was editing, because the copy that ran was the copy
# being edited; now src/ is edited and only a release changes what runs.
#
#   1. One named path: only release.sh calls setup.sh's sb_release_install, and
#      a hand-run setup.sh still refuses the source repo.
#   2. No install record: a release writes nothing into src/ but src/VERSION
#      and its manifest. When the installed copy differs from src/ it stops and
#      names each file, both copies as they were (a release once copied the
#      installed copy over fixes made only in src/); when they match it bumps,
#      rolls CHANGELOG.md, installs, and records it.
#   3. The install replaces docs/sprintbias/, sprint.sh, the manual,
#      GETSTARTED.md and the templates from src/ (new, edited, removed files,
#      modes kept) and leaves the repo's work, settings, counters and dev files
#      exactly as they are, with no pointer block.
#   4. --dry-run lists what the install would replace and runs nothing;
#      --no-bump installs with no version change; a re-run reports nothing to
#      install; the install gate runs every time.
#   5. A hand edit in the installed copy stops the release and names each file;
#      the same edit made in src/ too is no conflict.
#   6. A live work run holding docs/tmp/run.lock stops a release in one line; a
#      dead run's lock does not.
#   7. A missing src/ file, or an install that fails midway, ends in one line
#      naming the file with the previous install whole; a --no-bump re-run
#      finishes it.
#   8. Every release runs in a copy under docs/tmp/: this checkout's
#      docs/sprintbias/, sprint.sh and src/ read the same before and after.
#
# A stub docs/tests/run-all.sh stands in for the suite. No AI, no network.

set -uo pipefail
# sb:tests-installed-copy it proves a release run in a copy leaves this checkout's installed copy as it was
for v in $(compgen -e | grep '^SPRINTBIAS_' || true); do unset "$v"; done
unset NO_COLOR

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

PASS=0
FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (missing '$3')"; printf '%s\n' "$2" | tail -15 | sed 's/^/      | /' ;; esac; }

# this checkout's framework, as files and bytes
checkout_snap() { find docs/sprintbias src sprint.sh -type f ! -path '*/__pycache__/*' | LC_ALL=C sort | xargs cksum; }
CHECKOUT_BEFORE="$(checkout_snap)"

mkdir -p "$ROOT/docs/tmp"
W="$(mktemp -d "$ROOT/docs/tmp/test-release.XXXXXX")"
HOLDER=""
trap '[ -z "$HOLDER" ] || kill "$HOLDER" 2>/dev/null; chmod -R u+w "$W" 2>/dev/null; rm -rf "$W"' EXIT
F="$W/repo"

# ── The fixture: this repo's src/, installed, beside its own work ────
mkdir -p "$F/docs/tests"
cp setup.sh release.sh .gitignore "$F/"
cp -R src "$F/src"
find "$F/src" \( -name __pycache__ -o -name '*.pyc' \) -prune -exec rm -rf {} + 2>/dev/null
cp -R "$F/src/docs/sprintbias" "$F/docs/sprintbias"
cp -p "$F/src/sprint.sh" "$F/src/DOCUMENTATION.md" "$F/src/GETSTARTED.md" "$F/"
for t in "$F"/src/docs/*/.TEMPLATE-*; do rel="${t#"$F"/src/}"; mkdir -p "$F/${rel%/*}"; cp -p "$t" "$F/$rel"; done
for d in "$F"/src/docs/*/; do d="${d%/}"; mkdir -p "$F/docs/${d##*/}"; done
cp docs/tests/lib-release-src.sh "$F/docs/tests/"
cat > "$F/docs/tests/run-all.sh" <<'STUB'
#!/usr/bin/env bash
echo ran >> suite-ran
echo "  All selected scripts green."
STUB
printf '# Changelog\n\n## Unreleased\n\n- a note\n' > "$F/CHANGELOG.md"
# The repo's own work, settings and dev files.
mkdir -p "$F/docs/tasks/doing" "$F/docs/plans" "$F/docs/bugs" "$F/docs/ideas" "$F/docs/history" "$F/docs/guides"
printf '# Task 1: work in progress\n' > "$F/docs/tasks/doing/1-wip.md"
printf '# Plan 1\n' > "$F/docs/plans/1-plan.md"
printf '# Bug 1\n' > "$F/docs/bugs/1-bug.md"
printf '# Idea 1\n' > "$F/docs/ideas/1-idea.md"
printf '# Plan 0 history\n' > "$F/docs/history/0.md"
printf '# Maintainer guide\n' > "$F/docs/guides/g.md"
printf 'PROVIDER=claude-code\n' > "$F/docs/sprintbias.conf"
printf 'MODEL=x\n' > "$F/docs/sprintbias.local.conf"
printf '# state\nVERSION=0.0.1\nTASK_ID=990\nBUG_ID=36\nPLAN_ID=78\n' > "$F/docs/sprintbias.state"
for f in CLAUDE.md AGENTS.md README.md CONTRIBUTING.md; do printf '# %s for development\n' "$f" > "$F/$f"; done
git -C "$F" init -q
printf 'suite-ran\n' >> "$F/.git/info/exclude"

own_snap() {
    (cd "$F" && find docs/tasks docs/plans docs/bugs docs/ideas docs/history docs/tests docs/guides \
        docs/sprintbias.conf docs/sprintbias.local.conf CLAUDE.md AGENTS.md README.md CONTRIBUTING.md \
        -type f ! -name '.TEMPLATE-*' | LC_ALL=C sort | xargs cksum)
}
counters() { grep -E '^(TASK|BUG|PLAN)_ID=' "$F/docs/sprintbias.state" | tr '\n' ' '; }
# the whole fixture but its scratch and git folders
fsnap() { (cd "$F" && find . -path ./.git -prune -o -path ./docs/tmp -prune -o -name suite-ran -o -type f -print | LC_ALL=C sort | xargs cksum; find . -path ./.git -prune -o -perm -u+x -type f -print | LC_ALL=C sort); }
# installed copy == src/, byte for byte, nothing extra in the tree
same_as_src() {
    (cd "$F" && diff -r docs/sprintbias src/docs/sprintbias >/dev/null 2>&1 \
        && cmp -s sprint.sh src/sprint.sh && cmp -s DOCUMENTATION.md src/DOCUMENTATION.md \
        && cmp -s GETSTARTED.md src/GETSTARTED.md && cmp -s docs/tasks/.TEMPLATE-task.md src/docs/tasks/.TEMPLATE-task.md) \
        && echo same || echo differs
}
ran() { [ -e "$F/suite-ran" ] && echo ran || echo none; }
# rel [ARG…] — run the fixture's release.sh; sets OUT, RC
rel() {
    rm -f "$F/suite-ran"
    RC=0; OUT="$(cd "$F" && ./release.sh "$@" </dev/null 2>&1)" || RC=$?
}

OWN0="$(own_snap)"; COUNT0="$(counters)"
CUR="$(cat "$F/src/VERSION")"
IFS='.' read -r MA MI PA <<<"$CUR"
NEXT="$MA.$MI.$((PA + 1))"

echo "=== 1. one named path into the source repo ==="
callers="$(grep -lE 'sb_release_install' setup.sh release.sh src/sprint.sh install.sh src/docs/sprintbias/*.sh src/docs/sprintbias/scripts/*.sh 2>/dev/null | tr '\n' ' ')"
check "only setup.sh (defines) and release.sh (calls) name sb_release_install" "$callers" "setup.sh release.sh "
before="$(fsnap)"
rc=0; out="$(cd "$F" && bash ./setup.sh "$F" </dev/null 2>&1)" || rc=$?
check "a hand-run setup.sh into the source repo exits 1" "$rc" "1"
has   "it says nothing was written" "$out" "nothing was written"
check "the hand run changed nothing" "$(fsnap)" "$before"

echo "=== 2. no record: src/ is never overwritten; a matching copy installs ==="
# Regression: the first release of plan 78 found no record and copied the
# installed copy over src/, reverting three fixes that lived only in src/.
check "the fixture starts with no record" "$([ -e "$F/docs/sprintbias.installed" ] && echo yes || echo no)" "no"
printf '# src-only-fix\n' >> "$F/src/docs/sprintbias/lib.sh"
printf '# installed-only-edit\n' >> "$F/docs/sprintbias/scripts/work.sh"
before="$(fsnap)"
rel --dry-run
check "the dry run stops" "$RC" "1"
rel
check "a release with no record and differing copies exits 1" "$RC" "1"
has   "it names the missing record" "$OUT" "docs/sprintbias.installed is missing"
has   "it names the file src/ changed" "$OUT" "    docs/sprintbias/lib.sh"
has   "it names the file the installed copy changed" "$OUT" "    docs/sprintbias/scripts/work.sh"
check "src/ keeps its own fix" "$(grep -c 'src-only-fix' "$F/src/docs/sprintbias/lib.sh")" "1"
check "src/ took nothing from the installed copy" "$(grep -c 'installed-only-edit' "$F/src/docs/sprintbias/scripts/work.sh")" "0"
check "no file changed anywhere" "$(fsnap)" "$before"
check "the suite did not run" "$(ran)" "none"
check "no record was written" "$([ -e "$F/docs/sprintbias.installed" ] && echo yes || echo no)" "no"
check "release.sh has no step that copies into src/" "$(grep -vE '^[[:space:]]*#' "$F/release.sh" | grep -cE '(cp|rsync|mv)[^|;]* src/')" "0"
# Both copies made to match: the release installs and records it.
cp -p "$F/src/docs/sprintbias/lib.sh" "$F/docs/sprintbias/lib.sh"
cp -p "$F/src/docs/sprintbias/scripts/work.sh" "$F/docs/sprintbias/scripts/work.sh"
printf 'retired soon\n' | tee "$F/src/docs/sprintbias/retired.md" > "$F/docs/sprintbias/retired.md"
rel
check "with matching copies the release exits 0" "$RC" "0"
check "the suite ran" "$(ran)" "ran"
check "src/ still has its fix" "$(grep -c 'src-only-fix' "$F/src/docs/sprintbias/lib.sh")" "1"
check "the version was bumped" "$(cat "$F/src/VERSION")" "$NEXT"
check "CHANGELOG.md rolled to the new version" "$(grep -c "^## $NEXT — " "$F/CHANGELOG.md")" "1"
check "the install gate ran" "$(grep -c 'Fresh install works' <<<"$OUT")" "1"
check "the record was written" "$([ -s "$F/docs/sprintbias.installed" ] && echo yes || echo no)" "yes"
check "the installed copy equals src/" "$(same_as_src)" "same"
has   "the byte check passed" "$OUT" "matches src/ byte for byte"

echo "=== 3. with a record: src/ is the source; the repo's own files stay ==="
check "the repo's work, settings and dev files are byte-for-byte unchanged" "$(own_snap)" "$OWN0"
check "the state counters are unchanged" "$(counters)" "$COUNT0"
check "the state VERSION is the installed version" "$(sed -n 's/^VERSION=//p' "$F/docs/sprintbias.state")" "$NEXT"
check "no pointer block in the dev CLAUDE.md or AGENTS.md" "$(cat "$F/CLAUDE.md" "$F/AGENTS.md" | grep -c 'SprintBias')" "0"
printf '# src-mark\n' >> "$F/src/docs/sprintbias/lib.sh"
printf '#!/usr/bin/env bash\necho new\n' > "$F/src/docs/sprintbias/scripts/new-tool.sh"; chmod 755 "$F/src/docs/sprintbias/scripts/new-tool.sh"
rm "$F/src/docs/sprintbias/retired.md"
printf '# launcher edit\n' >> "$F/src/sprint.sh"
before="$(fsnap)"
rel --dry-run --no-bump
check "the dry run exits 0" "$RC" "0"
has   "the dry run lists an edited file" "$OUT" "~ docs/sprintbias/lib.sh (edited)"
has   "the dry run lists a new file" "$OUT" "+ docs/sprintbias/scripts/new-tool.sh (new)"
has   "the dry run lists a removed file" "$OUT" "- docs/sprintbias/retired.md (removed"
has   "the dry run lists a root file" "$OUT" "~ sprint.sh (edited)"
check "the dry run ran no suite" "$(ran)" "none"
check "the dry run changed nothing" "$(fsnap)" "$before"
rel --no-bump
check "--no-bump exits 0" "$RC" "0"
check "--no-bump keeps the version" "$(cat "$F/src/VERSION")" "$NEXT"
check "--no-bump runs the install gate" "$(grep -c 'Fresh install works' <<<"$OUT")" "1"
check "the installed copy equals src/" "$(same_as_src)" "same"
check "a removed file is gone" "$([ -e "$F/docs/sprintbias/retired.md" ] && echo here || echo gone)" "gone"
check "a new script keeps its mode" "$([ -x "$F/docs/sprintbias/scripts/new-tool.sh" ] && echo x || echo -)" "x"
check "a sourced profile keeps its mode" "$(ls -l "$F/docs/sprintbias/cli/claude.sh" | cut -c1-10)" "$(ls -l "$F/src/docs/sprintbias/cli/claude.sh" | cut -c1-10)"
check "the repo's own files are still unchanged" "$(own_snap)" "$OWN0"
check "no install stage is left" "$([ -e "$F/docs/tmp/release-install" ] && echo left || echo none)" "none"
rel --no-bump
check "a re-run exits 0" "$RC" "0"
has   "a re-run reports nothing to install" "$OUT" "Nothing to install"

# Breaker case: a template src/ retires (gone from src/ and the manifest) was
# flagged as a hand edit, and alone it was never removed.
rm "$F/src/docs/crew/.TEMPLATE-crew.md"; sed -i.bak '/TEMPLATE-crew/d' "$F/release.sh"; rm -f "$F/release.sh.bak"
rel --no-bump
check "a release after src/ retires a template exits 0" "$RC" "0"
has   "it removes the retired template" "$OUT" "removed docs/crew/.TEMPLATE-crew.md"
check "the retired template is gone" "$([ -e "$F/docs/crew/.TEMPLATE-crew.md" ] && echo here || echo gone)" "gone"

echo "=== 5. a hand edit in the installed copy stops the release ==="
printf 'hand edit\n' >> "$F/docs/sprintbias/lib.sh"
printf 'hand edit\n' >> "$F/GETSTARTED.md"
printf 'stray\n' > "$F/docs/sprintbias/stray.md"
before="$(fsnap)"
rel
check "the release exits 1" "$RC" "1"
has   "it names the installed lib.sh" "$OUT" "    docs/sprintbias/lib.sh"
has   "it names GETSTARTED.md" "$OUT" "    GETSTARTED.md"
has   "it names a new file in the installed tree" "$OUT" "    docs/sprintbias/stray.md"
check "the suite did not run" "$(ran)" "none"
check "nothing changed" "$(fsnap)" "$before"
cp "$F/src/docs/sprintbias/lib.sh" "$F/docs/sprintbias/lib.sh"; cp "$F/src/GETSTARTED.md" "$F/GETSTARTED.md"; rm "$F/docs/sprintbias/stray.md"
# The same edit in both copies loses nothing: no stop.
printf 'both copies\n' | tee -a "$F/DOCUMENTATION.md" >> "$F/src/DOCUMENTATION.md"

echo "=== 6. a live run holds the release; a dead run's lock does not ==="
printf 'while :; do sleep 1; done\n' > "$W/work.sh"
bash "$W/work.sh" </dev/null >/dev/null 2>&1 &
HOLDER=$!
mkdir -p "$F/docs/tmp"; printf '%s work 12:00:00 plan:78\n' "$HOLDER" > "$F/docs/tmp/run.lock"
before="$(fsnap)"
rel
check "a release under a live run exits 1" "$RC" "1"
check "one line names the live run" "$(grep -c "A work plan:78 run (pid $HOLDER, started 12:00:00) is live" <<<"$OUT")" "1"
check "it is the only line" "$(printf '%s\n' "$OUT" | grep -c .)" "1"
check "the suite did not run" "$(ran)" "none"
check "nothing changed" "$(fsnap)" "$before"
rel --dry-run
check "a dry run under a live run exits 0" "$RC" "0"
has   "the dry run says a real release would stop" "$OUT" "A real release would stop now"
kill "$HOLDER" 2>/dev/null; wait "$HOLDER" 2>/dev/null; HOLDER=""
# Breaker case: a work run that starts while the suite gate runs got its
# framework replaced; the release checks the lock again before the bump.
cp "$F/docs/tests/run-all.sh" "$W/run-all.sh"
cat > "$F/docs/tests/run-all.sh" <<STUB
#!/usr/bin/env bash
echo ran >> suite-ran
bash "$W/work.sh" </dev/null >/dev/null 2>&1 &
echo "\$! work 12:00:00" > docs/tmp/run.lock
STUB
printf '# race edit\n' >> "$F/src/docs/sprintbias/lib.sh"
MAN0="$(cksum < "$F/src/.release-manifest")"
INST0="$(cksum < "$F/docs/sprintbias/lib.sh")"; V0="$(cat "$F/src/VERSION")"
rel
kill "$(cut -d' ' -f1 "$F/docs/tmp/run.lock")" 2>/dev/null
cp "$W/run-all.sh" "$F/docs/tests/run-all.sh"
check "a run started during the suite gate stops the release" "$RC" "1"
has   "it names the run that started during the gates" "$OUT" "started during the gates"
check "the version was not bumped" "$(cat "$F/src/VERSION")" "$V0"
check "the installed copy was not replaced" "$(cksum < "$F/docs/sprintbias/lib.sh")" "$INST0"
check "the stopped release put the previous manifest back" "$(cksum < "$F/src/.release-manifest")" "$MAN0"

echo "=== 7. a missing src/ file, then an install that fails midway ==="
mv "$F/src/GETSTARTED.md" "$W/GETSTARTED.md"
before="$(fsnap)"
rel --no-bump
check "a missing src/ file exits 1" "$RC" "1"
has   "one line names it" "$OUT" "src/GETSTARTED.md is missing; nothing was installed"
check "nothing changed" "$(fsnap)" "$before"
mv "$W/GETSTARTED.md" "$F/src/GETSTARTED.md"
printf '# template edit\n' >> "$F/src/docs/tasks/.TEMPLATE-task.md"
printf '# second src edit\n' >> "$F/src/docs/sprintbias/lib.sh"
if [ "$(id -u)" = 0 ]; then
    echo "  SKIP: running as root, a read-only folder does not stop a write"
else
    INST0="$(cd "$F" && cksum docs/sprintbias/lib.sh sprint.sh DOCUMENTATION.md docs/tasks/.TEMPLATE-task.md)"
    chmod a-w "$F/docs/tasks"
    rel --no-bump
    chmod u+w "$F/docs/tasks"
    check "an install that cannot write a file exits 1" "$RC" "1"
    check "one ✗ line names the file" "$(grep -c '✗ Could not install docs/tasks/.TEMPLATE-task.md' <<<"$OUT")" "1"
    check "the previous install is whole" "$(cd "$F" && cksum docs/sprintbias/lib.sh sprint.sh DOCUMENTATION.md docs/tasks/.TEMPLATE-task.md)" "$INST0"
    check "no install stage is left" "$([ -e "$F/docs/tmp/release-install" ] && echo left || echo none)" "none"
fi
# The dead run's lock is still in docs/tmp/run.lock.
rel --no-bump
check "the --no-bump re-run exits 0 past a dead run's lock" "$RC" "0"
check "the re-run installed the new copy" "$(same_as_src)" "same"
check "the version is unchanged" "$(cat "$F/src/VERSION")" "$NEXT"
check "the repo's own files are still unchanged" "$(own_snap)" "$OWN0"

echo "=== 9. setup.sh into another project installs only released code (task 993) ==="
# Guards: under plan 78 src/ holds work in progress between releases, so a
# plain ./setup.sh <project> would install half-built code into a client
# project. Each release writes src/.release-manifest; setup.sh installs only a
# src/ that matches it, or with --unreleased.
P_ROOT="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/sb-test-release-proj.XXXXXX")" && pwd)"
trap '[ -z "$HOLDER" ] || kill "$HOLDER" 2>/dev/null; chmod -R u+w "$W" 2>/dev/null; rm -rf "$W" "$P_ROOT"' EXIT
mkdir -p "$P_ROOT/home"
# inst ARG… — run the fixture's setup.sh into a project; sets OUT, RC
inst() {
    RC=0; OUT="$(cd "$P_ROOT" && env -u SPRINT_TARGET -u SPRINTBIAS_SETUP_CMD HOME="$P_ROOT/home" \
        CLAUDE_CONFIG_DIR="$P_ROOT/home/.claude" GROK_HOME="$P_ROOT/home/.grok" \
        bash "$F/setup.sh" "$@" </dev/null 2>&1)" || RC=$?
}
psnap() { (cd "$1" && find . -type f | LC_ALL=C sort | xargs cksum; find . | LC_ALL=C sort); }
REFUSAL="✗ src/ has changes since its last release; nothing was written. Install a release: git -C $(printf '%q' "$F") checkout <tag> (git -C $(printf '%q' "$F") tag lists them), then rerun; or release them with ./release.sh; or rerun with ./setup.sh --unreleased"
# refused LABEL — setup.sh into a project with work of its own refuses and writes nothing
refused() {
    local p="$P_ROOT/$1"; rm -rf "$p"; mkdir -p "$p/app"; printf 'own\n' > "$p/app/main.txt"
    local before; before="$(psnap "$p")"
    inst "$p"
    check "$1: setup.sh exits 1" "$RC" "1"
    check "$1: one line names ./release.sh and --unreleased" "$(grep -cF "$REFUSAL $p to install them anyway." <<<"$OUT")" "1"
    check "$1: the project is byte-identical" "$(psnap "$p")" "$before"
}
check "the release wrote src/.release-manifest" "$(head -1 "$F/src/.release-manifest" 2>/dev/null)" "# SprintBias release manifest: cksum size path of each src/ file"
check "it lists src/VERSION" "$(grep -c ' VERSION$' "$F/src/.release-manifest")" "1"
check "it leaves itself out" "$(grep -c 'release-manifest' "$F/src/.release-manifest")" "0"
check "setup.sh skips the manifest at install" "$(grep -c '\.release-manifest|' "$F/setup.sh")" "1"
check "the release keeps the manifest git-trackable" "$(grep -c '^    src/.release-manifest$' "$F/release.sh")" "1"
mkdir -p "$P_ROOT/clean"
inst "$P_ROOT/clean"
check "a clean src/ installs: exit 0" "$RC" "0"
check "with no refusal line" "$(grep -c 'changes since its last release' <<<"$OUT")" "0"
check "the project holds the framework" "$([ -f "$P_ROOT/clean/docs/sprintbias/lib.sh" ] && echo yes || echo no)" "yes"
check "the project holds no copy of the manifest" "$(find "$P_ROOT/clean" -name '.release-manifest*' | wc -l | tr -d ' ')" "0"
inst "$P_ROOT/clean"
check "a re-run updates the project: exit 0" "$RC" "0"
cp "$F/src/.release-manifest" "$W/manifest.ok"
printf '# unreleased edit\n' >> "$F/src/docs/sprintbias/lib.sh"
refused "changed"
inst --unreleased "$P_ROOT/changed"
check "--unreleased before the path installs" "$RC" "0"
check "the unreleased edit is in the project" "$(grep -c 'unreleased edit' "$P_ROOT/changed/docs/sprintbias/lib.sh")" "1"
mkdir -p "$P_ROOT/after"; inst "$P_ROOT/after" --unreleased
check "--unreleased after the path installs" "$RC" "0"
check "an --unreleased install holds no manifest either" "$(find "$P_ROOT/changed" "$P_ROOT/after" -name '.release-manifest*' | wc -l | tr -d ' ')" "0"
sed -i.bak '$d' "$F/src/docs/sprintbias/lib.sh"; rm -f "$F/src/docs/sprintbias/lib.sh.bak"
inst "$P_ROOT/clean"
check "the edit undone, src/ reads released again" "$RC" "0"
printf 'new\n' > "$F/src/docs/sprintbias/added.md"
refused "added"
rm "$F/src/docs/sprintbias/added.md"
mv "$F/src/GETSTARTED.md" "$W/GETSTARTED.md"
refused "removed"
mv "$W/GETSTARTED.md" "$F/src/GETSTARTED.md"
rm "$F/src/.release-manifest"
refused "no-manifest"
printf 'not a manifest\n' > "$F/src/.release-manifest"
refused "corrupt"
{ head -1 "$W/manifest.ok"; printf 'garbage line\n'; tail -n +2 "$W/manifest.ok"; } > "$F/src/.release-manifest"
refused "a-bad-line"
cp "$W/manifest.ok" "$F/src/.release-manifest"
# A release writes the manifest before its install gate: the gate installs
# with no flag, so a release of a changed src/ passes only with a fresh one.
printf '# released edit\n' >> "$F/src/docs/sprintbias/lib.sh"
rel --no-bump
check "a release of changed src/ passes its install gate" "$(grep -c 'Fresh install works' <<<"$OUT")" "1"
mkdir -p "$P_ROOT/released"; inst "$P_ROOT/released"
check "after the release, setup.sh installs it with no flag" "$RC" "0"
check "the released edit is in the project" "$(grep -c 'released edit' "$P_ROOT/released/docs/sprintbias/lib.sh")" "1"
rel
check "a bumped release exits 0" "$RC" "0"
mkdir -p "$P_ROOT/bumped"; inst "$P_ROOT/bumped"
check "after a bump, the manifest covers the new src/VERSION" "$RC" "0"
check "the project has the new version" "$(sed -n 's/^VERSION=//p' "$P_ROOT/bumped/docs/sprintbias.state")" "$(cat "$F/src/VERSION")"
# Breaker case: a project path with a space printed unquoted in the refusal, so
# the pasted command installed into the wrong folder; it is shell-quoted now.
printf '# wip\n' >> "$F/src/docs/sprintbias/lib.sh"
mkdir -p "$P_ROOT/my app"; inst "$P_ROOT/my app"
pasted="$(printf '%s\n' "$OUT" | sed -n 's/.*rerun with \(.*\) to install them anyway\.$/\1/p')"
check "a path with a space prints shell-quoted" "$pasted" "./setup.sh --unreleased $(printf '%q' "$P_ROOT/my app")"
RC=0; (cd "$F" && eval "env -u SPRINTBIAS_SETUP_CMD HOME=\"$P_ROOT/home\" CLAUDE_CONFIG_DIR=\"$P_ROOT/home/.claude\" GROK_HOME=\"$P_ROOT/home/.grok\" bash $pasted" </dev/null >/dev/null 2>&1) || RC=$?
check "the printed command, pasted, installs into that project" "$RC:$([ -f "$P_ROOT/my app/docs/sprintbias/lib.sh" ] && echo yes || echo no)" "0:yes"
# Breaker case: Ctrl-C or a kill during the install gate left the new manifest
# in place, so unreleased src/ read as released; the stop puts the old one back.
MAN1="$(cksum < "$F/src/.release-manifest")"
cp -p "$F/src/sprint.sh" "$W/sprint.sh.keep"
{ head -1 "$W/sprint.sh.keep"; printf '[ "${1:-}" = status ] && { : > "%s/gate-status"; sleep 2; }\n' "$W"; tail -n +2 "$W/sprint.sh.keep"; } > "$F/src/sprint.sh"
rm -f "$W/gate-status"
(cd "$F" && exec ./release.sh --no-bump </dev/null >"$W/rel-term.out" 2>&1) &
RPID=$!
for _ in $(seq 100); do [ -e "$W/gate-status" ] && break; sleep 0.1; done
kill -TERM "$RPID" 2>/dev/null; wait "$RPID" 2>/dev/null
cp -p "$W/sprint.sh.keep" "$F/src/sprint.sh"
check "a release killed during its install gate put the previous manifest back" "$(cksum < "$F/src/.release-manifest")" "$MAN1"

echo "=== 8. this checkout was never the one released ==="
check "this checkout's docs/sprintbias/, sprint.sh and src/ are unchanged" "$(checkout_snap)" "$CHECKOUT_BEFORE"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
