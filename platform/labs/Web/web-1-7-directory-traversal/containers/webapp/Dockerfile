FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip \
    && rm -rf /var/lib/apt/lists/*

RUN pip3 install --no-cache-dir flask

# ── Application ──────────────────────────────────────────────────────
RUN mkdir -p /app/docs /app/config

COPY app.py /app/app.py

# Legitimate documentation files
RUN printf 'Pinnacle Cloud Services. Getting Started Guide\n\
================================================\n\nWelcome to Pinnacle Cloud.\n\n\
1. Create your account at portal.pinnacle-cloud.com\n\
2. Generate API keys in Settings > API Access\n\
3. Install the CLI: pip install pinnacle-cli\n' > /app/docs/getting_started.txt && \
    printf 'Pinnacle Cloud API Reference v3.1\n================================\n\n\
POST /api/v3/compute  . Launch instance\n\
GET  /api/v3/instances. List instances\n\
DELETE /api/v3/instances/:id. Terminate\n' > /app/docs/api_reference.txt && \
    printf 'Release Notes. Q3 2024\n======================\n\n\
- Added GPU instance types\n- Improved dashboard performance\n- Fixed billing edge cases\n' > /app/docs/release_notes.txt && \
    printf 'Security Best Practices\n======================\n\n\
- Rotate API keys every 90 days\n- Enable MFA on all accounts\n- Use VPC for production workloads\n' > /app/docs/security_guide.txt

# Token 1. in application config directory
RUN printf '# Pinnacle Cloud internal configuration\napp_version=3.1.7\ntoken=p4th\nregion=us-west-2\n' > /app/config/token.conf

# Token 2. requires full traversal to /root
RUN printf 'tr4v3rs3d\n' > /root/flag.txt && chmod 644 /root/flag.txt

WORKDIR /app
EXPOSE 80
CMD ["python3", "app.py"]
