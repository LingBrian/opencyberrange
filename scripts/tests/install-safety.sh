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
# Never publish a resumable Compose marker for a failed core file copy.
(
    create_directory_structure(){ :; }; create_env_file(){ :; }
    copy_platform_files(){ exit 12; }; create_docker_compose(){ touch "$tmp/early-marker"; }
    rc=0; (fresh_install) >/dev/null || rc=$?
    [[ $rc == 12 && ! -e $tmp/early-marker ]]
)
# A mistyped upgrade destination must fail before any host preflight or backup.
(
    UPDATE_PLATFORM=true; PLATFORM_DIR="$tmp/upgrade guard"
    preflight_checks(){ touch "$tmp/preflight-called"; }; update_mode(){ touch "$tmp/update-called"; }
    if (run_once); then exit 1; fi
    [[ ! -e $PLATFORM_DIR && ! -e $tmp/preflight-called ]]
    mkdir "$PLATFORM_DIR"; touch "$PLATFORM_DIR/docker-compose.yml" "$PLATFORM_DIR/.env"
    if (run_once); then exit 1; fi
    [[ ! -e $tmp/preflight-called && ! -e $tmp/update-called ]]
    printf 'test-only\n' > "$PLATFORM_DIR/.env"; run_once
    [[ -e $tmp/preflight-called && -e $tmp/update-called ]]
)
# Linked Git worktrees use a .git file. ZIP users should see the correct mode.
(
    REPO_DIR="$tmp/archive"; mkdir "$REPO_DIR"
    docker(){ :; }; probe_registry(){ :; }; unset UPDATE_MODE
    UPDATE_PLATFORM=true; preflight_checks > "$tmp/update-msg"; grep -q '按 ZIP 解压版更新' "$tmp/update-msg"
    UPDATE_PLATFORM=false; preflight_checks > "$tmp/install-msg"; grep -q '使用 ZIP 解压版时这是正常情况' "$tmp/install-msg"
    touch "$REPO_DIR/.git"; preflight_checks > "$tmp/worktree-msg"
    if grep -q 'ZIP' "$tmp/worktree-msg"; then exit 1; fi
)
src="$tmp/build input"; dst="$tmp/staged"
mkdir -p "$src/nested/node_modules" "$src/dist" "$dst"
touch "$src/.dockerignore" "$src/nested/keep" "$src/nested/.env.local" "$src/nested/.npmrc" "$src/dist/asset"
for mode in fresh update; do
    # Stub writers to prove even a permissive writer is never reached.
    for overlap in "$src" "$src/nested" "$tmp"; do
        if (tar(){ exit 0; }; rsync(){ exit 0; }; copy_core_context "$src" "$overlap" "$mode"); then exit 1; fi
    done
done
copy_core_context "$src" "$dst"
[[ -f $dst/.dockerignore && -f $dst/nested/keep && ! -e $dst/nested/.env.local && ! -e $dst/nested/.npmrc && ! -e $dst/nested/node_modules && ! -e $dst/dist ]]
mkdir -p "$src/wiki" "$dst/wiki"
printf 'source\n' > "$src/wiki/index.html"; printf 'deployed\n' > "$dst/wiki/index.html"
printf 'development\n' > "$src/.env"; printf 'deployment\n' > "$dst/.env"
copy_core_context "$src" "$dst" update-frontend
[[ $(<"$dst/wiki/index.html") == deployed && $(<"$dst/.env") == deployment ]]
if copy_core_context "$tmp/missing" "$dst" 2>/dev/null; then exit 1; fi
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
# Registry v2 commonly responds with an authentication challenge, not a 200.
sleep() { :; }
curl() { echo probe >> "$tmp/requests"; printf '%s' "$mock_http"; return "$mock_exit"; }
for scenario in '200 0 1' '401 0 1' '503 0 3' '000 28 3'; do
    read -r mock_http mock_exit expected <<< "$scenario"
    : > "$tmp/requests"
    probe_registry mock https://example.invalid/v2/ > "$tmp/probe.log"
    [[ $(wc -l < "$tmp/requests") -eq $expected ]]
    if [[ $expected == 1 ]]; then grep -q "HTTP $mock_http" "$tmp/probe.log"; else grep -q '警告' "$tmp/probe.log"; fi
done
# Record the actual installer's command sequence without building any desktops.
mkdir -p "$tmp/source/RangeBox" "$tmp/source/UbuntuBox"
docker() { printf '%s\n' "$*" >> "$tmp/docker-calls"; }
(REPO_DIR="$tmp/source"; LOW_RESOURCE_MODE=true; build_and_start)
[[ $(<"$tmp/docker-calls") == $'compose build backend\ncompose build frontend\ncompose up -d' ]]
: > "$tmp/docker-calls"
docker() { printf '%s\n' "$*" >> "$tmp/docker-calls"; return 1; }
if (LOW_RESOURCE_MODE=true; build_and_start); then exit 1; fi
[[ $(<"$tmp/docker-calls") == 'compose build backend' ]]
docker() { printf '%s\n' "$mock_services"; }
mock_health='{"database":"up","status":"healthy"}'
curl() { [[ ${!#} != "$broken" ]] || return 1; if [[ ${!#} == */health ]]; then printf '%s' "$mock_health"; fi; }
mock_services=$'db\nbackend\nfrontend'; broken=''; (verify_installation)
for missing in db backend frontend; do
    mock_services=$(printf '%s\n' db backend frontend | grep -vx "$missing")
    if (verify_installation); then exit 1; fi
done
mock_services=$'db\nbackend\nfrontend'
for broken in http://127.0.0.1:8000/health http://127.0.0.1/; do
    if (verify_installation); then exit 1; fi
done
broken=''
for mock_health in '<html>fallback</html>' '{"status":"healthy"}' '{"status":"degraded","database":"down"}'; do
    if platform_ready; then exit 1; fi
done
mkdir -p "$tmp/source/platform/scripts"
printf 'sample seed contents\n' > "$tmp/source/platform/scripts/seed_curriculum.py"
docker() { printf '%s\n' "$*" >> "$tmp/seed-calls"; cmp - "$tmp/source/platform/scripts/seed_curriculum.py" || return 1; return "$seed_status"; }
for seed_status in 0 1; do
    : > "$tmp/seed-calls"
    if (REPO_DIR="$tmp/source"; seed_database); then [[ $seed_status == 0 ]]; else [[ $seed_status == 1 ]]; fi
    [[ $(<"$tmp/seed-calls") == 'compose exec -T backend python -' ]]
done
(REPO_DIR="$tmp/source"; docker(){ exit 9; }; migrate_wireguard_keys)
migration="$tmp/source/platform/scripts/migrate_wg_keys.py"; printf 'fixture only\n' > "$migration"
docker(){ printf '%s\n' "$*" >> "$tmp/migration-calls"; cmp - "$migration" || return 1; return "$migration_status"; }
for migration_status in 0 1; do
    : > "$tmp/migration-calls"
    if (REPO_DIR="$tmp/source"; migrate_wireguard_keys); then [[ $migration_status == 0 ]]; else [[ $migration_status == 1 ]]; fi
    [[ $(<"$tmp/migration-calls") == 'compose exec -T backend python3 -' ]]
done
printf 'OK: install safety, backups, registry, build, readiness, seed and migration handling\n'
