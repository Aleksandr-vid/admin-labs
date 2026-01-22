#!/usr/bin/env bash
set -euo pipefail

# 10 минут по заданию (можно переопределить: DURATION_SEC=120 ./run_stat.sh)
DURATION_SEC="${DURATION_SEC:-600}"
OUT="${OUT:-}"

die() { echo "ebpf: $*" >&2; exit 1; }
have_cmd() { command -v "$1" >/dev/null 2>&1; }

need_root() {
  if [[ "$(id -u)" -ne 0 ]]; then
    die "нужны права root (или CAP_BPF/CAP_SYS_ADMIN). Запусти: sudo $0"
  fi
}

tracefs_base() {
  if [[ -d /sys/kernel/tracing/events ]]; then
    echo /sys/kernel/tracing
    return
  fi
  if [[ -d /sys/kernel/debug/tracing/events ]]; then
    echo /sys/kernel/debug/tracing
    return
  fi
  echo ""
}

event_dir() {
  local tf="$1" ev="$2"
  echo "${tf}/events/${ev}"
}

event_exists() {
  local tf="$1" ev="$2"
  [[ -d "$(event_dir "$tf" "$ev")" ]]
}

format_has_field() {
  # грубый, но практичный способ: ищем имя поля в tracepoint format
  local fmt="$1" field="$2"
  grep -qE "field:.*\b${field}\b" "$fmt"
}

append_probe_fork_vfork() {
  local tf="$1" tmp="$2"
  if event_exists "$tf" "syscalls/sys_enter_fork"; then
    cat >>"$tmp" <<'BT'
tracepoint:syscalls:sys_enter_fork
{
  @proc[comm] = count();
  @total[comm] = count();
}
BT
  fi
  if event_exists "$tf" "syscalls/sys_enter_vfork"; then
    cat >>"$tmp" <<'BT'
tracepoint:syscalls:sys_enter_vfork
{
  @proc[comm] = count();
  @total[comm] = count();
}
BT
  fi
}

append_probe_clone() {
  local tf="$1" tmp="$2"
  event_exists "$tf" "syscalls/sys_enter_clone" || return 0
  local fmt; fmt="$(event_dir "$tf" "syscalls/sys_enter_clone")/format"

  local flag_field=""
  if format_has_field "$fmt" "clone_flags"; then flag_field="clone_flags"; fi
  if [[ -z "$flag_field" ]] && format_has_field "$fmt" "flags"; then flag_field="flags"; fi
  [[ -n "$flag_field" ]] || return 0

  cat >>"$tmp" <<BT
tracepoint:syscalls:sys_enter_clone
{
  \$flags = args->$flag_field;
  if (\$flags & 0x00010000) { // CLONE_THREAD
    @thr[comm] = count();
  } else {
    @proc[comm] = count();
  }
  @total[comm] = count();
}
BT
}

append_probe_clone3() {
  local tf="$1" tmp="$2"
  event_exists "$tf" "syscalls/sys_enter_clone3" || return 0
  local fmt; fmt="$(event_dir "$tf" "syscalls/sys_enter_clone3")/format"

  local ptr_field=""
  if format_has_field "$fmt" "cl_args"; then ptr_field="cl_args"; fi
  if [[ -z "$ptr_field" ]] && format_has_field "$fmt" "uargs"; then ptr_field="uargs"; fi
  [[ -n "$ptr_field" ]] || return 0

  cat >>"$tmp" <<BT
tracepoint:syscalls:sys_enter_clone3
{
  // args->$ptr_field: userspace pointer; flags — первые 8 байт struct clone_args
  \$p = args->$ptr_field;
  \$flags = *(u64*)copyin(\$p, 8);
  if (\$flags & 0x00010000) { // CLONE_THREAD
    @thr[comm] = count();
  } else {
    @proc[comm] = count();
  }
  @total[comm] = count();
}
BT
}

make_program() {
  local tf="$1" tmp="$2" dur="$3"

  cat >"$tmp" <<BT
BEGIN
{
  printf("collecting for ${dur} seconds... (Ctrl+C to stop)\\n");
}
BT

  append_probe_fork_vfork "$tf" "$tmp"
  append_probe_clone "$tf" "$tmp"
  append_probe_clone3 "$tf" "$tmp"

  cat >>"$tmp" <<BT

interval:s:${dur}
{
  exit();
}

END
{
  printf("\\n=== PROCESSES (fork/vfork/clone w/o CLONE_THREAD) ===\\n");
  print(@proc);

  printf("\\n=== THREADS (clone/clone3 with CLONE_THREAD) ===\\n");
  print(@thr);

  printf("\\n=== TOTAL TASKS (processes+threads) ===\\n");
  print(@total);
}
BT
}

main() {
  need_root
  have_cmd bpftrace || die "bpftrace не найден. См. README про установку или docker-вариант."

  local tf; tf="$(tracefs_base)"
  [[ -n "$tf" ]] || die "tracefs/debugfs не найден. Включи tracefs или смонтируй debugfs."

  local tmp; tmp="$(mktemp /tmp/proc_spawn.XXXXXX.bt)"
  make_program "$tf" "$tmp" "$DURATION_SEC"

  if [[ -n "$OUT" ]]; then
    bpftrace -q "$tmp" | tee "$OUT"
  else
    bpftrace -q "$tmp"
  fi

  rm -f "$tmp"
}

main "$@"
