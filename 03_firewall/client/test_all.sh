#!/usr/bin/env bash
set -euo pipefail

GW_WAN_IP="${GW_WAN_IP:-172.18.0.10}"
GW_MGMT_IP="${GW_MGMT_IP:-172.19.0.10}"

echo "== DNS on WAN (should work):"
dig +short @"$GW_WAN_IP" test.lab || true
echo

echo "== HTTP on WAN (should work):"
curl -s --max-time 2 "http://${GW_WAN_IP}/" | head -n 2 || true
echo

echo "== SSH on WAN (should FAIL):"
sshpass -p lab ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 lab@"$GW_WAN_IP" "echo SHOULD_NOT_HAPPEN" && echo "UNEXPECTED: ssh works" || echo "OK: ssh blocked"
echo

echo "== SSH on MGMT (should work):"
sshpass -p lab ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 lab@"$GW_MGMT_IP" "echo SSH_OK"
echo

echo "== UDP redirect MGMT:10000 -> WAN:20000 (should echo message):"
python3 /work/test_udp.py "$GW_MGMT_IP" 10000 "udp-redirect-ok"
