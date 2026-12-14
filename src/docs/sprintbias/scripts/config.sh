#!/usr/bin/env bash
# config.sh — the one settings command: provider, models, fast mode and the
# team's test and run settings. No AI is invoked. See: ./sprint.sh help config
#
#   config                    interactive walk: provider + default model (terminal)
#   config show               each effective value and where it comes from
#   config set <KEY> <value>  write one key: a personal key to docs/sprintbias.local.conf,
#                             a team key (TEAM_KEYS) to docs/sprintbias.conf
#   config models             model ids the current provider offers
#
# Precedence: the environment (a run's --model, --fast, --steady, -c, -g, or an
# env SPRINTBIAS_<KEY>), then sprintbias.local.conf, then sprintbias.conf,
# then docs/sprintbias/default.conf, key by key; a
# MODEL_<ROLE> pin beats MODEL_DEFAULT, and the tier default fills an empty result.

set -euo pipefail

# The environment as this run received it, before lib.sh fills CLI/PROVIDER
# from the config files: `show` names the environment only when it was set.
_ENV_CLI="${SPRINTBIAS_CLI:-${SPRINTMD_CLI:-}}"
_ENV_PROVIDER="${SPRINTBIAS_PROVIDER:-${SPRINTMD_PROVIDER:-}}"
_ENV_BREAK="${SPRINTBIAS_BREAK:-}"
_ENV_WORK_TIMEOUT="${SPRINTBIAS_WORK_TIMEOUT:-}"

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$(cd "$SCRIPTS_DIR/.." && pwd)/lib.sh"

# The role suffixes, one per MODEL_<ROLE> key in docs/sprintbias/default.conf: the
# roles the code resolves (docs/tests/test-policy.sh keeps them equal). `set`
# accepts only these keys, so a typo never invents a key no script reads.
KNOWN_ROLES="WORK CHAT GATE FEATURE IDEA PROFILE BREAK TRIAGE PLAN_THINK CREW"

# The team keys: settings that shape every teammate's runs. `set` writes them
# to the committed docs/sprintbias.conf; every other key is personal and goes
# to docs/sprintbias.local.conf.
TEAM_KEYS="TEST_SUITE PROOF_RERUNS TEST_RUN BREAK WORK_TIMEOUT TEST_TIMEOUT"

valid_keys() {
  local r out="CLI PROVIDER FAST KEEP_AWAKE MODEL_DEFAULT"
  for r in $KNOWN_ROLES; do out="$out MODEL_$r"; done
  printf '%s %s' "$out" "$TEAM_KEYS"
}

is_team_key() { case " $TEAM_KEYS " in *" $1 "*) return 0 ;; esac; return 1; }

usage() {
  cat <<'EOF'
Usage:
  ./sprint.sh config                    # walk through provider + default model
  ./sprint.sh config show               # each setting, its value and its source
  ./sprint.sh config set <KEY> <value>  # write one setting
  ./sprint.sh config models             # model ids this provider offers

Personal keys (docs/sprintbias.local.conf, yours):
  CLI PROVIDER FAST KEEP_AWAKE MODEL_DEFAULT MODEL_WORK MODEL_CHAT
  MODEL_GATE MODEL_FEATURE MODEL_IDEA MODEL_PROFILE MODEL_BREAK MODEL_TRIAGE
  MODEL_PLAN_THINK MODEL_CREW
Team keys (docs/sprintbias.conf, committed):
  TEST_SUITE PROOF_RERUNS TEST_RUN BREAK WORK_TIMEOUT TEST_TIMEOUT

Examples:
  ./sprint.sh config set FAST on              # fast mode for this machine
  ./sprint.sh config set MODEL_WORK opus      # pin the model work uses
  ./sprint.sh config set MODEL_WORK ""        # clear the pin
  ./sprint.sh config set TEST_SUITE "npm test" # the full suite each plan's test task runs
  ./sprint.sh config set BREAK off            # "" clears a team key to its default

See: ./sprint.sh help config
EOF
}

# The file a key's value comes from: sprintbias.local.conf when it holds the
# key, else sprintbias.conf when it does, else "default".
file_source() {
  if _sprintbias_cfg_read_file "$1" "$SPRINTBIAS_CONFIG_LOCAL_FILE" >/dev/null; then
    printf 'sprintbias.local.conf'
  elif _sprintbias_cfg_read_file "$1" "$SPRINTBIAS_CONFIG_FILE" >/dev/null; then
    printf 'sprintbias.conf'
  else
    printf 'default'
  fi
}

# "<effective model>\t<source>" for a role suffix, in sprintbias_resolve_model's order.
role_line() {
  local sfx="$1" env_var="SPRINTBIAS_MODEL_$1" model source
  model="$(sprintbias_tier_model "$sfx")"
  if [ "${!env_var+set}" = "set" ]; then
    source="environment $env_var"
  elif [ -n "${SPRINTBIAS_MODEL_DEFAULT:-}" ]; then
    source="environment (--model)"
  elif [ -n "$(sprintbias_cfg "MODEL_$sfx")" ]; then
    source="$(file_source "MODEL_$sfx") MODEL_$sfx"
  elif [ -n "$(sprintbias_cfg MODEL_DEFAULT)" ]; then
    source="$(file_source MODEL_DEFAULT) MODEL_DEFAULT"
  elif [ -n "$model" ]; then
    source="tier default"
  else
    source="CLI default"
  fi
  printf '%s\t%s' "$model" "$source"
}

row() { printf '  %-18s %-18s %s%s%s\n' "$1" "${2:-(empty)}" "$DIM" "$3" "$NC"; }

cmd_show() {
  local src v sfx line
  if [ -n "$_ENV_CLI" ]; then src="environment"; else src="$(file_source CLI)"; fi
  row CLI "$SPRINTBIAS_CLI" "$src"
  if [ -n "$_ENV_PROVIDER" ]; then src="environment"
  elif [ -n "$(sprintbias_cfg PROVIDER)" ]; then src="$(file_source PROVIDER)"
  else src="inferred from CLI"; fi
  row PROVIDER "$(sprintbias_ai_tier)" "$src"
  if [ -n "${SPRINTBIAS_FAST:-}" ]; then src="environment (--fast / --steady)"
  else src="$(file_source FAST)"; fi
  row FAST "$(sprintbias_fast_state)" "$src"
  if [ -n "${SPRINTBIAS_KEEP_AWAKE:-}" ]; then
    v="$SPRINTBIAS_KEEP_AWAKE"; src="environment SPRINTBIAS_KEEP_AWAKE"
  else
    v="$(sprintbias_cfg KEEP_AWAKE)"; src="$(file_source KEEP_AWAKE)"
  fi
  row KEEP_AWAKE "$v" "$src"
  if [ -n "${SPRINTBIAS_MODEL_DEFAULT:-}" ]; then
    v="$SPRINTBIAS_MODEL_DEFAULT"; src="environment (--model)"
  else
    v="$(sprintbias_cfg MODEL_DEFAULT)"; src="$(file_source MODEL_DEFAULT)"
  fi
  row MODEL_DEFAULT "$v" "$src"
  for sfx in $KNOWN_ROLES; do
    line="$(role_line "$sfx")"
    row "MODEL_$sfx" "${line%%$'\t'*}" "${line#*$'\t'}"
  done
  local k env_v
  for k in $TEAM_KEYS; do
    env_v=""
    case "$k" in
      BREAK)        env_v="$_ENV_BREAK" ;;
      WORK_TIMEOUT) env_v="$_ENV_WORK_TIMEOUT" ;;
    esac
    if [ -n "$env_v" ]; then row "$k" "$env_v" "environment SPRINTBIAS_$k"
    else row "$k" "$(sprintbias_cfg "$k")" "$(file_source "$k")"; fi
  done
  echo ""
  echo -e "${DIM}Change one: ./sprint.sh config set <KEY> <value>${NC}"
}

cmd_models() {
  local tier; tier="$(sprintbias_ai_tier)"
  echo -e "${BOLD}Models on this provider${NC} ($tier)"
  case "$tier" in
    grok-build)
      if command -v "$SPRINTBIAS_CLI" >/dev/null 2>&1 && "$SPRINTBIAS_CLI" models 2>/dev/null; then
        :
      else
        echo "  grok-4.5     strong default for grok-build (used when nothing is pinned)"
        echo "  grok-4       prior generation"
        echo "Run \`$SPRINTBIAS_CLI models\` for the live list."
      fi
      ;;
    claude-code)
      echo "  opus         strongest, the tier default for claude-code"
      echo "  sonnet       balanced speed and quality"
      echo "  haiku        fastest, cheapest"
      echo "Full ids and the latest lineup: https://docs.anthropic.com/en/docs/about-claude/models"
      ;;
    *)
      echo "Use a model id your CLI ($SPRINTBIAS_CLI) understands; see its own docs."
      ;;
  esac
  echo -e "${DIM}Pin one: ./sprint.sh config set MODEL_DEFAULT <model>${NC}"
}

cmd_set() {
  if [ "$#" -ne 2 ]; then
    echo -e "${RED}Usage: ./sprint.sh config set <KEY> <value>  (quote a value with spaces; \"\" clears)${NC}" >&2
    exit 1
  fi
  local key="$1" value="$2" file name
  case " $(valid_keys) " in
    *" $key "*) ;;
    *)
      echo -e "${RED}Unknown key: $key${NC}" >&2
      echo "Valid keys: $(valid_keys)" >&2
      exit 1
      ;;
  esac
  case "$value" in
    *$'\n'*|*$'\r'*) echo -e "${RED}A value is one line.${NC}" >&2; exit 1 ;;
  esac
  # A team key goes to the committed sprintbias.conf; every other key is
  # personal (agent, provider, models, fast mode) and goes to sprintbias.local.conf.
  if is_team_key "$key"; then
    file="$SPRINTBIAS_CONFIG_FILE"; name="sprintbias.conf"
  else
    file="$SPRINTBIAS_CONFIG_LOCAL_FILE"; name="sprintbias.local.conf"
  fi
  case "$key" in
    BREAK)
      case "$value" in
        ""|on|off) ;;
        *) echo -e "${RED}BREAK is on or off (got '${value}'; \"\" clears it).${NC}" >&2; exit 1 ;;
      esac
      ;;
    PROOF_RERUNS|WORK_TIMEOUT|TEST_TIMEOUT)
      case "$value" in
        *[!0-9]*) echo -e "${RED}$key is a whole number, 0 or more (got '${value}'; \"\" clears it).${NC}" >&2; exit 1 ;;
      esac
      ;;
    FAST)
      case "$value" in
        on|off) ;;
        *) echo -e "${RED}FAST is on or off (got '${value}').${NC}" >&2; exit 1 ;;
      esac
      ;;
    KEEP_AWAKE)
      case "$value" in
        on|off) ;;
        *) echo -e "${RED}KEEP_AWAKE is on or off (got '${value}').${NC}" >&2; exit 1 ;;
      esac
      ;;
    PROVIDER)
      case "$value" in
        ""|claude-code|grok-build|cursor|openai|generic) ;;
        *) echo -e "${RED}PROVIDER is one of: claude-code grok-build cursor openai generic (or \"\" to infer from CLI).${NC}" >&2; exit 1 ;;
      esac
      ;;
  esac
  if is_team_key "$key" && [ -z "$value" ]; then
    # A team key cleared drops its line, so default.conf applies (an empty
    # KEY= line would read as empty, not as the default).
    if [ -f "$file" ] && grep -q "^${key}=" "$file"; then
      sed_inplace "/^${key}=/d" "$file"
    fi
    echo -e "${GREEN}✓${NC} $key cleared in docs/$name (docs/sprintbias/default.conf applies)"
  elif [ -n "$value" ]; then
    sprintbias_cfg_set "$key" "$value" "$file"
    echo -e "${GREEN}✓${NC} $key=$value saved to docs/$name"
  else
    sprintbias_cfg_set "$key" "$value" "$file"
    echo -e "${GREEN}✓${NC} $key cleared in docs/$name (the provider's default applies)"
  fi
  # A personal file that sets a team key still wins on this machine: say so.
  if is_team_key "$key" && _sprintbias_cfg_read_file "$key" "$SPRINTBIAS_CONFIG_LOCAL_FILE" >/dev/null; then
    echo -e "${YELLOW}Note: docs/sprintbias.local.conf also sets $key and wins on this machine.${NC}"
  fi
}

# ── Interactive walk: provider + default model ───────────────────────
# walk_model_value CHOICE ID… -> the MODEL_DEFAULT the walk saves for list choice CHOICE
# (1-based over ID…): empty for [1], the tier default, so no pin is stored.
walk_model_value() {
  local n="$1"; shift
  [ "$n" -eq 1 ] && return 0
  local -a ids=("$@")
  printf '%s' "${ids[$((n - 1))]}"
}

cmd_walk() {
  if [ ! -t 0 ]; then
    echo -e "${YELLOW}The config walk needs a terminal.${NC}" >&2
    echo "Use ./sprint.sh config set <KEY> <value>, or ./sprint.sh config show." >&2
    exit 1
  fi

  local cur_cli cur_provider cur_model
  cur_cli="$(sprintbias_cfg CLI)"
  cur_provider="$(sprintbias_cfg PROVIDER)"
  cur_model="$(sprintbias_cfg MODEL_DEFAULT)"

  echo -e "${BOLD}SprintBias configuration${NC}"
  echo    "  Provider:       ${cur_provider:-(unset)}  (CLI=${cur_cli:-unset})"
  echo    "  Default model:  ${cur_model:-(none — tier default applies)}"
  echo ""

  # ── 1. Provider (a bare Enter keeps the current one) ──
  local default_provider_key="c" provider_ans new_cli new_provider
  [ "$cur_provider" = "grok-build" ] && default_provider_key="g"
  echo -e "${BOLD}AI provider${NC}"
  echo    "  [c] Claude Code"
  echo    "  [g] Grok Build"
  printf  'Provider [%s]: ' "$default_provider_key"
  read -r provider_ans || provider_ans=""
  provider_ans="${provider_ans:-$default_provider_key}"
  case "$(printf '%s' "$provider_ans" | tr '[:upper:]' '[:lower:]')" in
    c|claude|claude-code) new_cli="claude"; new_provider="claude-code" ;;
    g|grok|grok-build)    new_cli="grok";   new_provider="grok-build" ;;
    *) echo -e "${RED}Unrecognized choice '$provider_ans' — pick c or g.${NC}" >&2; exit 1 ;;
  esac
  local provider_changed=0; [ "$new_provider" != "$cur_provider" ] && provider_changed=1
  echo ""

  # ── 2. Default model (short, current id lists; custom is the escape hatch) ──
  echo -e "${BOLD}Default model${NC}  ($new_provider)"
  local -a model_ids
  if [ "$new_provider" = "claude-code" ]; then
    model_ids=(opus claude-opus-5-5 claude-sonnet-5-5 claude-haiku-4-5)
    echo "  [1] opus                latest Opus — floating alias (tier default)"
    echo "  [2] claude-opus-5-5     pinned Opus 5.5"
    echo "  [3] claude-sonnet-5-5   balanced speed/quality"
    echo "  [4] claude-haiku-4-5    fastest, cheapest"
  else
    model_ids=(grok-4.5 grok-4)
    echo "  [1] grok-4.5          strong default for Grok Build (tier default)"
    echo "  [2] grok-4            prior generation"
    echo -e "  ${DIM}(run \`grok models\` for the authoritative live list)${NC}"
  fi
  local custom_num=$(( ${#model_ids[@]} + 1 ))
  echo "  [$custom_num] custom id…"

  # "keep current" only when the provider is unchanged: a kept model from the
  # other provider would be a foreign pin the runtime has to coerce.
  local keep_offered=0 default_model_choice="1" model_ans new_model=""
  if [ "$provider_changed" -eq 0 ] && [ -n "$cur_model" ]; then
    echo "  [k] keep current ($cur_model)"
    keep_offered=1; default_model_choice="k"
  fi
  printf 'Model [%s]: ' "$default_model_choice"
  read -r model_ans || model_ans=""
  model_ans="${model_ans:-$default_model_choice}"
  case "$model_ans" in
    k|K)
      if [ "$keep_offered" -eq 1 ]; then new_model="$cur_model"
      else echo -e "${RED}'keep' is not available when the provider changed.${NC}" >&2; exit 1; fi
      ;;
    ''|*[!0-9]*)
      echo -e "${RED}Unrecognized choice '$model_ans'.${NC}" >&2; exit 1 ;;
    *)
      if [ "$model_ans" -ge 1 ] && [ "$model_ans" -le "${#model_ids[@]}" ]; then
        new_model="$(walk_model_value "$model_ans" "${model_ids[@]}")"
      elif [ "$model_ans" -eq "$custom_num" ]; then
        printf 'Custom model id: '
        read -r new_model || new_model=""
        new_model="$(printf '%s' "$new_model" | tr -d '[:space:]')"
        [ -n "$new_model" ] || { echo -e "${RED}No model id entered.${NC}" >&2; exit 1; }
      else
        echo -e "${RED}Choice '$model_ans' is out of range.${NC}" >&2; exit 1
      fi
      ;;
  esac
  echo ""

  # ── 3. Write ──
  cmd_set CLI "$new_cli"
  cmd_set PROVIDER "$new_provider"
  cmd_set MODEL_DEFAULT "$new_model"
  echo ""
  echo -e "${DIM}See every setting: ./sprint.sh config show${NC}"
}

case "${1:-}" in
  --help|-h) usage ;;
  "")        cmd_walk ;;
  show)      shift; cmd_show ;;
  set)       shift; cmd_set "$@" ;;
  models)    shift; cmd_models ;;
  *)         echo -e "${RED}Unknown argument: $1${NC}" >&2; usage >&2; exit 1 ;;
esac
