#!/usr/bin/env bash
# Shared rules for core platform service trees (not the lab build system).
# Stage a complete executable before replacing the entrypoint. A failed update
# leaves the previous copy usable; never traverse a custom symlinked db directory.
copy_db_entrypoint() (
    local src=$1 dst=$2 tmp
    [[ -f $src && -s $src && ! -L $src && ! -L $dst ]] || return 1
    mkdir -p -- "$dst" || return 1
    tmp=$(mktemp "$dst/.db-entrypoint-XXXXXX") || return 1
    trap 'rm -f -- "$tmp"' EXIT
    install -m 0755 -- "$src" "$tmp" && bash -n "$tmp" && mv -fT -- "$tmp" "$dst/ensure-db-password.sh"
)

copy_core_context() (
    set -o pipefail
    local src=$1 dst=$2 mode=${3:-fresh} entry
    # Refuse overlapping trees: tar could recursively archive its own output,
    # and rsync --delete must never target the source or one of its parents.
    [[ -d $src && -d $dst && ! -L $src && ! -L $dst ]] || return 1
    src=$(cd -- "$src" && pwd -P) || return 1
    dst=$(cd -- "$dst" && pwd -P) || return 1
    [[ $src != / && $dst != / && $src != "$dst" && $src != "$dst/"* && $dst != "$src/"* ]] || return 1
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
