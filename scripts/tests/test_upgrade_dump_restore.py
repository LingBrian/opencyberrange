"""Exercise the real upgrade backup and restore its SQL into an empty fixture DB."""
import hashlib
import os
from pathlib import Path
import secrets
import shutil
import subprocess
import tempfile
import unittest
import uuid


class UpgradeDumpRestore(unittest.TestCase):
    def test_round_trip(self):
        scripts = Path(__file__).resolve().parents[1]
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            # Keep the actual installer out of the real repo's runtime/log paths.
            shutil.copytree(scripts, root / 'source/scripts', ignore=shutil.ignore_patterns('*.log', '__pycache__'))
            runtime = root / 'runtime'
            runtime.mkdir()
            (runtime/'db').mkdir()
            entrypoint = runtime/'db/ensure-db-password.sh'
            entrypoint.write_bytes(b'#!/bin/sh\n# previous deployment version\n')
            (runtime / '.env').write_text('POSTGRES_PASSWORD=' + secrets.token_hex(20) + '\n')
            (runtime / 'docker-compose.yml').write_text('''services:
  db:
    image: postgres:15-alpine
    network_mode: none
    environment:
      POSTGRES_USER: restore_user
      POSTGRES_DB: restore_source
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:?required}
    healthcheck:
      test: ["CMD", "pg_isready", "-h", "127.0.0.1", "-U", "restore_user", "-d", "restore_source"]
      interval: 1s
      retries: 30
''')
            env = dict(os.environ, COMPOSE_PROJECT_NAME='ocr-restore-' + uuid.uuid4().hex,
                       OCR_PLATFORM_DIR=str(runtime), MIRROR_REGION='global')
            def compose(*args, data=None):
                return subprocess.run(['docker', 'compose', *args], cwd=runtime, env=env, input=data,
                                      capture_output=True, check=True, timeout=90).stdout
            def sql(database, statement):
                return compose('exec','-T','db','psql','-X','-v','ON_ERROR_STOP=1','-U','restore_user','-d',database,'-Atc',statement)
            try:
                compose('up','-d','--wait','--wait-timeout','60')
                sql('restore_source', "CREATE TABLE check_row(id int PRIMARY KEY, note text); INSERT INTO check_row VALUES(17,'恢复测试')")
                subprocess.run([os.environ.get('TEST_BASH') or 'bash','-ec', 'export OCR_PLATFORM_DIR="$(pwd)/runtime"; source source/scripts/install-platform.sh; create_upgrade_backup'],
                               cwd=root, env=env, check=True, capture_output=True, timeout=60)
                backup, = (runtime / '.backups').glob('pre-upgrade-*')
                dump = backup / 'database/labdb.sql'
                self.assertTrue(dump.is_file())
                self.assertEqual((backup/'db/ensure-db-password.sh').read_bytes(), entrypoint.read_bytes())
                self.assertIn('db/ensure-db-password.sh', (backup/'BACKUP_MANIFEST.txt').read_text(encoding='utf-8'))
                checksum, relative_name = (backup/'DATABASE_SHA256SUMS').read_text().split()
                self.assertEqual(relative_name, '*database/labdb.sql')  # GNU binary-mode marker
                self.assertEqual(checksum, hashlib.sha256(dump.read_bytes()).hexdigest())
                self.assertIn('database/labdb.sql', (backup/'BACKUP_MANIFEST.txt').read_text(encoding='utf-8'))
                sql('postgres', 'CREATE DATABASE restore_target')
                compose('exec','-T','db','psql','-X','--single-transaction','-v','ON_ERROR_STOP=1','-U','restore_user','-d','restore_target','-f','-',data=dump.read_bytes())
                self.assertEqual(sql('restore_target', 'SELECT id,note FROM check_row').strip().decode(), '17|恢复测试')
            finally:
                compose('down','-v')


if __name__ == '__main__':
    unittest.main()
