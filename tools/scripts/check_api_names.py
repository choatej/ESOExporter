"""Check that every game name the add-on uses is in the ESO API documentation.

Names come from two places: the add-on's `read_globals` in `.luacheckrc`, and the constant names
the add-on spells as strings to look them up in `_G` (which Luacheck cannot see). Each must appear
in the documentation file for the manifest's `## APIVersion`.

The documentation is git-ignored and needs an ESOUI account to download, so this cannot run in CI
and skips, with a note, on a machine without it. It is looked for in `docs/` of this checkout and
then of the primary checkout (a git worktree has no copy of ignored files).

A name in the documentation can still behave differently in game; this only catches names that do
not exist.

Usage: ``python3 tools/scripts/check_api_names.py [repository root]``
"""

from __future__ import annotations

import re
import subprocess
import sys
from itertools import islice
from pathlib import Path

ADDON = "src/ESOExporter"

# Globals the add-on reads that are not part of the game's API: libraries and the game's Lua UI.
NOT_IN_THE_API = {
    "LibExportStore",
    "LibAsync",
    "LibAddonMenu2",
    "ZO_SavedVars",
    "CHAT_ROUTER",
    "EVENT_MANAGER",
    "d",
}

_BLOCK = re.compile(
    r'files\["src/ESOExporter/"\]\s*=\s*\{.*?read_globals\s*=\s*\{(.*?)\n\s*\},', re.S
)
_QUOTED = re.compile(r'"([^"]+)"')
_CONSTANT = re.compile(r'"([A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+)"')
_API_VERSION = re.compile(r"^## APIVersion:\s*(\d+)", re.M)


def declared_names(luacheckrc: str) -> set[str]:
    """The add-on's `read_globals`."""
    block = _BLOCK.search(luacheckrc)
    if not block:
        raise ValueError("no read_globals for src/ESOExporter/ in .luacheckrc")
    return set(_QUOTED.findall(block[1]))


def constant_names(sources: list[str]) -> set[str]:
    """The string literals that read as game constants, such as "EQUIP_SLOT_HEAD".

    `SI_` literals are left out: they are prefixes of the game's string ids, given to GetString,
    and the documentation does not list string ids.
    """
    found = {name for source in sources for name in _CONSTANT.findall(source)}
    return {name for name in found if not name.startswith("SI_")}


def missing_names(names: set[str], documentation: str) -> list[str]:
    words = set(re.findall(r"[A-Za-z_][A-Za-z0-9_]*", documentation))
    return sorted(names - words - NOT_IN_THE_API)


def documentation_folders(root: Path) -> list[Path]:
    folders = [root / "docs"]
    result = subprocess.run(
        ["git", "-C", str(root), "rev-parse", "--path-format=absolute", "--git-common-dir"],
        capture_output=True,
        text=True,
    )
    if result.returncode == 0:
        folders.append(Path(result.stdout.strip()).parent / "docs")
    return folders


def find_documentation(folders: list[Path], api_version: str) -> Path | None:
    """The documentation file whose heading names this API version."""
    heading = f"API Version {api_version}"
    for folder in folders:
        for path in sorted(folder.glob("ESOUIDocumentation*.txt")):
            with path.open(encoding="utf-8", errors="replace") as file:
                if any(heading in line for line in islice(file, 5)):
                    return path
    return None


def main(argv: list[str]) -> int:
    root = Path(argv[1]) if len(argv) > 1 else Path(__file__).resolve().parents[2]
    manifest = (root / ADDON / "ESOExporter.txt").read_text(encoding="utf-8")
    version = _API_VERSION.search(manifest)
    if not version:
        print("api names: the manifest has no ## APIVersion")
        return 1
    path = find_documentation(documentation_folders(root), version[1])
    if path is None:
        print(f"api names: skipped, no API documentation for {version[1]} (docs/DEVELOPMENT.md)")
        return 0
    sources = [p.read_text(encoding="utf-8") for p in sorted((root / ADDON).rglob("*.lua"))]
    names = declared_names((root / ".luacheckrc").read_text(encoding="utf-8"))
    names |= constant_names(sources)
    missing = missing_names(names, path.read_text(encoding="utf-8", errors="replace"))
    for name in missing:
        print(f"api names: {name} is not in {path.name}")
    if not missing:
        print(f"api names: ok, {len(names)} names against {path.name}")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
