"""Validate configured pool limits without waiting for a production-length timeout."""
import os
import subprocess
import sys

import pytest


@pytest.mark.parametrize(('mode', 'size', 'overflow'), [('true', 2, 2), ('false', 5, 10)])
def test_database_pool_limits(mode, size, overflow):
    # Start a fresh interpreter so the normal Settings -> engine initialization
    # path runs for each mode. Use no real credentials or network connections.
    code = '''
import sys
from unittest.mock import patch
from sqlalchemy import create_engine as create
from sqlalchemy.exc import TimeoutError
from sqlalchemy.pool import QueuePool

def temporary_engine(url, **opts):
    assert opts['pool_timeout'] == 30
    opts['pool_timeout'] = 0.01
    return create('sqlite://', poolclass=QueuePool, **opts)

with patch('sqlalchemy.create_engine', temporary_engine):
    from app.database import engine
size, overflow = map(int, sys.argv[1:])
connections = [engine.connect() for _ in range(size + overflow)]
try:
    try:
        with engine.connect():
            raise AssertionError('exceeded expected connection limit')
    except TimeoutError:
        pass
finally:
    for connection in connections:
        connection.close()
assert engine.pool.checkedin() == size
engine.dispose()
'''
    subprocess.run([sys.executable, '-c', code, str(size), str(overflow)], check=True,
                   env=dict(os.environ, LOW_RESOURCE_MODE=mode, DATABASE_URL='sqlite://',
                            JWT_SECRET='isolated-test-only-not-a-real-secret'), timeout=15)
