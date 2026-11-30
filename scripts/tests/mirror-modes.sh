#!/usr/bin/env bash
# Offline functional check. No changes to host, Docker or package-manager settings.
set -euo pipefail
script=$(cd "$(dirname "$0")/.." && pwd)/mirror-config.sh
source "$script"
keys=(APT_UBUNTU_MIRROR_URL APT_DEBIAN_MIRROR_URL APT_KALI_MIRROR_URL DOCKER_CE_APT_URL PIP_INDEX_URL NPM_CONFIG_REGISTRY)
unset MIRROR_REGION APT_MIRROR_PROVIDER
for k in "${keys[@]}"; do unset "$k" "_OCR_GENERATED_$k"; done
uname() { printf '%s\n' aarch64; }
ocr_mirror_defaults
[[ $APT_UBUNTU_MIRROR_URL == http://mirrors.tuna.tsinghua.edu.cn/ubuntu-ports ]]
APT_MIRROR_PROVIDER=ustc; ocr_mirror_defaults
[[ $APT_DEBIAN_MIRROR_URL == http://mirrors.ustc.edu.cn/debian ]]
[[ $DOCKER_CE_APT_URL == https://mirrors.ustc.edu.cn/docker-ce/linux/debian ]]
MIRROR_REGION=global; ocr_mirror_defaults
[[ -z $APT_UBUNTU_MIRROR_URL && -z $APT_DEBIAN_MIRROR_URL && -z $APT_KALI_MIRROR_URL ]]
[[ $DOCKER_CE_APT_URL == https://download.docker.com/linux/debian && $PIP_INDEX_URL == https://pypi.org/simple && $NPM_CONFIG_REGISTRY == https://registry.npmjs.org ]]
MIRROR_REGION=cn; ocr_mirror_defaults
[[ $APT_KALI_MIRROR_URL == http://mirrors.ustc.edu.cn/kali && $NPM_CONFIG_REGISTRY == https://registry.npmmirror.com ]]
# Override each URL after initialization. Preserve overrides across repeated
# sourcing, process boundaries and profile changes, even on a default collision.
for k in "${keys[@]}"; do export "$k=https://mirror.example:8443/custom/"; done
PIP_INDEX_URL=https://pypi.org/simple
MIRROR_REGION=global; source "$script"; ocr_mirror_defaults
bash -euc 'source "$1"; MIRROR_REGION=cn; ocr_mirror_defaults; [[ $PIP_INDEX_URL == https://pypi.org/simple && $APT_DEBIAN_MIRROR_URL == https://mirror.example:8443/custom/ ]]' _ "$script"
for k in "${keys[@]}"; do [[ $k == PIP_INDEX_URL || ${!k} == https://mirror.example:8443/custom/ ]]; unset "$k"; done
MIRROR_REGION=cn; ocr_mirror_defaults
bash -euc 'source "$1"; MIRROR_REGION=global; ocr_mirror_defaults; [[ -z $APT_KALI_MIRROR_URL && $NPM_CONFIG_REGISTRY == https://registry.npmjs.org ]]' _ "$script"
for port in 0 00000 65536 99999; do
    if (PIP_INDEX_URL="https://[::1]:$port/simple"; ocr_mirror_defaults) >/dev/null 2>&1; then exit 1; fi
done
for port in 1 8443 65535; do
    (NPM_CONFIG_REGISTRY="https://mirror.example:$port/npm/"; ocr_mirror_defaults; [[ $NPM_CONFIG_REGISTRY == "https://mirror.example:$port/npm/" ]])
done
for k in "${keys[@]}" MIRROR_REGION APT_MIRROR_PROVIDER; do
    out=$( (export "$k=https://private:do-not-print@example.org/pkg"; set -x; ocr_mirror_defaults) 2>&1 ) && exit 1
    [[ $out != *do-not-print* ]]
done
printf 'OK: cn/global, providers, official defaults, overrides, child processes and redaction\n'
