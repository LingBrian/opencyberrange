"""HTTP localization must preserve cache negotiation, challenges and bodyless statuses."""
import asyncio
import json
from starlette.exceptions import HTTPException
from starlette.requests import Request
from app.main import localized_http_error


def test_localized_http_headers_and_empty_responses():
    for lang, expected in [('zh-CN', '未找到用户'), ('en-US', 'User not found')]:
        request = Request({'type': 'http', 'headers': [(b'accept-language', lang.encode())]})
        response = asyncio.run(localized_http_error(request, HTTPException(401, 'User not found', headers={'WWW-Authenticate': 'Bearer', 'Vary': 'Origin'})))
        assert response.status_code == 401
        assert json.loads(response.body) == {'detail': expected}
        assert response.headers['WWW-Authenticate'] == 'Bearer'
        assert set(response.headers['vary'].split(', ')) == {'Origin', 'Accept-Language'}
        assert int(response.headers['content-length']) == len(response.body)
        empty = asyncio.run(localized_http_error(request, HTTPException(304)))
        assert empty.status_code == 304 and empty.body == b''
