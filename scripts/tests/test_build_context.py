"""BuildKit scratch export: credential fixtures must never reach COPY . ."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


class BuildContext(unittest.TestCase):
    def test_local_credentials_are_excluded(self):
        for service in ('frontend', 'backend'):
            with self.subTest(service=service), tempfile.TemporaryDirectory() as tmp:
                ctx = Path(tmp) / 'context'
                dest = Path(tmp) / 'result'
                (ctx / 'nested').mkdir(parents=True)
                shutil.copyfile(ROOT / 'platform' / service / '.dockerignore', ctx / '.dockerignore')
                (ctx / 'Dockerfile').write_text('FROM scratch\nCOPY . /payload/\n')
                names = ['.env', '.env.local', '.npmrc', '.netrc', '.pypirc']
                if service == 'backend':
                    names += ['pip.conf', 'pip.ini']
                for folder in (ctx, ctx / 'nested'):
                    for name in names:
                        (folder / name).write_text('test marker only')
                    (folder / 'public.txt').write_text('control')
                subprocess.run(['docker', 'build', '-q', '--output', f'type=local,dest={dest}', str(ctx)], check=True, timeout=60)
                for folder in (dest / 'payload', dest / 'payload/nested'):
                    self.assertTrue((folder / 'public.txt').is_file())
                    for name in names:
                        self.assertFalse((folder / name).exists(), name)


if __name__ == '__main__':
    unittest.main()
