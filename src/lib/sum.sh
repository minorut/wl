#!/usr/bin/env bash

render_sum() {
  local jq_filter="$1"
  local title="$2"
  local empty_title="$3"
  local category_order_json
  shift 3
  category_order_json="$(categories_order_json)"

  jq -s -r '
    def hm: "\(. / 60 | floor):\(. % 60 | tostring | if length < 2 then "0" + . else . end)";
    def order_of($category): ($category_order[$category] // 9999);
    '"$jq_filter"' as $rows
    | if ($rows | length) == 0 then
        "# " + $empty_title + "\n\n記録なし"
      else
        ($rows | group_by(.category, .title)
          | map({
              title: .[0].title,
              category: .[0].category,
              minutes: (map(.minutes) | add)
            })
          | sort_by(order_of(.category), .title)
        ) as $grouped
        |
        "# " + $title + "\n\n"
        + "## サマリ\n"
        + "- 作業時間: " + (($rows | map(.minutes) | add) | hm) + "\n\n"
        + "## 分類別サマリ\n"
        + (
            $grouped
            | group_by(.category)
            | map({
                category: .[0].category,
                minutes: (map(.minutes) | add)
              })
            | sort_by(order_of(.category))
            | map(
                "- " + .category + ": "
                + (.minutes | hm)
                + "（"
                + ((((.minutes / ($rows | map(.minutes) | add) * 1000) | round) / 10) | if floor == . then (tostring + ".0") else tostring end)
                + "%）"
              )
            | join("\n")
          )
        + "\n\n"
        + "## 分類別・作業別サマリ\n"
        + (
            $grouped
            | group_by(.category)
            | sort_by(order_of(.[0].category))
            | map(
                "### " + .[0].category + " " + (map(.minutes) | add | hm) + "\n"
                + (map("- " + .title + ": " + (.minutes | hm)) | join("\n"))
              )
            | join("\n")
          )
      end
  ' --arg title "$title" --arg empty_title "$empty_title" --argjson category_order "$category_order_json" "$@" "$WORKLOG_FILE"
}

cmd_sum_day() {
  local target_date
  target_date="$(resolve_day_args "sum day" "$@")"
  ensure_file

  render_sum \
    'map(select(.date == $target_date))' \
    "日次集計 ${target_date}" \
    "日次集計 ${target_date}" \
    --arg target_date "$target_date"
}

cmd_sum_month() {
  local target_month
  target_month="$(resolve_month_args "sum month" "$@")"
  ensure_file

  render_sum \
    'map(select(.date | startswith($target_month)))' \
    "月次集計 ${target_month}" \
    "月次集計 ${target_month}" \
    --arg target_month "$target_month"
}

cmd_sum_range() {
  local from_date
  local to_date
  resolve_range_args "sum range" "$@"
  from_date="$RESOLVED_FROM_DATE"
  to_date="$RESOLVED_TO_DATE"

  ensure_file

  render_sum \
    'map(select(.date >= $from_date and .date <= $to_date))' \
    "期間集計 ${from_date}..${to_date}" \
    "期間集計 ${from_date}..${to_date}" \
    --arg from_date "$from_date" \
    --arg to_date "$to_date"
}

cmd_sum() {
  local mode="${1:-}"

  case "$mode" in
    "")
      cmd_sum_day "$(date +%F)"
      ;;
    day)
      shift
      cmd_sum_day "$@"
      ;;
    month)
      shift
      cmd_sum_month "$@"
      ;;
    range)
      shift
      cmd_sum_range "$@"
      ;;
    *)
      cmd_sum_day "$@"
      ;;
  esac
}
