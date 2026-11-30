#!/usr/bin/env bash
# learn.sh — Play the one demo. See: ./sprint.sh help learn
#
# Plays docs/sprintbias/learning/example.py: a 20-second recording of
# start → work → review → ship. python3 + stdlib only; it writes nothing.
# A leading name from an older pointer still plays example, with one line
# saying so. --fast and --no-color pass on to the demo.
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEMO="$SCRIPT_DIR/../learning/example.py"

# A first argument that is not a flag is a demo name: there is one demo now.
if [ $# -gt 0 ] && [ "${1#-}" = "$1" ]; then
    echo -e "${BLUE}There is one demo now; playing it.${NC}  ./sprint.sh learn"
    shift
fi

if ! command -v python3 >/dev/null 2>&1; then
    echo -e "${YELLOW}The demo needs python3 (stdlib only, no packages).${NC}"
    echo "Install python3, then run:  ./sprint.sh learn"
    exit 1
fi

# The demo's two flags pass on; NO_COLOR in the environment means --no-color.
args=()
for arg in "$@"; do
    case "$arg" in
        --fast|--no-color) args+=("$arg") ;;
    esac
done
[ -n "${NO_COLOR:-}" ] && args+=("--no-color")

exec python3 "$DEMO" ${args[@]+"${args[@]}"}
