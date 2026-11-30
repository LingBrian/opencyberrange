#!/usr/bin/env bash
# Isolate the installer function from top-level host changes; no apt or daemon calls.
set -eu
source "$(dirname "$0")/../compose-package.sh"
source <(awk '/^phase_1_packages\(\) \{/ {emit=1} emit {print} emit && /^}/ {exit}' "$(dirname "$0")/../setup-range-server.sh")
header(){ :; }; log(){ :; }; warn(){ :; }; info(){ :; }; die(){ exit 9; }; ocr_report_capacity(){ :; }; ocr_report_docker_disk(){ :; }; PLATFORM_DIR=/tmp
wg(){ :; }; apt-cache(){ echo "Candidate: $mock_candidate"; }; docker(){ if [[ $1 == --version ]]; then return 0; fi; [[ $installed == yes ]]; }; dpkg-query(){ echo 'deinstall ok config-files'; }
apt-get(){ case ${*: -1} in docker-compose-plugin|docker-compose-v2) return 1 ;; docker-compose) installed=yes ;; python3-venv) return "$venv" ;; iptables-persistent) persist=yes ;; esac; return 0; }
installed=no; persist=no; venv=0; mock_candidate=2:2.26.1-1; phase_1_packages; [[ $installed == yes && $persist == yes ]]
installed=no; mock_candidate=1.29.2; if (phase_1_packages); then exit 1; fi
installed=yes; venv=1; if (phase_1_packages); then exit 1; fi
sudo(){ "$@"; }; installed=no; mock_candidate=2.26.1; ocr_install_compose_plugin sudo apt-get; [[ $installed == yes ]]
# APT success is not enough if the Docker CLI still cannot load its plugin.
installed=no; apt-get(){ return 0; }; if ocr_install_compose_plugin sudo apt-get; then exit 1; fi
echo 'OK: distro plugin fallback, v1 rejection, residual package state and venv failure'
