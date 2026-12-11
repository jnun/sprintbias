#!/usr/bin/env bash
# Test: the parallel work pool keeps moving and keeps tasks apart: sections 1-8,
# 16, 17, 18 and 19 of lib-work-parallel.sh (its header lists every section),
# in concurrent groups, each on its own board; output prints in group order.
# The plan, launch-order, proof, split, batch and named-run sections (9-15,
# 20, 21) are in test-work-parallel-plan.sh. Stub CLI, no live AI.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-parallel.sh"

run_groups "s1 s3" "s2b s16" "s2 s4 s6" "s2c" "s2d" "s17" "s19" "plan s18" "s7 s7b" "s8"
