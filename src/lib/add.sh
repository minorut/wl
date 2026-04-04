#!/usr/bin/env bash

cmd_add() {
  local minutes="" title="" category="" remark="" date entry_id

  date="$(date +%F)"

  local positional=()
  while [ $# -gt 0 ]; do
    case "$1" in
      -c|--category)
        category="${2:?--category requires a value}"
        shift 2
        ;;
      -r|--remark)
        remark="${2:?--remark requires a value}"
        shift 2
        ;;
      *)
        positional+=("$1")
        shift
        ;;
    esac
  done

  if [ ${#positional[@]} -ge 2 ]; then
    title="${positional[0]}"
    minutes="${positional[1]}"
  else
    echo "error: title と minutes は必須です" >&2
    usage
    exit 1
  fi

  if [[ ! "$minutes" =~ ^[1-9][0-9]*$ ]]; then
    echo "error: minutes は先頭ゼロなしの整数で指定してください" >&2
    exit 1
  fi

  if (( minutes < 1 || minutes > 600 )); then
    echo "error: minutes は 1 以上 600 以下で指定してください" >&2
    exit 1
  fi

  if [ -z "$category" ]; then
    category="$(prompt_category)"
  fi

  if ! is_valid_category "$category"; then
    invalid_category_message
    exit 1
  fi

  ensure_file
  entry_id="$(generate_worklog_id "$date")"

  jq -nc \
    --arg id "$entry_id" \
    --arg date "$date" \
    --argjson minutes "$minutes" \
    --arg title "$title" \
    --arg category "$category" \
    --arg remark "$remark" \
    '{
      id: $id,
      date: $date,
      minutes: $minutes,
      title: $title
    }
    + {category: $category}
    + {remark: $remark}
    ' >> "$WORKLOG_FILE"

  echo "✅️ 追加しました: ${entry_id} ${date} [${category}] ${title} ${minutes}分 ${remark}"
}
