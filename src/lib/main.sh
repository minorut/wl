#!/usr/bin/env bash

main() {
  local subcommand="${1:-}"

  case "$subcommand" in
    add)
      shift
      cmd_add "$@"
      ;;
    list)
      shift
      cmd_list "$@"
      ;;
    sum)
      shift
      cmd_sum "$@"
      ;;
    report)
      shift
      cmd_report "$@"
      ;;
    export)
      shift
      cmd_export "$@"
      ;;
    -h|--help|help|"")
      usage
      ;;
    *)
      echo "error: unknown subcommand: $subcommand" >&2
      usage
      exit 1
      ;;
  esac
}
