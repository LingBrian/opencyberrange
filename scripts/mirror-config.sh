#!/usr/bin/env bash
# Source this file; it never edits host APT. Explicit nonempty URLs override
# either profile. Unset a URL (or set it empty) to resume profile defaults.
ocr_mirror_defaults() {
    # Validation must not print credential-bearing inputs, even under bash -x.
    local tracing=0 rc=0
    case $- in *x*) set +x; tracing=1 ;; esac
    _ocr_resolve_mirrors || rc=$?
    if ((tracing)); then set -x; fi
    return "$rc"
}

_ocr_resolve_mirrors() {
    local region=${MIRROR_REGION:-cn} provider=${APT_MIRROR_PROVIDER:-tuna}
    local host repo=ubuntu key marker value i
    local -a keys=(APT_UBUNTU_MIRROR_URL APT_DEBIAN_MIRROR_URL APT_KALI_MIRROR_URL DOCKER_CE_APT_URL PIP_INDEX_URL NPM_CONFIG_REGISTRY)
    local -a defaults values generated
    case "$region" in cn|global) ;; *) echo '镜像模式无效（应为 cn 或 global）' >&2; return 2 ;; esac
    case "$provider" in
        tuna) host=mirrors.tuna.tsinghua.edu.cn ;;
        ustc) host=mirrors.ustc.edu.cn ;;
        *) echo 'APT 镜像站无效（应为 tuna 或 ustc）' >&2; return 2 ;;
    esac
    if [[ $region == cn ]]; then
        case "$(uname -m)" in aarch64|arm64|armv7l|ppc64le|riscv64|s390x) repo=ubuntu-ports ;; esac
        defaults=("http://$host/$repo" "http://$host/debian" "http://$host/kali" "https://$host/docker-ce/linux/debian" https://pypi.tuna.tsinghua.edu.cn/simple https://registry.npmmirror.com)
    else
        defaults=('' '' '' https://download.docker.com/linux/debian https://pypi.org/simple https://registry.npmjs.org)
    fi

    # Only remember values we generated, never private overrides. Export these
    # markers so the installer and its child scripts share the same provenance.
    # Validate before updating any variable; .env and APT substitution consumers
    # need plain HTTP(S) base URLs, not credentials, query strings or shell code.
    local base_url='^https?://([A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?|\[[0-9A-Fa-f:]+\])(:[0-9]{1,5})?(/[A-Za-z0-9._~+%/-]*)?$'
    for i in "${!keys[@]}"; do
        key=${keys[i]}; marker=_OCR_GENERATED_$key; value=${!key-}
        if [[ -z $value || ( -v $marker && $value == "${!marker-}" ) ]]; then
            values[i]=${defaults[i]}; generated[i]=1
        elif [[ $value =~ $base_url ]]; then
            # The optional port capture includes ':'. Use base 10 (not shell octal).
            local port=${BASH_REMATCH[3]#:}
            if [[ -n $port ]] && ((10#$port < 1 || 10#$port > 65535)); then
                printf '无效的 %s：镜像服务端口必须为 1–65535。\n' "$key" >&2
                return 2
            fi
            values[i]=$value; generated[i]=0
        else
            printf '无效的 %s：请提供不含凭据、查询参数或片段的 HTTP(S) 镜像地址。\n' "$key" >&2
            return 2
        fi
    done
    export MIRROR_REGION="$region" APT_MIRROR_PROVIDER="$provider"
    for i in "${!keys[@]}"; do
        key=${keys[i]}; marker=_OCR_GENERATED_$key
        export "$key=${values[i]}"
        if [[ ${generated[i]} == 1 ]]; then export "$marker=${values[i]}"; else unset "$marker"; fi
    done
}
