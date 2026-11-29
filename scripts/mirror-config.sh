#!/usr/bin/env bash
# Shared, opt-in build mirror settings. Source this file; it never edits host APT.
ocr_mirror_defaults() {
    MIRROR_REGION="${MIRROR_REGION:-cn}"
    APT_MIRROR_PROVIDER="${APT_MIRROR_PROVIDER:-tuna}"
    case "$MIRROR_REGION" in cn|global) ;; *) echo "镜像模式无效: $MIRROR_REGION" >&2; return 2 ;; esac
    case "$APT_MIRROR_PROVIDER" in tuna|ustc) ;; *) echo "APT 镜像站无效: $APT_MIRROR_PROVIDER" >&2; return 2 ;; esac
    if [ "$MIRROR_REGION" = cn ]; then
        case "$APT_MIRROR_PROVIDER" in
            tuna) _ocr_mirror_host='https://mirrors.tuna.tsinghua.edu.cn' ;;
            ustc) _ocr_mirror_host='https://mirrors.ustc.edu.cn' ;;
        esac
        case "$(uname -m)" in
            aarch64|arm64|armv7l|ppc64le|riscv64|s390x) _ocr_ubuntu_repo=ubuntu-ports ;;
            *) _ocr_ubuntu_repo=ubuntu ;;
        esac
        APT_UBUNTU_MIRROR_URL="${APT_UBUNTU_MIRROR_URL:-${_ocr_mirror_host}/${_ocr_ubuntu_repo}}"
        APT_DEBIAN_MIRROR_URL="${APT_DEBIAN_MIRROR_URL:-${_ocr_mirror_host}/debian}"
        APT_KALI_MIRROR_URL="${APT_KALI_MIRROR_URL:-${_ocr_mirror_host}/kali}"
        PIP_INDEX_URL="${PIP_INDEX_URL:-https://pypi.tuna.tsinghua.edu.cn/simple}"
        NPM_CONFIG_REGISTRY="${NPM_CONFIG_REGISTRY:-https://registry.npmmirror.com}"
    else
        APT_UBUNTU_MIRROR_URL=''
        APT_DEBIAN_MIRROR_URL=''
        APT_KALI_MIRROR_URL=''
        PIP_INDEX_URL="${PIP_INDEX_URL:-https://pypi.org/simple}"
        NPM_CONFIG_REGISTRY="${NPM_CONFIG_REGISTRY:-https://registry.npmjs.org}"
    fi
    export MIRROR_REGION APT_MIRROR_PROVIDER APT_UBUNTU_MIRROR_URL APT_DEBIAN_MIRROR_URL APT_KALI_MIRROR_URL PIP_INDEX_URL NPM_CONFIG_REGISTRY
}
