"""HTTP localization must preserve cache negotiation, challenges and bodyless statuses."""
import asyncio
import json
from starlette.exceptions import HTTPException
from starlette.requests import Request
from fastapi.exceptions import RequestValidationError
from pydantic import BaseModel, Field, ValidationError
from app.main import localized_http_error, localized_validation_error


def test_real_validation_messages_preserve_machine_fields():
    class Form(BaseModel):
        count: int
        active: bool
        label: str = Field(max_length=3)

    try:
        Form(count='abc', active='maybe', label='long')
    except ValidationError as error:
        exc = RequestValidationError(error.errors())
    else:
        raise AssertionError('expected three invalid fields')
    def details(lang):
        req = Request({'type': 'http', 'headers': [(b'accept-language', lang)]})
        response = asyncio.run(localized_validation_error(req, exc))
        assert response.status_code == 422
        return json.loads(response.body)['detail']
    zh, en = details(b'zh-CN'), details(b'en-US')
    assert [v['msg'] for v in zh] == ['输入的文本无法解析为整数', '输入内容无法识别为布尔值', '文本长度最多为 3 个字符']
    assert [v['msg'] for v in en] == [v['msg'] for v in exc.errors()]
    assert [{k:v for k,v in d.items() if k != 'msg'} for d in zh] == [{k:v for k,v in d.items() if k != 'msg'} for d in en]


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
