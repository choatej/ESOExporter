"""A lean Markdown view of a normalized export: one build summary per character,
after a few lines about the account.

Identity, attributes and stats, worn gear and skill bars are written out; every other topic gets
one line of counts. Names of races, sets, abilities and so on are not resolved yet, so the game's
ids and item links appear as they are. Strings come from a file that may be another person's, so
each is escaped or put in a code span.
"""

from __future__ import annotations

import re
from collections.abc import Callable, Iterable, Mapping
from typing import TYPE_CHECKING, Any

from esoexporter.text import value_text

if TYPE_CHECKING:
    from esoexporter.models.export_schema import Export

_SPECIAL = re.compile(r"([\\`*_\[\]<>#|~&])")
_IDENTITY = (
    ("level", "Level"),
    ("championPoints", "Champion points"),
    ("raceId", "Race id"),
    ("classId", "Class id"),
    ("alliance", "Alliance id"),
    ("gender", "Gender id"),
    ("lfgRole", "Group role id"),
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


def _fields(record: Mapping[str, Any], labels: Iterable[tuple[str, str]]) -> str:
    """The labelled fields the record has, comma separated."""
    return ", ".join(f"{label} {_text(record[key])}" for key, label in labels if key in record)


def _table(headings: list[str], rows: Iterable[list[object]]) -> list[str]:
    lines = ["| " + " | ".join(headings) + " |", "|" + " --- |" * len(headings)]
    return lines + ["| " + " | ".join(_text(cell) for cell in row) + " |" for row in rows]


def _stat_table(stats: Iterable[Mapping[str, Any]]) -> list[str]:
    rows = [[stat["stat"], stat["value"], stat["base"]] for stat in stats]
    return _table(["Stat id", "Value", "Base"], rows) if rows else ["None."]


def _identity(topics: _Topics) -> list[str]:
    data = topics.get("character.identity")
    if data is None:
        return []
    return [
        "### Identity",
        "",
        *(f"- {label}: {_text(data[k])}" for k, label in _IDENTITY if k in data),
    ]


def _stats(topics: _Topics) -> list[str]:
    lines: list[str] = []
    resources = topics.get("character.stats.resources")
    if resources is not None:
        lines += ["### Attributes", "", f"Unspent points: {_text(resources['unspentPoints'])}"]
        for resource in resources["resources"]:
            heading = (
                f"#### Attribute id {_text(resource['attribute'])}: "
                f"{_text(resource['points'])} points"
            )
            lines += ["", heading, "", *_stat_table(resource["stats"])]
        if resources["otherStats"]:
            lines += ["", "#### Other resource stats", "", *_stat_table(resources["otherStats"])]
    for topic_id, heading in _STAT_TOPICS:
        if topic_id in topics:
            lines += ["", f"### {heading}", "", *_stat_table(topics[topic_id]["stats"])]
    advanced = topics.get("character.stats.advanced")
    if advanced is not None:
        rows = [
            [stat["type"], stat["format"], stat.get("flat", ""), stat.get("percent", "")]
            for stat in advanced["stats"]
        ]
        table = _table(["Type id", "Format id", "Flat", "Percent"], rows) if rows else ["None."]
        lines += ["", "### Advanced stats", "", *table]
    return lines[1:] if lines[:1] == [""] else lines


def _gear(topics: _Topics) -> list[str]:
    data = topics.get("character.equipment.worn")
    if data is None:
        return []
    labels = (
        ("setId", "set"),
        ("trait", "trait"),
        ("finalEnchantId", "enchant"),
        ("count", "count"),
        ("condition", "condition"),
        ("charges", "charges"),
    )
    items = [
        f"- Slot {_text(item['slot'])}: {_code(item['link'])} ({_fields(item, labels)})"
        for item in data["items"]
    ]
    return ["### Gear", "", *(items or ["None."])]


def _bars(topics: _Topics) -> list[str]:
    data = topics.get("character.skills.bars")
    if data is None:
        return []
    lines = ["### Skill bars"]
    labels = (("abilityId", "ability"), ("craftedAbilityId", "crafted ability"))
    for bar in data["bars"]:
        lines += ["", f"#### Bar category {_text(bar['category'])}", ""]
        for slot in bar["slots"]:
            details = _fields(slot, labels) or _fields(slot, (("id", "id"), ("type", "type")))
            if "scriptIds" in slot:
                details += ", scripts " + " ".join(_text(script) for script in slot["scriptIds"])
            lines.append(f"- Slot {_text(slot['index'])}: {details}")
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


def _companion(data: Mapping[str, Any]) -> str:
    items = _number(len(data["gear"]), "item")
    return f"id {_text(data['companionId'])}, level {_text(data['level'])}, {items}"


def _owned(key: str) -> Callable[[Mapping[str, Any]], str]:
    def describe(data: Mapping[str, Any]) -> str:
        unlocked = sum(1 for each in data[key] if each["unlocked"])
        return f"{unlocked} of {len(data[key])} unlocked"

    return describe


# The topics that get one line: id -> (label, what to say about its data).
_COUNTED: dict[str, tuple[str, Callable[[Mapping[str, Any]], str]]] = {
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


def _count_lines(topics: _Topics) -> list[str]:
    return [
        f"- {label}: {describe(topics[topic_id])}"
        for topic_id, (label, describe) in _COUNTED.items()
        if topic_id in topics
    ]


def _counts(topics: _Topics) -> list[str]:
    lines = _count_lines(topics)
    return ["### Other topics", "", *lines] if lines else []


def _account(export: Export) -> list[str]:
    entries = export.get("account", {}).get("topics", {})
    lines = _count_lines({key: entry["data"] for key, entry in entries.items()})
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

    account = _account(export)
    if account:
        lines += ["", *account]

    characters = export.get("characters", {})
    for character_id in sorted(characters, key=lambda c: (characters[c]["name"], c)):
        character = characters[character_id]
        topics = {key: entry["data"] for key, entry in character["topics"].items()}
        lines += ["", f"## {_text(character['name'])}"]
        for section in (*_SECTIONS, _counts):
            body = section(topics)
            if body:
                lines += ["", *body]
    if not characters:
        lines += ["", "No characters in this export."]
    return "\n".join(lines) + "\n"
