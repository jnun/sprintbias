#!/usr/bin/env bash
# test-commands.sh — Command-surface completeness check (maintainer test).
#
# The command catalog is exposed through four surfaces that must agree:
#   1. the registry   docs/sprintbias/help/_registry   (the source of truth)
#   2. the dispatch   sprint.sh  (the case arms that route to cmd_* functions)
#   3. the help pages docs/sprintbias/help/<cmd>.md
#   4. the manual     DOCUMENTATION.md
# This asserts every user-facing command is present in all four, so a new
# command can never be silently missing from a surface. run-all.sh runs it;
# alone: bash docs/tests/test-commands.sh

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
source "$SB_SRC/docs/sprintbias/lib.sh"

REGISTRY="$SB_SRC/docs/sprintbias/help/_registry"
DISPATCH="$SB_SRC/sprint.sh"
HELP_DIR="$SB_SRC/docs/sprintbias/help"
MANUAL="$SB_SRC/DOCUMENTATION.md"

# Commands that intentionally live in dispatch but are NOT catalogued —
# only the help command itself. Keep this list tiny; every entry is a
# command deliberately hidden from the registry.
HIDDEN=" help "

for f in "$REGISTRY" "$DISPATCH" "$MANUAL"; do
    [ -f "$f" ] || { echo -e "${RED}✗ Missing: $f${NC}"; exit 1; }
done

echo -e "${CYAN}=== Command-surface completeness (registry ↔ dispatch ↔ help ↔ manual) ===${NC}"
echo ""

# ── Gather the sets ──────────────────────────────────────────────────
# Registry: field 1 of each non-comment row, deduped (a command may have a sub-form row).
# tr -d ' \t' (not [:space:]) so the newlines BETWEEN commands survive.
REG_CMDS=$(grep -vE '^[[:space:]]*#' "$REGISTRY" | grep -E '\|' \
    | cut -d'|' -f1 | tr -d ' \t' | grep -E '.' | sort -u)

# Dispatch: case arms that route to a cmd_* function (help/*/"" have no
# cmd_ call and are skipped; HIDDEN filters intentional non-registry entries).
DISPATCH_CMDS=$(awk '/^[[:space:]]*[a-z][a-z-]*\)[[:space:]]/ && /cmd_/ {
        sub(/\).*/, "", $1); gsub(/[[:space:]]/, "", $1); print $1
    }' "$DISPATCH" | sort -u)

is_hidden()   { case "$HIDDEN" in *" $1 "*) return 0 ;; *) return 1 ;; esac; }
in_dispatch() { grep -qxF "$1" <<<"$DISPATCH_CMDS"; }
in_registry() { grep -qxF "$1" <<<"$REG_CMDS"; }

fail=0

# ── Check 1: every registered command actually dispatches ────────────
_missing=""
for c in $REG_CMDS; do in_dispatch "$c" || _missing="$_missing $c"; done
if [ -n "$_missing" ]; then
    fail=1
    echo -e "${RED}✗ In the registry but NOT dispatched by sprint.sh:${NC}"
    for c in $_missing; do echo "    $c   — add a case arm, or remove the registry row"; done
    echo ""
fi

# ── Check 2: every dispatched command is registered (the drift that hides
#            a new command from the index/manual/help) ─────────────────
_missing=""
for c in $DISPATCH_CMDS; do
    is_hidden "$c" && continue
    in_registry "$c" || _missing="$_missing $c"
done
if [ -n "$_missing" ]; then
    fail=1
    echo -e "${RED}✗ Dispatched by sprint.sh but NOT in the registry (so it is invisible in ./sprint.sh help):${NC}"
    for c in $_missing; do echo "    $c   — add a row to $REGISTRY"; done
    echo ""
fi

# ── Check 3: every registered command has a help page ────────────────
_missing=""
for c in $REG_CMDS; do [ -f "$HELP_DIR/$c.md" ] || _missing="$_missing $c"; done
if [ -n "$_missing" ]; then
    fail=1
    echo -e "${RED}✗ Registered but missing a help page (./sprint.sh help <cmd> would 404):${NC}"
    for c in $_missing; do echo "    $c   — create docs/sprintbias/help/$c.md"; done
    echo ""
fi

# ── Check 4: every registered command is in the manual ───────────────
_missing=""
for c in $REG_CMDS; do
    grep -qE "sprint\.sh ${c}([[:space:]]|\$)" "$MANUAL" || _missing="$_missing $c"
done
if [ -n "$_missing" ]; then
    fail=1
    echo -e "${RED}✗ Registered but absent from DOCUMENTATION.md §Commands:${NC}"
    for c in $_missing; do echo "    $c   — add a line to the Commands block in $MANUAL"; done
    echo ""
fi

# ── Check 5: every registry group is one of the six families ─────────
#            (guards the "no parallel taxonomy" rule — the matrix demands
#            create · chat · plan · work · look · keep and nothing else).
ALLOWED_GROUPS=" create chat plan work look keep "
_badgroups=""
while IFS='|' read -r _c _g _rest; do
    _c="${_c//[[:space:]]/}"
    case "$_c" in ''|'#'*) continue ;; esac
    _g="${_g//[[:space:]]/}"
    case "$ALLOWED_GROUPS" in
        *" $_g "*) ;;
        *) _badgroups="$_badgroups ${_c}:${_g}" ;;
    esac
done < "$REGISTRY"
if [ -n "$_badgroups" ]; then
    fail=1
    echo -e "${RED}✗ Registry rows with a group outside create|chat|plan|work|look|keep:${NC}"
    for bg in $_badgroups; do echo "    $bg   — use one of the six family groups"; done
    echo ""
fi

# ── Check 6: registry row shape — no field may contain a literal '|' ──
#            The registry is pipe-delimited and sprint.sh splits it with
#            IFS='|'. One stray pipe inside a field silently shifts every
#            later field and the summary vanishes from the generated index,
#            so a row holds exactly 4 fields.
_badrows=""
while IFS='|' read -r _c _g _u _s _extra; do
    _c="${_c//[[:space:]]/}"
    case "$_c" in ''|'#'*) continue ;; esac
    [ -n "${_extra:-}" ] && _badrows="$_badrows ${_c}"
done < "$REGISTRY"
if [ -n "$_badrows" ]; then
    fail=1
    echo -e "${RED}✗ Malformed registry row(s) — a field contains a literal '|':${NC}"
    for br in $_badrows; do
        echo "    $br   — more than 4 fields; remove the stray pipe"
    done
    echo ""
fi

# ── Check 7: every flag in a registry row's usage is on its help page and
#            in the command matrix; flags people file work with are also in
#            the manual (MANUAL_FLAGS), so the filing rule reads the same
#            everywhere.
MATRIX="$PROJECT_ROOT/docs/guides/command-matrix.md"
MANUAL_FLAGS=" newtask:--fixes "
_badflags=""
while IFS='|' read -r _c _g _u _s; do
    _c="${_c//[[:space:]]/}"
    case "$_c" in ''|'#'*) continue ;; esac
    for _f in $(grep -oE -- '--[a-z][a-z-]*' <<<"$_u" | sort -u); do
        grep -qF -- "$_f" "$HELP_DIR/$_c.md" 2>/dev/null || _badflags="$_badflags ${_c}:${_f}(help)"
        grep -qF -- "$_f" "$MATRIX" || _badflags="$_badflags ${_c}:${_f}(matrix)"
    done
done < "$REGISTRY"
for _cf in $MANUAL_FLAGS; do
    grep -qF -- "sprint.sh ${_cf%%:*}" "$MANUAL" && grep -qF -- "${_cf#*:}" "$MANUAL" \
        || _badflags="$_badflags ${_cf}(manual)"
    grep -qF -- "${_cf#*:}" <<<"$(grep -E "^${_cf%%:*}[[:space:]]*\|" "$REGISTRY")" \
        || _badflags="$_badflags ${_cf}(registry)"
done
if [ -n "$_badflags" ]; then
    fail=1
    echo -e "${RED}✗ Flags missing from a surface (command:flag(surface)):${NC}"
    for bf in $_badflags; do echo "    $bf"; done
    echo ""
fi

_count=$(printf '%s\n' "$REG_CMDS" | grep -cE '.')
if [ "$fail" -eq 0 ]; then
    echo -e "${BLUE}Checked $_count command(s) across all four surfaces.${NC}"
    echo -e "${CYAN}✓ Every command is fully surfaced.${NC}"
    exit 0
else
    echo -e "${BLUE}Checked $_count registered command(s).${NC}"
    echo -e "${RED}⚠ Command-surface drift found — fix the surface(s) above.${NC}"
    exit 1
fi
