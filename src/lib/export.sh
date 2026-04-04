#!/usr/bin/env bash

cmd_export_day() {
  local format
  local target_date
  resolve_format_and_day_args "export day" "$@"
  format="$RESOLVED_FORMAT"
  target_date="$RESOLVED_DAY"
  ensure_file

  case "$format" in
    json)
      jq -s -c 'map(select(.date == $target_date))' --arg target_date "$target_date" "$WORKLOG_FILE"
      ;;
    csv)
      jq -s -r '
        (["id","date","category","title","minutes","remark"] | @csv),
        (map(select(.date == $target_date)) | sort_by(.date, .category, .title) | .[] | [.id, .date, .category, .title, (.minutes | tostring), .remark] | @csv)
      ' --arg target_date "$target_date" "$WORKLOG_FILE"
      ;;
    markdown|md)
      jq -s -r '
        def hm: "\(. / 60 | floor):\(. % 60 | tostring | if length < 2 then "0" + . else . end)";
        map(select(.date == $target_date)) as $rows
        | if ($rows | length) == 0 then
            "記録なし"
          else
            ($rows | sort_by(.date, .category, .title)) as $sorted
            | (
                $sorted
                | .[]
                | "- \(.id) \(.date) [\(.category)] \(.title) \(.minutes)分" + (if .remark == "" then "" else " \(.remark)" end)
              ),
              "",
              "- 合計: " + (($rows | map(.minutes) | add) | hm)
          end
      ' --arg target_date "$target_date" "$WORKLOG_FILE"
      ;;
    *)
      echo "error: export format は json、csv、markdown、md のいずれかを指定してください" >&2
      exit 1
      ;;
  esac
}

cmd_export_month() {
  local format
  local target_month
  resolve_format_and_month_args "export month" "$@"
  format="$RESOLVED_FORMAT"
  target_month="$RESOLVED_MONTH"
  ensure_file

  case "$format" in
    json)
      jq -s -c 'map(select(.date | startswith($target_month)))' --arg target_month "$target_month" "$WORKLOG_FILE"
      ;;
    csv)
      jq -s -r '
        (["id","date","category","title","minutes","remark"] | @csv),
        (map(select(.date | startswith($target_month))) | sort_by(.date, .category, .title) | .[] | [.id, .date, .category, .title, (.minutes | tostring), .remark] | @csv)
      ' --arg target_month "$target_month" "$WORKLOG_FILE"
      ;;
    markdown|md)
      jq -s -r '
        def hm: "\(. / 60 | floor):\(. % 60 | tostring | if length < 2 then "0" + . else . end)";
        map(select(.date | startswith($target_month))) as $rows
        | if ($rows | length) == 0 then
            "記録なし"
          else
            ($rows | sort_by(.date, .category, .title)) as $sorted
            | (
                $sorted
                | .[]
                | "- \(.id) \(.date) [\(.category)] \(.title) \(.minutes)分" + (if .remark == "" then "" else " \(.remark)" end)
              ),
              "",
              "- 合計: " + (($rows | map(.minutes) | add) | hm)
          end
      ' --arg target_month "$target_month" "$WORKLOG_FILE"
      ;;
    *)
      echo "error: export format は json、csv、markdown、md のいずれかを指定してください" >&2
      exit 1
      ;;
  esac
}

cmd_export_range() {
  local format
  local from_date
  local to_date
  resolve_format_and_range_args "export range" "$@"
  format="$RESOLVED_FORMAT"
  from_date="$RESOLVED_FROM_DATE"
  to_date="$RESOLVED_TO_DATE"

  ensure_file

  case "$format" in
    json)
      jq -s -c 'map(select(.date >= $from_date and .date <= $to_date))' --arg from_date "$from_date" --arg to_date "$to_date" "$WORKLOG_FILE"
      ;;
    csv)
      jq -s -r '
        (["id","date","category","title","minutes","remark"] | @csv),
        (map(select(.date >= $from_date and .date <= $to_date)) | sort_by(.date, .category, .title) | .[] | [.id, .date, .category, .title, (.minutes | tostring), .remark] | @csv)
      ' --arg from_date "$from_date" --arg to_date "$to_date" "$WORKLOG_FILE"
      ;;
    markdown|md)
      jq -s -r '
        def hm: "\(. / 60 | floor):\(. % 60 | tostring | if length < 2 then "0" + . else . end)";
        map(select(.date >= $from_date and .date <= $to_date)) as $rows
        | if ($rows | length) == 0 then
            "記録なし"
          else
            ($rows | sort_by(.date, .category, .title)) as $sorted
            | (
                $sorted
                | .[]
                | "- \(.id) \(.date) [\(.category)] \(.title) \(.minutes)分" + (if .remark == "" then "" else " \(.remark)" end)
              ),
              "",
              "- 合計: " + (($rows | map(.minutes) | add) | hm)
          end
      ' --arg from_date "$from_date" --arg to_date "$to_date" "$WORKLOG_FILE"
      ;;
    *)
      echo "error: export format は json、csv、markdown、md のいずれかを指定してください" >&2
      exit 1
      ;;
  esac
}

cmd_export() {
  local mode="${1:-}"

  case "$mode" in
    day)
      shift
      cmd_export_day "$@"
      ;;
    month)
      shift
      cmd_export_month "$@"
      ;;
    range)
      shift
      cmd_export_range "$@"
      ;;
    *)
      cmd_export_day "$@"
      ;;
  esac
}
