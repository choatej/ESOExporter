"""Repository hygiene checks, run by CI and by `task hygiene`.

Standard library only, so CI can run it without installing anything. Four checks:

* no tracked file is one that `.gitignore` or the personal-data rules say must stay local;
* fixtures contain only names listed in `schema/fixtures/allowed-names.txt`;
* each add-on folder in `src/` has a manifest of the same name that is well formed, lists only
  files that exist, is not older than the API floor and depends only on known add-ons;
* the pull request rows in `docs/PROJECT_PLAN.md` are well formed (link number matches the text,
  no number twice, a known state).

With `--prs` it also compares those rows with GitHub through the `gh` CLI: each row's state must
match the pull request's (an open one may already say merged, because a pull request marks its own
row for when it lands), and every open or merged pull request must have a row, except those up to
PLAN_BASELINE (recorded in docs/HISTORY.md) and release-please's release pull requests, which are
not roadmap work. That needs network access and a logged-in `gh`, so it is not part of the default
run or CI; the `open-pr` skill runs it (`task hygiene:prs`).

Usage: ``python3 tools/scripts/check_hygiene.py [--prs] [repository root]``
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
from collections.abc import Iterable
from fnmatch import fnmatch
from pathlib import Path

ALLOWED_NAMES_FILE = "schema/fixtures/allowed-names.txt"
FIXTURES_DIR = "schema/fixtures"

# Mirrors the "Personal data" section of .gitignore, in case that file is edited.
BLOCKED_PATTERNS = ("SavedVariables/*", "exports/*", "*_export_*.json")

PLAN_FILE = "docs/PROJECT_PLAN.md"
# The last pull request before the plan's rows moved to history; only later ones need a row.
PLAN_BASELINE = 120
PLAN_STATES = {"open", "merged", "closed"}
GITHUB_STATES = {"OPEN": "open", "MERGED": "merged", "CLOSED": "closed"}
# The branches release-please opens its release pull requests from.
RELEASE_BRANCH_PREFIX = "release-please--"
# A pull request row: `| [#12](.../pull/12) | title | ... | state |`; state is the last cell.
PLAN_PR_ROW = re.compile(r"^\|\s*\[#(\d+)\]\([^)]*?/pull/(\d+)\)\s*\|.*\|\s*([^|]*?)\s*\|\s*$")

ACCOUNT_NAME = re.compile(r"(?<![\w.@])@[A-Za-z0-9][A-Za-z0-9_\-]{2,}")
CHARACTER_NAME = re.compile(r"""["']?name["']?\]?\s*[=:]\s*["']([^"']*)["']""")
SEMVER = re.compile(r"^(\d+)\.(\d+)\.(\d+)$")
MANIFEST_KEY = re.compile(r"^##\s*([A-Za-z]+)\s*:\s*(.*?)\s*$")

# The oldest API version any manifest may declare: the only one the add-on supports.
API_VERSION_FLOOR = 101051
# The add-ons a manifest may depend on: the ones in src/, and the ESOUI libraries the code uses.
KNOWN_DEPENDENCIES = {
    "ESOExporterData",
    "LibExportStore",
    "LibAsync",
    "LibAddonMenu-2.0",
}


def git_lines(root: Path, *args: str) -> list[str]:
    result = subprocess.run(
        ["git", "-C", str(root), *args, "-z"], check=True, capture_output=True, text=True
    )
    return [item for item in result.stdout.split("\0") if item]


def tracked_files(root: Path) -> list[str]:
    return git_lines(root, "ls-files")


def ignored_but_tracked(root: Path) -> list[str]:
    return git_lines(root, "ls-files", "-ci", "--exclude-standard")


def check_blocked_paths(files: Iterable[str], ignored_tracked: Iterable[str]) -> list[str]:
    problems = [
        f"{path}: tracked, but .gitignore says it must stay local" for path in ignored_tracked
    ]
    for path in files:
        if any(fnmatch(path, pattern) for pattern in BLOCKED_PATTERNS):
            problems.append(f"{path}: matches a personal-data path and must not be committed")
    return problems


def load_allowed_names(root: Path) -> set[str] | None:
    path = root / ALLOWED_NAMES_FILE
    if not path.is_file():
        return None
    names = set()
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            names.add(line)
    return names


def check_fixture_names(root: Path, files: Iterable[str]) -> list[str]:
    fixtures = [f for f in files if f.startswith(FIXTURES_DIR + "/") and f != ALLOWED_NAMES_FILE]
    if not fixtures:
        return []
    allowed = load_allowed_names(root)
    if allowed is None:
        return [f"{ALLOWED_NAMES_FILE}: missing, but fixtures exist"]
    problems = []
    for path in fixtures:
        try:
            text = (root / path).read_text(encoding="utf-8")
        except UnicodeDecodeError:
            problems.append(f"{path}: not UTF-8 text; fixtures must be text")
            continue
        for name in ACCOUNT_NAME.findall(text) + CHARACTER_NAME.findall(text):
            if name not in allowed:
                problems.append(f"{path}: name {name!r} is not in {ALLOWED_NAMES_FILE}")
    return problems


def add_on_version(version: str) -> int:
    """The integer the game compares: major * 10000 + minor * 100 + patch (0.1.0 is 100)."""
    match = SEMVER.match(version)
    if not match:
        raise ValueError(f"not a release version: {version!r}")
    major, minor, patch = map(int, match.groups())
    if minor > 99 or patch > 99:
        raise ValueError(f"{version}: minor and patch must be 99 or less for ## AddOnVersion")
    return major * 10000 + minor * 100 + patch


def parse_manifest(text: str) -> tuple[dict[str, str], list[str]]:
    """Return the `## Key: value` directives and the listed file paths."""
    directives: dict[str, str] = {}
    listed: list[str] = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line:
            continue
        match = MANIFEST_KEY.match(line)
        if match:
            directives[match.group(1)] = match.group(2)
        elif not line.startswith(("#", ";")) and "$(" not in line:
            listed.append(line.replace("\\", "/"))
    return directives, listed


def check_add_on_version(label: object, directives: dict[str, str]) -> list[str]:
    """## AddOnVersion must be what ## Version works out to."""
    if "Version" not in directives:
        return [f"{label}: missing ## Version"]
    if not directives.get("AddOnVersion", "").isdigit():
        return []  # reported separately
    try:
        expected = add_on_version(directives["Version"])
    except ValueError as error:
        return [f"{label}: {error}"]
    if int(directives["AddOnVersion"]) != expected:
        return [
            f"{label}: ## AddOnVersion is {directives['AddOnVersion']} but ## Version "
            f"{directives['Version']} needs {expected} (tools/scripts/sync_versions.py fixes it)"
        ]
    return []


def check_manifests(root: Path) -> list[str]:
    problems = []
    src = root / "src"
    if not src.is_dir():
        return problems
    for folder in sorted(p for p in src.iterdir() if p.is_dir()):
        manifests = [folder / f"{folder.name}{ext}" for ext in (".txt", ".addon")]
        found = [m for m in manifests if m.is_file()]
        if not found:
            problems.append(
                f"{folder.relative_to(root)}: no manifest named {folder.name}.txt or .addon"
            )
            continue
        label = found[0].relative_to(root)
        directives, listed = parse_manifest(found[0].read_text(encoding="utf-8"))
        for key in ("Title", "APIVersion", "AddOnVersion"):
            if key not in directives:
                problems.append(f"{label}: missing ## {key}")
        if "APIVersion" in directives:
            versions = directives["APIVersion"].split()
            if not versions or not all(part.isdigit() for part in versions):
                problems.append(
                    f"{label}: ## APIVersion must be integers, got {directives['APIVersion']!r}"
                )
            elif min(map(int, versions)) < API_VERSION_FLOOR:
                problems.append(f"{label}: ## APIVersion is older than {API_VERSION_FLOOR}")
        for key in ("DependsOn", "OptionalDependsOn"):
            for dependency in directives.get(key, "").split():
                name = dependency.split(">=")[0]
                if name not in KNOWN_DEPENDENCIES:
                    problems.append(
                        f"{label}: ## {key} names {name!r}, which is not a known add-on"
                    )
        if "AddOnVersion" in directives and not directives["AddOnVersion"].isdigit():
            problems.append(f"{label}: ## AddOnVersion must be an integer")
        problems.extend(check_add_on_version(label, directives))
        if not listed:
            problems.append(f"{label}: lists no files")
        for name in listed:
            if not (folder / name).is_file():
                problems.append(f"{label}: lists {name}, which does not exist")
    return problems


def plan_pr_rows(root: Path) -> tuple[dict[int, str], list[str]]:
    """Return {pull request number: state} from the plan, and any problems with the rows."""
    path = root / PLAN_FILE
    if not path.is_file():
        return {}, []
    rows: dict[int, str] = {}
    problems: list[str] = []
    for line_number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        match = PLAN_PR_ROW.match(line)
        if not match:
            continue
        label = f"{PLAN_FILE}:{line_number}"
        text_number, link_number, state = match.groups()
        number = int(text_number)
        if text_number != link_number:
            problems.append(f"{label}: #{text_number} links to pull request {link_number}")
        if number in rows:
            problems.append(f"{label}: #{number} is listed twice")
        if state not in PLAN_STATES:
            problems.append(
                f"{label}: #{number} has state {state!r}, expected one of {sorted(PLAN_STATES)}"
            )
        rows[number] = state
    return rows, problems


def check_plan_rows(root: Path) -> list[str]:
    return plan_pr_rows(root)[1]


def github_pull_requests(root: Path) -> dict[int, str]:
    result = subprocess.run(
        [
            "gh",
            "pr",
            "list",
            "--state",
            "all",
            "--limit",
            "500",
            "--json",
            "number,state,headRefName",
        ],
        check=True,
        capture_output=True,
        text=True,
        cwd=root,
    )
    return pull_request_states(json.loads(result.stdout))


def pull_request_states(items: list[dict]) -> dict[int, str]:
    """{number: state} from `gh pr list` items, without the release pull requests."""
    return {
        item["number"]: GITHUB_STATES[item["state"]]
        for item in items
        if not item["headRefName"].startswith(RELEASE_BRANCH_PREFIX)
    }


def compare_plan_with_github(rows: dict[int, str], actual: dict[int, str]) -> list[str]:
    problems = []
    for number, state in sorted(rows.items()):
        if number not in actual:
            problems.append(f"{PLAN_FILE}: #{number} is listed but is not a pull request on GitHub")
        elif actual[number] != state and (state, actual[number]) != ("merged", "open"):
            problems.append(
                f"{PLAN_FILE}: #{number} is listed as {state} but is {actual[number]} on GitHub"
            )
    for number, state in sorted(actual.items()):
        if number > PLAN_BASELINE and state != "closed" and number not in rows:
            problems.append(
                f"{PLAN_FILE}: #{number} ({state}) has no row; add it to the pull request tables"
            )
    return problems


def check_plan_against_github(root: Path) -> list[str]:
    rows, _ = plan_pr_rows(root)
    try:
        actual = github_pull_requests(root)
    except (OSError, subprocess.CalledProcessError, KeyError, ValueError) as error:
        return [f"could not read pull requests with `gh pr list`: {error}"]
    return compare_plan_with_github(rows, actual)


def run_checks(root: Path, online: bool = False) -> list[str]:
    files = tracked_files(root)
    return [
        *check_blocked_paths(files, ignored_but_tracked(root)),
        *check_fixture_names(root, files),
        *check_manifests(root),
        *check_plan_rows(root),
        *(check_plan_against_github(root) if online else []),
    ]


def main(argv: list[str]) -> int:
    args = [arg for arg in argv[1:] if arg != "--prs"]
    online = len(args) != len(argv) - 1
    root = Path(args[0]) if args else Path(__file__).resolve().parents[2]
    problems = run_checks(root, online=online)
    for problem in problems:
        print(f"hygiene: {problem}", file=sys.stderr)
    if problems:
        print(f"hygiene: {len(problems)} problem(s)", file=sys.stderr)
        return 1
    print("hygiene: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
