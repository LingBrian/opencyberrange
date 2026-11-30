"""Login smoke tests: bad credentials rejected, JWT issued on good ones."""
import pytest

from jose import jwt

from app.config import settings

pytestmark = pytest.mark.db


@pytest.mark.parametrize(("headers", "expected_detail"), [
    pytest.param({}, "用户名或密码错误", id="default-zh"),
    pytest.param({"Accept-Language": "en"}, "Incorrect username or password", id="explicit-en"),
])
def test_login_rejects_bad_credentials_without_revealing_user(client, test_user, headers, expected_detail):
    # Known and unknown users must get the same generic failure in either locale.
    for username in (test_user.username, "pytest_no_such_user"):
        resp = client.post(
            "/api/auth/login",
            data={"username": username, "password": "definitely-wrong-pw"},
            headers=headers,
        )
        assert resp.status_code == 401
        assert resp.json()["detail"] == expected_detail


def test_login_issues_jwt_on_good_creds(client, test_user, test_password):
    resp = client.post(
        "/api/auth/login",
        data={"username": test_user.username, "password": test_password},
    )
    assert resp.status_code == 200, resp.text
    body = resp.json()
    assert body["token_type"] == "bearer"
    assert body["user"]["username"] == test_user.username
    assert body["user"]["is_approved"] is True

    # The token must be a real JWT signed with the configured secret and
    # carry the username as its subject.
    claims = jwt.decode(
        body["access_token"], settings.JWT_SECRET,
        algorithms=[settings.JWT_ALGORITHM],
    )
    assert claims["sub"] == test_user.username
    assert "exp" in claims


def test_token_grants_access_to_me_endpoint(client, auth_headers, test_user):
    resp = client.get("/api/auth/me", headers=auth_headers)
    assert resp.status_code == 200
    assert resp.json()["username"] == test_user.username
