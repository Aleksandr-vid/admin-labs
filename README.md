# Лабораторные — Администрирование ИС (вариант без копипаста)

Проект разбит на 4 части (по пунктам задания):

1. **01_ipmask/** — нормализация `IP[/mask]` → `IP/prefix`
2. **02_backup/** — бэкап каталога + вариант на `cron` и `systemd timer`
3. **03_firewall/** — стенд с двумя сетевыми интерфейсами (Docker) + `nginx` и `iptables`
4. **04_ebpf/** — сбор статистики по созданию процессов/тредов через eBPF (bpftrace) за 10 минут

> Все скрипты писались в другом стиле и с другой логикой, чем «типовые» решения: больше проверок, атомарные операции, и отдельные README с тест-кейсами.

---

## Быстрый старт

### 1) IP/маска
```bash
cd 01_ipmask
./ip_norm.sh 192.168.0.1
./ip_norm.sh 10.0.5.7/16
./ip_norm.sh 10.0.5.7/255.255.0.0
```

### 2) Бэкап
```bash
cd 02_backup
./backup_once.sh /abs/path/to/dir
```
Интеграции через cron/systemd — см. `02_backup/README.md`.

### 3) Firewall стенд
```bash
cd 03_firewall
docker compose up --build -d
docker compose ps
```
Тесты и ожидаемое поведение — см. `03_firewall/README.md`.

### 4) eBPF статистика
См. `04_ebpf/README.md`. Основной запуск:
```bash
sudo ./04_ebpf/run_stat.sh
```

---

## Замечания
- Для `systemd` файлы из `02_backup/systemd/` предполагают установку в `/etc/systemd/system/`.
- Для eBPF нужен Linux с включёнными BPF-функциями + `bpftrace` (или docker-вариант из `04_ebpf/docker/`).
