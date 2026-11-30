"""Exercise the production logging policy with one offline disposable container."""
import json
import os
from pathlib import Path
import secrets
import subprocess
import tempfile
import unittest
import uuid


class LogRotation(unittest.TestCase):
    def test_oldest_output_rolls_off(self):
        root = Path(__file__).resolve().parents[2]
        name = 'ocr-logs-' + uuid.uuid4().hex
        env = dict(os.environ, OCR_LOG_MAX_SIZE='8k', OCR_LOG_MAX_FILES='2',
                   SETUP_TOKEN=secrets.token_hex(16), LABS_HOST_PATH='/tmp/test-only')
        # Config validation only: supply isolated values instead of relying on template credentials.
        for key in ('JWT_SECRET', 'WG_ENCRYPTION_KEY', 'POSTGRES_PASSWORD', 'DATABASE_URL'):
            env[key] = secrets.token_hex(24)
        template = root / 'platform/docker-compose.prod.yml'
        with tempfile.TemporaryDirectory() as tmp:
            def compose(*args, **opts):
                return subprocess.run(['docker', 'compose', '-p', name, *args], cwd=tmp,
                                      env=env, capture_output=True, check=True, timeout=60, **opts)
            config = json.loads(compose('--env-file', str(root/'platform/.env.example'), '-f', str(template), 'config', '--format', 'json').stdout)
            policies = [service['logging'] for service in config['services'].values()]
            self.assertEqual(len(policies), 3)
            self.assertTrue(all(policy == policies[0] for policy in policies))
            self.assertEqual(policies[0]['options'], {'max-size': '8k', 'max-file': '2'})
            # No DB is started; use only the shell already in the cached image.
            service = dict(image='postgres:15-alpine', network_mode='none', logging=policies[0],
                           entrypoint=['sh','-ec'], command=["echo first-marker; seq 1 4000; echo last-marker"])
            (Path(tmp)/'compose.yaml').write_text(json.dumps({'services': {'writer':service}}))
            try:
                compose('up','-d','--pull','never')
                compose('wait','writer')
                logs = compose('logs','--no-color','writer').stdout
                self.assertIn(b'last-marker', logs)
                self.assertNotIn(b'first-marker', logs)
            finally:
                compose('down','-v')


if __name__ == '__main__':
    unittest.main()
