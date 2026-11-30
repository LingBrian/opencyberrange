"""Pasting a non-ASCII token must produce the normal localized denial."""
from unittest.mock import patch


def test_non_ascii_setup_token_denied(client):
    payload = {'admin_username': 'testadmin', 'admin_email': 'test@example.org',
               'admin_password': 'ExamplePassword42', 'setup_token': '无效令牌'}
    with patch.dict('os.environ', SETUP_TOKEN='valid-only-in-this-test'):
        for lang, detail in [('zh-CN', '初始化令牌无效或缺失'), ('en-US', 'Invalid or missing setup token')]:
            response = client.post('/api/setup/complete', json=payload, headers={'Accept-Language':lang})
            assert response.status_code == 403
            assert response.json() == {'detail': detail}
