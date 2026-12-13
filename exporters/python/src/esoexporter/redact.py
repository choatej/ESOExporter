"""Remove what identifies the player from a normalized export.

An export holds character names, character ids, the server name, guild names and ids, and the
nicknames the player gave collectibles, houses and companions; no account name, and item links
carry no maker's name. Characters become "Character 1", "Character 2" and so on with ids "1", "2"
(digits, so the result still validates), guilds become "Guild 1" and so on the same way, and
`meta.server` and the nicknames are left out.
"""

from __future__ import annotations

import copy
from typing import TYPE_CHECKING, Any, cast

if TYPE_CHECKING:
    from esoexporter.models.export_schema import Export


# The lists whose records can carry a nickname.
_NICKNAMED = ("collectibles", "houses", "companions")


def _redact_account(topics: dict[str, Any]) -> None:
    """Drop nicknames, and number the guilds in place of their names and ids."""
    for entry in topics.values():
        data = entry["data"]
        for key in _NICKNAMED:
            for record in data.get(key, []):
                record.pop("nickname", None)
        for number, guild in enumerate(data.get("guilds", []), start=1):
            guild["name"] = f"Guild {number}"
            guild["id"] = number


def redact(export: Export) -> Export:
    """A redacted copy of `export`. Characters are numbered in the order of their real ids."""
    result = cast("dict[str, Any]", copy.deepcopy(export))
    result["meta"].pop("server", None)
    _redact_account(result.get("account", {}).get("topics", {}))
    if "characters" in result:
        characters = result["characters"]
        numbered: dict[str, Any] = {}
        for number, character_id in enumerate(sorted(characters, key=int), start=1):
            numbered[str(number)] = characters[character_id] | {"name": f"Character {number}"}
        result["characters"] = numbered
    return cast("Export", result)
