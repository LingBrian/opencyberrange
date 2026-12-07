FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC
RUN apt-get update && apt-get install -y openssh-server python3 && rm -rf /var/lib/apt/lists/*
RUN useradd -m -s /bin/bash admin && echo "admin:password123" | chpasswd
RUN echo "OCR{w1nrm_3num}" > /home/admin/flag.txt
RUN mkdir /var/run/sshd

# WinRM simulation HTTP server (responds with Microsoft-HTTPAPI headers)
COPY winrm-simulator.py /usr/local/bin/winrm-simulator.py
RUN chmod +x /usr/local/bin/winrm-simulator.py

# Startup script runs SSH + WinRM simulators on ports 5985/5986
COPY start-services.sh /start-services.sh
RUN chmod +x /start-services.sh

EXPOSE 22 5985 5986
CMD ["/start-services.sh"]
