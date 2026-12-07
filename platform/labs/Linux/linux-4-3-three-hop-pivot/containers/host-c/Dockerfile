FROM python:3.11-slim
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://deb.debian.org/debian\([[:space:]]\|$\)@${APT_MIRROR_URL}\1@g;s@https://deb.debian.org/debian\([[:space:]]\|$\)@${APT_MIRROR_URL}\1@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    net-tools \
    && rm -rf /var/lib/apt/lists/*

# ── API application ─────────────────────────────────────────────────
RUN mkdir -p /opt/meridian/core-api

COPY api.py /opt/meridian/core-api/api.py
RUN chmod +x /opt/meridian/core-api/api.py

EXPOSE 8080
CMD ["python3", "/opt/meridian/core-api/api.py"]
