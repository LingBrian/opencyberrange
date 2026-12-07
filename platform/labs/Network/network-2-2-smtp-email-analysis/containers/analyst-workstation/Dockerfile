FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

RUN apt-get update && apt-get install -y --no-install-recommends \
    openssh-server \
    python3 \
    python3-pip \
    binutils \
    && rm -rf /var/lib/apt/lists/*

# Install scapy for PCAP generation
RUN pip3 install --no-cache-dir scapy

# Create SSH directory
RUN mkdir -p /var/run/sshd

# Create analyst user
RUN useradd -m -s /bin/bash analyst && \
    echo "analyst:MediCare2024#" | chpasswd

# Create captures directory
RUN mkdir -p /home/analyst/captures && \
    chown analyst:analyst /home/analyst/captures

# Copy PCAP generation script
COPY generate_smtp_pcap.py /tmp/generate_smtp_pcap.py

# Generate the PCAP file
RUN python3 /tmp/generate_smtp_pcap.py /home/analyst/captures/email-exfiltration.pcap && \
    chown analyst:analyst /home/analyst/captures/email-exfiltration.pcap

# Configure SSH
RUN echo "PermitRootLogin no" >> /etc/ssh/sshd_config && \
    echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config

# Create flag file
RUN echo "OCR{smtp_d4t4_3xf1ltr4t10n}" > /root/flag.txt

EXPOSE 22

CMD ["/usr/sbin/sshd", "-D", "-e"]
