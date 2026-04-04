#!/usr/bin/env bash

cmd_report_day() {
  local target_date
  target_date="$(resolve_day_args "report day" "$@")"
  ensure_file

  jq -s -r '
    map(select(.date == $target_date)) as $rows
    | if ($rows | length) == 0 then
        "# 日報 " + $target_date + "\n\n記録なし"
      else
        ($rows | group_by(.category, .title)
          | map({
              title: .[0].title,
              category: .[0].category
            })
          | sort_by(.category, .title)
        ) as $grouped
        |
        "# 日報 " + $target_date + "\n\n"
        + "## 作業実績\n"
        + (
            $grouped
            | map("- [" + .category + "] " + .title)
            | join("\n")
          )
      end
  ' --arg target_date "$target_date" "$WORKLOG_FILE"
}

cmd_report_month() {
  local target_month
  target_month="$(resolve_month_args "report month" "$@")"
  ensure_file

  jq -s -r '
    map(select(.date | startswith($target_month))) as $rows
    | if ($rows | length) == 0 then
        "# 月報 " + $target_month + "\n\n記録なし"
      else
        ($rows | group_by(.category, .title)
          | map({
              title: .[0].title,
              category: .[0].category
            })
          | sort_by(.category, .title)
        ) as $grouped
        |
        "# 月報 " + $target_month + "\n\n"
        + "## 作業実績\n"
        + (
            $grouped
            | map("- [" + .category + "] " + .title)
            | join("\n")
          )
      end
  ' --arg target_month "$target_month" "$WORKLOG_FILE"
}

cmd_report_range() {
  local from_date
  local to_date
  resolve_range_args "report range" "$@"
  from_date="$RESOLVED_FROM_DATE"
  to_date="$RESOLVED_TO_DATE"

  ensure_file

  jq -s -r '
    map(select(.date >= $from_date and .date <= $to_date)) as $rows
    | if ($rows | length) == 0 then
        "# 期間報告 " + $from_date + ".." + $to_date + "\n\n記録なし"
      else
        ($rows | group_by(.category, .title)
          | map({
              title: .[0].title,
              category: .[0].category
            })
          | sort_by(.category, .title)
        ) as $grouped
        |
        "# 期間報告 " + $from_date + ".." + $to_date + "\n\n"
        + "## 作業実績\n"
        + (
            $grouped
            | map("- [" + .category + "] " + .title)
            | join("\n")
          )
      end
  ' --arg from_date "$from_date" --arg to_date "$to_date" "$WORKLOG_FILE"
}

cmd_report() {
  local mode="${1:-}"

  case "$mode" in
    "")
      cmd_report_day "$(date +%F)"
      ;;
    day)
      shift
      cmd_report_day "$@"
      ;;
    month)
      shift
      cmd_report_month "$@"
      ;;
    range)
      shift
      cmd_report_range "$@"
      ;;
    *)
      cmd_report_day "$@"
      ;;
  esac
}
