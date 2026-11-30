"""Exercise the public registration route over HTTP without a live platform DB."""
import json
from threading import Thread
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from unittest.mock import patch
import socket
import time

import uvicorn
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from app.main import app, cors_origins
from app.database import get_db
from app.models import User


def test_invite_prompt_survives_localization():
    engine = create_engine('sqlite://', connect_args={'check_same_thread': False}, poolclass=StaticPool)
    User.__table__.create(engine)
    session = sessionmaker(bind=engine)

    def db():
        with session() as connection:
            yield connection

    with socket.socket() as sock, patch.dict(app.dependency_overrides, {get_db: db}), patch('app.routers.auth.get_setting_fresh', return_value='true'):
        sock.bind(('127.0.0.1', 0))
        addr = sock.getsockname()
        server = uvicorn.Server(uvicorn.Config(app, lifespan='off', log_level='error'))
        worker = Thread(target=server.run, kwargs={'sockets': [sock]}, daemon=True)
        worker.start()
        try:
            for _ in range(100):
                if server.started:
                    break
                time.sleep(.02)
            assert server.started
            payload = dict(username='invite_probe', email='probe@example.org', password='Example1password')
            for lang, message in [('zh-CN', '注册需要邀请码'), ('en-US', 'An invite code is required to register')]:
                req = Request(f'http://127.0.0.1:{addr[1]}/api/auth/register', data=json.dumps(payload).encode(), headers={'Content-Type':'application/json', 'Accept-Language':lang, 'Origin':cors_origins[0]})
                try:
                    urlopen(req, timeout=5).close()
                except HTTPError as err:
                    assert err.code == 400
                    assert err.headers['Access-Control-Allow-Origin'] == cors_origins[0]
                    assert err.headers['Access-Control-Expose-Headers'] == 'X-OCR-Error'
                    assert err.headers['X-OCR-Error'] == 'INVITE_REQUIRED'
                    assert json.load(err) == {'detail': message}
                else:
                    raise AssertionError('invite gate accepted registration without a code')
            with session() as connection:
                assert connection.query(User).count() == 0
        finally:
            server.should_exit = True
            worker.join(5)
            engine.dispose()
