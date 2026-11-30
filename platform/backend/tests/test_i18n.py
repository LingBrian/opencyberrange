"""Keep API localization limited to human-readable fields."""

from types import SimpleNamespace

from app.i18n import translate_payload, wants_chinese


def test_default_chinese_and_english_override():
    assert wants_chinese(SimpleNamespace(headers={}))
    assert not wants_chinese(SimpleNamespace(headers={"accept-language": "en-US,en;q=0.9"}))


def test_language_preference_weights_and_fallbacks():
    cases = {
        'fr, en-GB;q=0.8, zh-CN;q=0.5': False,
        'en;q=0.2, zh-Hans;q=1': True,
        'en;q=0, *': True,
        'zh;q=0, *': False,
        'en;q=invalid, zh-CN': True,
        'english': True,
        'fr-FR': True,
        'EN-us, zh-CN': False,
        'zh-CN, en-US': True,
    }
    for header, expected in cases.items():
        assert wants_chinese(SimpleNamespace(headers={'accept-language': header})) is expected, header


def test_error_shape_and_codes_remain_unchanged():
    payload = {
        "detail": [{"type": "value_error", "loc": ["body", "username"],
                    "msg": "Value error, Invalid email format", "input": "bad"}],
        "error_code": "INVALID_EMAIL",
    }
    translated = translate_payload(payload)
    assert translated["detail"][0]["msg"] == "值错误：电子邮箱格式无效"
    assert translated["detail"][0]["type"] == "value_error"
    assert translated["detail"][0]["loc"] == ["body", "username"]
    assert translated["error_code"] == "INVALID_EMAIL"


def test_common_admin_error_keeps_protocol_fields():
    payload = {"detail": "User not found", "error_code": "USER_NOT_FOUND", "status": "error"}
    assert translate_payload(payload) == {
        "detail": "未找到用户",
        "error_code": "USER_NOT_FOUND",
        "status": "error",
    }


def test_parameterized_error_keeps_identifiers():
    assert translate_payload({"detail": "Level 42 not found"}) == {"detail": "未找到关卡 42"}
    assert translate_payload({"detail": "Invalid lab.yaml: bad key 'flag'"}) == {
        "detail": "lab.yaml 无效：bad key 'flag'"
    }
