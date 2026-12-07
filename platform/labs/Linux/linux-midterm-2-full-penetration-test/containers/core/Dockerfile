FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

RUN apt-get update && apt-get install -y --no-install-recommends \
    openssh-server findutils \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /run/sshd

# ── Deploy user (pivot target) ───────────────────────────────────────
RUN useradd -m -s /bin/bash deploy && \
    echo 'deploy:N3xus_D3pl0y#' | chpasswd

# Marker 2. accessible as deploy
RUN printf '3sc4l4t3\n' > /home/deploy/marker2.txt && \
    chown deploy:deploy /home/deploy/marker2.txt

# ── SUID misconfiguration for privesc ────────────────────────────────
RUN chmod u+s /usr/bin/find

# Marker 3. requires root (via SUID find)
RUN printf '0wn3d\n' > /root/marker3.txt && chmod 600 /root/marker3.txt

EXPOSE 22
CMD ["/usr/sbin/sshd", "-D"]
