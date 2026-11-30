"""Verify the delivery inventory against a temporary repo, not the operator's tree."""
import importlib.util
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'export-change-inventory.py'


class ChangeInventory(unittest.TestCase):
    def test_committed_unicode_changes_only(self):
        spec = importlib.util.spec_from_file_location('change_inventory', SCRIPT)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            module.ROOT = root
            def git(*args):
                return subprocess.check_output(['git', '-c', 'user.name=fixture', '-c', 'user.email=test@example.invalid', *args], cwd=root).decode('utf-8').strip()
            git('init', '-q')
            git('commit', '--allow-empty', '-qm', 'base')
            base = git('rev-parse', 'HEAD')
            name = '指南 甲.md'
            (root/name).write_text('版本一', encoding='utf-8')
            git('add', '--', name)
            title = '文档：添加「指南」'
            git('commit', '-qm', title)
            head = git('rev-parse', 'HEAD')
            (root/name).unlink()
            (root/'未提交.md').write_text('不应导出', encoding='utf-8')
            git('add', '-A')
            report = module.inventory(base, head)
            self.assertEqual(report, dict(base=base, merge_base=base, head=head,
                files=[{'status':'A','path':name}], commits=[{'hash':head,'subject':title}]))
            empty = module.inventory(head, head)
            self.assertEqual((empty['files'], empty['commits']), ([], []))


if __name__ == '__main__':
    unittest.main()
