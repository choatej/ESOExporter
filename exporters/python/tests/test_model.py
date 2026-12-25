"""The normalized model (esoexporter.model), and the expected output for every fixture.

The files in schema/fixtures/expected/ are what every post-processor must produce. After a
deliberate change, rewrite them with `UPDATE_EXPECTED=1 uv run pytest tests/test_model.py`
and review the diff.
"""

import copy
import json
import os
from pathlib import Path
from typing import Any

import pytest

from esoexporter import luadata
from esoexporter.model import ExportError, load_export, normalize, to_json
from esoexporter.schema import ROOT, export_validator

FIXTURES = ROOT / "schema" / "fixtures"
EXPECTED = FIXTURES / "expected"
HAND_BUILT = FIXTURES / "hand-built" / "ESOExporterData.lua"
SOURCES = {"hand-built": HAND_BUILT} | {
    path.stem: path for path in sorted((FIXTURES / "real").glob("*.lua"))
}
ONE = "4500000000000001"


def hand_built() -> dict[str, Any]:
    return copy.deepcopy(luadata.load(HAND_BUILT)["ESOExporterData"])


def topics(export: Any) -> dict[str, Any]:
    return export["characters"][ONE]["topics"]


@pytest.mark.parametrize("name", SOURCES)
def test_fixture_normalizes_to_the_expected_output(name: str) -> None:
    output = to_json(load_export(SOURCES[name]).export)
    path = EXPECTED / f"{name}.json"
    if os.environ.get("UPDATE_EXPECTED"):
        path.parent.mkdir(exist_ok=True)
        path.write_text(output, encoding="utf-8")
    # Byte for byte: the other post-processor must write the same text, key order included.
    assert output == path.read_text(encoding="utf-8")
    assert not list(export_validator().iter_errors(json.loads(output)))


def test_every_expected_file_has_a_fixture() -> None:
    assert sorted(path.stem for path in EXPECTED.glob("*.json")) == sorted(SOURCES)


def test_empty_tables_become_lists_only_where_the_schema_says_so() -> None:
    export = hand_built()
    entry = topics(export)["character.skills.lines"]
    entry["data"]["lines"][0]["abilities"] = {}
    topics(export)["character.stats.defense"]["data"]["stats"] = {}
    result = topics(normalize(export).export)
    assert result["character.wheels.tool"]["data"]["slots"] == []
    assert result["character.skills.lines"]["data"]["lines"][0]["abilities"] == []
    # Through a $ref into another topic's schema file.
    assert result["character.stats.defense"]["data"]["stats"] == []
    assert result["character.wheels.tool"]["report"]["droppedList"] == []


def test_an_empty_object_stays_an_object() -> None:
    result = normalize(
        {
            "meta": hand_built()["meta"],
            "account": {"topics": {}},
            "characters": {},
        }
    ).export
    assert result.get("account") == {"topics": {}}
    assert result.get("characters") == {}


def test_long_strings_are_joined() -> None:
    export = hand_built()
    export["characters"][ONE]["name"] = "Test Character One"
    link = {"$parts": ["|H0:item:", "1|h|h"]}
    # An unconstrained extra field is where a long string can appear without a schema change.
    topics(export)["character.identity"]["data"]["extra"] = {"note": link}
    result = topics(normalize(export).export)
    assert result["character.identity"]["data"]["extra"] == {"note": "|H0:item:1|h|h"}


def test_unknown_topics_are_left_out_and_reported() -> None:
    export = hand_built()
    normalized = normalize(export)
    assert normalized.skipped_topics == ["fixture.dropped", "fixture.long_text"]
    assert "account.currency" in normalized.export.get("account", {}).get("topics", {})


def test_the_input_is_not_changed() -> None:
    export = hand_built()
    before = copy.deepcopy(export)
    normalize(export)
    assert export == before


def test_a_newer_schema_is_named() -> None:
    export = hand_built()
    export["meta"]["schema"] = 2
    with pytest.raises(ExportError, match="schema 2; this tool reads schema 1"):
        normalize(export)


def test_an_invalid_export_says_where() -> None:
    export = hand_built()
    topics(export)["character.identity"]["data"]["raceId"] = "one"
    with pytest.raises(ExportError, match=r"character\.identity\.data\.raceId"):
        normalize(export)


def test_a_number_that_is_not_finite_is_refused() -> None:
    export = hand_built()
    topics(export)["character.effects"]["data"]["savedAt"] = float("inf")
    with pytest.raises(ExportError, match="not finite"):
        normalize(export)


@pytest.mark.parametrize(
    ("content", "message"),
    [("os.execute('x')", "not a SavedVariables file"), ("Other = {}", "no ESOExporterData")],
)
def test_a_file_that_is_not_an_export(tmp_path: Path, content: str, message: str) -> None:
    path = tmp_path / "file.lua"
    path.write_text(content, encoding="utf-8")
    with pytest.raises(ExportError, match=message):
        load_export(path)
