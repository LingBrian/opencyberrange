#!/usr/bin/env bash
# Exercise the real installer guards in a private scratch directory without Docker/root.
set -eu
repo=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export OCR_PLATFORM_DIR="$tmp/runtime"
unset SUDO_USER
source "$repo/scripts/install-platform.sh"
LOG_FILE="$tmp/install.log"
check_fresh_destination
mkdir -p "$PLATFORM_DIR"
check_fresh_destination
printf 'unchanged\n' > "$PLATFORM_DIR/.env"
if (check_fresh_destination); then echo 'accepted nonempty destination' >&2; exit 1; fi
[[ $(<"$PLATFORM_DIR/.env") == unchanged ]]
# Simulate a pg_dump error after partial stdout. No deploy, manifest or usable dump.
docker() { printf 'partial\n'; return 1; }
if (update_mode); then echo 'accepted incomplete backup' >&2; exit 1; fi
shopt -s nullglob
manifests=("$PLATFORM_DIR"/.backups/*/BACKUP_MANIFEST.txt)
dumps=("$PLATFORM_DIR"/.backups/*/database/labdb.sql)
((${#manifests[@]} == 0 && ${#dumps[@]} == 0))
docker() { printf 'sample dump\n'; }
create_upgrade_backup
[[ $(<"$LAST_UPGRADE_BACKUP/database/labdb.sql") == 'sample dump' && -f "$LAST_UPGRADE_BACKUP/BACKUP_MANIFEST.txt" ]]
printf 'OK: fresh-install guard, failed and successful database dump paths\n'
