#!/usr/bin/env bash
# Test: the parallel work pool runs plan work: sections 9-15, 20 and 21 of
# lib-work-parallel.sh (its header lists every section) — launch order, proof
# in the job slot, split follow-ons, the plan member's breaker, slots, one run per checkout,
# small-task batches, named runs and claims — in concurrent groups, each on its
# own board; output prints in group order. Stub CLI, no live AI.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-parallel.sh"

run_groups "plan s9 s10" "plan s11_sequential s11_plain" "plan s11_parallel" "plan s12" "plan s13 s14" "plan s15" "plan s15b" "plan s20" "plan s21"
