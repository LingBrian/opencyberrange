"""Optional browser smoke test against built assets with a mocked public setup API."""
import os
from pathlib import Path
import unittest
from playwright.sync_api import sync_playwright, expect

DIST = Path(__file__).resolve().parents[2] / 'platform/frontend/dist'


def serve_frontend(req, url):
    from urllib.parse import unquote
    if url.path.startswith('/api/'):
        return req.fulfill(status=404, json={})
    path = (DIST / unquote(url.path).lstrip('/')).resolve()
    if not path.is_relative_to(DIST):
        return req.abort()
    return req.fulfill(path=str(path if path.is_file() else DIST / 'index.html'))


class SetupBrowser(unittest.TestCase):
    def test_profile_retry_and_unconfirmed_vpn(self):
        from urllib.parse import urlsplit
        with sync_playwright() as runner:
            browser = runner.chromium.launch(executable_path=os.environ.get('OCR_BROWSER_PATH') or None)
            page = browser.new_page()
            me_calls = []
            page.add_init_script("localStorage.setItem('token','fixture-only'); localStorage.setItem('user',JSON.stringify({username:'probe',role:'student'}))")
            def route(req):
                url = urlsplit(req.request.url)
                if url.hostname != 'ocr.invalid':
                    return req.abort()
                if url.path == '/api/setup/status':
                    return req.fulfill(json={'setup_complete': True})
                if url.path == '/api/auth/me':
                    me_calls.append(1)
                    if len(me_calls) == 1:
                        return req.fulfill(status=503, json={})
                    if len(me_calls) == 2:
                        return req.fulfill(content_type='text/html', body='proxy fallback')
                    return req.fulfill(json={'username':'profile-probe','email':'profile@example.org','role':'student','is_approved':True})
                if url.path == '/api/courses/':
                    return req.fulfill(json={'courses':[]})
                if url.path == '/api/labs/vpn-status':
                    return req.fulfill(status=503, json={})
                return serve_frontend(req, url)
            page.route('**/*', route)
            page.goto('http://ocr.invalid/profile')
            panel = page.locator('.profile-container')
            expect(panel.get_by_role('alert')).to_be_visible()
            with page.expect_response(lambda r: r.url.endswith('/api/auth/me') and r.status == 200):
                panel.get_by_role('button', name='重试', exact=True).click()
            expect(panel.get_by_role('alert')).to_be_visible()
            expect(panel.locator('.profile-content')).to_have_count(0)
            panel.get_by_role('button', name='重试', exact=True).click()
            expect(panel.get_by_text('profile-probe', exact=True)).to_be_visible()
            expect(panel.get_by_text('尚未确认', exact=True)).to_be_visible()
            page.locator('.language-select').select_option('en-US')
            expect(panel.get_by_text('Not yet confirmed', exact=True)).to_be_visible()
            self.assertEqual(len(me_calls), 3)
            browser.close()

    def test_course_catalog_retry_distinguishes_empty_enrollment(self):
        from urllib.parse import urlsplit
        with sync_playwright() as runner:
            browser = runner.chromium.launch(executable_path=os.environ.get('OCR_BROWSER_PATH') or None)
            page = browser.new_page()
            calls = []
            page.add_init_script("localStorage.setItem('token','fixture-only'); localStorage.setItem('user',JSON.stringify({username:'probe',role:'student'}))")
            def route(req):
                url = urlsplit(req.request.url)
                if url.hostname != 'ocr.invalid':
                    return req.abort()
                if url.path == '/api/setup/status':
                    return req.fulfill(json={'setup_complete': True})
                if url.path == '/api/courses/':
                    calls.append(1)
                    if len(calls) == 1:
                        return req.fulfill(status=503, json={})
                    return req.fulfill(json={'courses': []})
                if url.path == '/api/courses/join':
                    calls.append(req.request.post_data_json)
                    if len(calls) == 5:
                        return req.abort('connectionreset')
                    if len(calls) == 4:
                        return req.fulfill(content_type='text/html', body='proxy fallback')
                    return req.fulfill(status=400, json={'detail':'邀请码无效'})
                return serve_frontend(req, url)
            page.route('**/*', route)
            page.goto('http://ocr.invalid/courses')
            expect(page.get_by_role('alert')).to_contain_text('无法加载已加入的课程')
            expect(page.get_by_text('尚未加入课程', exact=False)).to_have_count(0)
            page.get_by_role('button', name='重试', exact=True).click()
            expect(page.get_by_text('尚未加入课程', exact=False)).to_be_visible()
            expect(page.get_by_role('alert')).to_have_count(0)
            self.assertEqual(len(calls), 2)
            invite = page.locator('.join-form').get_by_role('textbox')
            await_name = invite.get_attribute('aria-label')
            self.assertTrue(await_name)
            invite.fill('  test-only  '); invite.press('Enter')
            expect(page.get_by_role('alert')).to_have_text('邀请码无效')
            expect(invite).to_have_attribute('aria-describedby', 'course-invite-hint course-join-feedback')
            self.assertEqual(calls[2:], [{'invite_code': 'test-only'}])
            invite.press('Enter')
            expect(page.get_by_role('alert')).to_contain_text('未收到加入课程的确认')
            expect(invite).to_have_value('  test-only  ')
            with page.expect_event('requestfailed', predicate=lambda r: r.url.endswith('/api/courses/join')):
                invite.press('Enter')
            expect(page.get_by_role('alert')).to_contain_text('未收到加入课程的确认')
            expect(invite).to_have_value('  test-only  ')
            self.assertEqual(len(calls), 5)
            browser.close()

    def test_login_storage_failure_cleans_partial_session(self):
        from urllib.parse import urlsplit
        with sync_playwright() as runner:
            browser = runner.chromium.launch(executable_path=os.environ.get('OCR_BROWSER_PATH') or None)
            page = browser.new_page()
            page.add_init_script('''const write = Storage.prototype.setItem;
                Storage.prototype.setItem = function(key, value) {
                    if (key === 'token') throw new DOMException('test quota', 'QuotaExceededError');
                    return write.call(this, key, value);
                };''')
            def route(req):
                url = urlsplit(req.request.url)
                if url.hostname != 'ocr.invalid':
                    return req.abort()
                if url.path == '/api/setup/status':
                    return req.fulfill(json={'setup_complete': True})
                if url.path == '/api/auth/login':
                    return req.fulfill(json={'access_token':'fixture-only','user':{'username':'probe'}})
                return serve_frontend(req, url)
            page.route('**/*', route)
            page.goto('http://ocr.invalid/login')
            page.locator('#username').fill('probe'); page.locator('#password').fill('fixture-only')
            page.locator('.login-form button[type=submit]').click()
            expect(page.get_by_role('alert')).to_contain_text('浏览器无法保存登录会话')
            expect(page.locator('.login-form')).to_have_attribute('aria-busy', 'false')
            self.assertEqual(page.url, 'http://ocr.invalid/login')
            self.assertEqual(page.evaluate("[localStorage.getItem('token'), localStorage.getItem('user')]"), [None, None])
            page.locator('.language-select').select_option('en-US')
            expect(page.get_by_role('alert')).to_contain_text('Your browser could not save the session')
            browser.close()

    def test_misrouted_login_does_not_persist_session(self):
        from urllib.parse import urlsplit
        with sync_playwright() as runner:
            browser = runner.chromium.launch(executable_path=os.environ.get('OCR_BROWSER_PATH') or None)
            page = browser.new_page()
            def route(req):
                url = urlsplit(req.request.url)
                if url.hostname != 'ocr.invalid':
                    return req.abort()
                if url.path == '/api/setup/status':
                    return req.fulfill(json={'setup_complete': True})
                if url.path == '/api/auth/login':
                    if req.request.headers.get('accept-language') == 'en-US':
                        return req.abort('connectionrefused')
                    return req.fulfill(content_type='text/html', body='<html>proxy fallback</html>')
                return serve_frontend(req, url)
            page.route('**/*', route)
            page.goto('http://ocr.invalid/login')
            page.locator('#username').fill('probe'); page.locator('#password').fill('fixture-only')
            page.locator('.login-form button[type=submit]').click()
            expect(page.get_by_role('alert')).to_contain_text('服务器未返回有效会话')
            expect(page.locator('.login-form')).to_have_attribute('aria-describedby', 'login-feedback')
            expect(page.locator('.login-form')).to_have_attribute('aria-busy', 'false')
            page.locator('.language-select').select_option('en-US')
            expect(page.get_by_role('alert')).to_contain_text('did not return a valid session')
            page.locator('.login-form button[type=submit]').click()
            expect(page.get_by_role('alert')).to_contain_text('No response from the sign-in service')
            page.locator('.language-select').select_option('zh-CN')
            expect(page.get_by_role('alert')).to_contain_text('未收到登录服务响应')
            self.assertEqual(page.url, 'http://ocr.invalid/login')
            self.assertEqual(page.evaluate("[localStorage.getItem('token'), localStorage.getItem('user')]"), [None, None])
            browser.close()

    def test_registration_invite_and_language_switch(self):
        from urllib.parse import urlsplit
        with sync_playwright() as runner:
            browser = runner.chromium.launch(executable_path=os.environ.get('OCR_BROWSER_PATH') or None)
            page = browser.new_page()
            requests = []
            def route(req):
                url = urlsplit(req.request.url)
                if url.hostname != 'ocr.invalid':
                    return req.abort()
                if url.path == '/api/setup/status':
                    return req.fulfill(json={'setup_complete': True})
                if url.path == '/api/auth/register':
                    requests.append(req.request.headers['accept-language'])
                    if len(requests) == 3:
                        return req.fulfill(content_type='text/html', body='proxy fallback')
                    if len(requests) == 4:
                        return req.abort('connectionreset')
                    if len(requests) == 5:
                        return req.fulfill(json={'username':'probe_user','is_approved':True})
                    return req.fulfill(status=400, headers={'X-OCR-Error': 'INVITE_REQUIRED'}, json={'detail': '注册需要邀请码'})
                return serve_frontend(req, url)
            page.route('**/*', route)
            page.goto('http://ocr.invalid/register')
            for field, value in [('username','probe_user'), ('email','probe@example.org'), ('password','ExamplePassword42'), ('confirmPassword','ExamplePassword42')]:
                page.locator('#' + field).fill(value)
            invite = page.locator('#inviteCode')
            expect(invite).to_have_count(0)
            submit = page.locator('.register-form button[type=submit]')
            submit.click(); expect(invite).to_be_visible()
            invite.fill('x'); invite.blur()
            field_error = page.locator('#inviteCode-error')
            expect(invite).to_have_attribute('aria-describedby','inviteCode-error')
            expect(field_error).to_be_visible(); original = field_error.inner_text()
            page.locator('.language-select').select_option('en-US')
            expect(field_error).not_to_have_text(original)
            expect(page.get_by_role('alert')).to_contain_text('invite', ignore_case=True)
            self.assertEqual(requests, ['zh-CN'])
            submit.click(); self.assertEqual(requests,['zh-CN'])
            invite.fill('fixture-code'); submit.click()
            expect(page.locator('.error-message')).to_contain_text('invite', ignore_case=True)
            self.assertEqual(requests,['zh-CN','en-US'])
            submit.click(); expect(page.get_by_role('alert')).to_contain_text('Registration was not confirmed')
            expect(page.locator('#username')).to_have_value('probe_user')
            with page.expect_event('requestfailed', predicate=lambda req: req.url.endswith('/api/auth/register')):
                submit.click()
            expect(page.get_by_role('alert')).to_contain_text('Registration was not confirmed')
            expect(submit).to_be_enabled()
            self.assertEqual(len(requests), 4)
            submit.click(); expect(page.get_by_role('status')).to_have_text('Account created. You can now sign in.')
            expect(page.locator('#password')).to_have_value('')
            page.locator('.language-select').select_option('zh-CN')
            expect(page.get_by_role('status')).to_have_text('账号创建成功，现在可以登录。')
            expect(submit).to_be_disabled()
            self.assertEqual(len(requests), 5)
            browser.close()

    def test_recovery_and_security_review(self):
        self.assertTrue((DIST / 'index.html').is_file(), 'Build platform/frontend first')
        with sync_playwright() as runner:
            browser = runner.chromium.launch(executable_path=os.environ.get('OCR_BROWSER_PATH') or None)
            page = browser.new_page()
            statuses = []
            submitted = []

            def route(req):
                from urllib.parse import urlsplit
                url = urlsplit(req.request.url)
                if url.hostname != 'ocr.invalid':
                    return req.abort()
                if url.path == '/api/setup/status':
                    statuses.append(1)
                    if len(statuses) == 1:
                        return req.fulfill(status=503, json={})
                    return req.fulfill(json={'setup_complete': False, 'setup_token_required': True})
                if url.path == '/api/setup/config':
                    return req.fulfill(json={'available_modules': []})
                if url.path == '/api/setup/complete':
                    submitted.append(req.request.post_data_json)
                    if len(submitted) == 2:
                        return req.fulfill(content_type='text/html', body='proxy fallback')
                    if len(submitted) == 3:
                        return req.abort('connectionreset')
                    return req.fulfill(status=403, json={'detail': '初始化令牌无效或缺失'})
                return serve_frontend(req, url)

            page.route('**/*', route)
            page.goto('http://ocr.invalid/setup')
            page.get_by_role('button', name='重新检查').click()
            for field, value in [('admin_username','probe'),('admin_email','probe@example.org'),('admin_password','ExamplePassword42'),('confirm_password','ExamplePassword42')]:
                page.locator('#setup-' + field).fill(value)
            next_btn = page.locator('.card-actions .btn--primary')
            next_btn.click()
            expect(page.get_by_role('alert')).to_have_text('请输入初始化令牌后再继续。')
            page.locator('.language-select').select_option('en-US')
            expect(page.get_by_role('alert')).to_have_text('Enter the setup token to continue.')
            page.locator('.language-select').select_option('zh-CN')
            token = page.locator('#setup-setup_token')
            expect(token).to_be_visible(); expect(token).to_have_attribute('type','password')
            steps = page.get_by_role('list', name='首次运行设置').get_by_role('listitem')
            expect(steps).to_have_count(4)
            expect(steps.nth(0)).to_have_attribute('aria-current', 'step')
            token.fill('fixture-only'); next_btn.click()
            expect(steps.nth(1)).to_have_attribute('aria-current', 'step')
            approve = page.get_by_role('switch'); expect(approve).to_be_checked()
            approve.click(); expect(approve).not_to_be_checked()
            next_btn.click(); expect(steps.nth(2)).to_have_attribute('aria-current', 'step')
            next_btn.click(); expect(steps.nth(3)).to_have_attribute('aria-current', 'step')
            next_btn.click()
            expect(page.get_by_role('alert')).to_have_text('初始化令牌无效或缺失')
            self.assertEqual(len(submitted),1)
            self.assertIs(submitted[0]['require_approval'],False)
            next_btn.click()
            expect(page.locator('.error-message')).to_contain_text('未收到有效的管理员会话')
            with page.expect_event('requestfailed', predicate=lambda r: r.url.endswith('/api/setup/complete')):
                next_btn.click()
            expect(next_btn).to_be_enabled()
            page.locator('.language-select').select_option('en-US')
            expect(page.get_by_role('alert')).to_contain_text('No valid administrator session was returned')
            self.assertEqual(len(submitted), 3)
            self.assertEqual(page.url, 'http://ocr.invalid/setup')
            self.assertEqual(page.evaluate("[localStorage.getItem('token'), localStorage.getItem('user')]"), [None, None])
            browser.close()


if __name__ == '__main__':
    unittest.main()
