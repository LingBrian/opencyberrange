"""Validate operator-supplied key format without initializing the DB or Docker."""
import os
import subprocess
import sys

import pytest
from cryptography.fernet import Fernet


@pytest.mark.parametrize('key,valid', [
    (Fernet.generate_key().decode('ascii'), True),
    (Fernet.generate_key().decode('ascii') + '!', False),
    (' ' + Fernet.generate_key().decode('ascii'), False),
    ('test-only-private-marker', False),
    ('测试密钥不能回显', False),
])
def test_configured_encryption_key_at_startup(key, valid):
    env = dict(os.environ, WG_ENCRYPTION_KEY=key, DATABASE_URL='sqlite://',
               JWT_SECRET='isolated-configuration-test-secret-only', PYTHONIOENCODING='utf-8')
    run = subprocess.run([sys.executable, '-c', 'import app.config'], env=env,
                         capture_output=True, timeout=15)
    assert (run.returncode == 0) is valid
    assert key.encode('utf-8') not in run.stderr + run.stdout
    if not valid:
        assert 'WG_ENCRYPTION_KEY 格式无效'.encode('utf-8') in run.stderr
