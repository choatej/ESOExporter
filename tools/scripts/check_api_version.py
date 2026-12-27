"""Report ESO API versions newer than the add-on's manifest, run daily by `api-version.yml`.

Standard library only, so the workflow installs nothing. The versions come from the README on the
`live` and `pts` branches of https://github.com/esoui/esoui, a community-run mirror of the game's UI
source. A line it cannot find is an error, so a changed format fails the run instead of going quiet.

With ``--open-issues`` it opens one issue for each new version and stage through the `gh` CLI,
assigned to ``$GITHUB_REPOSITORY_OWNER`` so that GitHub notifies them. An issue with the same title,
open or closed, is never opened again. Without the flag it only prints.

Every issue has the same fields. This script has no source for the release date or ZOS's patch
notes, so they start as unknown; `.claude/skills/api-version-issue/` says how to fill them in.

Usage: ``python3 tools/scripts/check_api_version.py [--open-issues] [repository root]``
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import urllib.request
from pathlib import Path
from typing import NamedTuple

MANIFEST = "src/ESOExporter/ESOExporter.txt"
README_URL = "https://raw.githubusercontent.com/esoui/esoui/{branch}/README.md"
BRANCHES = ("live", "pts")
MIRROR_URL = "https://github.com/esoui/esoui"
WIKI_URL = "https://wiki.esoui.com/APIVersion"
UNKNOWN = "not known yet"

MANIFEST_API = re.compile(r"^##\s*APIVersion\s*:\s*([\d \t]+?)\s*$", re.MULTILINE)
README_API = re.compile(r"Last update:\s*([\d.]+)\s*\(API\s*(\d+)\)")


class Release(NamedTuple):
    branch: str
    game: str
    api: int


def supported_api(manifest: str) -> int:
    """The newest API version the manifest lists; it may list two."""
    match = MANIFEST_API.search(manifest)
    if match is None:
        raise ValueError(f"no '## APIVersion:' line in {MANIFEST}")
    return max(int(number) for number in match[1].split())


def parse_readme(branch: str, readme: str) -> Release:
    match = README_API.search(readme)
    if match is None:
        raise ValueError(f"no 'Last update: X (API N)' line in the {branch} README")
    return Release(branch, match[1], int(match[2]))


def newer_releases(supported: int, releases: list[Release]) -> list[Release]:
    """Releases past the supported version; PTS is left out once the same version is live."""
    live = max((r.api for r in releases if r.branch == "live"), default=0)
    return [r for r in releases if r.api > supported and (r.branch == "live" or r.api > live)]


def issue_title(release: Release) -> str:
    where = "is live" if release.branch == "live" else "is on PTS"
    return f"API {release.api} {where}"


def update_number(api: int) -> int:
    """ESO's update number: API 101052 is Update 52."""
    return api - 101000


def changes_link(release: Release) -> str:
    """The mirror's changes: live to PTS while testing, the live documentation after release."""
    if release.branch == "pts":
        return f"[live to PTS comparison]({MIRROR_URL}/compare/live...pts)"
    return f"[live ESOUIDocumentation.txt]({MIRROR_URL}/blob/live/ESOUIDocumentation.txt)"


def issue_body(release: Release, supported: int) -> str:
    return "\n".join(
        [
            f"- **Update:** {update_number(release.api)}",
            f"- **Game version:** {release.game}",
            f"- **API version:** {release.api} (the manifest lists {supported})",
            f"- **Release date:** {UNKNOWN}",
            f"- **API changes:** [ESOUI API version page]({WIKI_URL}), {changes_link(release)}",
            f"- **ZOS patch notes:** {UNKNOWN}",
            "",
            f"Detected on the `{release.branch}` branch of [esoui/esoui]({MIRROR_URL}/tree/"
            f"{release.branch}) by `.github/workflows/api-version.yml`.",
        ]
    )


def fetch(url: str) -> str:
    with urllib.request.urlopen(url, timeout=30) as response:
        return response.read().decode("utf-8")


def gh(*args: str) -> str:
    return subprocess.run(["gh", *args], check=True, capture_output=True, text=True).stdout


def open_issues(releases: list[Release], supported: int) -> None:
    listed = gh("issue", "list", "--state", "all", "--limit", "1000", "--json", "title")
    existing = {issue["title"] for issue in json.loads(listed)}
    owner = os.environ.get("GITHUB_REPOSITORY_OWNER")
    for release in releases:
        title = issue_title(release)
        if title in existing:
            print(f"already reported: {title}")
            continue
        args = ["issue", "create", "--title", title, "--body", issue_body(release, supported)]
        if owner:
            args += ["--assignee", owner]
        print(gh(*args).strip())


def main(argv: list[str]) -> int:
    create = "--open-issues" in argv
    paths = [arg for arg in argv if arg != "--open-issues"]
    root = Path(paths[0]) if paths else Path(__file__).resolve().parents[2]

    supported = supported_api((root / MANIFEST).read_text(encoding="utf-8"))
    releases = [parse_readme(b, fetch(README_URL.format(branch=b))) for b in BRANCHES]
    print(f"manifest: API {supported}")
    for release in releases:
        print(f"{release.branch}: game {release.game}, API {release.api}")

    newer = newer_releases(supported, releases)
    if not newer:
        print("nothing newer")
    elif create:
        open_issues(newer, supported)
    else:
        for release in newer:
            print(f"new: {issue_title(release)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
