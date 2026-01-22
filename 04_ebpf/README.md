# eBPF: статистика создания процессов/тредов (10 минут)

Цель: получить статистику «какой процесс (по имени `comm`) сколько раз запускал **процессы** и **треды**» за 10 минут.

Реализация использует `bpftrace` и слушает события:
- `sys_enter_fork`, `sys_enter_vfork` → процессы
- `sys_enter_clone` → процесс или тред по флагу `CLONE_THREAD`
- `sys_enter_clone3` (если есть) → читает `flags` из userspace `struct clone_args`

> Почему так: новые процессы/треды появляются разными путями (fork/vfork/clone/clone3). Мы считаем попытки создания,
> группируя по имени запускающего процесса.

## Запуск на хосте
1) Установи bpftrace (пример для Debian/Ubuntu):
```bash
sudo apt-get update
sudo apt-get install -y bpftrace linux-headers-$(uname -r)
```

2) Запусти сбор на 10 минут:
```bash
sudo ./run_stat.sh
```

Опционально:
```bash
sudo DURATION_SEC=120 OUT=/tmp/proc_stat.txt ./run_stat.sh
```

## Запуск в Docker (если не хочется ставить bpftrace на хост)
```bash
cd docker
docker compose up --build --abort-on-container-exit
```

> Нужны: `privileged`, доступ к `/sys` и `/lib/modules`.

## Пример нагрузки (чтобы статистика была не нулевая)
В отдельном терминале:
```bash
for i in $(seq 1 50); do (sleep 0.1 &); done
python3 - <<'PY'
import threading, time
def w(): time.sleep(0.05)
ts=[threading.Thread(target=w) for _ in range(100)]
[t.start() for t in ts]
[t.join() for t in ts]
PY
```

Смысл: и фоновые процессы (`sleep &`), и треды (threading).
