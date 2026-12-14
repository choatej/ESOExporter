/**
 * A lean Markdown view of a normalized export: one build summary per character,
 * after a few lines about the account. It follows
 * exporters/python's `markdown.py`, and both must write the same text for the same export.
 *
 * Identity, attributes and stats, worn gear and skill bars are written out; every other topic gets
 * one line of counts. Names of races, sets, abilities and so on are not resolved yet, so the game's
 * ids and item links appear as they are. Strings come from a file that may be another person's, so
 * each is escaped or put in a code span.
 */

import type { Export, Stat, Topics } from "./generated/models.ts";
import { compareText, list } from "./lists.ts";

const SPECIAL = /[\\`*_[\]<>#|~&]/g;
// What Python's str.split() and str.splitlines() break on; JavaScript's \s differs.
const SPACES = /[\t-\r\x1c- \x85\xa0\u1680\u2000-\u200a\u2028\u2029\u202f\u205f\u3000]+/;
const LINE_BREAK = /\r\n|[\n-\r\x1c-\x1e\x85\u2028\u2029]/;

const IDENTITY = [
  ["level", "Level"],
  ["championPoints", "Champion points"],
  ["raceId", "Race id"],
  ["classId", "Class id"],
  ["alliance", "Alliance id"],
  ["gender", "Gender id"],
  ["lfgRole", "Group role id"],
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

/** The labelled fields the record has, comma separated. */
function fields(
  record: Record<string, unknown>,
  labels: readonly (readonly [string, string])[],
): string {
  return labels
    .filter(([key]) => Object.hasOwn(record, key))
    .map(([key, label]) => `${label} ${text(record[key])}`)
    .join(", ");
}

function table(headings: string[], rows: unknown[][]): string[] {
  return [
    `| ${headings.join(" | ")} |`,
    `|${" --- |".repeat(headings.length)}`,
    ...rows.map((row) => `| ${row.map(text).join(" | ")} |`),
  ];
}

function statTable(stats: Stat[]): string[] {
  const rows = stats.map((stat) => [stat.stat, stat.value, stat.base]);
  return rows.length ? table(["Stat id", "Value", "Base"], rows) : ["None."];
}

function identity(topics: Topics): string[] {
  const data = topics["character.identity"]?.data;
  if (!data) return [];
  return [
    "### Identity",
    "",
    ...IDENTITY.filter(([key]) => Object.hasOwn(data, key)).map(
      ([key, label]) => `- ${label}: ${text(data[key])}`,
    ),
  ];
}

function stats(topics: Topics): string[] {
  const lines: string[] = [];
  const resources = topics["character.stats.resources"]?.data;
  if (resources) {
    lines.push("### Attributes", "", `Unspent points: ${text(resources.unspentPoints)}`);
    for (const resource of list(resources.resources)) {
      const heading = `#### Attribute id ${text(resource.attribute)}: ${text(resource.points)} points`;
      lines.push("", heading, "", ...statTable(list(resource.stats)));
    }
    const other = list(resources.otherStats);
    if (other.length) lines.push("", "#### Other resource stats", "", ...statTable(other));
  }
  for (const [id, heading] of STAT_TOPICS) {
    const data = topics[id]?.data;
    if (data) lines.push("", `### ${heading}`, "", ...statTable(list(data.stats)));
  }
  const advanced = topics["character.stats.advanced"]?.data;
  if (advanced) {
    const rows = list(advanced.stats).map((stat) => [
      stat.type,
      stat.format,
      stat.flat ?? "",
      stat.percent ?? "",
    ]);
    const body = rows.length
      ? table(["Type id", "Format id", "Flat", "Percent"], rows)
      : ["None."];
    lines.push("", "### Advanced stats", "", ...body);
  }
  return lines[0] === "" ? lines.slice(1) : lines;
}

function gear(topics: Topics): string[] {
  const data = topics["character.equipment.worn"]?.data;
  if (!data) return [];
  const labels = [
    ["setId", "set"],
    ["trait", "trait"],
    ["finalEnchantId", "enchant"],
    ["count", "count"],
    ["condition", "condition"],
    ["charges", "charges"],
  ] as const;
  const items = list(data.items).map(
    (item) => `- Slot ${text(item.slot)}: ${code(item.link)} (${fields(item, labels)})`,
  );
  return ["### Gear", "", ...(items.length ? items : ["None."])];
}

function bars(topics: Topics): string[] {
  const data = topics["character.skills.bars"]?.data;
  if (!data) return [];
  const lines = ["### Skill bars"];
  const found = list(data.bars);
  for (const bar of found) {
    lines.push("", `#### Bar category ${text(bar.category)}`, "");
    for (const slot of list(bar.slots)) {
      let details =
        fields(slot, [
          ["abilityId", "ability"],
          ["craftedAbilityId", "crafted ability"],
        ]) ||
        fields(slot, [
          ["id", "id"],
          ["type", "type"],
        ]);
      if (slot.scriptIds) details += `, scripts ${slot.scriptIds.map(text).join(" ")}`;
      lines.push(`- Slot ${text(slot.index)}: ${details}`);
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
const WORDED: readonly (readonly [string, string, (data: Each) => string])[] = [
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
  ["character.quests.journal", "Quest journal", (data) => count(records(data.quests).length, "quest")],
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
    (data) => {
      const items = count(records(data.gear).length, "item");
      return `id ${text(data.companionId)}, level ${text(data.level)}, ${items}`;
    },
  ],
];

const unlocked = (value: unknown) =>
  tally(value, (each) => each.unlocked === true, "unlocked");

const records = (value: unknown) => list(value as Records) as Each[];

function known(entries: Each[]): string {
  return `${entries.filter((each) => each.known === true).length} of ${entries.length} known`;
}

/** "N of M <what>": how many records of `records` pass `test`. */
function tally(records: unknown, test: (each: Each) => boolean, what: string): string {
  const all = list(records as Records) as Each[];
  return `${all.filter(test).length} of ${all.length} ${what}`;
}

function worded(topics: Topics): string[] {
  return WORDED.flatMap(([id, label, describe]) => {
    const data = (topics as Listed)[id]?.data;
    return data ? [`- ${label}: ${describe(data)}`] : [];
  });
}

/** One line for each topic that is not written out, in this order. */
function countLines(topics: Topics): string[] {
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
  return [...lines, ...listed(topics), ...worded(topics)];
}

function counts(topics: Topics): string[] {
  const lines = countLines(topics);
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
  const account = countLines((data.account?.topics ?? {}) as Topics);
  if (account.length) lines.push("", "## Account", "", ...account);
  const characters = Object.entries(data.characters ?? {}).sort(
    ([idA, a], [idB, b]) => compareText(a.name, b.name) || compareText(idA, idB),
  );
  for (const [, character] of characters) {
    lines.push("", `## ${text(character.name)}`);
    for (const section of [identity, stats, gear, bars, counts]) {
      const body = section(character.topics);
      if (body.length) lines.push("", ...body);
    }
  }
  if (!characters.length) lines.push("", "No characters in this export.");
  return `${lines.join("\n")}\n`;
}
