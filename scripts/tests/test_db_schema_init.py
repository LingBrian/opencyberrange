"""Run the real shell/Compose migration against a private disposable Postgres."""
import os
from pathlib import Path
import secrets
import shutil
import subprocess
import tempfile
import unittest
import uuid


class SchemaInit(unittest.TestCase):
    def test_failure_rolls_back_and_rerun_succeeds(self):
        script = Path(__file__).resolve().parents[2] / 'platform/scripts/init_database.sh'
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / 'init.sh').write_bytes(script.read_bytes().replace(b'\r\n', b'\n'))
            (root / 'docker-compose.yml').write_text('''services:
  db:
    image: postgres:15-alpine
    network_mode: none
    environment:
      POSTGRES_PASSWORD: ${TEST_PASSWORD:?required}
      POSTGRES_USER: schema_probe
      POSTGRES_DB: private_probe
    healthcheck:
      test: ["CMD", "pg_isready", "-h", "127.0.0.1", "-U", "schema_probe", "-d", "private_probe"]
      interval: 1s
      retries: 30
''')
            env = dict(os.environ, COMPOSE_PROJECT_NAME='ocr-schema-' + uuid.uuid4().hex,
                       TEST_PASSWORD=secrets.token_hex(16), PLATFORM_DIR='.', MSYS_NO_PATHCONV='1')
            def run(*args, check=True):
                return subprocess.run(args, cwd=tmp, env=env, capture_output=True, check=check, timeout=90)
            def sql(query):
                return run('docker','compose','exec','-T','db','psql','-U','schema_probe','-d','private_probe','-Atc',query).stdout.strip()
            bash = os.environ.get('TEST_BASH') or shutil.which('bash')
            try:
                # psql may run before the server finishes first-time initdb.
                run('docker','compose','up','-d','--wait','--wait-timeout','60')
                self.assertNotEqual(run(bash,'init.sh',check=False).returncode, 0)
                self.assertEqual(sql("SELECT to_regclass('public.tracks') IS NULL"), b't')
                sql('CREATE TABLE users(id SERIAL PRIMARY KEY,is_admin BOOLEAN); CREATE TABLE labs(id SERIAL PRIMARY KEY); CREATE TABLE lab_sessions(id SERIAL PRIMARY KEY)')
                for _ in range(2):
                    run(bash,'init.sh')
                self.assertEqual(sql("SELECT to_regclass('public.course_completion_resets') IS NOT NULL"), b't')
            finally:
                run('docker','compose','down','-v')


if __name__ == '__main__':
    unittest.main()
