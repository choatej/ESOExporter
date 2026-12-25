/**
 * A lean Markdown view of a normalized export: one build summary per character,
 * after a few lines about the account. It follows
 * exporters/python's `markdown.py`, and both must write the same text for the same export.
 *
 * Identity, attributes and stats, worn gear and skill bars are written out; every other topic gets
 * one line of counts. An id is shown by the name in the export's `names` tables, and as the id when
 * there is none; item links appear as they are. Strings come from a file that may be another person's, so
 * each is escaped or put in a code span.
 */

import type { Export, Stat, Topics } from "./generated/models.ts";
import { compareText, list } from "./lists.ts";
import { namer, type Name } from "./names.ts";

const SPECIAL = /[\\`*_[\]<>#|~&]/g;
// What Python's str.split() and str.splitlines() break on; JavaScript's \s differs.
/* eslint-disable no-control-regex -- the control characters are the point */
const SPACES = /[\t-\r\x1c- \x85\xa0\u1680\u2000-\u200a\u2028\u2029\u202f\u205f\u3000]+/;
const LINE_BREAK = /\r\n|[\n-\r\x1c-\x1e\x85\u2028\u2029]/;
/* eslint-enable no-control-regex */

// Field, label, label when only the id is known, kind of name.
const IDENTITY = [
  ["level", "Level", "Level", ""],
  ["championPoints", "Champion points", "Champion points", ""],
  ["raceId", "Race", "Race id", "races"],
  ["classId", "Class", "Class id", "classes"],
  ["alliance", "Alliance", "Alliance id", "alliances"],
  ["gender", "Gender", "Gender id", "genders"],
  ["lfgRole", "Group role", "Group role id", "roles"],
] as const;
const STAT_TOPICS = [
  ["character.stats.offense", "Offense"],
  ["character.stats.defense", "Defense"],
] as const;

/** `value` as inline Markdown text that cannot add formatting of its own. */
function text(value: unknown): string {
  return String(value).split(SPACES).filter(Boolean).join(" ").replace(SPECIAL, "\\$&");
}

/** `value` in a code span, fenced with more backticks than it contains. */
function code(value: string): string {
  const lines = value.split(LINE_BREAK);
  if (lines.at(-1) === "") lines.pop();
  const joined = lines.join(" ");
  const longest = Math.max(0, ...(joined.match(/`+/g) ?? []).map((run) => run.length));
  const fence = "`".repeat(longest + 1);
  const pad = joined.startsWith("`") || joined.endsWith("`") ? " " : "";
  return `${fence}${pad}${joined}${pad}${fence}`;
}

/** The labelled fields the record has, comma separated; a field in `kinds` by its name. */
function fields(
  record: Record<string, unknown>,
  labels: readonly (readonly [string, string])[],
  name?: Name,
  kinds: Partial<Record<string, string>> = {},
): string {
  return labels
    .filter(([key]) => Object.hasOwn(record, key))
    .map(([key, label]) => {
      const kind = kinds[key];
      const found = kind ? name?.(kind, record[key]) : undefined;
      return `${label} ${text(found ?? record[key])}`;
    })
    .join(", ");
}

function table(headings: string[], rows: unknown[][]): string[] {
  return [
    `| ${headings.join(" | ")} |`,
    `|${" --- |".repeat(headings.length)}`,
    ...rows.map((row) => `| ${row.map(text).join(" | ")} |`),
  ];
}

/** A table column of ids, by name where there is one; the heading says which. */
function namedColumn(
  keys: unknown[],
  kind: string,
  heading: string,
  name: Name,
): [string, unknown[]] {
  const found = keys.map((key) => name(kind, key));
  if (found.every((each) => each === undefined)) return [`${heading} id`, keys];
  return [heading, keys.map((key, at) => found[at] ?? `id ${String(key)}`)];
}

function statTable(stats: Stat[], name: Name): string[] {
  if (!stats.length) return ["None."];
  const keys = stats.map((stat) => stat.stat);
  const [heading, column] = namedColumn(keys, "stats", "Stat", name);
  const rows = stats.map((stat, at) => [column[at], stat.value, stat.base]);
  return table([heading, "Value", "Base"], rows);
}

function identity(topics: Topics, name: Name): string[] {
  const data = topics["character.identity"]?.data;
  if (!data) return [];
  return [
    "### Identity",
    "",
    ...IDENTITY.filter(([key]) => Object.hasOwn(data, key)).map(([key, label, idLabel, kind]) => {
      const found = kind ? name(kind, data[key]) : undefined;
      return `- ${found === undefined ? idLabel : label}: ${text(found ?? data[key])}`;
    }),
  ];
}

function stats(topics: Topics, name: Name): string[] {
  const lines: string[] = [];
  const resources = topics["character.stats.resources"]?.data;
  if (resources) {
    lines.push("### Attributes", "", `Unspent points: ${text(resources.unspentPoints)}`);
    for (const resource of list(resources.resources)) {
      const found = name("attributes", resource.attribute);
      const title = found === undefined ? `Attribute id ${text(resource.attribute)}` : text(found);
      const heading = `#### ${title}: ${text(resource.points)} points`;
      lines.push("", heading, "", ...statTable(list(resource.stats), name));
    }
    const other = list(resources.otherStats);
    if (other.length) lines.push("", "#### Other resource stats", "", ...statTable(other, name));
  }
  for (const [id, heading] of STAT_TOPICS) {
    const data = topics[id]?.data;
    if (data) lines.push("", `### ${heading}`, "", ...statTable(list(data.stats), name));
  }
  const advanced = topics["character.stats.advanced"]?.data;
  if (advanced) {
    const found = list(advanced.stats);
    let body = ["None."];
    if (found.length) {
      const keys = found.map((stat) => stat.type);
      const [heading, column] = namedColumn(keys, "advanced_stats", "Type", name);
      const rows = found.map((stat, at) => [
        column[at],
        stat.format,
        stat.flat ?? "",
        stat.percent ?? "",
      ]);
      body = table([heading, "Format id", "Flat", "Percent"], rows);
    }
    lines.push("", "### Advanced stats", "", ...body);
  }
  return lines[0] === "" ? lines.slice(1) : lines;
}

// Field, column heading, kind of name. A column shows only when some item has the field.
const GEAR_COLUMNS = [
  ["setId", "Set", "sets"],
  ["trait", "Trait", "traits"],
  ["finalEnchantId", "Enchant", "enchants"],
  ["count", "Count", ""],
  ["condition", "Condition", ""],
  ["charges", "Charges", ""],
] as const;
const ITEM_ID = /\|H\d:item:(\d+)/;

export interface GearTable {
  headings: string[];
  /** Plain text, not escaped. The last cell of each row is the item link. */
  rows: string[][];
}

/** The worn gear of `topics` as a table, or undefined when the topic was not exported. */
export function gearTable(topics: Topics, name: Name): GearTable | undefined {
  const data = topics["character.equipment.worn"]?.data;
  if (!data) return undefined;
  const items = list(data.items);
  const titles = items.map((item) => {
    const id = ITEM_ID.exec(item.link)?.[1];
    return id === undefined ? undefined : name("items", id);
  });
  const named = titles.some((title) => title !== undefined);
  const columns = GEAR_COLUMNS.filter(([key]) => items.some((item) => Object.hasOwn(item, key)));
  const rows = items.map((item, at) => [
    String(name("equip_slots", item.slot) ?? item.slot),
    ...(named ? [String(titles[at] ?? "")] : []),
    ...columns.map(([key, , kind]) => {
      if (!Object.hasOwn(item, key)) return "";
      const found = kind ? name(kind, item[key]) : undefined;
      return String(found ?? item[key]);
    }),
    item.link,
  ]);
  const headings = [
    "Slot",
    ...(named ? ["Item"] : []),
    ...columns.map(([, heading]) => heading),
    "Link",
  ];
  return { headings, rows };
}

function gear(topics: Topics, name: Name): string[] {
  const found = gearTable(topics, name);
  if (!found) return [];
  if (!found.rows.length) return ["### Gear", "", "None."];
  // A pipe ends a table cell even inside a code span, unless it is escaped.
  const rows = found.rows.map((row) => [
    ...row.slice(0, -1).map(text),
    code(row.at(-1) ?? "").replaceAll("|", "\\|"),
  ]);
  return [
    "### Gear",
    "",
    `| ${found.headings.join(" | ")} |`,
    `|${" --- |".repeat(found.headings.length)}`,
    ...rows.map((row) => `| ${row.join(" | ")} |`),
  ];
}

// The game counts an action bar's slots from 3; players call them 1 to 5, and 8 the ultimate.
const FIRST_SLOT = 3;
const ULTIMATE_SLOT = 8;

function slotLabel(index: number): string {
  if (index === ULTIMATE_SLOT) return "Ultimate";
  const ability = index >= FIRST_SLOT && index < ULTIMATE_SLOT;
  return `Slot ${text(ability ? index - FIRST_SLOT + 1 : index)}`;
}

const SLOT_KINDS = { abilityId: "abilities", craftedAbilityId: "crafted_abilities" };

// HotBarCategory: primary and backup. Any other bar is shown by its number.
const BAR_NAMES: Partial<Record<number, string>> = { 0: "Front bar", 1: "Back bar" };

function bars(topics: Topics, name: Name): string[] {
  const data = topics["character.skills.bars"]?.data;
  if (!data) return [];
  const lines = ["### Skill bars"];
  const found = list(data.bars);
  for (const bar of found) {
    lines.push("", `#### ${BAR_NAMES[bar.category] ?? `Bar category ${text(bar.category)}`}`, "");
    for (const slot of list(bar.slots)) {
      let details =
        fields(
          slot,
          [
            ["abilityId", "ability"],
            ["craftedAbilityId", "crafted ability"],
          ],
          name,
          SLOT_KINDS,
        ) ||
        fields(slot, [
          ["id", "id"],
          ["type", "type"],
        ]);
      if (slot.scriptIds) {
        const ids = list(slot.scriptIds);
        const named = ids.map((id) => name("scripts", id));
        const separator = named.every((each) => each === undefined) ? " " : ", ";
        details += `, scripts ${ids.map((id, at) => text(named[at] ?? id)).join(separator)}`;
      }
      lines.push(`- ${slotLabel(slot.index)}: ${details}`);
    }
  }
  return found.length ? lines : [...lines, "", "None."];
}

function count(amount: number, noun: string): string {
  return `${text(amount)} ${noun}${amount === 1 ? "" : "s"}`;
}

const sum = (values: number[]) => values.reduce((total, value) => total + value, 0);
const filledSlots = (data: { slots: unknown[] | Record<string, unknown> }) =>
  count(list(data.slots).length, "filled slot");

// Topics whose line is a count of one list in their data: id, label, key, noun. In this order.
const LISTED = [
  ["character.currency", "Carried currencies", "currencies", "amount"],
  ["character.inventory.backpack", "Backpack", "items", "item"],
  ["account.currency", "Currencies", "currencies", "amount"],
  ["account.inventory.bank", "Bank", "bags", "bag"],
  ["account.inventory.house_storage", "House storage", "bags", "bag"],
  ["account.inventory.furnishing_vault", "Furnishing vault", "bags", "bag"],
  ["account.inventory.craft_bag", "Craft bag", "items", "material"],
] as const;

type Listed = Partial<Record<string, { data: Record<string, unknown> }>>;
type Records = unknown[] | Record<string, unknown>;

function listed(topics: Topics): string[] {
  const lines: string[] = [];
  for (const [id, label, key, noun] of LISTED) {
    const data = (topics as Listed)[id]?.data;
    if (!data) continue;
    const found = list(data[key] as Records) as { items?: Records }[];
    let value = count(found.length, noun);
    if (key === "bags") {
      const items = sum(found.map((bag) => list(bag.items ?? []).length));
      value = `${count(items, "item")} in ${value}`;
    }
    lines.push(`- ${label}: ${value}`);
  }
  return lines;
}

type Each = Record<string, unknown>;

// Topics with their own wording, after the listed ones: id, label, what to say. In this order.
const WORDED: readonly (readonly [string, string, (data: Each, name: Name) => string])[] = [
  [
    "account.achievements",
    "Achievements",
    (data) => tally(data.achievements, (each) => each.completed === true, "completed"),
  ],
  [
    "account.collectibles",
    "Collectibles",
    (data) => tally(data.collectibles, (each) => each.unlocked === true, "unlocked"),
  ],
  ["character.titles", "Titles", (data) => count(list(data.titles as Records).length, "title")],
  [
    "character.antiquities",
    "Antiquities",
    (data) => {
      const found = tally(data.antiquities, (each) => Number(each.recovered) > 0, "recovered");
      const leads = (list(data.antiquities as Records) as Each[]).filter((each) => each.hasLead);
      return `${found}, ${count(leads.length, "lead")}`;
    },
  ],
  ["character.crafting.recipes", "Recipes", (data) => known(records(data.recipes))],
  [
    "character.crafting.research",
    "Trait research",
    (data) => {
      const lines = records(data.crafts).flatMap((craft) => records(craft.lines));
      const traits = lines.flatMap((line) => records(line.traits));
      const active = traits.filter((trait) => Object.hasOwn(trait, "remaining")).length;
      return `${known(traits)}, ${active} in progress`;
    },
  ],
  [
    "character.crafting.motifs",
    "Lore library",
    (data) => known(records(data.collections).flatMap((each) => records(each.books))),
  ],
  [
    "character.progression",
    "Progression",
    (data) =>
      data.xpMax
        ? `${text(data.xp)} of ${text(data.xpMax)} experience`
        : `${text(data.xp)} experience`,
  ],
  [
    "character.quests.journal",
    "Quest journal",
    (data) => count(records(data.quests).length, "quest"),
  ],
  [
    "character.quests.completed",
    "Completed quests",
    (data) => count(records(data.quests).length, "quest"),
  ],
  ["account.guilds", "Guilds", (data) => count(records(data.guilds).length, "guild")],
  ["account.housing", "Houses", (data) => unlocked(data.houses)],
  ["account.companions", "Companions", (data) => unlocked(data.companions)],
  ["character.pvp", "Alliance War", (data) => `rank ${text(data.rank)}`],
  [
    "character.companion",
    "Companion",
    (data, name) => {
      const items = count(records(data.gear).length, "item");
      const found = name("companions", data.companionId);
      const who = found === undefined ? `id ${text(data.companionId)}` : text(found);
      return `${who}, level ${text(data.level)}, ${items}`;
    },
  ],
];

const unlocked = (value: unknown) => tally(value, (each) => each.unlocked === true, "unlocked");

const records = (value: unknown) => list(value as Records) as Each[];

function known(entries: Each[]): string {
  return `${entries.filter((each) => each.known === true).length} of ${entries.length} known`;
}

/** "N of M <what>": how many records of `records` pass `test`. */
function tally(records: unknown, test: (each: Each) => boolean, what: string): string {
  const all = list(records as Records) as Each[];
  return `${all.filter(test).length} of ${all.length} ${what}`;
}

function worded(topics: Topics, name: Name): string[] {
  return WORDED.flatMap(([id, label, describe]) => {
    const data = (topics as Listed)[id]?.data;
    return data ? [`- ${label}: ${describe(data, name)}`] : [];
  });
}

/** One line for each topic that is not written out, in this order. */
function countLines(topics: Topics, name: Name): string[] {
  const lines: string[] = [];
  const add = (label: string, value: string) => lines.push(`- ${label}: ${value}`);

  const skills = topics["character.skills.lines"]?.data;
  if (skills) {
    const found = list(skills.lines);
    const abilities = found.flatMap((line) => list(line.abilities));
    const purchased = abilities.filter((ability) => ability.purchased).length;
    add(
      "Skill lines",
      `${count(found.length, "line")}, ${abilities.length} abilities, ${purchased} purchased`,
    );
  }
  const assigned = topics["character.champion_points.assigned"]?.data;
  if (assigned) {
    const disciplines = list(assigned.disciplines);
    const stars = disciplines.flatMap((each) => list(each.stars)).filter((s) => s.points > 0);
    const spent = sum(disciplines.map((each) => each.spentPoints));
    add(
      "Champion points",
      `${text(assigned.pointsEarned)} earned, ${text(spent)} spent on ` +
        `${count(stars.length, "star")} in ${count(disciplines.length, "discipline")}`,
    );
  }
  const slotted = topics["character.champion_points.slotted"]?.data;
  if (slotted) add("Champion bar", filledSlots(slotted));
  const effects = topics["character.effects"]?.data;
  if (effects) add("Active effects", count(list(effects.effects).length, "effect"));
  for (const [id, label] of [
    ["character.equipment.quickslots", "Quickslots"],
    ["character.wheels.ally", "Ally wheel"],
    ["character.wheels.memento", "Memento wheel"],
    ["character.wheels.emote", "Emote wheel"],
    ["character.wheels.tool", "Tool wheel"],
  ] as const) {
    const data = topics[id]?.data;
    if (data) add(label, filledSlots(data));
  }
  return [...lines, ...listed(topics), ...worded(topics, name)];
}

function counts(topics: Topics, name: Name): string[] {
  const lines = countLines(topics, name);
  return lines.length ? ["### Other topics", "", ...lines] : [];
}

/** The Markdown view of `data`, ending with a newline. Characters are ordered by name. */
export function toMarkdown(data: Export): string {
  const lines = [
    "# ESO export",
    "",
    fields(data.meta, [
      ["addonVersion", "add-on"],
      ["apiVersion", "API"],
      ["gameVersion", "game"],
      ["server", "server"],
    ]),
  ];
  const name = namer(data);
  const account = countLines(data.account?.topics ?? {}, name);
  if (account.length) lines.push("", "## Account", "", ...account);
  const characters = Object.entries(data.characters ?? {}).sort(
    ([idA, a], [idB, b]) => compareText(a.name, b.name) || compareText(idA, idB),
  );
  for (const [, character] of characters) {
    lines.push("", `## ${text(character.name)}`);
    for (const section of [identity, stats, gear, bars, counts]) {
      const body = section(character.topics, name);
      if (body.length) lines.push("", ...body);
    }
  }
  if (!characters.length) lines.push("", "No characters in this export.");
  return `${lines.join("\n")}\n`;
}
