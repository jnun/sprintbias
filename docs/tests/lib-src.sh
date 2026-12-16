#!/usr/bin/env bash
# lib-src.sh — the one framework path the suite tests: SB_SRC, this repo's
# src/, the code being built. It holds src/sprint.sh, src/docs/sprintbias/,
# src/DOCUMENTATION.md, src/GETSTARTED.md and the src/docs/*/.TEMPLATE-*
# files. docs/sprintbias/ and the root sprint.sh are the installed copy that
# runs this repo; only ./release.sh changes them, so a test reads them only
# when it tests the installed copy itself (`# sb:tests-installed-copy <why>`).
# Every test sources this before it names a framework path;
# test-tests-use-src.sh guards the rule. Dev-only (does not ship).

SB_SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/src"
export SB_SRC
# Tests run src/'s Python helpers; bytecode written beside them would ship.
export PYTHONDONTWRITEBYTECODE=1
for _sb_need in docs/sprintbias/ sprint.sh; do
    if [ ! -e "$SB_SRC/$_sb_need" ]; then
        echo "lib-src.sh: missing src/$_sb_need; the suite tests src/ and has no fallback to the installed copy" >&2
        exit 1
    fi
done
unset _sb_need
