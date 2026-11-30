#!/bin/bash
# ==============================================================================
# ensure-db-password.sh — Wrapper entrypoint for the PostgreSQL container
# ==============================================================================
#
# Problem: POSTGRES_PASSWORD only sets the password during initial initdb.
#          If the data volume persists but the .env is regenerated (e.g., on
#          reinstall), the stored password diverges from the environment
#          variable. The backend then fails to authenticate over the network
#          (where scram-sha-256 is enforced), causing a crash loop.
#
# Fix:     This wrapper starts a background task that waits for PostgreSQL to
#          accept connections, then runs ALTER USER to sync the password with
#          the current POSTGRES_PASSWORD env var. It then exec's the original
#          docker-entrypoint.sh so PostgreSQL runs as PID 1.
#
# ==============================================================================

set -e

# Legacy Compose files override entrypoint without repeating the image CMD.
# In that case Docker passes no arguments. Preserve all explicit commands.
if (( $# == 0 )); then set -- postgres; fi

# Sync the password in the background after postgres starts
(
    # Wait for PostgreSQL to accept connections
    for i in $(seq 1 30); do
        if pg_isready -U "${POSTGRES_USER:-labuser}" >/dev/null 2>&1; then
            # Read secrets inside psql; neither the SQL nor argv contains the password.
            if psql -X -v ON_ERROR_STOP=1 -U "${POSTGRES_USER:-labuser}" -d "${POSTGRES_DB:-labdb}" >/dev/null 2>&1 <<'SQL'
\getenv db_password POSTGRES_PASSWORD
ALTER USER CURRENT_USER WITH PASSWORD :'db_password';
SQL
            then
                exit 0
            fi
        fi
        sleep 1
    done
    echo '警告：未能同步数据库账号凭据，请检查数据库连接与配置。' >&2
) &

# Hand off to the real PostgreSQL entrypoint (becomes PID 1)
# Pass through any CMD arguments (e.g. -c max_connections=300)
exec docker-entrypoint.sh "$@"
