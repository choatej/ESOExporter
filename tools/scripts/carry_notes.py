"""Carry hand-written release notes into the release pull request.

release-please generates a section for the new version from commit titles. For a release whose notes
are written by hand (the first, 0.1.0), the maintainer keeps them under `## [Unreleased]` in
CHANGELOG.md. On the release branch this moves that text into the generated version section, and
into the release pull request's body, which is where the GitHub release notes come from. With no
`[Unreleased]` text it changes nothing, so it is safe to run on every release pull request.

    carry_notes.py changelog CHANGELOG.md VERSION   # moves the notes in the file
    carry_notes.py body BODY_FILE CHANGELOG.md VERSION   # makes the body's notes the file's
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

UNRELEASED = "## [unreleased]"


def _is_heading(line: str) -> bool:
    return line.startswith("## ")


def split_unreleased(text: str) -> tuple[str, str]:
    """Return (text without the [Unreleased] section, its body stripped)."""
    lines = text.split("\n")
    starts = [i for i, line in enumerate(lines) if line.strip().lower() == UNRELEASED]
    if not starts:
        return text, ""
    start = starts[0]
    end = next((i for i in range(start + 1, len(lines)) if _is_heading(lines[i])), len(lines))
    notes = "\n".join(lines[start + 1 : end]).strip()
    return "\n".join(lines[:start] + lines[end:]), notes


def find_section(lines: list[str], version: str) -> tuple[int, int]:
    """Return the line range of a version's section; its heading is `## 0.1.0 (date)` or
    `## [0.1.0](compare link) (date)`."""
    marks = (f"## {version} ", f"## [{version}]")
    found = [i for i, line in enumerate(lines) if line.startswith(marks) or line == f"## {version}"]
    if not found:
        raise ValueError(f"CHANGELOG.md has no generated section for {version}")
    start = found[0]
    end = next((i for i in range(start + 1, len(lines)) if _is_heading(lines[i])), len(lines))
    return start, end


def section_notes(text: str, version: str) -> str:
    lines = text.split("\n")
    start, end = find_section(lines, version)
    return "\n".join(lines[start + 1 : end]).strip()


def carry_changelog(text: str, version: str) -> tuple[str, str]:
    """Return (new changelog text, the notes carried); the notes are empty if nothing changed."""
    rest, notes = split_unreleased(text)
    if not notes:
        return text, ""
    lines = rest.split("\n")
    start, end = find_section(lines, version)
    section = [lines[start], "", *notes.split("\n"), ""]
    new = lines[:start] + section + lines[end:]
    return "\n".join(new).rstrip("\n") + "\n", notes


def carry_body(body: str, notes: str) -> str:
    """Replace the generated notes in a release-please pull request body."""
    lines = body.split("\n")
    heads = [i for i, line in enumerate(lines) if _is_heading(line)]
    rules = [i for i, line in enumerate(lines) if line.strip() == "---"]
    if not heads or not rules or rules[-1] <= heads[0]:
        raise ValueError("the pull request body has no release notes section")
    new = [*lines[: heads[0] + 1], "", *notes.split("\n"), "", *lines[rules[-1] :]]
    return "\n".join(new)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    log = sub.add_parser("changelog")
    log.add_argument("file", type=Path)
    log.add_argument("version")
    body = sub.add_parser("body")
    body.add_argument("body_file", type=Path)
    body.add_argument("changelog", type=Path)
    body.add_argument("version")
    args = parser.parse_args(argv)
    try:
        if args.command == "changelog":
            text = args.file.read_text(encoding="utf-8")
            new, notes = carry_changelog(text, args.version)
            if notes:
                args.file.write_text(new, encoding="utf-8")
                print("carried the [Unreleased] notes into the release section")
        else:
            body_text = args.body_file.read_text(encoding="utf-8")
            notes = section_notes(args.changelog.read_text(encoding="utf-8"), args.version)
            args.body_file.write_text(carry_body(body_text, notes), encoding="utf-8")
    except ValueError as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
