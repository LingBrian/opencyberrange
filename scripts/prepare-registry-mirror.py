"""Prepare an offline Docker Engine config candidate; never edit the input or restart Docker."""
import argparse
import json
from candidate_output import write_candidate
from pathlib import Path
from urllib.parse import urlsplit


class CandidateError(ValueError):
    """Only fixed, non-sensitive operator guidance may be displayed."""


def unique_object(pairs):
    obj = {}
    for key, value in pairs:
        if key in obj:
            raise CandidateError('配置包含重复字段，无法无损合并')
        obj[key] = value
    return obj


def endpoint_identity(value):
    # Compare authorities, not spelling. Preserve any existing operator entry.
    try:
        parsed = urlsplit(value)
        if (parsed.scheme == 'https' and parsed.hostname and parsed.username is None
                and parsed.path in ('', '/') and not parsed.query and not parsed.fragment):
            return parsed.hostname.casefold(), 443 if parsed.port is None else parsed.port
    except ValueError:
        pass
    return None


def prepare(source, target, mirror):
    if any(c.isspace() or ord(c) < 32 or c == '\x7f' for c in mirror) or any(c in mirror for c in '@?#\\'):
        raise CandidateError('镜像地址不能包含凭据、空白、查询或片段')
    url = urlsplit(mirror)
    if url.scheme != 'https' or not url.hostname or url.path not in ('', '/') or url.port == 0:
        raise CandidateError('请使用可信 HTTPS registry mirror 根地址')
    if source.resolve() == target.resolve():
        raise CandidateError('候选文件不能与输入相同')
    # Backups copied or edited on Windows may carry a UTF-8 BOM. Accept it
    # on input; Docker receives ordinary UTF-8 from write_candidate().
    config = json.loads(source.read_text(encoding='utf-8-sig'), object_pairs_hook=unique_object)
    if not isinstance(config, dict):
        raise CandidateError('配置根节点必须是对象')
    mirrors = config.setdefault('registry-mirrors', [])
    if not isinstance(mirrors, list) or not all(isinstance(item, str) for item in mirrors):
        raise CandidateError('registry-mirrors 必须为字符串数组')
    if not any(endpoint_identity(item) == endpoint_identity(mirror) for item in mirrors):
        mirrors.append(mirror.rstrip('/'))
    data = json.dumps(config, indent=2, ensure_ascii=False, allow_nan=False) + '\n'
    write_candidate(target, data)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description='将可信 Docker Hub 镜像地址追加到配置副本；不会应用配置或重启服务。')
    parser.add_argument('source', type=Path, help='现有配置的备份副本；无现有配置时使用内容为 {} 的文件')
    parser.add_argument('target', type=Path, help='尚不存在的候选文件')
    parser.add_argument('mirror', help='自有或管理员确认可信的 HTTPS 镜像根地址')
    args = parser.parse_args()
    try:
        prepare(args.source, args.target, args.mirror)
    except CandidateError as exc:
        parser.exit(2, f'{exc}。未应用配置。\n')
    except json.JSONDecodeError as exc:
        parser.exit(2, f'配置不是有效 JSON：第 {exc.lineno} 行、第 {exc.colno} 列。请核对备份文件。\n')
    except FileExistsError:
        parser.exit(2, '候选文件已存在。请选择新的输出路径，不会覆盖原件。\n')
    except FileNotFoundError:
        parser.exit(2, '未找到配置备份或输出目录。\n')
    except PermissionError:
        parser.exit(2, '读取备份或写入候选文件的权限不足。\n')
    except (ValueError, OSError):
        parser.exit(2, '未能生成候选配置。请检查 UTF-8 编码、镜像地址与文件系统。\n')
    print('候选配置已生成。请在受保护的位置审核；尚未应用。')
