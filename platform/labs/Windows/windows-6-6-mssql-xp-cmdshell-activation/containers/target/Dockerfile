FROM ubuntu:22.04
ARG APT_MIRROR_URL=http://mirrors.tuna.tsinghua.edu.cn/ubuntu
# OCR_APT_MIRROR_HOOK: handles sources.list and deb822 .sources before apt update.
RUN if [ -n "$APT_MIRROR_URL" ]; then find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i "s@http://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://archive.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@https://security.ubuntu.com/ubuntu@${APT_MIRROR_URL}@g;s@http://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g;s@https://ports.ubuntu.com/ubuntu-ports@${APT_MIRROR_URL}@g" {} +; fi

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC
RUN apt-get update && apt-get install -y mysql-server && rm -rf /var/lib/apt/lists/*

# Configure MySQL for remote access and file reading (override loaded after mysqld.cnf)
RUN printf '[mysqld]\nbind-address = 0.0.0.0\nsecure-file-priv =\ndefault-authentication-plugin = mysql_native_password\n' > /etc/mysql/mysql.conf.d/zzz-override.cnf

# Create remote user and seed flag database
RUN service mysql start && sleep 2 && \
    mysql -e "CREATE USER 'sa'@'%' IDENTIFIED WITH mysql_native_password BY 'password'; GRANT ALL PRIVILEGES ON *.* TO 'sa'@'%'; FLUSH PRIVILEGES;" && \
    mysql -e "CREATE DATABASE target_db; USE target_db; CREATE TABLE secrets (id INT AUTO_INCREMENT PRIMARY KEY, content TEXT); INSERT INTO secrets (content) VALUES ('OCR{mssql_xp_cmdsh3ll}');" && \
    service mysql stop

RUN echo "OCR{mssql_xp_cmdsh3ll}" > /tmp/flag.txt && chmod 644 /tmp/flag.txt
EXPOSE 3306
CMD service mysql start && tail -f /dev/null
