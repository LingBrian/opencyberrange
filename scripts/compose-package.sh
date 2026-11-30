#!/usr/bin/env bash
# Call with the appropriate APT invocation, e.g. apt-get or sudo apt-get.
ocr_install_compose_plugin() {
    local pkg candidate
    for pkg in docker-compose-v2 docker-compose-plugin docker-compose; do
        if [[ $pkg == docker-compose ]]; then
            candidate=$(LC_ALL=C apt-cache policy "$pkg" | awk '/Candidate:/ {print $2}') || continue
            candidate=${candidate#*:}
            [[ $candidate =~ ^([2-9]|[1-9][0-9]+)\. ]] || continue
        fi
        if "$@" install -y "$pkg" && docker compose version >/dev/null 2>&1; then return 0; fi
    done
    return 1
}
