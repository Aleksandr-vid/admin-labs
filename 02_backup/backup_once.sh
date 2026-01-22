#!/usr/bin/env bash
set -euo pipefail

die() { echo "backup_once: $*" >&2; exit 1; }

usage() {
  cat >&2 <<'EOF'
Использование:
  backup_once.sh /abs/path/to/dir

Скрипт создаёт архив вида:
  dir-YYYY-MM-DD-HH:MM.tgz

Каталог архивов выбирается так:
  1) если задан BACKUP_STORE и он доступен на запись — используем его
  2) иначе /var/backups/lab_archives (если доступен на запись)
  3) иначе $HOME/lab_archives
EOF
  exit 2
}

pick_store() {
  if [[ -n "${BACKUP_STORE:-}" ]]; then
    mkdir -p "$BACKUP_STORE" 2>/dev/null || true
    if [[ -d "$BACKUP_STORE" && -w "$BACKUP_STORE" ]]; then
      echo "$BACKUP_STORE"; return
    fi
  fi

  local sys="/var/backups/lab_archives"
  mkdir -p "$sys" 2>/dev/null || true
  if [[ -d "$sys" && -w "$sys" ]]; then
    echo "$sys"; return
  fi

  local home="${HOME}/lab_archives"
  mkdir -p "$home"
  echo "$home"
}

main() {
  [[ $# -eq 1 ]] || usage

  local src="$1"

  [[ "$src" == /* ]] || die "путь должен быть абсолютным: '$src'"
  [[ -d "$src" ]] || die "это не каталог: '$src'"

  local dir_name
  dir_name="$(basename -- "$src")"

  local d t
  d="$(date +%F)"
  t="$(date +%H:%M)"

  local store
  store="$(pick_store)"
  mkdir -p "$store"

  local out="${store}/${dir_name}-${d}-${t}.tgz"
  local tmp="${out}.partial"

  # Архивируем относительно родительского каталога (чтобы в tgz был 'dir/', а не полный путь).
  tar -C "$(dirname -- "$src")" -czf "$tmp" "$dir_name"
  mv -f "$tmp" "$out"

  echo "$out"
}

main "$@"
