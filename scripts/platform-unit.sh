#!/usr/bin/env bash
# Render only; never send a partial or invalid path into a privileged unit file.
ocr_validate_runtime_dir() {
    local dir=$1
    if [[ $dir != /* || $dir =~ ^/+$ || $dir =~ [[:cntrl:]] || $dir == *\\* || $dir == *[[:space:]] || /${dir#/}/ == */../* || /${dir#/}/ == */./* ]]; then
        printf 'OCR_PLATFORM_DIR 必须是明确的绝对部署目录，不能使用根目录、相对路径组件、控制字符、反斜杠或尾随空白。\n' >&2
        return 2
    fi
    # Check each existing component, including dangling links and a final slash.
    local current='' part
    local -a parts
    IFS=/ read -r -a parts <<< "$dir"
    for part in "${parts[@]}"; do
        [[ -n $part ]] || continue
        current+=/$part
        if [[ -L $current || ( -e $current && ! -d $current ) ]]; then
            printf '部署路径经过符号链接或非目录。请使用实际目录的绝对路径。\n' >&2
            return 2
        fi
    done
}

ocr_render_platform_unit() {
    local dir=$1
    ocr_validate_runtime_dir "$dir" || return 2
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
