"""Fresh-deploy regression: concurrent workers must not race on CREATE TABLE.

`CREATE TABLE IF NOT EXISTS` is not atomic in PostgreSQL. Before the fix, every
uvicorn worker ran `Base.metadata.create_all` at startup, so a fresh database
with multiple workers could fail with
`duplicate key value violates unique constraint "pg_type_typname_nsp_index"
(users, 2200) already exists`, which kills the worker and leaves the platform
unhealthy. This test creates a throwaway database and starts several processes
that all initialise the schema at once.
"""
import os
import subprocess
import sys
import uuid

import pytest
from sqlalchemy import create_engine, text

BASE_URL = os.environ.get("TEST_DATABASE_URL", "")

pytestmark = pytest.mark.skipif(
    not BASE_URL, reason="needs TEST_DATABASE_URL pointing at a disposable PostgreSQL"
)

WORKERS = 4


def _admin_engine():
    return create_engine(BASE_URL, isolation_level="AUTOCOMMIT")


def test_concurrent_schema_initialisation_is_serialised():
    name = "ocr_race_" + uuid.uuid4().hex[:10]
    admin = _admin_engine()
    try:
        with admin.connect() as conn:
            conn.execute(text(f'CREATE DATABASE "{name}"'))
    except Exception as exc:  # noqa: BLE001
        pytest.skip(f"cannot create a scratch database: {exc}")

    child_url = BASE_URL.rsplit("/", 1)[0] + "/" + name
    child = (
        "import app.main as m; "
        "m._initialize_schema_once(); "
        "m._seed_startup_defaults(); "
        "print('schema-ok')"
    )
    child_env = dict(
        os.environ,
        DATABASE_URL=child_url,
        JWT_SECRET="pytest-only-schema-race-secret-not-for-deployment",
        CORS_ORIGINS="http://testserver",
        OCR_ENTITLEMENT_FILE="/nonexistent/pytest-entitlement.json",
    )
    procs = []
    try:
        for _ in range(WORKERS):
            procs.append(
                subprocess.Popen(
                    [sys.executable, "-c", child],
                    env=child_env,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                )
            )
        results = []
        for proc in procs:
            out, err = proc.communicate(timeout=180)
            results.append((proc.returncode, out.decode(errors="replace"), err.decode(errors="replace")))
    finally:
        for proc in procs:
            if proc.poll() is None:
                proc.kill()
        with admin.connect() as conn:
            conn.execute(text(f'DROP DATABASE IF EXISTS "{name}" WITH (FORCE)'))
        admin.dispose()

    for returncode, out, err in results:
        assert returncode == 0, f"worker failed after the schema race:\n{err[-2000:]}"
        assert "schema-ok" in out
