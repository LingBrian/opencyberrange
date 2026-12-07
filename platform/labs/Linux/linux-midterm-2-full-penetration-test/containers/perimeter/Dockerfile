FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip iputils-ping \
    && rm -rf /var/lib/apt/lists/*

RUN pip3 install --no-cache-dir flask

# ── Web application with command injection ───────────────────────────
RUN mkdir -p /var/www/nexus-app /opt/nexus/assessment

RUN printf 'APP_NAME=Nexus Dynamics Platform\n\
APP_ENV=production\n\
API_VERSION=4.1.2\n\
\n\
CORE_SSH_HOST=nexus-core\n\
CORE_SSH_USER=deploy\n\
CORE_SSH_PASS=N3xus_D3pl0y#\n\
CORE_SSH_PORT=22\n\
\n\
DB_HOST=db.internal.nexus\n\
DB_NAME=nexus_prod\n' > /var/www/nexus-app/.env

# Marker 1
RUN printf 'br34ch\n' > /opt/nexus/assessment/marker1.txt

COPY app.py /var/www/nexus-app/app.py

WORKDIR /var/www/nexus-app
EXPOSE 80
CMD ["python3", "app.py"]
