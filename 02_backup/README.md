# Бэкап каталога (каждые 5 минут)

## 1) Ручной запуск одного бэкапа
```bash
./backup_once.sh /abs/path/to/dir
```

Скрипт:
- ругается, если путь относительный
- ругается, если аргумент не каталог
- создаёт архив `dir-YYYY-MM-DD-HH:MM.tgz`
- делает создание **атомарно** (`.partial` → `mv`)

Каталог для архивов выбирается автоматически (см. help внутри скрипта).

---

## 2) Простой «демон» без cron/systemd
```bash
./backup_daemon.sh /abs/path/to/dir
```

---

## 3) Вариант на cron
Файл-шаблон: `cron/backup.cron.example`

---

## 4) Вариант на systemd timer
См. `systemd/README.md`
