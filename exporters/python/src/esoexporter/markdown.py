"""A Markdown view of a normalized export, to read on GitHub or paste into a note or chat.

A file of one character is titled with the character; with more, each character gets a section.
A character is shown as an at-a-glance table, gear, skill bars, stats and progress, then the
account, then an appendix of raw data (item links and stats as exported). Every topic that is not
written out gets one row of counts. An id is shown by the name in the export's `names` tables, and
as the id when there is none. Strings come from a file that may be another person's, so each is
escaped or put in a code block.
"""

from __future__ import annotations

import math
import re
import unicodedata
from collections.abc import Callable, Iterable, Mapping, Sequence
from typing import TYPE_CHECKING, Any

from esoexporter.names import Name, namer
from esoexporter.text import value_text

if TYPE_CHECKING:
    from esoexporter.models.export_schema import Export

_SPECIAL = re.compile(r"([\\`*_\[\]<>#|~&])")
_NONE = "—"
_DOT = " · "
_BACK = "[↑ Contents](#contents)"

_Topics = Mapping[str, Any]
_Section = tuple[str, list[str]]


def _text(value: object) -> str:
    """`value` as inline Markdown text that cannot add formatting of its own."""
    return _SPECIAL.sub(r"\\\1", " ".join(value_text(value).split()))


def _num(value: object) -> str:
    """`value` with thousands separated, when it is a whole number."""
    if isinstance(value, int | float) and abs(value) < 1e15 and value == int(value):
        return f"{int(value):,}"
    return _text(value)


def _tenth(value: float) -> str:
    """`value` to one decimal place, halves upward."""
    return f"{math.floor(value * 10 + 0.5) / 10:.1f}"


def _named(name: Name, kind: str, key: object, noun: str) -> str:
    """The name of an id, or the noun and the id."""
    found = name(kind, key)
    return f"{noun} {_text(key)}" if found is None else _text(found)


def _table(headings: list[str], rows: Iterable[list[str]], right: Sequence[int] = ()) -> list[str]:
    """A table of cells that are Markdown already; the columns in `right` align right."""
    rule = "".join(" ---: |" if at in right else " --- |" for at in range(len(headings)))
    lines = ["| " + " | ".join(headings) + " |", "|" + rule]
    return lines + ["| " + " | ".join(row) + " |" for row in rows]


def _join(blocks: Iterable[list[str]]) -> list[str]:
    """The blocks that hold something, a blank line between each."""
    lines: list[str] = []
    for block in blocks:
        if block:
            lines += ["", *block] if lines else block
    return lines


# --- Identity and at a glance ----------------------------------------------------------------


def _header(topics: _Topics, name: Name) -> str:
    data = topics.get("character.identity")
    if data is None:
        return ""
    who = []
    if "level" in data:
        who.append(f"Level {_num(data['level'])}")
    for key, kind, noun in (("raceId", "races", "race"), ("classId", "classes", "class")):
        if key in data:
            who.append(_named(name, kind, data[key], noun))
    parts = [f"**{' '.join(who)}**"] if who else []
    if "championPoints" in data:
        parts.append(f"CP {_num(data['championPoints'])}")
    for key, kind, noun in (
        ("alliance", "alliances", "alliance"),
        ("gender", "genders", "gender"),
        ("lfgRole", "roles", "role"),
    ):
        if key in data:
            parts.append(_named(name, kind, data[key], noun))
    return _DOT.join(parts)


def _values(topics: _Topics, topic_id: str) -> dict[object, Any]:
    """The values of a stat topic by stat id."""
    data = topics.get(topic_id)
    return {} if data is None else {stat["stat"]: stat["value"] for stat in data["stats"]}


def _pair(values: Mapping[object, Any], first: int, second: int, always: bool = False) -> str:
    """Two stats as one cell, written once when they are equal unless `always`."""
    found = [_num(values[stat]) for stat in (first, second) if stat in values]
    if not found:
        return _NONE
    if not always and len(set(found)) == 1:
        return found[0]
    return " / ".join(found)


# The DerivedStats ids of each attribute's maximum, recovery and idle recovery.
_RESOURCE_STATS = {1: (7, 8, 9), 2: (4, 5, 6), 3: (29, 30, 31)}


def _resource_values(topics: _Topics) -> dict[object, Any]:
    data = topics.get("character.stats.resources")
    if data is None:
        return {}
    return {
        stat["stat"]: stat["value"] for resource in data["resources"] for stat in resource["stats"]
    }


def _glance(topics: _Topics) -> list[str]:
    identity = topics.get("character.identity", {})
    resources = _resource_values(topics)
    offense = _values(topics, "character.stats.offense")
    defense = _values(topics, "character.stats.defense")

    def one(values: Mapping[Any, Any], key: object) -> str:
        return _num(values[key]) if key in values else _NONE

    cells = [
        one(identity, "level"),
        one(identity, "championPoints"),
        one(resources, 7),
        one(resources, 4),
        one(resources, 29),
        _pair(offense, 35, 25),
        _pair(offense, 16, 23),
        _pair(offense, 33, 34),
        _pair(defense, 22, 13, always=True),
    ]
    if all(cell == _NONE for cell in cells):
        return []
    headings = [
        "Level",
        "CP",
        "Health",
        "Magicka",
        "Stamina",
        "Weapon / Spell Damage",
        "Critical rating",
        "Penetration",
        "Physical / Spell Resist",
    ]
    return _table(headings, [cells], right=range(len(headings)))


# --- Gear -------------------------------------------------------------------------------------

_ITEM_ID = re.compile(r"\|H\d:item:(\d+)")
# EquipSlot values, in the order each table lists them.
_ARMOR = (0, 3, 2, 16, 6, 8, 9)
_JEWELRY = (1, 11, 12)
_FRONT = (4, 5, 13)
_BACK_BAR = (20, 21, 14)
_GROUPS = (
    ("Armor", _ARMOR),
    ("Jewelry", _JEWELRY),
    ("Weapons: front bar", _FRONT),
    ("Weapons: back bar", _BACK_BAR),
)
# WeaponType values that take both hands and count as two pieces of a set.
_TWO_HANDED = (4, 5, 6, 8, 9, 12, 13, 15)

_Item = Mapping[str, Any]


def _level(item: _Item) -> str:
    champion = item.get("requiredChampionPoints", 0)
    if champion:
        return f"CP {_num(champion)}"
    return _num(item["requiredLevel"]) if "requiredLevel" in item else _NONE


def _optional(item: _Item, key: str, name: Name, kind: str, noun: str) -> str:
    """The name of an id the item may lack; 0 is the game's "none"."""
    return _named(name, kind, item[key], noun) if item.get(key) else _NONE


def _item_title(item: _Item, name: Name) -> str:
    found = _ITEM_ID.search(item["link"])
    return _named(name, "items", found[1], "item") if found else _NONE


def _gear_columns(items: list[_Item], name: Name) -> list[tuple[str, Callable[[_Item], str]]]:
    """The gear tables' columns after the slot. A column shows only when some item fills it."""

    def has(*keys: str) -> bool:
        return any(key in item for item in items for key in keys)

    def enchant(item: _Item) -> str:
        shown = _optional(item, "finalEnchantId", name, "enchants", "enchant")
        return shown.removesuffix(" Enchantment")

    columns: list[tuple[bool, str, Callable[[_Item], str]]] = [
        (True, "Item", lambda item: _item_title(item, name)),
        (has("setId"), "Set", lambda item: _optional(item, "setId", name, "sets", "set")),
        (has("trait"), "Trait", lambda item: _optional(item, "trait", name, "traits", "trait")),
        (has("requiredLevel", "requiredChampionPoints"), "Level", _level),
        (
            has("displayQuality"),
            "Quality",
            lambda item: (
                _named(name, "qualities", item["displayQuality"], "quality")
                if "displayQuality" in item
                else _NONE
            ),
        ),
        (has("finalEnchantId"), "Enchant", enchant),
        (
            any(item.get("count", 1) > 1 for item in items),
            "Count",
            lambda item: _num(item["count"]) if "count" in item else _NONE,
        ),
        (
            has("condition"),
            "Condition",
            lambda item: f"{_num(item['condition'])}%" if "condition" in item else _NONE,
        ),
        (
            has("charges"),
            "Charges",
            lambda item: _num(item["charges"]) if "charges" in item else _NONE,
        ),
    ]
    return [(heading, cell) for shown, heading, cell in columns if shown]


def _set_line(label: str, items: Iterable[_Item], name: Name) -> str:
    pieces: dict[object, int] = {}
    for item in items:
        if item.get("setId"):
            worth = 2 if item.get("weaponType") in _TWO_HANDED else 1
            pieces[item["setId"]] = pieces.get(item["setId"], 0) + worth
    shown = [
        f"{_named(name, 'sets', key, 'set')} ({count} piece{'' if count == 1 else 's'})"
        for key, count in pieces.items()
    ]
    return f"**{label} sets:** {_DOT.join(shown)}" if shown else ""


def _gear(topics: _Topics, name: Name, sub: str) -> list[str]:
    data = topics.get("character.equipment.worn")
    if data is None:
        return []
    items = list(data["items"])
    if not items:
        return ["None."]
    columns = _gear_columns(items, name)
    placed = {slot for _, slots in _GROUPS for slot in slots}
    groups = [
        (title, [item for slot in slots for item in items if item["slot"] == slot])
        for title, slots in _GROUPS
    ]
    groups.append(("Other", [item for item in items if item["slot"] not in placed]))

    lines = [
        line
        for label, other in (("Front bar", _BACK_BAR), ("Back bar", _FRONT))
        if label == "Front bar" or any(item["slot"] in _BACK_BAR for item in items)
        for line in [_set_line(label, (i for i in items if i["slot"] not in other), name)]
        if line
    ]
    blocks = [["  \n".join(lines)] if lines else []]
    for title, group in groups:
        if group:
            # The table's title already says which bar.
            rows = [
                [_named(name, "equip_slots", item["slot"], "slot").removesuffix(" Backup")]
                + [cell(item) for _, cell in columns]
                for item in group
            ]
            table = _table(["Slot", *(heading for heading, _ in columns)], rows)
            blocks.append([f"{sub} {title}", "", *table])
    return _join(blocks)


# --- Skill bars -------------------------------------------------------------------------------

# The game counts an action bar's slots from 3; players call them 1 to 5, and 8 the ultimate.
_FIRST_SLOT = 3
_ULTIMATE_SLOT = 8
# HotBarCategory: primary and backup. Any other bar is shown by its number.
_BAR_NAMES = {0: "Front bar", 1: "Back bar"}


def _slot_label(index: int) -> str:
    if index == _ULTIMATE_SLOT:
        return "Ultimate"
    ability = _FIRST_SLOT <= index < _ULTIMATE_SLOT
    return _text(index - _FIRST_SLOT + 1 if ability else index)


def _skill(slot: Mapping[str, Any], name: Name) -> str:
    if "abilityId" in slot:
        shown = _named(name, "abilities", slot["abilityId"], "ability")
    elif "craftedAbilityId" in slot:
        shown = _named(name, "crafted_abilities", slot["craftedAbilityId"], "crafted ability")
    else:
        parts = [f"{key} {_text(slot[key])}" for key in ("id", "type") if key in slot]
        shown = ", ".join(parts)
    scripts = [_named(name, "scripts", each, "script") for each in slot.get("scriptIds", [])]
    if not scripts:
        return shown
    crafted = ""
    if "craftedAbilityId" in slot:
        kind = "crafted_abilities"
        crafted = f"{_named(name, kind, slot['craftedAbilityId'], 'crafted ability')}: "
    return f"{shown}<br><sub>{crafted}{', '.join(scripts)}</sub>"


def _bars(topics: _Topics, name: Name) -> list[str]:
    data = topics.get("character.skills.bars")
    if data is None:
        return []
    bars = list(data["bars"])
    if not bars:
        return ["None."]
    headings = [
        _BAR_NAMES.get(bar["category"]) or f"Bar category {_text(bar['category'])}" for bar in bars
    ]
    slots = [{slot["index"]: _skill(slot, name) for slot in bar["slots"]} for bar in bars]
    rows = [
        [_slot_label(index), *(bar.get(index, _NONE) for bar in slots)]
        for index in sorted({index for bar in slots for index in bar})
    ]
    return _table(["Slot", *headings], rows)


# --- Stats ------------------------------------------------------------------------------------

_MOUNT = (48, 49, 50)


def _stat_table(stats: Sequence[Mapping[str, Any]], name: Name) -> list[str]:
    if not stats:
        return ["None."]
    rows = [
        [_named(name, "stats", s["stat"], "id"), _num(s["value"]), _num(s["base"])] for s in stats
    ]
    return _table(["Stat", "Value", "Base"], rows, right=(1, 2))


def _attributes(topics: _Topics, name: Name) -> list[str]:
    data = topics.get("character.stats.resources")
    if data is None:
        return []
    rows, rest = [], []
    for resource in data["resources"]:
        values = {stat["stat"]: stat["value"] for stat in resource["stats"]}
        ids = _RESOURCE_STATS.get(resource["attribute"], ())
        cells = [_num(values[stat]) if stat in values else _NONE for stat in ids]
        rows.append(
            [_named(name, "attributes", resource["attribute"], "attribute")]
            + [_num(resource["points"])]
            + (cells or [_NONE] * 3)
        )
        rest += [stat for stat in resource["stats"] if stat["stat"] not in ids]
    headings = ["Resource", "Points", "Maximum", "Recovery", "Idle recovery"]
    other = list(data["otherStats"])
    mount = {stat["stat"]: stat["value"] for stat in other}
    line: list[str] = []
    if all(stat in mount for stat in _MOUNT):
        most, combat, moving = (_num(mount[stat]) for stat in _MOUNT)
        line = [f"**Mount:** {most} stamina{_DOT}regen {combat} in combat, {moving} moving"]
        other = [stat for stat in other if stat["stat"] not in _MOUNT]
    rest += other
    return _join(
        [
            [f"Unspent points: {_num(data['unspentPoints'])}"],
            _table(headings, rows, right=(1, 2, 3, 4)) if rows else [],
            line,
            _stat_table(rest, name) if rest else [],
        ]
    )


def _advanced(topics: _Topics) -> dict[object, Mapping[str, Any]]:
    data = topics.get("character.stats.advanced")
    return {} if data is None else {stat["type"]: stat for stat in data["stats"]}


def _percent(stat: Mapping[str, Any] | None) -> str:
    return f"{_num(stat['percent'])}%" if stat and "percent" in stat else ""


def _offense(topics: _Topics, name: Name) -> list[str]:
    data = topics.get("character.stats.offense")
    advanced = _advanced(topics)
    critical = [
        f"**{label}:** {_percent(advanced.get(key))}"
        for key, label in ((23, "Critical Damage"), (22, "Critical Healing"))
        if _percent(advanced.get(key))
    ]
    return _join(
        [
            [] if data is None else _stat_table(data["stats"], name),
            [_DOT.join(critical)] if critical else [],
        ]
    )


# DerivedStats id, label, and the AdvancedStatDisplayType that holds its mitigation.
_RESISTANCES = (
    (22, "Physical", None),
    (15, "Bleed", 27),
    (46, "Disease", 33),
    (47, "Poison", 37),
    (13, "Spell", None),
    (44, "Magic", 41),
    (39, "Flame", 31),
    (42, "Frost", 36),
    (40, "Shock", 32),
    (41, "Oblivion", None),
    (43, "Earth", None),
    (37, "Generic", None),
    (45, "Drowning", None),
)
# The game has a second physical and spell resistance.
_PHYSICAL_AGAIN = 38
_SPELL_AGAIN = 26
_BLOCK_MITIGATION = 7


def _defense(topics: _Topics, name: Name, sub: str) -> list[str]:
    data = topics.get("character.stats.defense")
    stats = [] if data is None else list(data["stats"])
    values = {stat["stat"]: stat["value"] for stat in stats}
    advanced = _advanced(topics)

    def mitigation(key: int | None) -> str:
        found = advanced.get(key) if key is not None else None
        return f"{_tenth(found['percent'])}%" if found and "percent" in found else _NONE

    resistances = [
        [label, _num(values[stat]), mitigation(key)]
        for stat, label, key in _RESISTANCES
        if stat in values
    ]
    listed = {stat for stat, _, _ in _RESISTANCES}
    if _PHYSICAL_AGAIN in values and values[_PHYSICAL_AGAIN] == values.get(22):
        listed.add(_PHYSICAL_AGAIN)
    other = []
    for stat in stats:
        if stat["stat"] not in listed:
            label = _named(name, "stats", stat["stat"], "id")
            if stat["stat"] == _SPELL_AGAIN:
                label += " (second entry)"
            other.append([label, _num(stat["value"])])
    block = _percent(advanced.get(_BLOCK_MITIGATION))
    if block:
        at = next((i + 1 for i, row in enumerate(other) if row[0] == "Critical Resistance"), 0)
        other.insert(at, ["Block mitigation", block])
    blocks = []
    if resistances:
        table = _table(["Type", "Rating", "Mitigation"], resistances, right=(1, 2))
        blocks.append([f"{sub} Resistances", "", *table])
    if other:
        table = _table(["Stat", "Value"], other, right=(1,))
        blocks.append([f"{sub} Other defensive stats", "", *table])
    if data is not None and not stats:
        blocks.append(["None."])
    return _join(blocks)


# AdvancedStatDisplayType ids, in the order listed, and the label when the export has no name.
_COSTS = (
    (2, "Bash"),
    (1, "Block"),
    (8, "Break Free"),
    (4, "Dodge Roll"),
    (5, "Sneak"),
    (24, "Sprint"),
)
_MOVEMENT = ((45, "Block Move Speed"), (6, "Sneak Speed"), (9, "Sprint Speed"), (3, "Bash Damage"))
_REWARDS = (
    (56, "Experience"),
    (57, "Gold"),
    (58, "Crafting Inspiration"),
    (59, "Alliance Points"),
    (60, "Tel Var"),
)


def _utility(topics: _Topics, name: Name, sub: str) -> list[str]:
    advanced = _advanced(topics)

    def label(key: int, fallback: str) -> str:
        found = name("advanced_stats", key)
        return fallback if found is None else _text(found)

    def flat(key: int) -> str:
        stat = advanced.get(key, {})
        if "flat" in stat:
            return _num(stat["flat"])
        return _percent(stat or None)

    costs = [
        [label(key, fallback).removesuffix(" Cost"), flat(key)]
        for key, fallback in _COSTS
        if flat(key)
    ]
    movement = [
        [label(key, fallback), _percent(advanced[key]) or flat(key)]
        for key, fallback in _MOVEMENT
        if key in advanced
    ]
    rewards = [
        [label(key, fallback), f"+{_percent(advanced[key])}"]
        for key, fallback in _REWARDS
        if _percent(advanced.get(key))
    ]
    blocks = []
    for title, headings, rows in (
        ("Action costs", ["Action", "Cost"], costs),
        ("Movement and combat", ["Stat", "Value"], movement),
        ("Reward bonuses", ["Reward", "Bonus"], rewards),
    ):
        if rows:
            blocks.append([f"{sub} {title}", "", *_table(headings, rows, right=(1,))])
    return _join(blocks)


# --- Progress and account ---------------------------------------------------------------------


def _number(count: int, noun: str) -> str:
    return f"{_num(count)} {noun}" if count == 1 else f"{_num(count)} {noun}s"


def _skill_lines(data: Mapping[str, Any]) -> str:
    abilities = [ability for line in data["lines"] for ability in line["abilities"]]
    purchased = sum(1 for ability in abilities if ability["purchased"])
    return (
        f"{_number(len(data['lines']), 'line')}, {_num(len(abilities))} abilities, "
        f"{_num(purchased)} purchased"
    )


def _champion_points(data: Mapping[str, Any]) -> str:
    disciplines = data["disciplines"]
    stars = sum(1 for d in disciplines for star in d["stars"] if star["points"] > 0)
    spent = sum(d["spentPoints"] for d in disciplines)
    return (
        f"{_num(data['pointsEarned'])} earned, {_num(spent)} spent on {_number(stars, 'star')} "
        f"in {_number(len(disciplines), 'discipline')}"
    )


def _slots(data: Mapping[str, Any]) -> str:
    return _number(len(data["slots"]), "filled slot")


def _listed(key: str, noun: str) -> Callable[[Mapping[str, Any]], str]:
    """A count of the records in `data[key]`."""
    return lambda data: _number(len(data[key]), noun)


def _bank(data: Mapping[str, Any]) -> str:
    items = sum(len(bag["items"]) for bag in data["bags"])
    return f"{_number(items, 'item')} in {_number(len(data['bags']), 'bag')}"


def _progression(data: Mapping[str, Any]) -> str:
    # The game answers 0 for the next level at the level cap.
    if not data["xpMax"]:
        return f"{_num(data['xp'])} experience"
    return f"{_num(data['xp'])} of {_num(data['xpMax'])} experience"


def _pvp(data: Mapping[str, Any]) -> str:
    return f"rank {_text(data['rank'])}"


def _companion(data: Mapping[str, Any], name: Name) -> str:
    items = _number(len(data["gear"]), "item")
    found = name("companions", data["companionId"])
    who = f"id {_text(data['companionId'])}" if found is None else _text(found)
    return f"{who}, level {_text(data['level'])}, {items}"


# What counts as done in each collection: id -> (label, the records, the test, a note on them).
_Records = Callable[[Mapping[str, Any]], Sequence[Mapping[str, Any]]]
_Done = Callable[[Mapping[str, Any]], bool]


def _of(key: str) -> _Records:
    return lambda data: data[key]


def _traits(data: Mapping[str, Any]) -> list[Mapping[str, Any]]:
    lines = [line for craft in data["crafts"] for line in craft["lines"]]
    return [trait for line in lines for trait in line["traits"]]


def _books(data: Mapping[str, Any]) -> list[Mapping[str, Any]]:
    return [book for collection in data["collections"] for book in collection["books"]]


def _leads(data: Mapping[str, Any]) -> str:
    leads = sum(1 for each in data["antiquities"] if each.get("hasLead"))
    return f" ({_number(leads, 'lead')})"


def _in_progress(data: Mapping[str, Any]) -> str:
    active = sum(1 for trait in _traits(data) if "remaining" in trait)
    return f" ({_num(active)} in progress)"


def _no_note(data: Mapping[str, Any]) -> str:
    return ""


def _flag(key: str) -> _Done:
    return lambda each: bool(each[key])


_TALLIED: dict[str, tuple[str, _Records, _Done, Callable[[Mapping[str, Any]], str]]] = {
    "character.antiquities": (
        "Antiquities",
        _of("antiquities"),
        lambda each: each["recovered"] > 0,
        _leads,
    ),
    "character.crafting.recipes": ("Recipes", _of("recipes"), _flag("known"), _no_note),
    "character.crafting.research": ("Trait research", _traits, _flag("known"), _in_progress),
    "character.crafting.motifs": ("Lore library", _books, _flag("known"), _no_note),
    "account.achievements": ("Achievements", _of("achievements"), _flag("completed"), _no_note),
    "account.collectibles": ("Collectibles", _of("collectibles"), _flag("unlocked"), _no_note),
    "account.housing": ("Houses", _of("houses"), _flag("unlocked"), _no_note),
    "account.companions": ("Companions", _of("companions"), _flag("unlocked"), _no_note),
}

# The topics that get one row of detail: id -> (label, what to say). The companion's also
# takes the name lookup.
_COUNTED: dict[str, tuple[str, Callable[..., str]]] = {
    "character.skills.lines": ("Skill lines", _skill_lines),
    "character.champion_points.assigned": ("Champion points", _champion_points),
    "character.champion_points.slotted": ("Champion bar", _slots),
    "character.effects": ("Active effects", lambda d: _number(len(d["effects"]), "effect")),
    "character.equipment.quickslots": ("Quickslots", _slots),
    "character.wheels.ally": ("Ally wheel", _slots),
    "character.wheels.memento": ("Memento wheel", _slots),
    "character.wheels.emote": ("Emote wheel", _slots),
    "character.wheels.tool": ("Tool wheel", _slots),
    "character.currency": ("Carried currencies", _listed("currencies", "amount")),
    "character.inventory.backpack": ("Backpack", _listed("items", "item")),
    "account.currency": ("Currencies", _listed("currencies", "amount")),
    "account.inventory.bank": ("Bank", _bank),
    "account.inventory.house_storage": ("House storage", _bank),
    "account.inventory.furnishing_vault": ("Furnishing vault", _bank),
    "account.inventory.craft_bag": ("Craft bag", _listed("items", "material")),
    "character.titles": ("Titles", _listed("titles", "title")),
    "character.progression": ("Progression", _progression),
    "character.quests.journal": ("Quest journal", _listed("quests", "quest")),
    "character.quests.completed": ("Completed quests", _listed("quests", "quest")),
    "account.guilds": ("Guilds", _listed("guilds", "guild")),
    "character.pvp": ("Alliance War", _pvp),
    "character.companion": ("Companion", _companion),
}


def _progress(topics: _Topics, name: Name, heading: str) -> list[str]:
    """The collections as done-of-total rows, then one row for each other counted topic."""
    tallies = []
    for topic_id, (label, records, done, note) in _TALLIED.items():
        if topic_id in topics:
            found = records(topics[topic_id])
            finished = sum(1 for each in found if done(each))
            total = len(found)
            share = f"{math.floor(100 * finished / total + 0.5)}%" if total else _NONE
            title = label + note(topics[topic_id])
            tallies.append([title, _num(finished), _num(total), share])
    details = [
        [
            label,
            (
                describe(topics[topic_id], name)
                if describe is _companion
                else describe(topics[topic_id])
            ),
        ]
        for topic_id, (label, describe) in _COUNTED.items()
        if topic_id in topics
    ]
    return _join(
        [
            (
                _table(["Collection", "Done", "Total", "Complete"], tallies, right=(1, 2, 3))
                if tallies
                else []
            ),
            _table([heading, "Detail"], details) if details else [],
        ]
    )


# --- Appendix ---------------------------------------------------------------------------------


def _fenced(value: str) -> list[str]:
    """`value` on one line in a code block, fenced with more backticks than it contains."""
    value = " ".join(value.splitlines())
    longest = max((len(run) for run in re.findall(r"`+", value)), default=0)
    fence = "`" * max(3, longest + 1)
    return [fence, value, fence]


def _details(summary: str, body: list[str]) -> list[str]:
    return ["<details>", f"<summary>{summary}</summary>", "", *body, "", "</details>"]


def _appendix(topics: _Topics, name: Name) -> list[str]:
    blocks = []
    worn = topics.get("character.equipment.worn")
    if worn is not None and worn["items"]:
        links = _join(
            [
                f"**{_named(name, 'equip_slots', item['slot'], 'slot')}**: "
                f"{_item_title(item, name)}",
                "",
                *_fenced(item["link"]),
            ]
            for item in worn["items"]
        )
        blocks.append(_details("Item links (for pasting in game)", links))
    advanced = topics.get("character.stats.advanced")
    if advanced is not None:
        rows = [
            [
                _named(name, "advanced_stats", stat["type"], "id"),
                _text(stat["format"]),
                _text(stat.get("flat", "")),
                _text(stat.get("percent", "")),
            ]
            for stat in advanced["stats"]
        ]
        table = _table(["Type", "Format id", "Flat", "Percent"], rows) if rows else ["None."]
        blocks.append(_details("Advanced stats, as exported", table))
    defense = topics.get("character.stats.defense")
    if defense is not None:
        rows = [
            [_named(name, "stats", s["stat"], "id"), _text(s["value"]), _text(s["base"])]
            for s in defense["stats"]
        ]
        table = _table(["Stat", "Value", "Base"], rows) if rows else ["None."]
        blocks.append(_details("Defense stats, as exported", table))
    return _join(blocks)


# --- The document -----------------------------------------------------------------------------


def _sections(topics: _Topics, name: Name, sub: str) -> list[_Section]:
    """A character's sections that have something to show, `sub` marking their subheadings."""
    sections = [
        ("At a glance", _glance(topics)),
        ("Gear", _gear(topics, name, sub)),
        ("Skill bars", _bars(topics, name)),
        ("Attributes", _attributes(topics, name)),
        ("Offense", _offense(topics, name)),
        ("Defense", _defense(topics, name, sub)),
        ("Utility and costs", _utility(topics, name, sub)),
        ("Character progress", _progress(topics, name, "Item")),
    ]
    return [(title, body) for title, body in sections if body]


def _anchors(headings: Iterable[str]) -> list[str]:
    """The anchor GitHub gives each heading."""
    seen: dict[str, int] = {"contents": 1}
    anchors = []
    for heading in headings:
        kept = "".join(
            c for c in heading.lower() if c in " -_" or unicodedata.category(c)[0] in "LMN"
        )
        slug = kept.replace(" ", "-")
        count = seen.get(slug, 0)
        seen[slug] = count + 1
        anchors.append(f"{slug}-{count}" if count else slug)
    return anchors


def _contents(headings: list[tuple[str, str]]) -> list[str]:
    """`headings` are (text as written in Markdown, text as GitHub reads it)."""
    anchors = _anchors(plain for _, plain in headings)
    lines = [
        f"- [{shown}](#{anchor})" for (shown, _), anchor in zip(headings, anchors, strict=True)
    ]
    return ["## Contents", "", *lines]


def to_markdown(export: Export) -> str:
    """The Markdown view of `export`, ending with a newline. Characters are ordered by name."""
    meta = export["meta"]
    built = ", ".join(
        f"{label} {_text(meta[key])}"
        for key, label in (
            ("addonVersion", "add-on"),
            ("apiVersion", "API"),
            ("gameVersion", "game"),
            ("server", "server"),
        )
        if key in meta
    )
    name = namer(export)
    entries = export.get("account", {}).get("topics", {})
    account_topics = {key: entry["data"] for key, entry in entries.items()}
    account = _progress(account_topics, name, "Storage and membership")

    characters = export.get("characters", {})
    ordered = sorted(characters, key=lambda c: (characters[c]["name"], c))
    single = len(ordered) == 1
    title = "ESO export"
    header = ""
    headings: list[tuple[str, str]] = []
    body: list[list[str]] = []

    def section(heading: str, lines: list[str]) -> None:
        body.append([f"## {heading}", "", *lines])

    for character_id in ordered:
        character = characters[character_id]
        topics = {key: entry["data"] for key, entry in character["topics"].items()}
        shown = _text(character["name"])
        sections = _sections(topics, name, "###" if single else "####")
        appendix = _appendix(topics, name)
        if single:
            title, header = shown, _header(topics, name)
            for heading, lines in sections:
                headings.append((heading, heading))
                section(heading, [*lines, "", _BACK])
        else:
            blocks = [[_header(topics, name)] if _header(topics, name) else []]
            blocks += [[f"### {heading}", "", *lines] for heading, lines in sections]
            if appendix:
                blocks.append(["### Appendix: raw data", "", *appendix])
            headings.append((shown, " ".join(character["name"].split())))
            section(shown, [*_join(blocks), "", _BACK])
    if not ordered:
        body.append(["No characters in this export."])
    if account:
        headings.append(("Account", "Account"))
        section("Account", [*account, "", _BACK])
    if single:
        appendix = _appendix(
            {key: e["data"] for key, e in characters[ordered[0]]["topics"].items()}, name
        )
        if appendix:
            headings.append(("Appendix: raw data", "Appendix: raw data"))
            section("Appendix: raw data", [*appendix, "", _BACK])

    lines = _join(
        [
            [f"# {title}"],
            [header] if header else [],
            [f"<sub>ESO export: {built}</sub>"],
            _contents(headings) if headings else [],
            *body,
        ]
    )
    return "\n".join(lines) + "\n"
