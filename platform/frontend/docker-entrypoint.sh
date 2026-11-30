#!/bin/sh
# Auto-detect TLS certificates and swap nginx config accordingly.
# If /etc/nginx/certs/selfsigned.crt exists, use the SSL config.
# Otherwise, serve HTTP-only (Cloudflare Tunnel or dev mode).

set -eu
crt=/etc/nginx/certs/selfsigned.crt
key=/etc/nginx/certs/selfsigned.key
if [ -s "$crt" ] && [ -s "$key" ]; then
    template=nginx-ssl.conf
    echo '[entrypoint] 已加载证书，将启用 HTTPS。'
elif [ -e "$crt" ] || [ -e "$key" ] || [ -L "$crt" ] || [ -L "$key" ]; then
    echo '[entrypoint] TLS 证书与私钥不完整，拒绝降级为明文 HTTP。' >&2
    exit 1
else
    template=nginx.conf
    echo '[entrypoint] 未配置本地证书，使用 HTTP 配置。'
fi
cp "/etc/nginx/ocr-templates/$template" /etc/nginx/conf.d/default.conf

exec nginx -g 'daemon off;'
