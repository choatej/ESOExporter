"""Validate the fixture and some deliberately broken copies against schema v1."""

import copy
import json
from collections.abc import Callable
from pathlib import Path
from typing import Any

import pytest
from jsonschema import Draft202012Validator

from esoexporter import luadata
from esoexporter.schema import export_validator

ROOT = Path(__file__).resolve().parents[3]
SCHEMA = json.loads((ROOT / "schema/v1/export.schema.json").read_text(encoding="utf-8"))
FIXTURE = luadata.load(ROOT / "schema/fixtures/hand-built/ESOExporterData.lua")["ESOExporterData"]
CHARACTER = "4500000000000002"
CHARACTER_ONE = "4500000000000001"

VALIDATOR = export_validator()

Change = Callable[[dict[str, Any]], object]


def errors(document: dict[str, Any]) -> list[str]:
    return sorted(error.message for error in VALIDATOR.iter_errors(document))


def _long_text(d: dict[str, Any]) -> dict[str, Any]:
    return d["characters"][CHARACTER]["topics"]["fixture.long_text"]["data"]


def _currency(d: dict[str, Any]) -> dict[str, Any]:
    return d["account"]["topics"]["account.currency"]


def _identity(d: dict[str, Any]) -> dict[str, Any]:
    return d["characters"][CHARACTER_ONE]["topics"]["character.identity"]["data"]


def _equipment(d: dict[str, Any], topic: str) -> dict[str, Any]:
    return d["characters"][CHARACTER_ONE]["topics"][f"character.equipment.{topic}"]["data"]


def _skills(d: dict[str, Any], topic: str) -> dict[str, Any]:
    return d["characters"][CHARACTER_ONE]["topics"][f"character.skills.{topic}"]["data"]


def _champion(d: dict[str, Any], topic: str) -> dict[str, Any]:
    return d["characters"][CHARACTER_ONE]["topics"][f"character.champion_points.{topic}"]["data"]


def _effects(d: dict[str, Any]) -> dict[str, Any]:
    return d["characters"][CHARACTER_ONE]["topics"]["character.effects"]["data"]


def _wheel(d: dict[str, Any], name: str) -> dict[str, Any]:
    return d["characters"][CHARACTER_ONE]["topics"][f"character.wheels.{name}"]["data"]


def _stats(d: dict[str, Any], topic: str) -> dict[str, Any]:
    return d["characters"][CHARACTER_ONE]["topics"][f"character.stats.{topic}"]["data"]


REJECTIONS: dict[str, Change] = {
    "no meta": lambda d: d.pop("meta"),
    "other schema version": lambda d: d["meta"].update(schema=2),
    "missing api version": lambda d: d["meta"].pop("apiVersion"),
    "unknown top-level key": lambda d: d.update(settings={}),
    "character keyed by name": lambda d: d["characters"].update(
        {"Name": d["characters"][CHARACTER]}
    ),
    "character without name": lambda d: d["characters"][CHARACTER].pop("name"),
    "account without topics": lambda d: d["account"].pop("topics"),
    "bad topic id": lambda d: d["account"]["topics"].update({"Bad-Id": _currency(d)}),
    "camelCase topic id": lambda d: d["account"]["topics"].update({"craftBag": _currency(d)}),
    "topic id with an empty segment": lambda d: d["account"]["topics"].update(
        {"account..bank": _currency(d)}
    ),
    "topic id ending in a dot": lambda d: d["account"]["topics"].update({"account.": _currency(d)}),
    "entry of another kind": lambda d: _currency(d).update(kind="blob"),
    "entry without report": lambda d: _currency(d).pop("report"),
    "negative count": lambda d: _currency(d)["report"].update(nodes=-1),
    "string the game would drop": lambda d: _currency(d)["data"].update(x="a" * 2000),
    "dropped list item too long": lambda d: _currency(d)["report"].update(droppedList=["a" * 2000]),
    "empty $parts": lambda d: _long_text(d).update(text={"$parts": []}),
    "$parts with another key": lambda d: _long_text(d)["text"].update(extra=1),
    "$parts holding a number": lambda d: _long_text(d).update(text={"$parts": [1]}),
    "identity without a level": lambda d: _identity(d).pop("level"),
    "identity with a name for the race": lambda d: _identity(d).update(raceId="High Elf"),
    "identity with a fractional level": lambda d: _identity(d).update(level=50.5),
    "identity with negative champion points": lambda d: _identity(d).update(championPoints=-1),
    "identity with a name for the role": lambda d: _identity(d).update(lfgRole="Tank"),
    "reserved key beside others": lambda d: _currency(d)["data"].update(
        {"$parts": ["a"], "other": 1}
    ),
    "resources without unspent points": lambda d: _stats(d, "resources").pop("unspentPoints"),
    "resources without other stats": lambda d: _stats(d, "resources").pop("otherStats"),
    "resource without points": lambda d: _stats(d, "resources")["resources"][0].pop("points"),
    "resource with a name for the attribute": lambda d: _stats(d, "resources")["resources"][
        0
    ].update(attribute="Magicka"),
    "resource stats as a map by id": lambda d: _stats(d, "resources")["resources"][0].update(
        stats={"7": 21500}
    ),
    "stat record without base": lambda d: _stats(d, "offense")["stats"][0].pop("base"),
    "stat record with a fractional value": lambda d: _stats(d, "offense")["stats"][0].update(
        value=1200.5
    ),
    "stat record with a name for the stat": lambda d: _stats(d, "defense")["stats"][0].update(
        stat="STAT_PHYSICAL_RESIST"
    ),
    "stat id of zero (STAT_NONE)": lambda d: _stats(d, "defense")["stats"][0].update(stat=0),
    "defense without stats": lambda d: _stats(d, "defense").pop("stats"),
    "advanced without stats": lambda d: _stats(d, "advanced").pop("stats"),
    "advanced stat without a format": lambda d: _stats(d, "advanced")["stats"][0].pop("format"),
    "advanced stat with a name for the type": lambda d: _stats(d, "advanced")["stats"][0].update(
        type="ADVANCED_STAT_DISPLAY_TYPE_ARMOR"
    ),
    "advanced stat with a fractional flat value": lambda d: _stats(d, "advanced")["stats"][
        0
    ].update(flat=1.5),
    "worn without items": lambda d: _equipment(d, "worn").pop("items"),
    "worn item without a link": lambda d: _equipment(d, "worn")["items"][0].pop("link"),
    "worn item with a name for a link": lambda d: _equipment(d, "worn")["items"][0].update(
        link="Some Helmet"
    ),
    "worn item with a name for the slot": lambda d: _equipment(d, "worn")["items"][0].update(
        slot="EQUIP_SLOT_HEAD"
    ),
    "skills without lines": lambda d: _skills(d, "lines").pop("lines"),
    "skill ability without purchased": lambda d: _skills(d, "lines")["lines"][0]["abilities"][
        0
    ].pop("purchased"),
    "skill ability with a name for an id": lambda d: _skills(d, "lines")["lines"][0]["abilities"][
        0
    ].update(abilityId="Some Skill"),
    "skills without bars": lambda d: _skills(d, "bars").pop("bars"),
    "bar slot without an id": lambda d: _skills(d, "bars")["bars"][0]["slots"][0].pop("id"),
    "scribed slot with two scripts": lambda d: _skills(d, "bars")["bars"][0]["slots"][0].update(
        scriptIds=[1, 2]
    ),
    "champion points without disciplines": lambda d: _champion(d, "assigned").pop("disciplines"),
    "champion discipline without stars": lambda d: _champion(d, "assigned")["disciplines"][0].pop(
        "stars"
    ),
    "champion star without points": lambda d: _champion(d, "assigned")["disciplines"][0]["stars"][
        0
    ].pop("points"),
    "champion star with a name for the id": lambda d: _champion(d, "assigned")["disciplines"][0][
        "stars"
    ][0].update(id="Some Star"),
    "champion bar without slots": lambda d: _champion(d, "slotted").pop("slots"),
    "champion bar slot without an id": lambda d: _champion(d, "slotted")["slots"][0].pop("id"),
    "effects without the save time": lambda d: _effects(d).pop("savedAt"),
    "effect without an ability id": lambda d: _effects(d)["effects"][0].pop("abilityId"),
    "effect with a name for the ability id": lambda d: _effects(d)["effects"][0].update(
        abilityId="Some Buff"
    ),
    "effect index zero": lambda d: _effects(d)["effects"][0].update(index=0),
    "wheel without slots": lambda d: _wheel(d, "ally").pop("slots"),
    "wheel slot without an id": lambda d: _wheel(d, "ally")["slots"][0].pop("id"),
    "wheel slot index zero": lambda d: _wheel(d, "memento")["slots"][0].update(index=0),
    "wheel slot with a name for the id": lambda d: _wheel(d, "emote")["slots"][0].update(
        id="Some Emote"
    ),
    "quickslots without slots": lambda d: _equipment(d, "quickslots").pop("slots"),
    "quickslot without an id": lambda d: _equipment(d, "quickslots")["slots"][0].pop("id"),
    "quickslot index zero": lambda d: _equipment(d, "quickslots")["slots"][0].update(index=0),
}


def test_stat_lists_may_arrive_as_empty_tables() -> None:
    document = copy.deepcopy(FIXTURE)
    _stats(document, "offense")["stats"] = {}
    _stats(document, "resources")["resources"][0]["stats"] = {}
    assert errors(document) == []


def test_schema_is_a_valid_schema() -> None:
    Draft202012Validator.check_schema(SCHEMA)


def test_fixture_is_valid() -> None:
    assert errors(FIXTURE) == []


def test_minimal_export_is_valid() -> None:
    assert errors({"meta": FIXTURE["meta"]}) == []


def test_empty_lists_may_arrive_as_empty_tables() -> None:
    # An empty Lua table parses as {}; the fixture's reports already rely on it.
    entry = FIXTURE["characters"][CHARACTER]["topics"]["character.identity"]
    assert entry["report"]["droppedList"] == {}


@pytest.mark.parametrize("change", REJECTIONS.values(), ids=REJECTIONS.keys())
def test_broken_copies_are_rejected(change: Change) -> None:
    document = copy.deepcopy(FIXTURE)
    change(document)
    assert errors(document) != []


def test_every_topic_of_the_tree_has_a_schema() -> None:
    tree = json.loads((ROOT / "schema/v1/tree.json").read_text(encoding="utf-8"))

    def topics(node: dict[str, Any]) -> list[str]:
        if node["type"] == "topic":
            return [node["id"]]
        return [topic for child in node["children"] for topic in topics(child)]

    wanted = {topic for root in tree["nodes"] for topic in topics(root)}
    assert wanted == set(SCHEMA["$defs"]["topics"]["properties"])
