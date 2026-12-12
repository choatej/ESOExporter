"""Turn a SavedVariables export into the normalized model every post-processor shares.

The normalized model keeps the layout of the storage envelope, so the generated `Export` type
describes it, and the game's raw ids: names are not resolved. It differs from the stored form in
three ways, all of which undo what SavedVariables does to the data:

* `$parts` tables are joined back into one string;
* an empty table becomes `[]` where the schema says it is a list;
* topics without a schema (from a newer add-on) are left out and reported.
"""

from __future__ import annotations

import json
import math
from collections.abc import Iterator
from dataclasses import dataclass
from os import PathLike
from typing import TYPE_CHECKING, Any, cast

from jsonschema.exceptions import best_match

from esoexporter import luadata
from esoexporter.schema import export_registry, export_validator

if TYPE_CHECKING:
    from esoexporter.models.export_schema import Export

GLOBAL_NAME = "ESOExporterData"
SCHEMA_VERSION = 1
_PARTS = "$parts"
# The envelope's "any saved value" definition. It applies to all topic data and allows every
# shape, so it says nothing about which empty tables are lists and would hide what the topic says.
_ANY_VALUE = "#/$defs/value"


class ExportError(ValueError):
    """The file is not an export this tool can read."""


@dataclass(frozen=True)
class Normalized:
    export: Export
    skipped_topics: list[str]
    """Ids of the topics left out because this version has no schema for them, sorted."""


# A schema together with the resolver that its own relative `$ref`s start from.
_Schema = tuple[dict[str, Any], Any]


def _expand(schema: _Schema) -> Iterator[_Schema]:
    """The schema and everything that applies to the same value through `$ref` and `anyOf`."""
    node, resolver = schema
    yield schema
    if "$ref" in node and node["$ref"] != _ANY_VALUE:
        found = resolver.lookup(node["$ref"])
        yield from _expand((found.contents, found.resolver))
    for branch in node.get("anyOf", []):
        yield from _expand((branch, resolver))


def _is_list(schemas: list[_Schema]) -> bool:
    """Whether an empty table is a list: a list is allowed and a non-empty object is not."""
    kinds = [node.get("type") for node, _ in schemas]
    open_object = any(
        node.get("type") == "object" and node.get("maxProperties") != 0 for node, _ in schemas
    )
    return "array" in kinds and not open_object


def _child(schemas: list[_Schema], key: str) -> list[_Schema]:
    found: list[_Schema] = []
    for node, resolver in schemas:
        child = node.get("properties", {}).get(key, node.get("additionalProperties"))
        if isinstance(child, dict):
            found.append((child, resolver))
    return found


def _restore(value: Any, schemas: list[_Schema]) -> Any:
    """A copy of `value` as it was before the game saved it, as far as `schemas` can tell."""
    applying = [each for schema in schemas for each in _expand(schema)]
    if isinstance(value, dict):
        if set(value) == {_PARTS}:
            return "".join(value[_PARTS])
        if not value and _is_list(applying):
            return []
        return {key: _restore(item, _child(applying, key)) for key, item in value.items()}
    if isinstance(value, list):
        items = [(node["items"], resolver) for node, resolver in applying if "items" in node]
        return [_restore(item, items) for item in value]
    if isinstance(value, float) and not math.isfinite(value):
        raise ExportError("the export holds a number that is not finite")
    return value


def normalize(export: dict[str, Any]) -> Normalized:
    """Validate the parsed `ESOExporterData` table and return its normalized form."""
    meta = export.get("meta")
    version = meta.get("schema") if isinstance(meta, dict) else None
    if isinstance(version, int) and version != SCHEMA_VERSION:
        raise ExportError(
            f"the export uses schema {version}; this tool reads schema {SCHEMA_VERSION}"
        )

    error = best_match(export_validator().iter_errors(export))
    if error is not None:
        where = ".".join(str(part) for part in error.absolute_path) or "the top level"
        raise ExportError(f"not a valid export at {where}: {error.message[:200]}")

    envelope, registry = export_registry()
    root: _Schema = (envelope, registry.resolver(base_uri=envelope["$id"]))
    result = _restore(export, [root])

    known = set(envelope["$defs"]["topics"]["properties"])
    skipped: set[str] = set()
    scopes = [result.get("account"), *result.get("characters", {}).values()]
    for scope in scopes:
        if scope is None:
            continue
        unknown = set(scope["topics"]) - known
        skipped |= unknown
        for topic_id in unknown:
            del scope["topics"][topic_id]
    return Normalized(cast("Export", result), sorted(skipped))


def load_export(path: str | PathLike[str]) -> Normalized:
    """Read and normalize the SavedVariables file at `path`. The file is never executed."""
    try:
        globals_ = luadata.load(path)
    except luadata.LuaDataError as error:
        raise ExportError(f"not a SavedVariables file: {error}") from error
    export = globals_.get(GLOBAL_NAME)
    if not isinstance(export, dict):
        raise ExportError(f"the file has no {GLOBAL_NAME} table")
    return normalize(export)


def to_json(export: Export) -> str:
    """The normalized model as JSON text, with sorted keys so output is stable."""
    return json.dumps(export, indent=2, sort_keys=True, ensure_ascii=False, allow_nan=False) + "\n"
