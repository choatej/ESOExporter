"""Values as text, the same as the TypeScript post-processor writes them."""

from __future__ import annotations

import re
from decimal import Decimal


def value_text(value: object) -> str:
    """`str(value)`, except that a float is written as JavaScript writes a number."""
    if not isinstance(value, float):
        return str(value)
    if value.is_integer() and abs(value) < 1e21:
        return str(int(value))
    if 1e-6 <= abs(value) < 1e-4:
        return format(Decimal(repr(value)), "f")
    return re.sub(r"e([+-])0+", r"e\1", repr(value))
