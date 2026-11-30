#!/usr/bin/env bash
# Read-only preflight. Check the deployment filesystem even before the directory exists.
ocr_report_capacity() {
    local dest=$1 path cores arch os memory disk
    path=$dest
    while [[ ! -d $path ]]; do path=$(dirname -- "$path") || return 1; done
    cores=$(nproc 2>/dev/null) || cores=''
    arch=$(uname -m 2>/dev/null) || arch=''
    os=$( ( . /etc/os-release && printf '%s' "${PRETTY_NAME:-}" ) 2>/dev/null) || os=''
    memory=$(awk '$1=="MemAvailable:" {print int($2/1024); exit}' /proc/meminfo 2>/dev/null) || memory=''
    disk=$(LC_ALL=C df -Pk -- "$path" 2>/dev/null | awk 'NR==2 {print int($4/1024)}') || disk=''
    printf '宿主机：%s；架构：%s；可用逻辑 CPU：%s\n' "${os:-未知}" "${arch:-未知}" "${cores:-未知}"
    printf '当前可用内存：%s MiB；部署目录所在文件系统剩余空间：%s MiB\n' "${memory:-未知}" "${disk:-未知}"
    if [[ $memory =~ ^[0-9]+$ ]] && ((memory < 2048)); then
        printf '警告：当前可用内存不足 2 GiB，建议释放内存后再构建。\n' >&2
    fi
    if [[ $disk =~ ^[0-9]+$ ]] && ((disk < 10240)); then
        printf '警告：部署目录所在文件系统剩余空间不足 10 GiB，请先核对磁盘余量。\n' >&2
    fi
    printf '这些数值不是容量保证。Docker 数据目录可能位于另一文件系统。\n'
}

ocr_report_docker_disk() {
    local endpoint root disk
    endpoint=${DOCKER_HOST:-}
    if [[ -z $endpoint || -n ${DOCKER_CONTEXT:-} ]]; then
        endpoint=$(docker context inspect --format '{{.Endpoints.docker.Host}}' 2>/dev/null) || endpoint=''
    fi
    if [[ $endpoint == unix://* ]]; then
        root=$(docker info --format '{{.DockerRootDir}}' 2>/dev/null) || root=''
        if [[ $root == /* && -d $root ]]; then
            disk=$(LC_ALL=C df -Pk -- "$root" | awk 'NR==2 {print int($4/1024)}') || disk=''
            if [[ $disk =~ ^[0-9]+$ ]]; then
                printf 'Docker 数据目录 %s 所在文件系统剩余：%s MiB\n' "$root" "$disk"
                if ((disk < 10240)); then printf '警告：Docker 数据目录余量不足 10 GiB，请先核对镜像与缓存占用。\n' >&2; fi
                return 0
            fi
        fi
    fi
    printf '未确认本地 Docker 数据目录余量，请在守护进程所在主机检查。\n'
}
