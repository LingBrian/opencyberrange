#!/usr/bin/env bash
# Shared rules for core platform service trees (not the lab build system).
copy_core_context() (
    set -o pipefail
    local src=$1 dst=$2 mode=${3:-fresh} entry
    local -a rules=() excluded=(node_modules dist .git .venv venv __pycache__ .pytest_cache .env '.env.*' .npmrc .netrc .pypirc pip.ini pip.conf)
    case $mode in fresh|update) ;; update-frontend) excluded+=(wiki) ;; *) return 2 ;; esac
    for entry in "${excluded[@]}"; do rules+=("--exclude=$entry"); done
    if [[ $mode != fresh ]] && command -v rsync >/dev/null; then
        # Exclusions protect the destination as well (no --delete-excluded).
        rsync -rlpt --delete "${rules[@]}" -- "$src/" "$dst/"
    else
        tar -C "$src" "${rules[@]}" -cf - . | tar -C "$dst" -xf -
    fi
)
