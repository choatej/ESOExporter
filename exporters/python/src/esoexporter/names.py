"""What the export's `names` tables call an id (docs/ARCHITECTURE.md 4.4)."""

from __future__ import annotations

import re
from collections.abc import Callable, Mapping
from typing import Any

from esoexporter.text import value_text

# The game's grammar suffix, such as "^F" or "^p", which it strips before showing a name.
_SUFFIX = re.compile(r"\^[A-Za-z]+")

Name = Callable[[str, object], str | None]


def namer(export: Mapping[str, Any]) -> Name:
    """A lookup of (kind, id): the name to show, or None when the export has none."""
    kinds = export.get("names", {}).get("kinds", {})

    def name(kind: str, key: object) -> str | None:
        found = kinds.get(kind, {}).get(value_text(key))
        return (_SUFFIX.sub("", found) or None) if found else None

    return name
