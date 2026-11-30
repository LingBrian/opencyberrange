"""Optional browser smoke test against built assets with a mocked public setup API."""
import os
from pathlib import Path
import unittest
from playwright.sync_api import sync_playwright, expect

DIST = Path(__file__).resolve().parents[2] / 'platform/frontend/dist'


class SetupBrowser(unittest.TestCase):
    def test_recovery_and_security_review(self):
        self.assertTrue((DIST / 'index.html').is_file(), 'Build platform/frontend first')
        with sync_playwright() as runner:
            browser = runner.chromium.launch(executable_path=os.environ.get('OCR_BROWSER_PATH') or None)
            page = browser.new_page()
            statuses = []
            submitted = []

            def route(req):
                from urllib.parse import urlsplit, unquote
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
                    return req.fulfill(status=403, json={'detail': '初始化令牌无效或缺失'})
                if url.path.startswith('/api/'):
                    return req.fulfill(status=404, json={})
                path = (DIST / unquote(url.path).lstrip('/')).resolve()
                if not path.is_relative_to(DIST):
                    return req.abort()
                return req.fulfill(path=str(path if path.is_file() else DIST / 'index.html'))

            page.route('**/*', route)
            page.goto('http://ocr.invalid/setup')
            page.get_by_role('button', name='重新检查').click()
            for field, value in [('admin_username','probe'),('admin_email','probe@example.org'),('admin_password','ExamplePassword42'),('confirm_password','ExamplePassword42')]:
                page.locator('#setup-' + field).fill(value)
            next_btn = page.locator('.card-actions .btn--primary')
            next_btn.click()
            token = page.locator('#setup-setup_token')
            expect(token).to_be_visible(); expect(token).to_have_attribute('type','password')
            token.fill('fixture-only'); next_btn.click()
            approve = page.get_by_role('switch'); expect(approve).to_be_checked()
            approve.click(); expect(approve).not_to_be_checked()
            next_btn.click(); next_btn.click(); next_btn.click()
            expect(page.locator('.error-message')).to_have_text('初始化令牌无效或缺失')
            self.assertEqual(len(submitted),1)
            self.assertIs(submitted[0]['require_approval'],False)
            browser.close()


if __name__ == '__main__':
    unittest.main()
