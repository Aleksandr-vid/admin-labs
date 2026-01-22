#!/usr/bin/env python3
import socket

HOST = "0.0.0.0"
PORT = 20000

sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.bind((HOST, PORT))
print(f"[udp_echo] listening on {HOST}:{PORT}", flush=True)

while True:
    data, addr = sock.recvfrom(65535)
    # простое эхо
    sock.sendto(data, addr)
