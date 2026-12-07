FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive

# Preseed slapd for financecorp.local domain
RUN echo "slapd slapd/internal/adminpw password admin" | debconf-set-selections && \
    echo "slapd slapd/internal/generated_adminpw password admin" | debconf-set-selections && \
    echo "slapd slapd/password2 password admin" | debconf-set-selections && \
    echo "slapd slapd/password1 password admin" | debconf-set-selections && \
    echo "slapd slapd/domain string financecorp.local" | debconf-set-selections && \
    echo "slapd shared/organization string FinanceCorp" | debconf-set-selections && \
    echo "slapd slapd/backend string MDB" | debconf-set-selections && \
    echo "slapd slapd/purge_database boolean true" | debconf-set-selections && \
    echo "slapd slapd/move_old_database boolean true" | debconf-set-selections && \
    echo "slapd slapd/no_configuration boolean false" | debconf-set-selections

RUN apt-get update && apt-get install -y slapd ldap-utils && rm -rf /var/lib/apt/lists/*

# Load directory seed data (users, groups, OUs)
COPY seed.ldif /tmp/seed.ldif
RUN slapadd -F /etc/ldap/slapd.d -l /tmp/seed.ldif -b "dc=financecorp,dc=local" && \
    chown -R openldap:openldap /var/lib/ldap /etc/ldap/slapd.d

EXPOSE 389
CMD ["slapd", "-d", "0", "-h", "ldap:///"]
