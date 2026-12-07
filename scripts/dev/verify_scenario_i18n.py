#!/usr/bin/env python3
"""Check that a localization pass touched only the fields it was allowed to.

Compares the working tree against a git ref for every ``lab.yaml`` in the given
tracks and reports any field that changed without permission, plus any scenario
that stayed English or was truncated to a fragment.

    python scripts/dev/verify_scenario_i18n.py
    python scripts/dev/verify_scenario_i18n.py --ref 6a8afe9 --keys scenario,hints

``--keys`` lists the top-level fields a pass may edit. The scenario-specific
checks (source had no Chinese, result has Chinese, result not a fragment) only
run when ``scenario``/``scenario_brief`` is among them.
"""
from __future__ import annotations

import argparse
import pathlib
import subprocess
import sys

sys.stdout.reconfigure(encoding="utf-8")

REPO = pathlib.Path(__file__).resolve().parents[2]


def has_han(text: str) -> bool:
    return any("\u4e00" <= char <= "\u9fff" for char in (text or ""))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--ref", default="HEAD", help="git ref to compare against (default HEAD)")
    parser.add_argument("--tracks", nargs="*", default=["Linux", "Network", "Windows"], help="track directories under platform/labs")
    parser.add_argument("--keys", default="scenario,scenario_brief", help="top-level fields the pass may change")
    args = parser.parse_args()

    import yaml

    allowed = {key.strip() for key in args.keys.split(",") if key.strip()}
    check_scenario = bool(allowed & {"scenario", "scenario_brief"})

    changed = 0
    problems: list[str] = []
    for track in args.tracks:
        root = REPO / "platform" / "labs" / track
        if not root.is_dir():
            problems.append(f"{track}: no such track directory")
            continue
        for path in sorted(root.rglob("lab.yaml")):
            rel = path.relative_to(REPO).as_posix()
            old_text = subprocess.run(
                ["git", "show", f"{args.ref}:{rel}"], cwd=REPO, capture_output=True
            ).stdout.decode("utf-8")
            if not old_text:
                problems.append(f"{rel}: not present in {args.ref}")
                continue
            new_text = path.read_text(encoding="utf-8")
            if old_text == new_text:
                continue
            changed += 1
            old = yaml.safe_load(old_text) or {}
            new = yaml.safe_load(new_text) or {}
            if set(old) != set(new):
                problems.append(f"{rel}: key set changed")
                continue
            for key in old:
                if key not in allowed and old[key] != new[key]:
                    problems.append(f"{rel}: field {key} changed")
            if check_scenario:
                source = old.get("scenario") or ""
                result = new.get("scenario") or ""
                if has_han(source):
                    problems.append(f"{rel}: source scenario was already Chinese")
                if not has_han(result):
                    problems.append(f"{rel}: new scenario has no Chinese")
                elif len(result) < len(source) * 0.35:
                    problems.append(f"{rel}: suspiciously short ({len(result)} vs {len(source)})")
            if "\ufeff" in new_text or "\r\n" in new_text:
                problems.append(f"{rel}: BOM/CRLF")

    print(f"ref={args.ref} keys={','.join(sorted(allowed))} changed={changed} problems={len(problems)}")
    for item in problems[:20]:
        print("  ", item)
    if len(problems) > 20:
        print(f"   ... and {len(problems) - 20} more")
    return 1 if problems else 0


if __name__ == "__main__":
    raise SystemExit(main())
