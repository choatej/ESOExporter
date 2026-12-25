"""A lean Markdown view of a normalized export: one build summary per character,
after a few lines about the account.

Identity, attributes and stats, worn gear and skill bars are written out; every other topic gets
one line of counts. An id is shown by the name in the export's `names` tables, and as the id when
there is none; item links appear as they are. Strings come from a file that may be another
person's, so each is escaped or put in a code span.
"""

from __future__ import annotations

import re
from collections.abc import Callable, Iterable, Mapping
from typing import TYPE_CHECKING, Any

from esoexporter.names import Name, namer
from esoexporter.text import value_text

if TYPE_CHECKING:
    from esoexporter.models.export_schema import Export

_SPECIAL = re.compile(r"([\\`*_\[\]<>#|~&])")
# Field, label, label when only the id is known, kind of name.
_IDENTITY = (
    ("level", "Level", "Level", None),
    ("championPoints", "Champion points", "Champion points", None),
    ("raceId", "Race", "Race id", "races"),
    ("classId", "Class", "Class id", "classes"),
    ("alliance", "Alliance", "Alliance id", "alliances"),
    ("gender", "Gender", "Gender id", "genders"),
    ("lfgRole", "Group role", "Group role id", "roles"),
)
_STAT_TOPICS = (
    ("character.stats.offense", "Offense"),
    ("character.stats.defense", "Defense"),
)

_Topics = Mapping[str, Any]


def _text(value: object) -> str:
    """`value` as inline Markdown text that cannot add formatting of its own."""
    return _SPECIAL.sub(r"\\\1", " ".join(value_text(value).split()))


def _code(value: str) -> str:
    """`value` in a code span, fenced with more backticks than it contains."""
    value = " ".join(value.splitlines())
    longest = max((len(run) for run in re.findall(r"`+", value)), default=0)
    fence = "`" * (longest + 1)
    pad = " " if value.startswith("`") or value.endswith("`") else ""
    return f"{fence}{pad}{value}{pad}{fence}"


def _fields(
    record: Mapping[str, Any],
    labels: Iterable[tuple[str, str]],
    name: Name | None = None,
    kinds: Mapping[str, str] | None = None,
) -> str:
    """The labelled fields the record has, comma separated; a field in `kinds` by its name."""

    def shown(key: str) -> str:
        found = name(kinds[key], record[key]) if name and kinds and key in kinds else None
        return _text(record[key] if found is None else found)

    return ", ".join(f"{label} {shown(key)}" for key, label in labels if key in record)


def _table(headings: list[str], rows: Iterable[list[object]]) -> list[str]:
    lines = ["| " + " | ".join(headings) + " |", "|" + " --- |" * len(headings)]
    return lines + ["| " + " | ".join(_text(cell) for cell in row) + " |" for row in rows]


def _named_column(
    keys: list[object], kind: str, heading: str, name: Name
) -> tuple[str, list[object]]:
    """A table column of ids, by name where there is one; the heading says which."""
    found = [name(kind, key) for key in keys]
    if all(each is None for each in found):
        return f"{heading} id", keys
    return heading, [
        f"id {_text(key)}" if each is None else each for key, each in zip(keys, found, strict=True)
    ]


def _stat_table(stats: Iterable[Mapping[str, Any]], name: Name) -> list[str]:
    stats = list(stats)
    if not stats:
        return ["None."]
    heading, column = _named_column([stat["stat"] for stat in stats], "stats", "Stat", name)
    rows = [[cell, stat["value"], stat["base"]] for cell, stat in zip(column, stats, strict=True)]
    return _table([heading, "Value", "Base"], rows)


def _identity(topics: _Topics, name: Name) -> list[str]:
    data = topics.get("character.identity")
    if data is None:
        return []
    lines = ["### Identity", ""]
    for key, label, id_label, kind in _IDENTITY:
        if key in data:
            found = name(kind, data[key]) if kind else None
            shown = data[key] if found is None else found
            lines.append(f"- {id_label if found is None else label}: {_text(shown)}")
    return lines


def _stats(topics: _Topics, name: Name) -> list[str]:
    lines: list[str] = []
    resources = topics.get("character.stats.resources")
    if resources is not None:
        lines += ["### Attributes", "", f"Unspent points: {_text(resources['unspentPoints'])}"]
        for resource in resources["resources"]:
            found = name("attributes", resource["attribute"])
            title = (
                f"Attribute id {_text(resource['attribute'])}" if found is None else _text(found)
            )
            heading = f"#### {title}: {_text(resource['points'])} points"
            lines += ["", heading, "", *_stat_table(resource["stats"], name)]
        if resources["otherStats"]:
            table = _stat_table(resources["otherStats"], name)
            lines += ["", "#### Other resource stats", "", *table]
    for topic_id, heading in _STAT_TOPICS:
        if topic_id in topics:
            lines += ["", f"### {heading}", "", *_stat_table(topics[topic_id]["stats"], name)]
    advanced = topics.get("character.stats.advanced")
    if advanced is not None:
        stats = list(advanced["stats"])
        table = ["None."]
        if stats:
            keys = [stat["type"] for stat in stats]
            heading, column = _named_column(keys, "advanced_stats", "Type", name)
            rows = [
                [cell, stat["format"], stat.get("flat", ""), stat.get("percent", "")]
                for cell, stat in zip(column, stats, strict=True)
            ]
            table = _table([heading, "Format id", "Flat", "Percent"], rows)
        lines += ["", "### Advanced stats", "", *table]
    return lines[1:] if lines[:1] == [""] else lines


# Field, column heading, kind of name. A column shows only when some item has the field.
_GEAR_COLUMNS = (
    ("setId", "Set", "sets"),
    ("trait", "Trait", "traits"),
    ("finalEnchantId", "Enchant", "enchants"),
    ("count", "Count", ""),
    ("condition", "Condition", ""),
    ("charges", "Charges", ""),
)
_ITEM_ID = re.compile(r"\|H\d:item:(\d+)")


def _gear(topics: _Topics, name: Name) -> list[str]:
    data = topics.get("character.equipment.worn")
    if data is None:
        return []
    items = data["items"]
    if not items:
        return ["### Gear", "", "None."]
    found = [_ITEM_ID.search(item["link"]) for item in items]
    titles = [name("items", each[1]) if each else None for each in found]
    named = any(title is not None for title in titles)
    columns = [column for column in _GEAR_COLUMNS if any(column[0] in item for item in items)]
    headings = ["Slot", *(["Item"] if named else []), *(column[1] for column in columns), "Link"]
    lines = ["### Gear", "", "| " + " | ".join(headings) + " |", "|" + " --- |" * len(headings)]
    for item, title in zip(items, titles, strict=True):
        slot = name("equip_slots", item["slot"])
        cells = [_text(item["slot"] if slot is None else slot)]
        if named:
            cells.append("" if title is None else _text(title))
        for key, _, kind in columns:
            if key not in item:
                cells.append("")
                continue
            shown = name(kind, item[key]) if kind else None
            cells.append(_text(item[key] if shown is None else shown))
        # A pipe ends a table cell even inside a code span, unless it is escaped.
        cells.append(_code(item["link"]).replace("|", "\\|"))
        lines.append("| " + " | ".join(cells) + " |")
    return lines


# The game counts an action bar's slots from 3; players call them 1 to 5, and 8 the ultimate.
_FIRST_SLOT = 3
_ULTIMATE_SLOT = 8


def _slot_label(index: int) -> str:
    if index == _ULTIMATE_SLOT:
        return "Ultimate"
    ability = _FIRST_SLOT <= index < _ULTIMATE_SLOT
    return f"Slot {_text(index - _FIRST_SLOT + 1 if ability else index)}"


_SLOT_LABELS = (("abilityId", "ability"), ("craftedAbilityId", "crafted ability"))
_SLOT_KINDS = {"abilityId": "abilities", "craftedAbilityId": "crafted_abilities"}


# HotBarCategory: primary and backup. Any other bar is shown by its number.
_BAR_NAMES = {0: "Front bar", 1: "Back bar"}


def _bars(topics: _Topics, name: Name) -> list[str]:
    data = topics.get("character.skills.bars")
    if data is None:
        return []
    lines = ["### Skill bars"]
    for bar in data["bars"]:
        title = _BAR_NAMES.get(bar["category"]) or f"Bar category {_text(bar['category'])}"
        lines += ["", f"#### {title}", ""]
        for slot in bar["slots"]:
            details = _fields(slot, _SLOT_LABELS, name, _SLOT_KINDS) or _fields(
                slot, (("id", "id"), ("type", "type"))
            )
            if "scriptIds" in slot:
                found = [name("scripts", script) for script in slot["scriptIds"]]
                shown = [
                    _text(script if each is None else each)
                    for script, each in zip(slot["scriptIds"], found, strict=True)
                ]
                separator = " " if all(each is None for each in found) else ", "
                details += ", scripts " + separator.join(shown)
            lines.append(f"- {_slot_label(slot['index'])}: {details}")
    return lines if data["bars"] else [*lines, "", "None."]


def _number(count: int, noun: str) -> str:
    return f"{_text(count)} {noun}" if count == 1 else f"{_text(count)} {noun}s"


def _skill_lines(data: Mapping[str, Any]) -> str:
    abilities = [ability for line in data["lines"] for ability in line["abilities"]]
    purchased = sum(1 for ability in abilities if ability["purchased"])
    return (
        f"{_number(len(data['lines']), 'line')}, {len(abilities)} abilities, {purchased} purchased"
    )


def _champion_points(data: Mapping[str, Any]) -> str:
    disciplines = data["disciplines"]
    stars = sum(1 for d in disciplines for star in d["stars"] if star["points"] > 0)
    spent = sum(d["spentPoints"] for d in disciplines)
    return (
        f"{_text(data['pointsEarned'])} earned, {_text(spent)} spent on {_number(stars, 'star')} "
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


def _completed(data: Mapping[str, Any]) -> str:
    done = sum(1 for each in data["achievements"] if each["completed"])
    return f"{done} of {len(data['achievements'])} completed"


def _unlocked(data: Mapping[str, Any]) -> str:
    unlocked = sum(1 for each in data["collectibles"] if each["unlocked"])
    return f"{unlocked} of {len(data['collectibles'])} unlocked"


def _recovered(data: Mapping[str, Any]) -> str:
    found = sum(1 for each in data["antiquities"] if each["recovered"] > 0)
    leads = sum(1 for each in data["antiquities"] if each.get("hasLead"))
    return f"{found} of {len(data['antiquities'])} recovered, {_number(leads, 'lead')}"


def _known(entries: list[Mapping[str, Any]]) -> str:
    return f"{sum(1 for each in entries if each['known'])} of {len(entries)} known"


def _recipes(data: Mapping[str, Any]) -> str:
    return _known(data["recipes"])


def _research(data: Mapping[str, Any]) -> str:
    lines = [line for craft in data["crafts"] for line in craft["lines"]]
    traits = [trait for line in lines for trait in line["traits"]]
    active = sum(1 for trait in traits if "remaining" in trait)
    return f"{_known(traits)}, {active} in progress"


def _books(data: Mapping[str, Any]) -> str:
    return _known([book for collection in data["collections"] for book in collection["books"]])


def _progression(data: Mapping[str, Any]) -> str:
    # The game answers 0 for the next level at the level cap.
    if not data["xpMax"]:
        return f"{_text(data['xp'])} experience"
    return f"{_text(data['xp'])} of {_text(data['xpMax'])} experience"


def _pvp(data: Mapping[str, Any]) -> str:
    return f"rank {_text(data['rank'])}"


def _companion(data: Mapping[str, Any], name: Name) -> str:
    items = _number(len(data["gear"]), "item")
    found = name("companions", data["companionId"])
    who = f"id {_text(data['companionId'])}" if found is None else _text(found)
    return f"{who}, level {_text(data['level'])}, {items}"


def _owned(key: str) -> Callable[[Mapping[str, Any]], str]:
    def describe(data: Mapping[str, Any]) -> str:
        unlocked = sum(1 for each in data[key] if each["unlocked"])
        return f"{unlocked} of {len(data[key])} unlocked"

    return describe


# The topics that get one line: id -> (label, what to say about its data). The companion's also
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
    "account.achievements": ("Achievements", _completed),
    "account.collectibles": ("Collectibles", _unlocked),
    "character.titles": ("Titles", _listed("titles", "title")),
    "character.antiquities": ("Antiquities", _recovered),
    "character.crafting.recipes": ("Recipes", _recipes),
    "character.crafting.research": ("Trait research", _research),
    "character.crafting.motifs": ("Lore library", _books),
    "character.progression": ("Progression", _progression),
    "character.quests.journal": ("Quest journal", _listed("quests", "quest")),
    "character.quests.completed": ("Completed quests", _listed("quests", "quest")),
    "account.guilds": ("Guilds", _listed("guilds", "guild")),
    "account.housing": ("Houses", _owned("houses")),
    "account.companions": ("Companions", _owned("companions")),
    "character.pvp": ("Alliance War", _pvp),
    "character.companion": ("Companion", _companion),
}
_SECTIONS = (_identity, _stats, _gear, _bars)


def _count_lines(topics: _Topics, name: Name) -> list[str]:
    return [
        f"- {label}: "
        + (
            describe(topics[topic_id], name)
            if describe is _companion
            else describe(topics[topic_id])
        )
        for topic_id, (label, describe) in _COUNTED.items()
        if topic_id in topics
    ]


def _counts(topics: _Topics, name: Name) -> list[str]:
    lines = _count_lines(topics, name)
    return ["### Other topics", "", *lines] if lines else []


def _account(export: Export, name: Name) -> list[str]:
    entries = export.get("account", {}).get("topics", {})
    lines = _count_lines({key: entry["data"] for key, entry in entries.items()}, name)
    return ["## Account", "", *lines] if lines else []


def to_markdown(export: Export) -> str:
    """The Markdown view of `export`, ending with a newline. Characters are ordered by name."""
    meta = export["meta"]
    lines = ["# ESO export", ""]
    labels = (
        ("addonVersion", "add-on"),
        ("apiVersion", "API"),
        ("gameVersion", "game"),
        ("server", "server"),
    )
    lines.append(_fields(meta, labels))

    name = namer(export)
    account = _account(export, name)
    if account:
        lines += ["", *account]

    characters = export.get("characters", {})
    for character_id in sorted(characters, key=lambda c: (characters[c]["name"], c)):
        character = characters[character_id]
        topics = {key: entry["data"] for key, entry in character["topics"].items()}
        lines += ["", f"## {_text(character['name'])}"]
        for section in (*_SECTIONS, _counts):
            body = section(topics, name)
            if body:
                lines += ["", *body]
    if not characters:
        lines += ["", "No characters in this export."]
    return "\n".join(lines) + "\n"
