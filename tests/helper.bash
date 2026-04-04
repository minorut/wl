setup_test_home() {
  TEST_HOME="$(mktemp -d "${BATS_TEST_TMPDIR}/home.XXXXXX")"
  mkdir -p "${TEST_HOME}/.config/wl"
  cat > "${TEST_HOME}/.config/wl/config" <<EOF
WORKLOG_FILE="${TEST_HOME}/var/log/wl.jsonl"
WORKLOG_CATEGORIES="開発,調査,会議"
EOF
}

seed_log() {
  mkdir -p "${TEST_HOME}/var/log"
  cat > "${TEST_HOME}/var/log/wl.jsonl"
}

assert_output_contains() {
  local expected="$1"
  [[ "$output" == *"$expected"* ]]
}

assert_error_contains() {
  local expected="$1"
  [[ "$stderr" == *"$expected"* ]]
}

assert_file_contains() {
  local file="$1"
  local expected="$2"
  grep -Fq -- "$expected" "$file"
}

run_wl() {
  run --separate-stderr env HOME="$TEST_HOME" "$WL" "$@"
}
