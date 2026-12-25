"""Generate the list of topic ids, `docs/TOPICS.md`, from `schema/v1/tree.json`.

The user guide links to it, so that a user can find the id to type after `/eox save`. It is
generated and never edited by hand; a test fails if it differs from what this script would write.

Usage: ``python3 tools/scripts/gen_topics_doc.py [--check] [repository root]``
Without ``--check`` it rewrites the file. With it, it only reports whether the file is current.
"""

from __future__ import annotations

import json
import sys
from collections.abc import Iterator
from pathlib import Path
from typing import Any

TREE = "schema/v1/tree.json"
OUTPUT = "docs/TOPICS.md"

HEADER = """\
<!-- GENERATED from schema/v1/tree.json by tools/scripts/gen_topics_doc.py. Do not edit. -->

# Topics

Every group and topic ESOExporter can save, with the id to type after `/eox save`. The
[user guide](USER_GUIDE.md#save-your-data) explains saving.

- `/eox save character.stats.offense` saves one topic.
- `/eox save character.stats` saves a group: everything under it.
- `/eox save character.stats account.currency` saves several.

Naming an id saves it whether or not it is switched on, and removes nothing. A later bare
`/eox save` removes what is switched off, including anything you saved by name.

In the table:

- **Settings label** is the name on the settings screen. A group is a submenu there, with its own
  *Include* checkbox.
- **Default** says whether a topic is switched on when you have changed nothing.
- **Large** topics can add megabytes to the saved file.
"""

SECTIONS = {
    "account": "Shared by all the characters of the game account.",
    "character": "Saved for the character you are playing.",
}


def walk(node: dict[str, Any], on: bool = True) -> Iterator[tuple[dict[str, Any], bool]]:
    """Each node with its effective default: its own, and that of every group above it."""
    on = on and node["default"]
    yield node, on
    for child in node.get("children", []):
        yield from walk(child, on)


def cell(text: str) -> str:
    return text.replace("|", "\\|")


def row(node: dict[str, Any], on: bool) -> str:
    topic = node["type"] == "topic"
    cells = [
        f"`{node['id']}`",
        cell(node["label"]),
        "Topic" if topic else "Group",
        ("On" if on else "Off") if topic else "",
        "Yes" if node.get("cost") == "heavy" else "",
        cell(node.get("description", "")),
    ]
    return "| " + " | ".join(cells) + " |"


def render(tree: dict[str, Any]) -> str:
    parts = [HEADER]
    for root in tree["nodes"]:
        rows = "\n".join(row(node, on) for node, on in walk(root))
        parts.append(
            f"## {root['label']}\n\n"
            f"{SECTIONS[root['id']]}\n\n"
            "| Id | Settings label | Kind | Default | Large | Notes |\n"
            "|---|---|---|---|---|---|\n"
            f"{rows}\n"
        )
    return "\n".join(parts)


def generate(root: Path) -> str:
    tree = json.loads((root / TREE).read_text(encoding="utf-8"))
    return render(tree)


def main(argv: list[str]) -> int:
    check = "--check" in argv
    rest = [a for a in argv if a != "--check"]
    root = Path(rest[0]) if rest else Path(__file__).resolve().parents[2]
    expected = generate(root)
    target = root / OUTPUT
    if check:
        if not target.is_file() or target.read_text(encoding="utf-8") != expected:
            print(f"{OUTPUT} is out of date; run tools/scripts/gen_topics_doc.py")
            return 1
        return 0
    target.write_text(expected, encoding="utf-8", newline="\n")
    print(f"wrote {OUTPUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
