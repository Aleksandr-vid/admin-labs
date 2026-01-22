# Firewall + nginx + iptables (две сетевые карты)

Стенд сделан на Docker, чтобы быстро поднять «Linux с 2 NIC».

## Схема сетей
- `wan_net`  : 172.18.0.0/24
- `mgmt_net` : 172.19.0.0/24

Контейнер **gw** имеет 2 интерфейса:
- `eth0` (WAN)  : 172.18.0.10
- `eth1` (MGMT) : 172.19.0.10

Клиенты:
- `lab-wan`  в wan_net (172.18.0.20)
- `lab-mgmt` в mgmt_net (172.19.0.20)

## Требования задания (как реализовано)
1) **На первом адаптере (WAN)** блокируется всё входящее, кроме:
   - TCP/80 (nginx)
   - UDP/53 (dnsmasq)

2) **SSH** разрешён **только со второго адаптера (MGMT)** на TCP/22.

3) Весь входящий UDP трафик на порт **10000** второго адаптера перенаправляется (DNAT) на **WAN_IP:20000**.
   Для демонстрации внутри gw работает UDP echo server на 20000/udp.

## Запуск
```bash
docker compose up --build -d
docker compose ps
```

## Проверка (команды)
### 1) Проверить с wan-клиента, что HTTP и DNS доступны
```bash
docker exec -it lab-wan bash -lc '/work/test_all.sh'
```

### 2) Проверить с mgmt-клиента (ssh должен работать + UDP редирект)
```bash
docker exec -it lab-mgmt bash -lc '/work/test_all.sh'
```

Ожидаемое:
- `dig @172.18.0.10 test.lab` → `172.18.0.10`
- `curl http://172.18.0.10` → HTML с `nginx: ok`
- SSH на `172.18.0.10:22` **не проходит**
- SSH на `172.19.0.10:22` проходит (логин `lab`, пароль `lab`)
- UDP на `172.19.0.10:10000` возвращает `udp-redirect-ok`

## Где смотреть правила
```bash
docker exec -it lab-gw bash -lc 'iptables -S; echo; iptables -t nat -S'
```
