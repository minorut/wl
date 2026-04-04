#!/usr/bin/env bash

cmd_list_day() {
  local target="${1:-$(date +%F)}"

  if [ $# -gt 1 ]; then
    echo "error: list の引数は 1 つまでです" >&2
    usage
    exit 1
  fi

  validate_date "$target"
  ensure_file

  jq -s -r '
    def hm: "\(. / 60 | floor):\(. % 60 | tostring | if length < 2 then "0" + . else . end)";
    map(select(.date == $target)) as $rows
    | if ($rows | length) == 0 then
        "記録なし"
      else
        ($rows | sort_by(.id)) as $sorted
        | (
            $sorted
            | .[]
            | "\(.id) \(.date) [\(.category)] \(.title) \(.minutes)分" + (if .remark == "" then "" else " \(.remark)" end)
          ),
          "",
          "合計: " + (($rows | map(.minutes) | add) | hm)
      end
  ' --arg target "$target" "$WORKLOG_FILE"
}

cmd_list_month() {
  local target_month="${1:-$(date +%Y-%m)}"

  if [ $# -gt 1 ]; then
    echo "error: list month の引数は 1 つまでです" >&2
    usage
    exit 1
  fi

  validate_month "$target_month"
  ensure_file

  jq -s -r '
    def hm: "\(. / 60 | floor):\(. % 60 | tostring | if length < 2 then "0" + . else . end)";
    map(select(.date | startswith($target_month))) as $rows
    | if ($rows | length) == 0 then
        "記録なし"
      else
        ($rows | sort_by(.id)) as $sorted
        | (
            $sorted
            | .[]
            | "\(.id) \(.date) [\(.category)] \(.title) \(.minutes)分" + (if .remark == "" then "" else " \(.remark)" end)
          ),
          "",
          "合計: " + (($rows | map(.minutes) | add) | hm)
      end
  ' --arg target_month "$target_month" "$WORKLOG_FILE"
}

cmd_list_range() {
  local from_date="${1:-}"
  local to_date="${2:-}"

  if [ $# -ne 2 ]; then
    echo "error: list range には from と to を指定してください" >&2
    usage
    exit 1
  fi

  validate_date "$from_date"
  validate_date "$to_date"

  if [[ "$from_date" > "$to_date" ]]; then
    echo "error: from は to 以下の日付を指定してください" >&2
    exit 1
  fi

  ensure_file

  jq -s -r '
    def hm: "\(. / 60 | floor):\(. % 60 | tostring | if length < 2 then "0" + . else . end)";
    map(select(.date >= $from_date and .date <= $to_date)) as $rows
    | if ($rows | length) == 0 then
        "記録なし"
      else
        ($rows | sort_by(.id)) as $sorted
        | (
            $sorted
            | .[]
            | "\(.id) \(.date) [\(.category)] \(.title) \(.minutes)分" + (if .remark == "" then "" else " \(.remark)" end)
          ),
          "",
          "合計: " + (($rows | map(.minutes) | add) | hm)
      end
  ' --arg from_date "$from_date" --arg to_date "$to_date" "$WORKLOG_FILE"
}

cmd_list() {
  local mode="${1:-}"

  case "$mode" in
    "")
      cmd_list_day "$(date +%F)"
      ;;
    day)
      shift
      if [ $# -gt 1 ]; then
        echo "error: list day の引数は date を 1 つまでです" >&2
        usage
        exit 1
      fi
      cmd_list_day "${1:-$(date +%F)}"
      ;;
    month)
      shift
      cmd_list_month "$@"
      ;;
    range)
      shift
      cmd_list_range "$@"
      ;;
    filter)
      shift
      cmd_filter "$@"
      ;;
    *)
      if [ $# -gt 1 ]; then
        echo "error: list の日次指定は date を 1 つまでです" >&2
        usage
        exit 1
      fi
      cmd_list_day "${1:-$(date +%F)}"
      ;;
  esac
}
