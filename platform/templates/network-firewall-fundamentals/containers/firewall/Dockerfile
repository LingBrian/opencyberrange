FROM ubuntu:22.04
ARG APT_MIRROR_URL
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

RUN apt-get update && apt-get install -y --no-install-recommends \
    openssh-server \
    iptables \
    iproute2 \
    tcpdump \
    net-tools \
    sudo \
    procps \
    && rm -rf /var/lib/apt/lists/*

# -- SSH setup -------------------------------------------------------------
RUN mkdir -p /run/sshd

# -- Base analyst user. The entrypoint recreates this from CRED_analyst_* at
#    spawn; the baked default keeps the image runnable standalone.
RUN useradd -m -s /bin/bash analyst && \
    echo 'analyst:M3r1d14n_Fw#' | chpasswd && \
    usermod -aG sudo analyst && \
    echo 'analyst ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/analyst

# -- Flag placeholder (overwritten by start.sh from the FLAG env var) -------
RUN echo 'OCR{tr4ff1c_c0ntr0ll3d}' > /root/flag.txt && \
    chmod 600 /root/flag.txt

# -- Monitor script ---------------------------------------------------------
COPY monitor /usr/local/bin/monitor
RUN chmod +x /usr/local/bin/monitor

# -- Rule checker script ----------------------------------------------------
COPY check-rules /usr/local/bin/check-rules
RUN chmod +x /usr/local/bin/check-rules

# -- Startup script ---------------------------------------------------------
COPY start.sh /start.sh
RUN chmod +x /start.sh

EXPOSE 22

CMD ["/start.sh"]
