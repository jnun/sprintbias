# shellcheck shell=bash
# baseline-lib.sh — the baseline audit task's body, sourced after lib.sh by
# create-task.sh and profile.sh. Not a command. newtask fills the body when the
# title is exactly $SPRINTBIAS_BASELINE_TITLE, so every offer files it the same.

# sprintbias_standards_layers [MAP] — one line per layer the map's ## Sources of
# truth records in an ## Adopt form: adopted<TAB>Layer<TAB>path, own<TAB>Layer<TAB>path
# or later<TAB>Layer. The form's wording names the kind, so no folder is read.
sprintbias_standards_layers() {
    local map="${1:-$SPRINTBIAS_PROJECT_MAP}"
    [ -f "$map" ] || return 0
    awk '{ sub(/\r$/, "") }
         /^## / { on = ($0 ~ /^## Sources of truth[[:space:]]*$/); next }
         on && match($0, /\*\*[^*]+:\*\*/) {
             name = substr($0, RSTART + 2, RLENGTH - 5)
             path = ""
             if (match($0, /`[^`]+`/)) path = substr($0, RSTART + 1, RLENGTH - 2)
             if ($0 ~ /— adopted from the .* standard/ && path != "") print "adopted\t" name "\t" path
             else if ($0 ~ /— the team[^ ]*s own standard/ && path != "") print "own\t" name "\t" path
             else if ($0 ~ /later — not adopted yet/) print "later\t" name
         }' "$map"
}

# sprintbias_baseline_body [MAP] — the fixed body of the baseline audit task:
# Problem names the adopted and pointed layers, Done when names the audit.md
# ## Standards routine, the dated report and a backticked check.
sprintbias_baseline_body() {
    local layers adopted own
    layers="$(sprintbias_standards_layers "${1:-}")"
    adopted="$(awk -F'\t' '$1 == "adopted" { printf "%s%s (`%s`)", (n++ ? ", " : ""), $2, $3 }' <<<"$layers")"
    own="$(awk -F'\t' '$1 == "own" { printf "%s%s (`%s`)", (n++ ? ", " : ""), $2, $3 }' <<<"$layers")"
    cat <<BODY
## Problem

The code that already exists has not been checked against the project's policy
docs or the standards layers it records. Adopted layers: ${adopted:-none}.
Layers pointed at the team's own document: ${own:-none}. Until each is compared
once with its standard, gaps stay invisible.

## Done when (automated)

- [ ] Every \`Check:\` line in the ## Policy docs runs over the whole tree, and the existing code is judged against each rule (\`docs/sprintbias/guides/audit.md\` ## Baseline).
- [ ] Each adopted and pointed layer above is compared once with its standard by the \`docs/sprintbias/guides/audit.md\` ## Standards routine: one fix task per gap, all grouped under one plan.
- [ ] The findings are written to \`docs/history/<YYYY-MM-DD>-standards-audit.md\`, each naming its rule, source and fix task, and \`./sprint.sh profile check\` passes.

## Notes

- Where the project's own guide differs from the standard, the project's own guide wins: file the gap as a decision for the team naming both.
BODY
}

# sprintbias_baseline_fill FILE [MAP] — write the baseline body into a new task
# file: each body section (## Problem, ## Done when (automated), ## Notes)
# replaces the template's section of the same heading, in the template's order.
sprintbias_baseline_fill() {
    local file="$1" body tmp
    body="$(mktemp)"; tmp="$(mktemp)"
    sprintbias_baseline_body "${2:-}" > "$body"
    awk 'NR == FNR {
             if ($0 ~ /^## /) { h = $0; next }
             if (h != "") sec[h] = sec[h] $0 "\n"
             next
         }
         /^## / { skip = 0; if ($0 in sec) { s = sec[$0]; sub(/\n+$/, "", s); print; printf "%s\n\n", s; skip = 1; next } }
         !skip { print }' "$body" "$file" > "$tmp" && cat "$tmp" > "$file"
    rm -f "$body" "$tmp"
}
