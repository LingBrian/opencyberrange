"""Emit a reproducible name/status and commit inventory without exporting worktree data."""
import argparse
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def git(*args):
    return subprocess.check_output(['git', '-C', str(ROOT), *args]).decode('utf-8')


def inventory(base, head):
    def commit(rev):
        return git('rev-parse', '--verify', '--end-of-options', rev + '^{commit}').strip()
    start, end = commit(base), commit(head)
    ancestor = git('merge-base', start, end).strip()
    fields = git('diff', '--no-renames', '--name-status', '-z', ancestor, end).split('\0')[:-1]
    # NUL-delimit both records and fields: subjects can contain tabs or quotes.
    log = git('log', '--reverse', '-z', '--format=%H%x00%s', ancestor + '..' + end)
    records = log.split('\0')[:-1]
    return dict(base=start, merge_base=ancestor, head=end,
                files=[dict(status=status, path=path) for status, path in zip(fields[::2], fields[1::2])],
                commits=[dict(hash=h, subject=title) for h, title in zip(records[::2], records[1::2])])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description='导出已提交文件和提交清单；不含工作区或暂存区改动。')
    parser.add_argument('--base', default='main')
    parser.add_argument('--head', default='HEAD')
    args = parser.parse_args()
    import sys
    sys.stdout.buffer.write((json.dumps(inventory(args.base, args.head), ensure_ascii=False, indent=2) + '\n').encode('utf-8'))
