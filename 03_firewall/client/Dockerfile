FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
      curl dnsutils iproute2 iputils-ping \
      netcat-openbsd openssh-client sshpass python3 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /work
COPY test_udp.py /work/test_udp.py
COPY test_all.sh /work/test_all.sh
RUN chmod +x /work/test_all.sh

CMD ["bash", "-lc", "sleep infinity"]
