#!/usr/bin/env bash
set -euo pipefail

die() { echo "backup_daemon: $*" >&2; exit 1; }

main() {
  [[ $# -eq 1 ]] || die "использование: $0 /abs/path/to/dir"
  local src="$1"

  while true; do
    ./backup_once.sh "$src" || true
    sleep 300
  done
}

main "$@"
