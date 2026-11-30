"""Offline CLI regression for host configuration candidates (never touch host settings)."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

SCRIPTS = Path(__file__).resolve().parents[1]


class MirrorCandidates(unittest.TestCase):
    def test_registry_merge_and_rejected_inputs(self):
        with tempfile.TemporaryDirectory() as tmp:
            src, dest = [Path(tmp) / name for name in ('original', 'candidate')]
            initial = {'log-driver':'local', 'registry-mirrors':['https://first.example']}
            src.write_text(json.dumps(initial))
            args = [sys.executable, str(SCRIPTS/'prepare-registry-mirror.py'), str(src), str(dest)]
            invalid = 'https://user:do-not-print@mirror.example'
            error = subprocess.run(args + [invalid], capture_output=True)
            self.assertNotEqual(error.returncode, 0)
            self.assertNotIn(b'do-not-print', error.stderr + error.stdout)
            self.assertFalse(dest.exists())
            subprocess.run(args + ['https://second.example'], check=True, capture_output=True)
            expected = dict(initial, **{'registry-mirrors': initial['registry-mirrors'] + ['https://second.example']})
            self.assertEqual(json.loads(dest.read_bytes()), expected)
            self.assertNotEqual(subprocess.run(args + ['https://third.example'], capture_output=True).returncode, 0)
            self.assertEqual(json.loads(dest.read_bytes()), expected)
            self.assertEqual(json.loads(src.read_bytes()), initial)

    def test_windows_bom_backups_produce_linux_utf8_candidates(self):
        cases = [ ('prepare-registry-mirror.py', '{"labels":["环境=学习"]}', ['https://mirror.example'], '环境=学习'),
                  ('prepare-ubuntu-sources.py', 'deb http://archive.ubuntu.com/ubuntu noble main # 学习', ['--format','list'], 'mirrors.tuna.tsinghua.edu.cn'),
                  ('prepare-ubuntu-sources.py', 'URIs: http://archive.ubuntu.com/ubuntu\r\nSuites: noble\r\nTypes: deb', [], 'mirrors.tuna.tsinghua.edu.cn') ]
        for script, content, flags, marker in cases:
            with self.subTest(script=script, flags=flags), tempfile.TemporaryDirectory() as tmp:
                src, dest = [Path(tmp) / name for name in ('original', 'candidate')]
                backup = (content + '\r\n').encode('utf-8-sig')
                src.write_bytes(backup)
                subprocess.run([sys.executable, str(SCRIPTS/script), str(src), str(dest), *flags], check=True, capture_output=True)
                result = dest.read_bytes()
                self.assertIn(marker, result.decode('utf-8'))
                self.assertFalse(result.startswith(b'\xef\xbb\xbf'))
                self.assertNotIn(b'\r\n', result)
                self.assertEqual(src.read_bytes(), backup)

    def test_equivalent_https_registry_preserves_original_spelling(self):
        with tempfile.TemporaryDirectory() as tmp:
            src, dest = [Path(tmp) / name for name in ('original', 'candidate')]
            initial = {'registry-mirrors':['https://Mirror.Example:443/', 'https://mirror.example:8443']}
            src.write_text(json.dumps(initial))
            subprocess.run([sys.executable, str(SCRIPTS/'prepare-registry-mirror.py'), str(src), str(dest), 'https://mirror.example'], check=True, capture_output=True)
            self.assertEqual(json.loads(dest.read_bytes()), initial)

    def test_country_archive_alias_and_unrelated_urls(self):
        with tempfile.TemporaryDirectory() as tmp:
            src, dest = [Path(tmp) / name for name in ('original', 'candidate')]
            original = ('deb http://cn.archive.ubuntu.com/ubuntu noble main\n'
                        'deb http://us.archive.ubuntu.com/ubuntu jammy main\n'
                        'deb https://cn.archive.ubuntu.com.example.org/ubuntu noble main\n'
                        'deb https://cn.archive.ubuntu.com/ubuntu-ports noble main\n')
            src.write_text(original)
            subprocess.run([sys.executable, str(SCRIPTS/'prepare-ubuntu-sources.py'), str(src), str(dest), '--format', 'list'], check=True, capture_output=True)
            self.assertEqual(dest.read_text(), original.replace('http://cn.archive.ubuntu.com/ubuntu', 'https://mirrors.tuna.tsinghua.edu.cn/ubuntu', 1))

    def test_multiline_deb822_preserves_unrelated_uris_and_mixed_suites(self):
        first = ('Types: deb\nURIs: https://fallback.example/ubuntu\n  http://cn.archive.ubuntu.com/ubuntu\n'
                 'Suites: noble\n noble-updates noble-security\nComponents: main\nSigned-By: /keys/example\n')
        mixed = first.replace('noble-updates noble-security', 'jammy')
        disabled = first + 'Enabled: no\n'
        with tempfile.TemporaryDirectory() as tmp:
            src, dest = [Path(tmp) / name for name in ('original', 'candidate')]
            src.write_text(first + '\n' + mixed + '\n' + disabled)
            subprocess.run([sys.executable, str(SCRIPTS/'prepare-ubuntu-sources.py'), str(src), str(dest)], check=True, capture_output=True)
            self.assertEqual(dest.read_text(), first.replace('http://cn.archive.ubuntu.com', 'https://mirrors.tuna.tsinghua.edu.cn') + '\n' + mixed + '\n' + disabled)

    def test_refuse_existing_signature_bypass_on_rewritten_source(self):
        for fmt, source in [('deb822', 'Types: deb\nURIs: http://archive.ubuntu.com/ubuntu\nSuites: noble\nTrusted: yes\n'),
                            ('list', 'deb [arch=amd64 allow-insecure=true] http://archive.ubuntu.com/ubuntu noble main\n')]:
            with self.subTest(fmt=fmt), tempfile.TemporaryDirectory() as tmp:
                src, dest = [Path(tmp) / name for name in ('original', 'candidate')]
                src.write_text(source)
                result = subprocess.run([sys.executable, str(SCRIPTS/'prepare-ubuntu-sources.py'), str(src), str(dest), '--format', fmt], capture_output=True)
                self.assertEqual(result.returncode, 2)
                self.assertNotIn(b'archive.ubuntu.com', result.stderr)
                self.assertNotIn(b'ValueError', result.stderr)
                self.assertFalse(dest.exists())
                self.assertEqual(src.read_text(), source)

    def test_noble_candidates_only_change_known_uri(self):
        for fmt, original in [('deb822', 'Types: deb\nURIs: http://ports.ubuntu.com/ubuntu-ports\nSuites: noble-security\nComponents: main\nSigned-By: /keys/example\n'),
                              ('list', 'deb [arch=arm64 signed-by=/keys/example] http://ports.ubuntu.com/ubuntu-ports noble main # note\n')]:
            with self.subTest(fmt=fmt), tempfile.TemporaryDirectory() as tmp:
                src, dest = [Path(tmp) / name for name in ('original', 'candidate')]
                src.write_text(original)
                args = [sys.executable, str(SCRIPTS/'prepare-ubuntu-sources.py'), str(src), str(dest), '--format', fmt, '--provider', 'ustc']
                subprocess.run(args, check=True, capture_output=True)
                self.assertEqual(dest.read_text(), original.replace('http://ports.ubuntu.com', 'https://mirrors.ustc.edu.cn'))
                self.assertEqual(src.read_text(), original)
                self.assertNotEqual(subprocess.run(args, capture_output=True).returncode, 0)


if __name__ == '__main__':
    unittest.main()
