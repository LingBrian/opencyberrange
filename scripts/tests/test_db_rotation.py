"""Integration test: reuse only a new disposable volume, no published ports."""
import os
from pathlib import Path
import secrets
import subprocess
import time
import unittest
import uuid


class DatabaseRotation(unittest.TestCase):
    def test_rotate(self):
        name = 'ocr-rotation-' + uuid.uuid4().hex
        volume = name + '-data'
        entry = Path(__file__).resolve().parents[2] / 'platform/db/ensure-db-password.sh'
        old = secrets.token_hex(16)
        new = secrets.token_hex(16) + "'\\$!"
        env = dict(os.environ, POSTGRES_USER='custom_user', POSTGRES_DB='custom_db', POSTGRES_INITDB_ARGS='--auth-host=scram-sha-256')

        def docker(*args, check=True):
            return subprocess.run(['docker', *args], env=env, capture_output=True, check=check, timeout=60)

        def can_login(password):
            env['PGPASSWORD'] = password
            return docker('exec', '-e', 'PGPASSWORD', name, 'psql', '-w', '-h', '127.0.0.1', '-U', 'custom_user', '-d', 'custom_db', '-Atc', 'SELECT 1', check=False).stdout.strip() == b'1'

        docker('volume', 'create', volume)
        try:
            for password in (old, new):
                env['POSTGRES_PASSWORD'] = password
                # Test legacy installs without command, then explicit server options.
                cmd = [] if password == old else ['postgres', '-c', 'max_connections=47']
                docker('run', '-d', '--network', 'none', '--name', name, '-e', 'POSTGRES_INITDB_ARGS', '-e', 'POSTGRES_USER', '-e', 'POSTGRES_DB', '-e', 'POSTGRES_PASSWORD', '-v', volume + ':/var/lib/postgresql/data', '-v', str(entry) + ':/entry.sh:ro', '--entrypoint', 'bash', 'postgres:15-alpine', '/entry.sh', *cmd)
                for _ in range(60):
                    if can_login(password):
                        break
                    time.sleep(0.5)
                else:
                    self.fail('Expected TCP credentials were rejected')
                self.assertFalse(can_login('not-a-valid-password'))
                if password == new:
                    result = docker('exec', name, 'psql', '-U', 'custom_user', '-d', 'custom_db', '-Atc', 'SHOW max_connections')
                    self.assertEqual(result.stdout.strip(), b'47')
                    self.assertFalse(can_login(old))
                docker('rm', '-f', name)
        finally:
            docker('rm', '-f', name, check=False)
            docker('volume', 'rm', volume)


if __name__ == '__main__':
    unittest.main()
