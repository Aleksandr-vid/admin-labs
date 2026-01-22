FROM ubuntu:24.04

RUN apt-get update && apt-get install -y --no-install-recommends \
      bpftrace \
      linux-tools-common \
      ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt
COPY run_stat.sh /opt/run_stat.sh
COPY README.md /opt/README.md
RUN chmod +x /opt/run_stat.sh

CMD ["/opt/run_stat.sh"]
