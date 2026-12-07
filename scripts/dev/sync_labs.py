#!/usr/bin/env python3
"""Mirror ``platform/labs`` to a range host and optionally re-import the catalog.

The backend mounts the lab tree read-only, so changing a ``lab.yaml`` on the
host is not enough: the database still serves the old names, scenarios, and
hints until ``discover_labs`` runs. This tool does both steps in order.

Remote access is configured through the environment:

    OCR_TARGET      ssh destination, e.g. root@<host>   (required)
    OCR_LAB_SRC     repo checkout on the host       (default /opt/ocr-src)
    OCR_RUNTIME     docker compose project dir  (default /opt/ocr-runtime)
    OCR_SSH         ssh client command                (default "ssh")
    OCR_SSH_ARGS    extra ssh options      (default "-o BatchMode=yes")

Usage:
    python scripts/dev/sync_labs.py --dry-run
    python scripts/dev/sync_labs.py
    python scripts/dev/sync_labs.py --discover
"""
from __future__ import annotations

import argparse
import io
import os
import pathlib
import shlex
import subprocess
import sys
import tarfile

sys.stdout.reconfigure(encoding="utf-8")

REPO = pathlib.Path(__file__).resolve().parents[2]
LABS = REPO / "platform" / "labs"


def setting(name: str, default: str | None = None, required: bool = False) -> str:
    value = os.environ.get(name) or default
    if required and not value:
        raise SystemExit(f"{name} is not set (see --help for the expected value)")
    return value or ""


def remote_run(target: str, command: str, data: bytes | None = None, check: bool = False):
    argv = shlex.split(setting("OCR_SSH", "ssh")) + shlex.split(setting("OCR_SSH_ARGS", "-o BatchMode=yes"))
    proc = subprocess.run([*argv, target, command], input=data, capture_output=True)
    out = proc.stdout.decode("utf-8", "replace")
    err = proc.stderr.decode("utf-8", "replace")
    if check and proc.returncode:
        raise SystemExit(f"remote command failed ({proc.returncode}): {command}\n{err[-800:]}")
    return proc.returncode, out, err


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--dry-run", action="store_true", help="report what would be sent and exit")
    parser.add_argument("--discover", action="store_true", help="run discover_labs.py in the backend afterwards")
    args = parser.parse_args()

    dest = setting("OCR_LAB_SRC", "/opt/ocr-src")
    runtime = setting("OCR_RUNTIME", "/opt/ocr-runtime")
    if not LABS.is_dir():
        raise SystemExit(f"no lab tree at {LABS}")

    labs = sorted(LABS.rglob("lab.yaml"))
    print(f"labs      {len(labs)} lab.yaml under {LABS.relative_to(REPO).as_posix()}")
    print(f"target    {setting('OCR_TARGET') or '<unset>'} -> {dest}/platform/labs")

    if args.dry_run:
        print("dry run: nothing was sent")
        return 0

    target = setting("OCR_TARGET", required=True)

    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w:gz") as tar:
        for path in sorted(LABS.rglob("*")):
            if path.is_file():
                tar.add(str(path), arcname=path.relative_to(REPO).as_posix())
    payload = buf.getvalue()
    print(f"tar       {len(payload) / 1024 / 1024:.1f} MiB")

    rc, out, err = remote_run(
        target,
        f"tar -xzf - -C {shlex.quote(dest)} && find {shlex.quote(dest + '/platform/labs')} "
        "-name lab.yaml | wc -l",
        data=payload,
    )
    print(f"sync      rc={rc} remote_labs={out.strip()} {err.strip()[-200:]}".rstrip())
    if rc:
        return rc

    if not args.discover:
        print("note      run with --discover to re-import the catalog, otherwise the API keeps the old text")
        return 0

    rc, out, err = remote_run(
        target,
        f"cd {shlex.quote(runtime)} && docker compose exec -T backend "
        "python /app/app/scripts/discover_labs.py 2>&1 | tail -8",
    )
    print(out.strip() or err.strip()[-400:])
    if rc:
        print("hint      the script may be missing inside the container; copy it there first with docker compose cp")
    return rc


if __name__ == "__main__":
    raise SystemExit(main())
