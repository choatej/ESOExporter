"""Bring `## AddOnVersion` in each add-on manifest in step with its `## Version`.

release-please changes `## Version` (and the other version fields) in the release pull request.
It cannot compute `## AddOnVersion` (major * 10000 + minor * 100 + patch), so the release workflow
runs this on the release branch. `check_hygiene.py` fails a manifest where the two disagree.

    python3 tools/scripts/sync_versions.py            # rewrite the manifests
    python3 tools/scripts/sync_versions.py --check    # only report
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

from check_hygiene import add_on_version, parse_manifest

ADD_ON_LINE = re.compile(r"^(##\s*AddOnVersion\s*:\s*)(\S*)(.*)$", re.MULTILINE)


def sync_text(text: str) -> str:
    """Return the manifest text with `## AddOnVersion` computed from `## Version`."""
    version = parse_manifest(text)[0].get("Version")
    if version is None:
        raise ValueError("no ## Version")
    if not ADD_ON_LINE.search(text):
        raise ValueError("no ## AddOnVersion")
    return ADD_ON_LINE.sub(lambda m: f"{m[1]}{add_on_version(version)}{m[3]}", text, count=1)


def manifests(root: Path) -> list[Path]:
    src = root / "src"
    found = (p for p in src.glob("*/*") if p.suffix in (".txt", ".addon"))
    return sorted(p for p in found if p.stem == p.parent.name)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--check", action="store_true", help="report, do not write")
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    args = parser.parse_args(argv)
    stale = False
    for path in manifests(args.root):
        old = path.read_text(encoding="utf-8")
        try:
            new = sync_text(old)
        except ValueError as error:
            print(f"{path.relative_to(args.root)}: {error}", file=sys.stderr)
            return 1
        if new != old:
            stale = True
            print(f"{'stale' if args.check else 'updated'}: {path.relative_to(args.root)}")
            if not args.check:
                path.write_text(new, encoding="utf-8")
    return 1 if stale and args.check else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
