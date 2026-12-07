#!/usr/bin/env python3
"""Report how much of the lab catalog is still English, per track.

Counts labs and hints whose text contains no CJK characters, so a localization
pass has a number to drive from instead of eyeballing pages.

    python scripts/dev/lab_i18n_stats.py
    python scripts/dev/lab_i18n_stats.py --track Windows --no-hints
"""
from __future__ import annotations

import argparse
import pathlib
import sys
from collections import defaultdict

sys.stdout.reconfigure(encoding="utf-8")

REPO = pathlib.Path(__file__).resolve().parents[2]


def has_han(text) -> bool:
    return any("\u4e00" <= char <= "\u9fff" for char in (text or ""))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--track", nargs="*", help="track directories to include (default: all)")
    parser.add_argument("--no-hints", action="store_true", help="skip the hint columns")
    args = parser.parse_args()

    import yaml

    root = REPO / "platform" / "labs"
    paths = sorted(root.rglob("lab.yaml"))
    if args.track:
        wanted = {name.lower() for name in args.track}
        paths = [p for p in paths if p.relative_to(root).parts[0].lower() in wanted]

    scenarios: dict[str, list[int]] = defaultdict(lambda: [0, 0, 0])  # labs, english, chars
    hints: dict[str, list[int]] = defaultdict(lambda: [0, 0, 0])

    for path in paths:
        track = path.relative_to(root).parts[0]
        data = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
        scenarios[track][0] += 1
        scenario = data.get("scenario") or ""
        if scenario and not has_han(scenario):
            scenarios[track][1] += 1
            scenarios[track][2] += len(scenario)
        if args.no_hints:
            continue
        for hint in data.get("hints") or []:
            text = (hint or {}).get("text") or ""
            hints[track][0] += 1
            if text and not has_han(text):
                hints[track][1] += 1
                hints[track][2] += len(text)

    if args.no_hints:
        print(f"{'track':24s} {'labs':>5s} {'ENscen':>7s} {'ENchars':>9s}")
        for track, (labs, english, chars) in sorted(scenarios.items()):
            print(f"{track:24s} {labs:5d} {english:7d} {chars:9d}")
        print("TOTAL scenario chars:", sum(v[2] for v in scenarios.values()))
        return 0

    print(f"{'track':24s} {'labs':>5s} {'ENscen':>7s} {'ENchars':>9s} | {'hints':>5s} {'ENhints':>7s} {'ENchars':>9s}")
    for track, (labs, english, chars) in sorted(scenarios.items()):
        hint = hints[track]
        print(f"{track:24s} {labs:5d} {english:7d} {chars:9d} | {hint[0]:5d} {hint[1]:7d} {hint[2]:9d}")
    print("TOTAL scenario chars:", sum(v[2] for v in scenarios.values()))
    print("TOTAL hint chars:", sum(v[2] for v in hints.values()))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
