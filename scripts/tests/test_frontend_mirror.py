"""Run the frontend builder's dependency step against an isolated npm registry."""
import base64
import gzip
import hashlib
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


FRONTEND = Path(__file__).resolve().parents[2] / 'platform' / 'frontend'


class FrontendMirrorTest(unittest.TestCase):
    def test_ci_fetches_locked_tarballs_only_from_selected_registry(self):
        # Use the real paths (including a scoped package and a mirror prefix),
        # but serve harmless local tarballs with matching integrity hashes.
        entries = json.loads((FRONTEND / 'package-lock.json').read_text())['packages']
        packages = {'': {'dependencies': {}}}
        tarballs = {}
        for name in ('@intlify/core-base', 'picocolors'):
            key = 'node_modules/' + name
            version = entries[key]['version']
            data = json.dumps({'name': name, 'version': version}).encode()
            archive = io.BytesIO()
            with tarfile.open(fileobj=archive, mode='w') as tar:
                info = tarfile.TarInfo('package/package.json')
                info.size = len(data)
                tar.addfile(info, io.BytesIO(data))
            blob = gzip.compress(archive.getvalue())
            url = entries[key]['resolved']
            tarballs['/private/npm/' + name + '/-/' + url.rsplit('/', 1)[1]] = blob
            packages['']['dependencies'][name] = version
            packages[key] = {'resolved': url, 'version': version, 'integrity':
                             'sha512-' + base64.b64encode(hashlib.sha512(blob).digest()).decode()}

        requests = []

        class Registry(BaseHTTPRequestHandler):
            def do_GET(self):
                requests.append(self.path)
                if self.path not in tarballs:
                    self.send_error(404)
                    return
                self.send_response(200)
                self.end_headers()
                self.wfile.write(tarballs[self.path])

            def log_message(self, *args):
                pass

        # Extract the install step(s) so the test exercises the Dockerfile itself.
        steps = (FRONTEND / 'Dockerfile').read_text().split('COPY package*.json ./', 1)[1].split('COPY . .', 1)[0]
        # BuildKit consumes the mount option before invoking the shell. The
        # host-side test uses a fresh NPM_CONFIG_CACHE instead (below).
        commands = [line[4:] for line in steps.replace('\\\n', '').splitlines() if line.startswith('RUN ')]
        command = '\n'.join(cmd.split(None, 1)[1] if cmd.startswith('--mount=') else cmd for cmd in commands)
        with tempfile.TemporaryDirectory() as tmp, ThreadingHTTPServer(('127.0.0.1', 0), Registry) as server:
            root = Path(tmp)
            (root / 'package.json').write_text(json.dumps(packages['']))
            (root / 'package-lock.json').write_text(json.dumps({'lockfileVersion': 3, 'packages': packages}, indent=2))
            threading.Thread(target=server.serve_forever, daemon=True).start()
            try:
                env = {k: v for k, v in os.environ.items() if not k.lower().startswith('npm_config_')}
                env.update(NPM_CONFIG_REGISTRY=f'http://127.0.0.1:{server.server_port}/private/npm/',
                           NPM_CONFIG_CACHE=str(root / 'cache'), NPM_CONFIG_AUDIT='false',
                           NPM_CONFIG_UPDATE_NOTIFIER='false', NPM_CONFIG_FETCH_RETRIES='0',
                           HTTPS_PROXY='http://127.0.0.1:1',
                           HTTP_PROXY='http://127.0.0.1:1', NO_PROXY='127.0.0.1')
                shell = os.environ.get('TEST_SH') or shutil.which('sh')
                result = subprocess.run([shell, '-ec', command], cwd=root, env=env,
                                        capture_output=True, text=True, timeout=60)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertCountEqual(requests, tarballs.keys())
            finally:
                server.shutdown()


if __name__ == '__main__':
    unittest.main()
