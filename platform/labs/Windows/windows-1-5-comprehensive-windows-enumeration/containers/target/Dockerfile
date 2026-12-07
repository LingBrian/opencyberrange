FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

RUN apt-get update && apt-get install -y \
    samba \
    xrdp \
    slapd \
    ldap-utils \
    && rm -rf /var/lib/apt/lists/*

# Configure Samba - Flag embedded in server string for enumeration discovery
# Students find flag by running: smbclient -L //<ip> -N
RUN echo "[global]" > /etc/samba/smb.conf && \
    echo "workgroup = FINANCECORP" >> /etc/samba/smb.conf && \
    echo "server string = Windows Server 2019 DC - Comprehensive Enum Complete: OCR{c0mpr3h3ns1v3_3num}" >> /etc/samba/smb.conf && \
    echo "netbios name = WIN-DC01" >> /etc/samba/smb.conf && \
    echo "security = user" >> /etc/samba/smb.conf && \
    echo "map to guest = Bad User" >> /etc/samba/smb.conf && \
    echo "log level = 0" >> /etc/samba/smb.conf && \
    echo "log file = /dev/null" >> /etc/samba/smb.conf

EXPOSE 445 139 3389 389

CMD service smbd start && service xrdp start && /usr/sbin/slapd -h "ldap:///" -g openldap -u openldap -d 0
