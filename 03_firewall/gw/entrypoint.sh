#!/usr/bin/env bash
set -euo pipefail

log() { echo "[gw] $*"; }

# В docker: первый network -> eth0, второй -> eth1
WAN_IF="${WAN_IF:-eth0}"
MGMT_IF="${MGMT_IF:-eth1}"

WAN_IP="$(ip -4 -o addr show "$WAN_IF" | awk '{print $4}' | cut -d/ -f1)"
MGMT_IP="$(ip -4 -o addr show "$MGMT_IF" | awk '{print $4}' | cut -d/ -f1)"

log "WAN_IF=$WAN_IF WAN_IP=$WAN_IP"
log "MGMT_IF=$MGMT_IF MGMT_IP=$MGMT_IP"

# user for ssh
if ! id -u lab >/dev/null 2>&1; then
  useradd -m -s /bin/bash lab
  echo "lab:lab" | chpasswd
fi

# host keys
ssh-keygen -A >/dev/null 2>&1 || true

# Подставим ListenAddress в sshd_config (чтобы ssh был только по MGMT)
if ! grep -q "^ListenAddress" /etc/ssh/sshd_config; then
  echo "ListenAddress $MGMT_IP" >> /etc/ssh/sshd_config
fi

# dnsmasq слушает только WAN
sed -i "s/^interface=.*/interface=${WAN_IF}/" /etc/dnsmasq.d/lab.conf
sed -i "s/^listen-address=.*/listen-address=${WAN_IP}/" /etc/dnsmasq.d/lab.conf

# Стартуем сервисы
log "starting nginx"
nginx

log "starting dnsmasq"
dnsmasq -k --conf-file=/etc/dnsmasq.conf --no-daemon >/var/log/dnsmasq.log 2>&1 &
DNS_PID=$!

log "starting sshd (listening on $MGMT_IP:22)"
/usr/sbin/sshd -D -e >/var/log/sshd.log 2>&1 &
SSHD_PID=$!

log "starting UDP echo server on 0.0.0.0:20000"
python3 /opt/udp_echo.py >/var/log/udp_echo.log 2>&1 &
UDP_PID=$!

# Применяем firewall после запуска сервисов
export WAN_IF MGMT_IF WAN_IP MGMT_IP
/opt/apply_firewall.sh

log "ready (PIDs: dns=$DNS_PID sshd=$SSHD_PID udp=$UDP_PID)"
# держим контейнер живым
wait -n "$DNS_PID" "$SSHD_PID" "$UDP_PID"
