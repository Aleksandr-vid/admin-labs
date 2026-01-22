FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
      iproute2 iptables procps \
      nginx dnsmasq \
      openssh-server \
      python3 ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# nginx site
COPY nginx/site.conf /etc/nginx/conf.d/default.conf
COPY nginx/index.html /var/www/html/index.html

# dnsmasq config (локальный ответ, без форвардинга наружу)
COPY dnsmasq.conf /etc/dnsmasq.d/lab.conf

# ssh
COPY sshd_config /etc/ssh/sshd_config

# UDP echo server + firewall scripts
COPY udp_echo.py /opt/udp_echo.py
COPY apply_firewall.sh /opt/apply_firewall.sh
COPY entrypoint.sh /entrypoint.sh

RUN chmod +x /opt/apply_firewall.sh /entrypoint.sh

EXPOSE 80 53/udp 22 20000/udp
ENTRYPOINT ["/entrypoint.sh"]
