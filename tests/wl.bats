#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

setup_file() {
  REPO_DIR="$(cd -- "${BATS_TEST_DIRNAME}/.." && pwd)"
  WL="${REPO_DIR}/src/wl"
  export WL
}

setup() {
  source "${BATS_TEST_DIRNAME}/helper.sh"
  setup_test_home
}

@test "add writes record with id" {
  local today log_file
  today="$(date +%F)"
  log_file="${TEST_HOME}/var/log/wl.jsonl"

  run_wl add "API実装" 30 -c 開発 -r 備考

  [ "$status" -eq 0 ]
  assert_output_contains "追加しました:"
  assert_output_contains "${today} [開発] API実装 30分 備考"
  assert_file_contains "$log_file" "\"id\":\"${today//-/}-001\""
  assert_file_contains "$log_file" "\"title\":\"API実装\""
}

@test "add rejects leading zero minutes" {
  run_wl add "API実装" 01 -c 開発

  [ "$status" -eq 1 ]
  assert_error_contains "error: minutes は先頭ゼロなしの整数で指定してください"
}

@test "add uses configured default category when blank input" {
  cat > "${TEST_HOME}/.config/wl/config" <<EOF
WORKLOG_FILE="${TEST_HOME}/var/log/wl.jsonl"
WORKLOG_CATEGORIES="開発,調査,会議"
WORKLOG_DEFAULT_CATEGORY="調査"
EOF

  run_wl_with_input "\n" add "要件確認" 30

  [ "$status" -eq 0 ]
  assert_output_contains "[調査] 要件確認 30分"
}

@test "add defaults to last category when config is unset" {
  run_wl_with_input "\n" add "定例" 15

  [ "$status" -eq 0 ]
  assert_output_contains "[会議] 定例 15分"
}

@test "invalid WORKLOG_DEFAULT_CATEGORY fails fast" {
  cat > "${TEST_HOME}/.config/wl/config" <<EOF
WORKLOG_FILE="${TEST_HOME}/var/log/wl.jsonl"
WORKLOG_CATEGORIES="開発,調査,会議"
WORKLOG_DEFAULT_CATEGORY="存在しないカテゴリ"
EOF

  run_wl add "要件確認" 30

  [ "$status" -eq 1 ]
  assert_error_contains "error: WORKLOG_DEFAULT_CATEGORY は 開発, 調査, 会議 のいずれかを指定してください"
}

@test "list day sorts by id" {
  seed_log <<'EOF'
{"id":"20260405-002","date":"2026-04-05","minutes":15,"title":"B","category":"会議","remark":""}
{"id":"20260405-001","date":"2026-04-05","minutes":30,"title":"A","category":"開発","remark":"メモ"}
EOF

  run_wl list day 2026-04-05

  [ "$status" -eq 0 ]
  first_line="$(printf '%s\n' "$output" | sed -n '1p')"
  second_line="$(printf '%s\n' "$output" | sed -n '2p')"
  [ "$first_line" = "20260405-001 2026-04-05 [開発] A 30分 メモ" ]
  [ "$second_line" = "20260405-002 2026-04-05 [会議] B 15分" ]
  assert_output_contains "合計: 0:45"
}

@test "list filter filters and totals" {
  seed_log <<'EOF'
{"id":"20260403-001","date":"2026-04-03","minutes":30,"title":"API実装","category":"開発","remark":""}
{"id":"20260403-002","date":"2026-04-03","minutes":45,"title":"要件調査","category":"調査","remark":"顧客確認"}
{"id":"20260404-001","date":"2026-04-04","minutes":20,"title":"要件整理","category":"調査","remark":""}
EOF

  run_wl list filter -c 調査 -t 要件 -f 2026-04-03 -u 2026-04-03

  [ "$status" -eq 0 ]
  assert_output_contains "20260403-002 2026-04-03 [調査] 要件調査 45分 顧客確認"
  assert_output_contains "合計: 0:45"
  [[ "$output" != *"20260404-001"* ]]
}

@test "sum day outputs summary" {
  seed_log <<'EOF'
{"id":"20260405-001","date":"2026-04-05","minutes":30,"title":"API実装","category":"開発","remark":""}
{"id":"20260405-002","date":"2026-04-05","minutes":15,"title":"定例","category":"会議","remark":""}
EOF

  run_wl sum day 2026-04-05

  [ "$status" -eq 0 ]
  assert_output_contains "# 日次集計 2026-04-05"
  assert_output_contains "## サマリ"
  assert_output_contains "- 作業時間: 0:45"
  assert_output_contains "- 開発: 0:30（66.7%）"
}

@test "sum day uses WORKLOG_CATEGORIES order for category summaries" {
  cat > "${TEST_HOME}/.config/wl/config" <<EOF
WORKLOG_FILE="${TEST_HOME}/var/log/wl.jsonl"
WORKLOG_CATEGORIES="会議,開発,調査"
EOF

  seed_log <<'EOF'
{"id":"20260405-001","date":"2026-04-05","minutes":30,"title":"実装","category":"開発","remark":""}
{"id":"20260405-002","date":"2026-04-05","minutes":15,"title":"定例","category":"会議","remark":""}
{"id":"20260405-003","date":"2026-04-05","minutes":20,"title":"調査A","category":"調査","remark":""}
EOF

  run_wl sum day 2026-04-05

  [ "$status" -eq 0 ]
  meeting_line="$(printf '%s\n' "$output" | rg -n '^- 会議:' | cut -d: -f1)"
  development_line="$(printf '%s\n' "$output" | rg -n '^- 開発:' | cut -d: -f1)"
  research_line="$(printf '%s\n' "$output" | rg -n '^- 調査:' | cut -d: -f1)"
  [ "$meeting_line" -lt "$development_line" ]
  [ "$development_line" -lt "$research_line" ]
  meeting_section="$(printf '%s\n' "$output" | rg -n '^### 会議 ' | cut -d: -f1)"
  development_section="$(printf '%s\n' "$output" | rg -n '^### 開発 ' | cut -d: -f1)"
  research_section="$(printf '%s\n' "$output" | rg -n '^### 調査 ' | cut -d: -f1)"
  [ "$meeting_section" -lt "$development_section" ]
  [ "$development_section" -lt "$research_section" ]
}

@test "report day outputs work items only" {
  seed_log <<'EOF'
{"id":"20260405-001","date":"2026-04-05","minutes":30,"title":"API実装","category":"開発","remark":""}
{"id":"20260405-002","date":"2026-04-05","minutes":15,"title":"定例","category":"会議","remark":""}
EOF

  run_wl report day 2026-04-05

  [ "$status" -eq 0 ]
  assert_output_contains "# 日報 2026-04-05"
  assert_output_contains "## 作業実績"
  assert_output_contains "- [開発] API実装"
  [[ "$output" != *"作業時間"* ]]
}

@test "export day csv outputs header and rows" {
  seed_log <<'EOF'
{"id":"20260405-001","date":"2026-04-05","minutes":30,"title":"API実装","category":"開発","remark":""}
EOF

  run_wl export day csv 2026-04-05

  [ "$status" -eq 0 ]
  assert_output_contains "\"id\",\"date\",\"category\",\"title\",\"minutes\",\"remark\""
  assert_output_contains "\"20260405-001\",\"2026-04-05\",\"開発\",\"API実装\",\"30\",\"\""
}

@test "help shows log file" {
  run_wl --help

  [ "$status" -eq 0 ]
  assert_output_contains "log file:"
  assert_output_contains "${TEST_HOME}/var/log/wl.jsonl"
}
