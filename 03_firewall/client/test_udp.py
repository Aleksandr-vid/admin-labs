#!/usr/bin/env python3
import socket, sys

ip = sys.argv[1] if len(sys.argv) > 1 else "172.19.0.10"
port = int(sys.argv[2]) if len(sys.argv) > 2 else 10000
msg = (sys.argv[3] if len(sys.argv) > 3 else "hello-from-client").encode()

s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.settimeout(2.0)
s.sendto(msg, (ip, port))
data, addr = s.recvfrom(65535)
print(data.decode(errors="replace"))
