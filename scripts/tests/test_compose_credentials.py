"""Validate both deployment paths with Docker Compose; no daemon or real secrets."""
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
REQUIRED = ('POSTGRES_PASSWORD', 'DATABASE_URL', 'JWT_SECRET', 'WG_ENCRYPTION_KEY')


class ComposeCredentials(unittest.TestCase):
    def test_missing_or_empty_credentials_rejected(self):
        script = (ROOT / 'scripts/install-platform.sh').read_text(encoding='utf-8')
        template = re.search(r'''cat > "\$PLATFORM_DIR/docker-compose.yml" << 'EOF'\n(.*?)\nEOF''', script, re.S)[1]
        with tempfile.TemporaryDirectory() as tmp:
            generated = Path(tmp) / 'compose.yml'
            generated.write_text(template, encoding='utf-8')
            env_file = Path(tmp) / 'empty.env'
            env_file.touch()
            base = dict(os.environ, LABS_HOST_PATH='/tmp/ocr-test', SETUP_TOKEN='test-only', POSTGRES_USER='test', POSTGRES_DB='test')
            base.update(dict.fromkeys(REQUIRED, 'test-only'))
            for file in [generated, ROOT / 'platform/docker-compose.prod.yml']:
                args = ['docker', 'compose', '-p', 'credential-check', '--env-file', str(env_file), '-f', str(file), 'config', '--quiet']
                subprocess.run(args, cwd=tmp, env=base, check=True, capture_output=True)
                overrides = {'SERVER_PUBLIC_HOST': 'range.example.org', 'CORS_ORIGINS': 'https://ui.example.org:9443,https://admin.example.org'}
                resolved = subprocess.check_output(args[:-1] + ['--format', 'json'], cwd=tmp, env=dict(base, **overrides), stderr=subprocess.PIPE)
                backend = json.loads(resolved)['services']['backend']
                for key, value in overrides.items():
                    self.assertEqual(backend['environment'][key], value)
                self.assertTrue(all(port['host_ip'] == '127.0.0.1' for port in backend['ports']))
                # Production requires the token even after setup: Compose cannot inspect DB state.
                # The generated template explicitly permits post-bootstrap removal.
                without_token = base.copy()
                del without_token['SETUP_TOKEN']
                token_check = subprocess.run(args, cwd=tmp, env=without_token, capture_output=True)
                if file == generated:
                    self.assertEqual(token_check.returncode, 0)
                else:
                    self.assertNotEqual(token_check.returncode, 0)
                    self.assertIn(b'SETUP_TOKEN', token_check.stderr)
                for key in REQUIRED:
                    for blank in [True, False]:
                        with self.subTest(file=file.name, key=key, blank=blank):
                            env = base.copy()
                            if blank:
                                env[key] = ''
                            else:
                                del env[key]
                            run = subprocess.run(args, cwd=tmp, env=env, capture_output=True)
                            self.assertNotEqual(run.returncode, 0)
                            self.assertIn(key.encode(), run.stderr)


if __name__ == '__main__':
    unittest.main()
