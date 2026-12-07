FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC
RUN apt-get update && apt-get install -y samba && rm -rf /var/lib/apt/lists/*
RUN useradd -M -s /bin/false admin && echo "admin:password123" | chpasswd
RUN echo "[global]" > /etc/samba/smb.conf && \
    echo "workgroup = WORKGROUP" >> /etc/samba/smb.conf && \
    echo "security = user" >> /etc/samba/smb.conf && \
    echo "[share1]" >> /etc/samba/smb.conf && \
    echo "path = /tmp/share1" >> /etc/samba/smb.conf && \
    echo "valid users = admin" >> /etc/samba/smb.conf && \
    echo "[share2]" >> /etc/samba/smb.conf && \
    echo "path = /tmp/share2" >> /etc/samba/smb.conf && \
    echo "valid users = admin" >> /etc/samba/smb.conf
RUN printf 'password123\npassword123\n' | smbpasswd -a -s admin
RUN mkdir -p /tmp/share1 /tmp/share2 && \
    echo "OCR{cr3d_r3us3_s4m3}" > /tmp/share2/flag.txt
EXPOSE 445
CMD ["smbd", "-F", "--no-process-group"]