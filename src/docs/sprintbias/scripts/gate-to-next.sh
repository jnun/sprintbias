#!/usr/bin/env bash
# gate-to-next.sh — Gate-review one task file into next/ (or kick it back).
#
# The only agent-callable shell entry that may place a task into next/. Every
# other path into next/ (plan start, chat-folder [w], polish)
# uses the same gate-lib helper. Raw git mv into next/ is not supported.
#
# Usage (from project root):
#   bash docs/sprintbias/scripts/gate-to-next.sh <task-file>
#
# Exit: 0 when the gate gave a verdict (READY, PERSON, BACKLOG, COMPLETE, EMIT);
#       1 when the file is missing, usage is wrong, or the gate gave none.
# Prints a one-line summary and sets no parent-shell variables (subshell).

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/gate-lib.sh"

FILE="${1:-}"
if [ -z "$FILE" ] || [ "$FILE" = "-h" ] || [ "$FILE" = "--help" ]; then
  echo "Usage: bash docs/sprintbias/scripts/gate-to-next.sh <task-file>"
  echo "  Runs the readiness check; READY → next/, COMPLETE → review/,"
  echo "  a Done when that names no test → backlog/. The readiness check is the way into next/."
  exit 1
fi

if ! sprintbias_promote_to_sprint "$FILE" gate; then
  sprintbias_promote_summary "$(basename "$FILE")"
  exit 1
fi
sprintbias_promote_summary "$(basename "$FILE")"
case "${SPRINTBIAS_GATE_VERDICT:-}" in
  READY|PERSON|BACKLOG|COMPLETE|EMIT) exit 0 ;;
  *) exit 1 ;;
esac
