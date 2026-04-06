#!/usr/bin/env bash

WL_CONFIG_FILE="${HOME}/.config/wl/config"
DEFAULT_WORKLOG_DIR="${HOME}/var/log"

load_config() {
  if [ -f "$WL_CONFIG_FILE" ]; then
    # shellcheck disable=SC1090
    source "$WL_CONFIG_FILE"
  fi
}

load_config

if [ -n "${WORKLOG_FILE:-}" ]; then
  WORKLOG_FILE="$WORKLOG_FILE"
  WORKLOG_DIR="$(dirname -- "$WORKLOG_FILE")"
elif [ -n "${WORKLOG_DIR:-}" ]; then
  WORKLOG_DIR="$WORKLOG_DIR"
  WORKLOG_FILE="${WORKLOG_DIR}/wl.jsonl"
else
  WORKLOG_DIR="$DEFAULT_WORKLOG_DIR"
  WORKLOG_FILE="${WORKLOG_DIR}/wl.jsonl"
fi

DEFAULT_CATEGORIES="開発,調査,会議"
WORKLOG_CATEGORIES="${WORKLOG_CATEGORIES:-$DEFAULT_CATEGORIES}"
WORKLOG_DEFAULT_CATEGORY="${WORKLOG_DEFAULT_CATEGORY:-}"
VALID_CATEGORIES=()

parse_categories() {
  local raw="$1"
  local item=""

  VALID_CATEGORIES=()
  while IFS= read -r item; do
    item="$(printf '%s' "$item" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
    [ -n "$item" ] && VALID_CATEGORIES+=("$item")
  done < <(printf '%s\n' "$raw" | tr ',' '\n')

  if [ ${#VALID_CATEGORIES[@]} -eq 0 ]; then
    echo "error: WORKLOG_CATEGORIES には少なくとも1つのカテゴリを指定してください" >&2
    exit 1
  fi
}

categories_text() {
  local category
  local text=""

  for category in "${VALID_CATEGORIES[@]}"; do
    if [ -n "$text" ]; then
      text="${text}, "
    fi
    text="${text}${category}"
  done

  printf '%s\n' "$text"
}

categories_lines() {
  local category

  for category in "${VALID_CATEGORIES[@]}"; do
    printf '  %s\n' "$category"
  done
}

categories_order_json() {
  local index=0
  local category
  local json="{"
  local first=1

  for category in "${VALID_CATEGORIES[@]}"; do
    if [ "$first" -eq 0 ]; then
      json="${json},"
    fi
    json="${json}\"${category}\":${index}"
    first=0
    index=$((index + 1))
  done

  json="${json}}"
  printf '%s\n' "$json"
}

invalid_category_message() {
  printf 'error: category は %s のいずれかを指定してください\n' "$(categories_text)" >&2
}

parse_categories "$WORKLOG_CATEGORIES"

default_category_index() {
  local max_index="${#VALID_CATEGORIES[@]}"
  local index=1
  local category

  if [ "$max_index" -eq 0 ]; then
    echo "error: 利用可能なカテゴリが設定されていません" >&2
    exit 1
  fi

  if [ -z "$WORKLOG_DEFAULT_CATEGORY" ]; then
    printf '%s\n' "$max_index"
    return
  fi

  for category in "${VALID_CATEGORIES[@]}"; do
    if [ "$category" = "$WORKLOG_DEFAULT_CATEGORY" ]; then
      printf '%s\n' "$index"
      return
    fi
    index=$((index + 1))
  done

  printf 'error: WORKLOG_DEFAULT_CATEGORY は %s のいずれかを指定してください\n' "$(categories_text)" >&2
  exit 1
}

validate_default_category() {
  default_category_index >/dev/null
}

validate_default_category

usage() {
  cat <<EOF
usage:
  wl add <title> <minutes> [-c|--category 分類] [-r|--remark 備考]
    作業ログを追加
  wl list [date]
    日次の一覧を出力する
  wl list day [date]
    日次の一覧を出力する
  wl list month [yyyy-mm]
    月次の一覧を出力する
  wl list range <from yyyy-mm-dd> <to yyyy-mm-dd>
    期間の一覧を出力する
  wl list filter [-c|--category 分類] [-t|--title キーワード] [-f|--from yyyy-mm-dd] [-u|--to yyyy-mm-dd]
    条件で絞り込んだ一覧を出力する
  wl sum [date]
    日次の工数集計を出力する
  wl sum day [date]
    日次の工数集計を出力する
  wl sum month [yyyy-mm]
    月次の工数集計を出力する
  wl sum range <from yyyy-mm-dd> <to yyyy-mm-dd>
    期間の工数集計を出力する
  wl report [date]
    日次レポートを出力する
  wl report day [date]
    日次レポートを出力する
  wl report month [yyyy-mm]
    月次レポートを出力する
  wl report range <from yyyy-mm-dd> <to yyyy-mm-dd>
    期間レポートを出力する
  wl export <json|csv|markdown|md> [date]
    日次データを出力する
  wl export day <json|csv|markdown|md> [date]
    日次データを出力する
  wl export month <json|csv|markdown|md> [yyyy-mm]
    月次データを出力する
  wl export range <json|csv|markdown|md> <from yyyy-mm-dd> <to yyyy-mm-dd>
    期間データを出力する

categories:
$(categories_lines)

log file:
  $WORKLOG_FILE
EOF
}

ensure_file() {
  mkdir -p "$WORKLOG_DIR"
  touch "$WORKLOG_FILE"
}

prompt_category() {
  local index=1
  local input=""
  local max_index="${#VALID_CATEGORIES[@]}"
  local default_index
  local category

  default_index="$(default_category_index)"

  echo "分類を選択してください:" >&2
  for category in "${VALID_CATEGORIES[@]}"; do
    echo "  ${index}) ${category}" >&2
    index=$((index + 1))
  done

  while true; do
    read -r -p "[1-${max_index}（default: ${default_index})]: " input
    input="${input:-$default_index}"
    if [[ "$input" =~ ^[1-9][0-9]*$ ]] && (( input >= 1 && input <= max_index )); then
      echo "${VALID_CATEGORIES[input - 1]}"
      return
    fi
    echo "error: 1 から ${max_index} の番号を指定してください" >&2
  done
}

is_valid_category() {
  local value="$1"
  local category

  for category in "${VALID_CATEGORIES[@]}"; do
    if [ "$category" = "$value" ]; then
      return 0
    fi
  done

  return 1
}

is_valid_date() {
  [[ "$1" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]
}

is_valid_month() {
  [[ "$1" =~ ^[0-9]{4}-[0-9]{2}$ ]]
}

validate_date() {
  if ! is_valid_date "$1"; then
    echo "error: date は yyyy-mm-dd 形式で指定してください" >&2
    exit 1
  fi
}

validate_month() {
  if ! is_valid_month "$1"; then
    echo "error: month は yyyy-mm 形式で指定してください" >&2
    exit 1
  fi
}

resolve_day_args() {
  local label="$1"
  shift
  local target_date="${1:-$(date +%F)}"

  if [ $# -gt 1 ]; then
    echo "error: ${label} の引数は date を 1 つまでです" >&2
    usage
    exit 1
  fi

  validate_date "$target_date"
  printf '%s\n' "$target_date"
}

resolve_month_args() {
  local label="$1"
  shift
  local target_month="${1:-$(date +%Y-%m)}"

  if [ $# -gt 1 ]; then
    echo "error: ${label} の引数は month を 1 つまでです" >&2
    usage
    exit 1
  fi

  validate_month "$target_month"
  printf '%s\n' "$target_month"
}

resolve_range_args() {
  local label="$1"
  shift

  if [ $# -ne 2 ]; then
    echo "error: ${label} には from と to を指定してください" >&2
    usage
    exit 1
  fi

  RESOLVED_FROM_DATE="$1"
  RESOLVED_TO_DATE="$2"

  validate_date "$RESOLVED_FROM_DATE"
  validate_date "$RESOLVED_TO_DATE"

  if [[ "$RESOLVED_FROM_DATE" > "$RESOLVED_TO_DATE" ]]; then
    echo "error: from は to 以下の日付を指定してください" >&2
    exit 1
  fi
}

resolve_format_and_day_args() {
  local label="$1"
  shift

  if [ $# -lt 1 ] || [ $# -gt 2 ]; then
    echo "error: ${label} は format と任意で date を指定してください" >&2
    usage
    exit 1
  fi

  RESOLVED_FORMAT="$1"
  RESOLVED_DAY="$(resolve_day_args "$label" "${2:-}")"
}

resolve_format_and_month_args() {
  local label="$1"
  shift

  if [ $# -lt 1 ] || [ $# -gt 2 ]; then
    echo "error: ${label} は format と任意で month を指定してください" >&2
    usage
    exit 1
  fi

  RESOLVED_FORMAT="$1"
  RESOLVED_MONTH="$(resolve_month_args "$label" "${2:-}")"
}

resolve_format_and_range_args() {
  local label="$1"
  shift

  if [ $# -ne 3 ]; then
    echo "error: ${label} は format と from/to を指定してください" >&2
    usage
    exit 1
  fi

  RESOLVED_FORMAT="$1"
  resolve_range_args "$label" "$2" "$3"
}

generate_worklog_id() {
  local target_date="${1:-$(date +%F)}"
  local date_key
  local max_seq

  validate_date "$target_date"
  ensure_file

  date_key="${target_date//-/}"
  max_seq="$(
    jq -s -r '
      [ .[]
        | .id?
        | strings
        | select(test("^" + $date_key + "-[0-9]{3}$"))
        | capture("^[0-9]{8}-(?<seq>[0-9]{3})$")
        | .seq
        | tonumber
      ] | max // 0
    ' --arg date_key "$date_key" "$WORKLOG_FILE"
  )"

  printf '%s-%03d\n' "$date_key" "$((max_seq + 1))"
}
