"""Remove what identifies the player from a normalized export.

An export holds character names, character ids and the server name; no account name, and item
links carry no maker's name. Names become "Character 1", "Character 2" and so on, ids become
"1", "2" (digits, so the result still validates) and `meta.server` is left out.
"""

from __future__ import annotations

import copy
from typing import TYPE_CHECKING, Any, cast

if TYPE_CHECKING:
    from esoexporter.models.export_schema import Export


def redact(export: Export) -> Export:
    """A redacted copy of `export`. Characters are numbered in the order of their real ids."""
    result = cast("dict[str, Any]", copy.deepcopy(export))
    result["meta"].pop("server", None)
    if "characters" in result:
        characters = result["characters"]
        numbered: dict[str, Any] = {}
        for number, character_id in enumerate(sorted(characters, key=int), start=1):
            numbered[str(number)] = characters[character_id] | {"name": f"Character {number}"}
        result["characters"] = numbered
    return cast("Export", result)
