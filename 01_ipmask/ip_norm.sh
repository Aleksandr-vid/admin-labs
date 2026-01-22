#!/usr/bin/env bash
set -euo pipefail

die() { echo "ip_norm: $*" >&2; exit 1; }

is_uint() { [[ "${1:-}" =~ ^[0-9]+$ ]]; }

split_ipv4() {
  local ip="$1"
  IFS='.' read -r a b c d <<<"$ip" || true
  [[ -n "${a:-}" && -n "${b:-}" && -n "${c:-}" && -n "${d:-}" ]] || return 1
  for x in "$a" "$b" "$c" "$d"; do
    is_uint "$x" || return 1
    (( x >= 0 && x <= 255 )) || return 1
  done
  printf '%s %s %s %s\n' "$a" "$b" "$c" "$d"
}

default_prefix_by_class() {
  local first="$1"
  # Классы по учебнику: A 1-126, B 128-191, C 192-223
  if (( first >= 1 && first <= 126 )); then
    echo 8
  elif (( first >= 128 && first <= 191 )); then
    echo 16
  elif (( first >= 192 && first <= 223 )); then
    echo 24
  else
    die "IP '$IP' не относится к классам A/B/C (первый октет=$first)"
  fi
}

mask_to_prefix_from_dotted() {
  local mask="$1"
  local o1 o2 o3 o4
  read -r o1 o2 o3 o4 < <(split_ipv4 "$mask") || die "некорректная маска '$mask'"

  # допустимые значения октетов для «непрерывной» маски
  declare -A bits=(
    [0]=0 [128]=1 [192]=2 [224]=3 [240]=4 [248]=5 [252]=6 [254]=7 [255]=8
  )

  local prefix=0
  local cut=0
  for oct in "$o1" "$o2" "$o3" "$o4"; do
    [[ -n "${bits[$oct]+x}" ]] || die "маска '$mask' не является валидной (октет $oct)"
    if (( cut == 1 )); then
      (( oct == 0 )) || die "маска '$mask' не является непрерывной"
      continue
    fi
    prefix=$(( prefix + bits[$oct] ))
    if (( oct != 255 )); then
      cut=1
    fi
  done

  # Пример невалидной: 255.255.0.255 — отсечётся на проверке непрерывности.
  echo "$prefix"
}

parse_input() {
  local input="${1:-}"
  [[ -n "$input" ]] || die "использование: $0 192.168.0.1[/24|/255.255.255.0]"

  if [[ "$input" == */* ]]; then
    IP="${input%%/*}"
    MASK_RAW="${input#*/}"
  else
    IP="$input"
    MASK_RAW=""
  fi
}

main() {
  parse_input "${1:-}"

  local a b c d
  read -r a b c d < <(split_ipv4 "$IP") || die "некорректный IPv4 адрес '$IP'"

  local prefix=""
  if [[ -z "$MASK_RAW" ]]; then
    prefix="$(default_prefix_by_class "$a")"
  else
    if is_uint "$MASK_RAW"; then
      (( MASK_RAW >= 0 && MASK_RAW <= 32 )) || die "CIDR префикс вне диапазона 0..32: '$MASK_RAW'"
      prefix="$MASK_RAW"
    else
      prefix="$(mask_to_prefix_from_dotted "$MASK_RAW")"
    fi
  fi

  echo "${IP}/${prefix}"
}

main "$@"
