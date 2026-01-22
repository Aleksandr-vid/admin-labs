# systemd timer для бэкапа

## 1) Куда положить файлы
Скопировать:
- `lab-backup.service` → `/etc/systemd/system/lab-backup.service`
- `lab-backup.timer` → `/etc/systemd/system/lab-backup.timer`

Скрипт `backup_once.sh` удобно положить, например, в `/usr/local/bin/backup_once.sh`.

## 2) Конфиг с путём к каталогу
Создать файл `/etc/lab-backup.env` по шаблону `lab-backup.env.example`:

```ini
TARGET_DIR=/abs/path/to/dir
```

## 3) Включение
```bash
sudo systemctl daemon-reload
sudo systemctl enable --now lab-backup.timer
systemctl list-timers | grep lab-backup
```

## 4) Логи
```bash
journalctl -u lab-backup.service -n 50 --no-pager
```
