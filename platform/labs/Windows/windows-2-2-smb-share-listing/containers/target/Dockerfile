FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

RUN apt-get update && apt-get install -y samba && rm -rf /var/lib/apt/lists/*

# Configure Samba with multiple shares - flag in share comment (visible during listing)
RUN echo "[global]" > /etc/samba/smb.conf && \
    echo "workgroup = WORKGROUP" >> /etc/samba/smb.conf && \
    echo "server string = Windows Server" >> /etc/samba/smb.conf && \
    echo "security = user" >> /etc/samba/smb.conf && \
    echo "map to guest = Bad User" >> /etc/samba/smb.conf && \
    echo "[public]" >> /etc/samba/smb.conf && \
    echo "comment = Public Share" >> /etc/samba/smb.conf && \
    echo "path = /tmp/public" >> /etc/samba/smb.conf && \
    echo "browseable = yes" >> /etc/samba/smb.conf && \
    echo "guest ok = yes" >> /etc/samba/smb.conf && \
    echo "[data]" >> /etc/samba/smb.conf && \
    echo "comment = Data Share" >> /etc/samba/smb.conf && \
    echo "path = /tmp/data" >> /etc/samba/smb.conf && \
    echo "browseable = yes" >> /etc/samba/smb.conf && \
    echo "guest ok = yes" >> /etc/samba/smb.conf && \
    echo "[backup]" >> /etc/samba/smb.conf && \
    echo "comment = OCR{smb_sh4r3_l1st}" >> /etc/samba/smb.conf && \
    echo "path = /tmp/backup" >> /etc/samba/smb.conf && \
    echo "browseable = yes" >> /etc/samba/smb.conf && \
    echo "guest ok = yes" >> /etc/samba/smb.conf

# Create share directories
RUN mkdir -p /tmp/public /tmp/data /tmp/backup

EXPOSE 445

CMD ["smbd", "-F", "--no-process-group"]
