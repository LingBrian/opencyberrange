#!/usr/bin/env bash
# generate-self-signed-cert.sh — Create a self-signed TLS certificate for LAN deployments.
#
# Usage:
#   sudo bash scripts/generate-self-signed-cert.sh [HOSTNAME_OR_IP]
#
# If no argument is given, the script auto-detects the server's primary IP.
# Certificates are written to platform/certs/ and picked up by docker-compose
# via a volume mount. Restart the frontend container after generating:
#
#   cd platform && docker compose up -d frontend
#
set -euo pipefail

# Where the frontend compose mounts /etc/nginx/certs from. The caller sets
# OCR_CERT_DIR to the platform dir's certs/; default keeps standalone use
# working. Do not fall back to the current directory -- that silently wrote
# the cert wherever the script happened to run and HTTPS never came up.
CERT_DIR="${OCR_CERT_DIR:-$(cd "$(dirname "$0")/.." && pwd)/platform/certs}"
umask 077
mkdir -p "$CERT_DIR"
for existing in "$CERT_DIR/selfsigned.key" "$CERT_DIR/selfsigned.crt"; do
    if [[ -e $existing || -L $existing ]]; then
        echo '证书或私钥已存在；未覆盖。若需轮换，请先备份，在独立空目录生成并核对新证书。' >&2
        exit 1
    fi
done

# Determine hostname / IP
if [ -n "${1:-}" ]; then
    HOSTNAME="$1"
else
    HOSTNAME=$(hostname -I 2>/dev/null | awk '{print $1}')
    if [ -z "$HOSTNAME" ]; then
        echo "错误：无法自动检测服务器 IP，请作为参数传入：" >&2
        echo "  sudo bash scripts/generate-self-signed-cert.sh 192.168.1.50" >&2
        exit 1
    fi
fi

# Do not interpolate arbitrary config directives into the OpenSSL template.
source "$(dirname "$0")/network-address.sh"
if ! ocr_is_ipv4 "$HOSTNAME"; then
    if [[ $HOSTNAME =~ ^[0-9.]+$ || ${#HOSTNAME} -gt 253 || ! $HOSTNAME =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*$ ]]; then
        echo '无效的证书名称，请指定 IPv4 地址或 DNS 主机名。' >&2; exit 2
    fi
fi
echo "正在为 $HOSTNAME 生成自签名 TLS 证书"

# Create OpenSSL config with SAN (browsers require SAN, not just CN)
scratch=$(mktemp -d "$CERT_DIR/.tls-XXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
OPENSSL_CNF="$scratch/openssl.cnf"
cat > "$OPENSSL_CNF" <<SSLEOF
[req]
default_bits       = 2048
prompt             = no
default_md         = sha256
distinguished_name = dn
x509_extensions    = v3_ext

[dn]
CN = $HOSTNAME
O  = OpenCyberRange
OU = Self-Signed

[v3_ext]
subjectAltName      = @alt_names
basicConstraints    = critical, CA:FALSE
keyUsage            = digitalSignature, keyEncipherment
extendedKeyUsage    = serverAuth

[alt_names]
DNS.1 = $HOSTNAME
DNS.2 = localhost
IP.1  = $HOSTNAME
IP.2  = 127.0.0.1
SSLEOF

# If HOSTNAME is not an IP, remove the IP.1 line to avoid openssl error
if ! echo "$HOSTNAME" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$'; then
    sed -i '/^IP\.1/d' "$OPENSSL_CNF"
fi

openssl req -x509 -nodes -days 365 \
    -newkey rsa:2048 \
    -keyout "$scratch/key" \
    -out "$scratch/crt" \
    -config "$OPENSSL_CNF" 2>/dev/null

chmod 644 "$scratch/crt"
ln -T -- "$scratch/key" "$CERT_DIR/selfsigned.key"
ln -T -- "$scratch/crt" "$CERT_DIR/selfsigned.crt"

echo ""
echo "证书已写入："
echo "  $CERT_DIR/selfsigned.crt"
echo "  $CERT_DIR/selfsigned.key"
echo ""
echo "后续步骤："
echo "  在实际部署目录运行：docker compose up -d --no-deps --force-recreate frontend"
echo ""
echo "前端将在 443 端口提供 HTTPS，并将 HTTP 重定向到 HTTPS。"
openssl x509 -in "$CERT_DIR/selfsigned.crt" -noout -sha256 -fingerprint
echo "请通过独立可信通道核对客户端看到的 SHA-256 指纹，再决定是否信任证书。不要直接忽略浏览器告警，也不要分发私钥。"
