"""Prepare a Noble deb822 candidate from a backup, without changing system APT."""
import argparse
import os
import re
from pathlib import Path
from urllib.parse import urlsplit

HOSTS = {'tuna': 'mirrors.tuna.tsinghua.edu.cn', 'ustc': 'mirrors.ustc.edu.cn'}


def transform(text, provider):
    changed = 0
    def stanza(match):
        nonlocal changed
        block = match.group()
        suites = re.findall(r'^Suites:[ \t]*([^\n]+)$', block, re.M | re.I)
        if len(suites) != 1 or not set(suites[0].split()) <= {'noble', 'noble-updates', 'noble-backports', 'noble-security'}:
            return block
        # Conservative: do not rewrite multivalue/continued URIs or suites.
        if re.search(r'^(?:Suites|URIs):[^\n]*\n[ \t]', block, re.M | re.I):
            return block
        def uri(m):
            nonlocal changed
            url = urlsplit(m[2])
            origins = {'archive.ubuntu.com': '/ubuntu', 'security.ubuntu.com': '/ubuntu', 'ports.ubuntu.com': '/ubuntu-ports'}
            repo = origins.get(url.netloc)
            if url.scheme not in ('https', 'http') or not repo or url.path.rstrip('/') != repo or url.query or url.fragment:
                return m.group()
            changed += 1
            return m[1] + 'https://' + HOSTS[provider] + repo + m[3]
        return re.sub(r'^(URIs:[ \t]*)(\S+)([ \t]*)$', uri, block, flags=re.M | re.I)
    result = re.sub(r'(?:[^\n]+\n?)+', stanza, text)
    if not changed:
        raise ValueError('没有可安全替换的 Ubuntu Noble 官方 URI；请人工审核。')
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description='离线生成 Ubuntu 24.04 deb822 镜像配置候选。不安装或刷新软件源。')
    parser.add_argument('source', type=Path)
    parser.add_argument('target', type=Path)
    parser.add_argument('--provider', choices=HOSTS, default='tuna')
    args = parser.parse_args()
    try:
        result = transform(args.source.read_text(encoding='utf-8'), args.provider)
        with os.fdopen(os.open(args.target, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600), 'w', encoding='utf-8') as output:
            output.write(result)
    except (ValueError, OSError) as exc:
        parser.exit(2, f'未能生成候选配置（{type(exc).__name__}），不会覆盖原文件。\n')
    print('候选配置已生成，请审核 URI、Suites 和 Signed-By；尚未应用。')
