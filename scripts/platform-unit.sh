#!/usr/bin/env bash
# Render only; never send a partial or invalid path into a privileged unit file.
ocr_render_platform_unit() {
    local dir=$1
    [[ $dir == /* && ! $dir =~ [[:cntrl:]] && $dir != *\\* && $dir != *[[:space:]] ]] || return 2
    cat << SVCEOF
[Unit]
Description=OpenCyberRange Docker Compose Platform
Documentation=https://github.com/syntaxoverride/OpenCyberRange
After=docker.service docker.socket
Requires=docker.service
Before=ocr-vpn-firewall.service

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=${dir//%/%%}

ExecStartPre=/bin/bash -c 'for i in \$(seq 1 30); do docker info >/dev/null 2>&1 && exit 0; sleep 1; done; echo "Docker daemon not ready after 30s" >&2; exit 1'
ExecStart=/usr/bin/docker compose up -d --wait
ExecStop=/usr/bin/docker compose down

TimeoutStartSec=120
TimeoutStopSec=60

[Install]
WantedBy=multi-user.target
SVCEOF
}

ocr_install_platform_unit() (
    local dest=/etc/systemd/system/ocr-platform.service tmp
    tmp=$(mktemp /etc/systemd/system/.ocr-platform-XXXXXX) || return 1
    trap 'rm -f -- "$tmp"' EXIT
    ocr_render_platform_unit "$1" > "$tmp" && chmod 644 "$tmp" && mv -fT -- "$tmp" "$dest"
)
