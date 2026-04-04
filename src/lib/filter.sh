#!/usr/bin/env bash

cmd_filter() {
  local category=""
  local title=""
  local from_date=""
  local to_date=""

  while [ $# -gt 0 ]; do
    case "$1" in
      -c|--category)
        category="${2:?--category requires a value}"
        shift 2
        ;;
      -t|--title)
        title="${2:?--title requires a value}"
        shift 2
        ;;
      -f|--from)
        from_date="${2:?--from requires a value}"
        shift 2
        ;;
      -u|--to)
        to_date="${2:?--to requires a value}"
        shift 2
        ;;
      *)
        echo "error: unknown filter option: $1" >&2
        usage
        exit 1
        ;;
    esac
  done

  if [ -z "$category" ] && [ -z "$title" ] && [ -z "$from_date" ] && [ -z "$to_date" ]; then
    echo "error: filter には --category、--title、--from、--to のいずれかを指定してください" >&2
    usage
    exit 1
  fi

  if [ -n "$category" ] && ! is_valid_category "$category"; then
    invalid_category_message
    exit 1
  fi

  if [ -n "$from_date" ]; then
    validate_date "$from_date"
  fi

  if [ -n "$to_date" ]; then
    validate_date "$to_date"
  fi

  if [ -n "$from_date" ] && [ -n "$to_date" ] && [[ "$from_date" > "$to_date" ]]; then
    echo "error: from は to 以下の日付を指定してください" >&2
    exit 1
  fi

  ensure_file

  jq -s -r '
    def hm: "\(. / 60 | floor):\(. % 60 | tostring | if length < 2 then "0" + . else . end)";
    map(
      select(
        ($category == "" or .category == $category)
        and ($title == "" or (.title | contains($title)))
        and ($from_date == "" or .date >= $from_date)
        and ($to_date == "" or .date <= $to_date)
      )
    ) as $rows
    | if ($rows | length) == 0 then
        "記録なし"
      else
        ($rows | sort_by(.date, .category, .title)) as $sorted
        | (
            $sorted
            | .[]
            | "\(.id) \(.date) [\(.category)] \(.title) \(.minutes)分" + (if .remark == "" then "" else " \(.remark)" end)
          ),
          "",
          "合計: " + (($rows | map(.minutes) | add) | hm)
      end
  ' --arg category "$category" --arg title "$title" --arg from_date "$from_date" --arg to_date "$to_date" "$WORKLOG_FILE"
}
