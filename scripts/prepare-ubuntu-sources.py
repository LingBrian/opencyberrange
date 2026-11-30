"""Prepare a Noble deb822 candidate from a backup, without changing system APT."""
import argparse
from candidate_output import write_candidate
import re
from pathlib import Path
from urllib.parse import urlsplit

HOSTS = {'tuna': 'mirrors.tuna.tsinghua.edu.cn', 'ustc': 'mirrors.ustc.edu.cn'}


class SourcePolicyError(ValueError):
    """Fixed diagnostic safe to display without echoing source lines or credentials."""


SUITES = {'noble', 'noble-updates', 'noble-backports', 'noble-security'}


def mirror_url(value, provider):
    url = urlsplit(value)
    origins = {'archive.ubuntu.com': '/ubuntu', 'security.ubuntu.com': '/ubuntu', 'ports.ubuntu.com': '/ubuntu-ports'}
    repo = origins.get(url.netloc)
    # The Ubuntu installer also uses country archive aliases (e.g. cn.archive).
    if re.fullmatch(r'[a-z]{2}\.archive\.ubuntu\.com', url.netloc, re.ASCII | re.I):
        repo = '/ubuntu'
    if url.scheme in ('http', 'https') and repo and url.path.rstrip('/') == repo and not url.query and not url.fragment:
        return 'https://' + HOSTS[provider] + repo
    return value


def transform_list(text, provider):
    # Preserve deb/deb-src, options, whitespace, suites, components and comments.
    pattern = r'^(?P<prefix>[ \t]*deb(?:-src)?[ \t]+(?:\[[^\]\n]+\][ \t]+)?)(?P<url>\S+)(?P<gap>[ \t]+)(?P<suite>[^\s#]+)'
    def replace(m):
        if m['suite'] not in SUITES:
            return m.group()
        updated = mirror_url(m['url'], provider)
        if updated != m['url'] and re.search(r'(?:\[|\s)(?:trusted|allow-insecure|allow-weak|allow-downgrade-to-insecure)=(?:yes|true|1)(?=[\s\]])', m['prefix'], re.I):
            raise SourcePolicyError('原有软件源包含不安全的验证选项，拒绝生成候选。')
        return m['prefix'] + updated + m['gap'] + m['suite']
    result = re.sub(pattern, replace, text, flags=re.M)
    if result == text:
        raise SourcePolicyError('没有可安全替换的传统 Ubuntu Noble 软件源条目')
    return result


def transform(text, provider):
    changed = 0
    def stanza(match):
        nonlocal changed
        block = match.group()
        # Disabled archives often document an operator's fallback; keep them intact.
        if re.search(r'^Enabled:[ \t]*no[ \t]*$', block, re.M | re.I):
            return block
        suites = re.findall(r'^Suites:([^\n]*(?:\n[ \t][^\n]*)*)', block, re.M | re.I)
        if len(suites) != 1 or not suites[0].split() or not set(suites[0].split()) <= SUITES:
            return block
        def token(m):
            nonlocal changed
            original = m.group()
            replacement = mirror_url(original, provider)
            changed += int(replacement != original)
            return replacement
        # Replace individual URI tokens without flattening continuation lines,
        # reordering fallbacks or touching fields such as inline Signed-By.
        updated = re.sub(r'^(URIs:)([^\n]*(?:\n[ \t][^\n]*)*)',
                      lambda m: m[1] + re.sub(r'\S+', token, m[2]), block, flags=re.M | re.I)
        if updated != block and re.search(r'^(?:Trusted|Allow-Insecure|Allow-Weak|Allow-Downgrade-To-Insecure):\s*(?:yes|true|1)[ \t]*$', block, re.M | re.I):
            raise SourcePolicyError('原有软件源包含不安全的验证选项，拒绝生成候选。')
        return updated
    result = re.sub(r'(?:[^\n]+\n?)+', stanza, text)
    if not changed:
        raise SourcePolicyError('没有可安全替换的 Ubuntu Noble 官方 URI；请人工审核。')
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description='离线生成 Ubuntu 24.04 deb822 镜像配置候选。不安装或刷新软件源。')
    parser.add_argument('source', type=Path)
    parser.add_argument('target', type=Path)
    parser.add_argument('--provider', choices=HOSTS, default='tuna')
    parser.add_argument('--format', choices=['deb822', 'list'], default='deb822', help='备份文件格式，默认 deb822')
    args = parser.parse_args()
    try:
        convert = transform_list if args.format == 'list' else transform
        result = convert(args.source.read_text(encoding='utf-8-sig'), args.provider)
        write_candidate(args.target, result)
    except SourcePolicyError as exc:
        parser.exit(2, f'{exc}\n')
    except FileExistsError:
        parser.exit(2, '目标文件已存在。请选择新的候选文件路径，不会覆盖原文件。\n')
    except FileNotFoundError:
        parser.exit(2, '未找到源文件或目标目录。请检查输入备份和候选文件路径。\n')
    except PermissionError:
        parser.exit(2, '权限不足。请在有权读取备份和创建候选文件的目录中重试。\n')
    except UnicodeError:
        parser.exit(2, '输入文件不是有效的 UTF-8 文本，未生成候选配置。\n')
    except (ValueError, OSError):
        parser.exit(2, '未能生成候选配置，请检查 URI 格式及文件系统是否支持硬链接。\n')
    print('候选配置已生成，请审核 URI、Suites 和 Signed-By；尚未应用。')
