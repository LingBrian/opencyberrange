FROM python:3.11-slim AS base
ARG APT_MIRROR_URL
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://deb.debian.org/debian\([[:space:]]\|$\)@${APT_MIRROR_URL}\1@g;s@https://deb.debian.org/debian\([[:space:]]\|$\)@${APT_MIRROR_URL}\1@g" {} +; fi

# The security archive is distinct from the package mirror. Keep upstream and
# use authenticated HTTPS (this Python base already contains CA certificates).
RUN find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i 's@http://deb.debian.org/debian-security@https://deb.debian.org/debian-security@g' {} +
WORKDIR /app

# UTC fallback; Compose can provide the deployment's local time zone.
ENV TZ=UTC

# Use the same Python ABI and distro in both stages. Keep gcc out of runtime.
FROM base AS python-deps
RUN apt-get update && apt-get install -y --no-install-recommends gcc && rm -rf /var/lib/apt/lists/*
COPY requirements.txt .
ARG TARGETARCH
ARG PIP_INDEX_URL=https://pypi.org/simple
RUN --mount=type=cache,id=ocr-api-pip-${TARGETARCH},target=/root/.cache/pip,sharing=locked \
    python -m venv /opt/ocr-venv && /opt/ocr-venv/bin/pip install -r requirements.txt

FROM base AS runtime
# Install system dependencies including Docker CLI
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    postgresql-client \
    curl \
    gnupg \
    tzdata \
    && rm -rf /var/lib/apt/lists/*

# Install Docker CLI (for managing lab containers)
ARG DOCKER_CE_APT_URL=https://download.docker.com/linux/debian
RUN curl --retry 2 --max-time 45 -fsSLo /tmp/docker.asc "${DOCKER_CE_APT_URL}/gpg" && \
    test "$(gpg --show-keys --with-colons /tmp/docker.asc | awk -F: '/^pub:/ {primary=1} /^fpr:/ && primary {print $10; primary=0}')" = 9DC858229FC7DD38854AE2D88D81803C0EBFCD88 && \
    gpg --batch --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg /tmp/docker.asc && rm /tmp/docker.asc && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] ${DOCKER_CE_APT_URL} $(. /etc/os-release && echo $VERSION_CODENAME) stable" > /etc/apt/sources.list.d/docker.list && \
    apt-get update && \
    apt-get install -y --no-install-recommends docker-ce-cli docker-compose-plugin docker-buildx-plugin && \
    rm -rf /var/lib/apt/lists/*

COPY --from=python-deps /opt/ocr-venv /opt/ocr-venv
ENV PATH="/opt/ocr-venv/bin:${PATH}"

# Copy application code
COPY . /app/

# Expose port
EXPOSE 8000

# Run the application
# Workers auto-scale: (2 × CPU cores) + 1, capped at 9 to leave headroom for lab containers
CMD ["sh", "-c", "CORES=$(nproc); W=$(( (CORES * 2) + 1 )); [ $W -gt 9 ] && W=9; [ \"${LOW_RESOURCE_MODE:-false}\" = true ] && W=1; echo \"Starting uvicorn with $W workers ($CORES cores)\"; exec uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers $W"]
