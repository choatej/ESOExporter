"""The ESO-Hub Build Editor link: a normalized export's character as a URL of raw ids.

The format is described in docs/BUILD_SITE_FORMATS.md. ESO-Hub does not document it; it was
learned from the add-on that produces it (Combat Metrics), so values marked "guess" below are not
yet confirmed against the site. docs/PROJECT_PLAN.md lists what to confirm before a release.
"""

from __future__ import annotations

from collections.abc import Iterable, Mapping
from dataclasses import dataclass
from typing import Any

from esoexporter.text import value_text

LANGUAGES = ("en", "de", "fr", "ru", "es")
_BASE_URL = "https://eso-hub.com/{lang}/build-editor?addondata="

# The game's enum values.
_STAMINA_MAGICKA_HEALTH = (3, 2, 1)  # Attributes
_SKILL_TYPE_TRADESKILL = 8
_BARS = (0, 1)  # HotBarCategory: primary, backup
_BAR_SLOTS = range(3, 9)  # five abilities and the ultimate
_CRAFTED_ABILITY = 3  # ActionBarSlotType
_UNSLOTTABLE_STAR = 0  # ChampionSkillType
# The champion bar's slots for disciplines 1, 2 and 3, in that order (seen in game).
_CHAMPION_SLOTS = (range(5, 9), range(9, 13), range(1, 5))
# EquipSlot values in the order Combat Metrics sends them: weapons, apparel, jewellery.
_GEAR_SLOTS = (4, 5, 20, 21, 0, 3, 2, 16, 6, 8, 9, 1, 11, 12)
_POISON_SLOTS = (13, 14)

# Guess: the curse field is the game's CurseType (0 none, 1 vampire, 2 werewolf). An export without
# `curseType` falls back to these effect ids (the vampire stage buffs; lycanthropy).
_CURSE_EFFECTS = {135397: 1, 135399: 1, 135400: 1, 135402: 1, 35658: 2}
# Guess: food and drink are the clickable bonus effects. An experience scroll may look the same.
_ABILITY_TYPE_BONUS = 5

# The topics the link is made of. Identity is the one it cannot do without.
_IDENTITY = "character.identity"
_RESOURCES = "character.stats.resources"
_EFFECTS = "character.effects"
_LINES = "character.skills.lines"
_BARS_TOPIC = "character.skills.bars"
_SLOTTED = "character.champion_points.slotted"
_ASSIGNED = "character.champion_points.assigned"
_WORN = "character.equipment.worn"
TOPICS = (_IDENTITY, _RESOURCES, _EFFECTS, _LINES, _BARS_TOPIC, _SLOTTED, _ASSIGNED, _WORN)

_Data = Mapping[str, Any]


@dataclass(frozen=True)
class Link:
    url: str
    missing_topics: list[str]
    """Topics the export lacks for this character; their fields in the URL are empty."""


def _join(values: Iterable[object], separator: str = ",") -> str:
    return separator.join(value_text(value) for value in values)


def _attributes(data: _Data) -> str:
    points = {each["attribute"]: each["points"] for each in data["resources"]}
    return _join((points.get(attribute, 0) for attribute in _STAMINA_MAGICKA_HEALTH), ":")


def _curse(identity: _Data, effects: list[_Data]) -> int:
    if "curseType" in identity:
        return identity["curseType"]
    curses = (_CURSE_EFFECTS.get(effect["abilityId"], 0) for effect in effects)
    return max(curses, default=0)


def _mundus(effects: list[_Data]) -> str:
    return _join(effect["abilityId"] for effect in effects if effect.get("mundus"))


def _food(effects: list[_Data]) -> str:
    return _join(
        effect["abilityId"]
        for effect in effects
        if effect.get("abilityType") == _ABILITY_TYPE_BONUS
        and effect.get("canClickOff")
        and not effect.get("mundus")
    )


def _skill_lines(data: _Data) -> str:
    """The active class skill lines. A class mastery line is not one of them."""
    return _join(
        line["id"]
        for line in data["lines"]
        if "classId" in line and line.get("isActive") and not line.get("isClassMastery")
    )


def _passives(data: _Data) -> str:
    return _join(
        ability["abilityId"]
        for line in data["lines"]
        if line["type"] < _SKILL_TYPE_TRADESKILL
        for ability in line["abilities"]
        if ability["passive"] and ability["purchased"] and ability["abilityId"]
    )


def _skill(slot: _Data | None) -> str:
    if slot is None:
        return "0"
    ability_id = slot.get("abilityId", 0)
    if slot["type"] == _CRAFTED_ABILITY and ability_id and "scriptIds" in slot:
        return _join((ability_id, *slot["scriptIds"]), ":")
    return value_text(ability_id)


def _bar(data: _Data, category: int) -> str:
    slots = {
        slot["index"]: slot
        for bar in data["bars"]
        if bar["category"] == category
        for slot in bar["slots"]
    }
    return _join(_skill(slots.get(index)) for index in _BAR_SLOTS)


def _slotted_stars(data: _Data) -> str:
    """Four star ids per discipline, the filled ones first and 0 for each empty slot."""
    stars = {slot["index"]: slot["id"] for slot in data["slots"]}
    result: list[int] = []
    for slots in _CHAMPION_SLOTS:
        filled = [stars[index] for index in slots if index in stars]
        result += filled + [0] * (len(slots) - len(filled))
    return _join(result)


def _star_points(data: _Data, slotted: set[int]) -> str:
    """`starId:points` for each star with points that has an effect: slotted or always on."""
    return _join(
        f"{star['id']}:{star['points']}"
        for discipline in sorted(data["disciplines"], key=lambda each: each["id"])
        for star in discipline["stars"]
        if star["points"] and (star["type"] == _UNSLOTTABLE_STAR or star["id"] in slotted)
    )


def _poison(item: _Data) -> str:
    # |H0:item:<itemId>:...:<craftEffects>|h|h
    fields = item["link"].split("|h")[0].split(":")
    item_id = fields[2] if len(fields) > 3 else ""
    if not item_id.isdecimal():
        return ""
    effects = fields[-1]
    with_effects = effects.isdecimal() and int(effects) > 0
    return _join((item["slot"], item_id, *([effects] if with_effects else [])), ":")


def _gear(data: _Data) -> str:
    worn = {item["slot"]: item for item in data["items"]}
    entries = [
        _join(
            (
                slot,
                item["armorType"] or item["weaponType"],
                item.get("setId", 0),
                item["trait"],
                item["finalEnchantId"],
            ),
            ":",
        )
        for slot in _GEAR_SLOTS
        if (item := worn.get(slot))
    ]
    entries += [_poison(worn[slot]) for slot in _POISON_SLOTS if slot in worn]
    return _join(entry for entry in entries if entry)


def _keep_end(data: str) -> str:
    """`data` with its trailing ";" percent-encoded. Terminals leave punctuation at the end of a
    link out of what a click opens, and ESO-Hub imports nothing without the last, empty fields."""
    kept = data.rstrip(";")
    return kept + "%3B" * (len(data) - len(kept))


def esohub_link(topics: Mapping[str, Any], lang: str = "en") -> Link | None:
    """The Build Editor link for one character's `topics`, or None without the identity topic.

    Only raw ids go into the URL: no character name, id or server.
    """
    data = {topic: topics[topic]["data"] for topic in TOPICS if "data" in topics.get(topic, {})}
    identity = data.get(_IDENTITY)
    if identity is None:
        return None

    effects: list[_Data] = data[_EFFECTS]["effects"] if _EFFECTS in data else []
    slotted = data.get(_SLOTTED)
    slotted_ids = {slot["id"] for slot in slotted["slots"]} if slotted else set()

    fields = [
        value_text(identity["classId"]),
        value_text(identity["raceId"]),
        value_text(identity.get("lfgRole") or ""),  # 0 is "no role chosen"
        _attributes(data[_RESOURCES]) if _RESOURCES in data else "",
        value_text(_curse(identity, effects)),
        _mundus(effects),
        _skill_lines(data[_LINES]) if _LINES in data else "",
        *(_bar(data[_BARS_TOPIC], bar) if _BARS_TOPIC in data else "" for bar in _BARS),
        _passives(data[_LINES]) if _LINES in data else "",
        _slotted_stars(slotted) if slotted else "",
        _star_points(data[_ASSIGNED], slotted_ids) if _ASSIGNED in data else "",
        _gear(data[_WORN]) if _WORN in data else "",
        _food(effects),
        "",  # potions: not known outside a fight
        "",
    ]
    missing = [topic for topic in TOPICS if topic not in data]
    return Link(_BASE_URL.format(lang=lang) + _keep_end(";".join(fields)), missing)
