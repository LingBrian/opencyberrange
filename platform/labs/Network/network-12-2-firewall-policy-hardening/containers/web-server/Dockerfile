FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

RUN apt-get update && apt-get install -y --no-install-recommends \
    apache2 \
    ssl-cert \
    netcat-openbsd \
    && rm -rf /var/lib/apt/lists/*

# -- Enable SSL module and default SSL site ---------------------------------
RUN a2enmod ssl && a2ensite default-ssl

# -- Company intranet page --------------------------------------------------
COPY index.html /var/www/html/index.html

# -- Listeners on suspicious ports (so nmap shows them as open) -------------
# These simulate services that should NOT be reachable through the firewall
COPY start.sh /start.sh
RUN chmod +x /start.sh

EXPOSE 80 443 22 3306 4444 8080

CMD ["/start.sh"]
