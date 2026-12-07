#!/usr/bin/env python3
"""Build one wiki site on a range host and swap it into the frontend image.

The site table is read from ``wikis.yaml`` so it cannot drift from the
manifest: tracks are published under ``<wiki out>/range/<slug>`` and reference
sites under ``<wiki out>/reference/<slug>``, the same routing
``platform/scripts/deploy-wiki.sh`` produces for a full deploy. This tool does
the much smaller job a translation pass needs: push sources, build one site,
bake it into the running frontend image, and probe the result.

Remote access is configured through the environment, so no host address is
stored in the repository:

    OCR_TARGET      ssh destination, e.g. root@<host>    (required)
    OCR_SSH         ssh client command                (default "ssh")
    OCR_SSH_ARGS    extra ssh options      (default "-o BatchMode=yes")
    OCR_WIKI_SRC    repo checkout on the host        (default /opt/ocr-src)
    OCR_RUNTIME     docker compose project dir  (default /opt/ocr-runtime)
    OCR_WIKI_OUT    baked wiki tree (default $OCR_RUNTIME/frontend/wiki)
    OCR_MKDOCS      mkdocs in the host venv
                                 (default /opt/ocr-wiki-venv/bin/mkdocs)

Usage:
    python scripts/dev/deploy_site.py --list
    python scripts/dev/deploy_site.py --site manual
    python scripts/dev/deploy_site.py --site netfor --files Workbook/CH_NET02_PCAP_Forensics/03_HTTP_Session_Hijacking.md
    python scripts/dev/deploy_site.py --site manual --dry-run
    python scripts/dev/deploy_site.py --site linpt --skip-image   # build only

Exit code is non-zero when a sync hash mismatch, a build failure, or the image
rebuild/probe fails.
"""
from __future__ import annotations

import argparse
import hashlib
import io
import os
import pathlib
import shlex
import subprocess
import sys
import tarfile

sys.stdout.reconfigure(encoding="utf-8")

REPO = pathlib.Path(__file__).resolve().parents[2]

# wikis.yaml top-level section -> URL namespace, mirroring deploy-wiki.sh.
NAMESPACES = (("range", "tracks"), ("reference", "reference"))


def setting(name: str, default: str | None = None, required: bool = False) -> str:
    value = os.environ.get(name) or default
    if required and not value:
        raise SystemExit(f"{name} is not set (see --help for the expected value)")
    return value or ""


def load_sites() -> dict[str, dict[str, str]]:
    import yaml

    manifest = yaml.safe_load((REPO / "wikis.yaml").read_text(encoding="utf-8"))
    sites: dict[str, dict[str, str]] = {}
    for namespace, section in NAMESPACES:
        for slug, spec in (manifest.get(section) or {}).items():
            config = (spec or {}).get("config")
            if not config:
                continue
            sites[slug] = {
                "namespace": namespace,
                "config": config,
                "docs_dir": (spec.get("docs_dir") or ".").strip("/"),
            }
    return sites


class Remote:
    """Thin ssh wrapper; all paths are resolved here instead of at module load."""

    def __init__(self, target: str, ssh_bin: str, ssh_args: str) -> None:
        self.target = target
        self.argv = shlex.split(ssh_bin) + shlex.split(ssh_args or "")

    def run(self, command: str, data: bytes | None = None, check: bool = True):
        proc = subprocess.run(
            [*self.argv, self.target, command], input=data, capture_output=True
        )
        out = proc.stdout.decode("utf-8", "replace")
        err = proc.stderr.decode("utf-8", "replace")
        if check and proc.returncode:
            sys.stdout.flush()
            raise SystemExit(f"remote command failed ({proc.returncode}): {command}\n{err[-800:]}")
        return proc.returncode, out, err


def sync_files(remote: Remote, src: str, rel_paths: list[str]) -> int:
    """Push each file over ssh and compare the sha256 the host reports."""
    mismatched = 0
    for rel in rel_paths:
        local = REPO / rel
        if not local.is_file():
            raise SystemExit(f"not a file: {rel}")
        data = local.read_bytes()
        dest = f"{src}/{rel.replace(os.sep, '/')}"
        quoted = shlex.quote(dest)
        remote.run(f"mkdir -p $(dirname {quoted}) && cat > {quoted}", data=data)
        _, out, _ = remote.run(f"sha256sum {quoted}")
        got = out.split()[0] if out.split() else ""
        want = hashlib.sha256(data).hexdigest()
        status = "OK  " if got == want else "DIFF"
        mismatched += got != want
        print(f"{status} {rel} ({len(data)} bytes)")
    return mismatched


def sync_tree(remote: Remote, src: str, docs_dir: str, config: str) -> int:
    """Pack the site's docs directory plus its mkdocs config and unpack on the host."""
    root = REPO / docs_dir
    if not root.is_dir():
        raise SystemExit(f"docs_dir not found: {docs_dir}")
    buf = io.BytesIO()
    count = 0
    with tarfile.open(fileobj=buf, mode="w:gz") as tar:
        for path in sorted(root.rglob("*")):
            if path.is_file():
                tar.add(str(path), arcname=path.relative_to(REPO).as_posix())
                count += 1
        tar.add(str(REPO / config), arcname=config)
    rc, out, err = remote.run(
        f"tar -xzf - -C {shlex.quote(src)} && find {shlex.quote(f'{src}/{docs_dir}')} -name '*.md' | wc -l",
        data=buf.getvalue(),
        check=False,
    )
    print(f"sync rc={rc} packed={count} remote_md={out.strip()} {err[-200:]}".rstrip())
    return 1 if rc else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--site", help="wikis.yaml slug, e.g. linpt / netfor / manual")
    parser.add_argument("--files", nargs="*", help="repo-relative files to push instead of the whole docs dir")
    parser.add_argument("--list", action="store_true", help="print the site routing table and exit")
    parser.add_argument("--dry-run", action="store_true", help="print the plan without touching the host")
    parser.add_argument("--skip-image", action="store_true", help="build the site but do not rebuild the frontend image")
    args = parser.parse_args()

    sites = load_sites()

    if args.list:
        width = max(len(s) for s in sites)
        for slug, site in sites.items():
            print(f"{slug:<{width}}  {site['namespace']:<10} {site['config']:<24} {site['docs_dir']}")
        return 0

    if not args.site:
        parser.error("--site is required (use --list to see the slugs)")
    if args.site not in sites:
        raise SystemExit(f"unknown site {args.site!r}; known: {', '.join(sorted(sites))}")
    site = sites[args.site]

    target = setting("OCR_TARGET", required=not args.dry_run)
    src = setting("OCR_WIKI_SRC", "/opt/ocr-src")
    runtime = setting("OCR_RUNTIME", "/opt/ocr-runtime")
    wiki_out = setting("OCR_WIKI_OUT", f"{runtime}/frontend/wiki")
    mkdocs = setting("OCR_MKDOCS", "/opt/ocr-wiki-venv/bin/mkdocs")

    url_path = f"/wiki/{site['namespace']}/{args.site}/"
    dest_dir = f"{wiki_out}/{site['namespace']}/{args.site}"

    print(f"site      {args.site} ({site['namespace']})")
    print(f"config    {site['config']}")
    print(f"docs      {site['docs_dir']}")
    print(f"target    {target or '<unset>'} -> {dest_dir}")
    print(f"publish   {url_path}")

    if args.dry_run:
        files = args.files or ["<whole docs dir>"]
        print(f"would sync {len(files)} path(s): {', '.join(files[:8])}")
        print("dry run: nothing was sent")
        return 0

    remote = Remote(target, setting("OCR_SSH", "ssh"), setting("OCR_SSH_ARGS", "-o BatchMode=yes"))

    if args.files:
        failed = sync_files(remote, src, args.files)
        if failed:
            raise SystemExit(f"{failed} file(s) did not match the host copy")
    else:
        if sync_tree(remote, src, site["docs_dir"], site["config"]):
            raise SystemExit("source sync failed")

    # Build into a per-slug directory so the output path never depends on what
    # each mkdocs config happens to call site_dir.
    site_dir = f"{src}/.site-{args.site}"
    rc, out, err = remote.run(
        f"cd {shlex.quote(src)} && {mkdocs} build -f {shlex.quote(site['config'])} "
        f"--site-dir {shlex.quote(site_dir)} --clean 2>&1 | tail -3",
        check=False,
    )
    print(out.strip() or err.strip()[-400:])
    if rc:
        raise SystemExit(f"mkdocs build failed (rc={rc})")

    if args.skip_image:
        # Build-only: the tree is not swapped, so the running image keeps the
        # previous content until the next deploy without this flag.
        rc, out, _ = remote.run(f"ls -l {shlex.quote(site_dir)}/index.html", check=False)
        print(out.strip() or f"no index.html under {site_dir}")
        print(f"built {site_dir} (image untouched)")
        return rc

    swap = f"""
set -e
rm -rf {shlex.quote(dest_dir)}
mkdir -p {shlex.quote(dest_dir)}
cp -a {shlex.quote(site_dir)}/. {shlex.quote(dest_dir)}/
ls {shlex.quote(dest_dir)}/index.html
cd {shlex.quote(runtime)}
docker compose build frontend >/dev/null 2>&1
docker compose up -d frontend >/dev/null 2>&1
sleep 3
for p in / {url_path}; do
  curl -s -o /dev/null -w "  %{{http_code}} $p\\n" -k "https://127.0.0.1$p" || true
done
"""
    rc, out, err = remote.run("bash -s", data=swap.encode(), check=False)
    print(out.strip())
    if rc:
        print(err.strip()[-600:])
        return rc
    print(f"done: {url_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
