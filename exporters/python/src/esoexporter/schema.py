"""Load schema v1 with its topic schemas, ready to validate an export."""

import json
from pathlib import Path
from typing import Any

from jsonschema import Draft202012Validator
from referencing import Registry, Resource
from referencing.jsonschema import DRAFT202012

ROOT = Path(__file__).resolve().parents[4]
# An installed package carries its own copy (tools/scripts/build_packages.py puts it there); a
# checkout has none and reads the repository's.
_PACKAGED = Path(__file__).resolve().parent / "_schema" / "v1"
SCHEMA_DIR = _PACKAGED if _PACKAGED.is_dir() else ROOT / "schema" / "v1"


def export_registry() -> tuple[dict[str, Any], Registry]:
    """The export envelope, and a registry that resolves it and each topic's own schema."""
    envelope = json.loads((SCHEMA_DIR / "export.schema.json").read_text(encoding="utf-8"))
    registry: Registry = Registry()
    documents = [envelope] + [
        json.loads(path.read_text(encoding="utf-8"))
        for path in sorted((SCHEMA_DIR / "topics").glob("*.schema.json"))
    ]
    for document in documents:
        registry = registry.with_resource(
            document["$id"], Resource.from_contents(document, DRAFT202012)
        )
    return envelope, registry


def export_validator() -> Draft202012Validator:
    """A validator for the export envelope that also resolves each topic's own schema."""
    envelope, registry = export_registry()
    return Draft202012Validator(envelope, registry=registry)
