#!/usr/bin/env bash
set -euo pipefail

log() { echo "[fw] $*"; }
die() { echo "[fw] ERROR: $*" >&2; exit 1; }

WAN_IF="${WAN_IF:-eth0}"
MGMT_IF="${MGMT_IF:-eth1}"
WAN_IP="${WAN_IP:-}"
MGMT_IP="${MGMT_IP:-}"

[[ -n "$WAN_IP" && -n "$MGMT_IP" ]] || die "WAN_IP/MGMT_IP not set"

# чистим правила
for t in filter nat mangle; do
  iptables -t "$t" -F || true
  iptables -t "$t" -X || true
done

# политики по умолчанию
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT

# базовое
iptables -A INPUT -i lo -j ACCEPT
iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# --- Требования задания ---

# 1) Первый адаптер: блокировать всё кроме TCP:80 и UDP:53
iptables -A INPUT -i "$WAN_IF" -p tcp --dport 80 -j ACCEPT
iptables -A INPUT -i "$WAN_IF" -p udp --dport 53 -j ACCEPT

# 2) SSH разрешён только со второго адаптера
iptables -A INPUT -i "$MGMT_IF" -p tcp --dport 22 -j ACCEPT

# 3) UDP:10000 на втором -> UDP:20000 на первом
# DNAT меняет dst на WAN_IP:20000, пакет всё ещё приходит через MGMT_IF (поэтому accept делаем по интерфейсу MGMT_IF).
iptables -t nat -A PREROUTING -i "$MGMT_IF" -p udp --dport 10000 -j DNAT --to-destination "${WAN_IP}:20000"
iptables -A INPUT -i "$MGMT_IF" -p udp -d "$WAN_IP" --dport 20000 -j ACCEPT

log "iptables rules applied"
iptables -S
iptables -t nat -S
