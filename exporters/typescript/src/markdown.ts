/**
 * A Markdown view of a normalized export, to read on GitHub or paste into a note or chat. It follows
 * exporters/python's `markdown.py`, and both must write the same text for the same export.
 *
 * A file of one character is titled with the character; with more, each character gets a section.
 * A character is shown as an at-a-glance table, gear, skill bars, stats and progress, then the
 * account, then an appendix of raw data (item links and stats as exported). Every topic that is not
 * written out gets one row of counts. An id is shown by the name in the export's `names` tables, and
 * as the id when there is none. Strings come from a file that may be another person's, so each is
 * escaped or put in a code block.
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
const NONE = "—";
const DOT = " · ";
const BACK = "[↑ Contents](#contents)";

type Each = Record<string, unknown>;
type Records = unknown[] | Record<string, unknown>;
type Data = Partial<Record<string, Each>>;

/** `value` as inline Markdown text that cannot add formatting of its own. */
function text(value: unknown): string {
  return String(value).split(SPACES).filter(Boolean).join(" ").replace(SPECIAL, "\\$&");
}

/** `value` with thousands separated, when it is a whole number. */
function num(value: unknown): string {
  if (typeof value === "number" && Number.isInteger(value) && Math.abs(value) < 1e15) {
    return String(value).replace(/\B(?=(\d{3})+$)/g, ",");
  }
  return text(value);
}

/** `value` to one decimal place, halves upward. */
const tenth = (value: number) => (Math.floor(value * 10 + 0.5) / 10).toFixed(1);

/** The name of an id, or the noun and the id. */
function named(name: Name, kind: string, key: unknown, noun: string): string {
  const found = name(kind, key);
  return found === undefined ? `${noun} ${text(key)}` : text(found);
}

/** A table of cells that are Markdown already; the columns in `right` align right. */
function table(headings: string[], rows: string[][], right: readonly number[] = []): string[] {
  return [
    `| ${headings.join(" | ")} |`,
    `|${headings.map((_, at) => (right.includes(at) ? " ---: |" : " --- |")).join("")}`,
    ...rows.map((row) => `| ${row.join(" | ")} |`),
  ];
}

/** The blocks that hold something, a blank line between each. */
function join(blocks: string[][]): string[] {
  const lines: string[] = [];
  for (const block of blocks) {
    if (block.length) lines.push(...(lines.length ? ["", ...block] : block));
  }
  return lines;
}

const records = (value: unknown) => list(value as Records) as Each[];
const sum = (values: number[]) => values.reduce((total, value) => total + value, 0);

// --- Identity and at a glance ----------------------------------------------------------------

function header(topics: Data, name: Name): string {
  const data = topics["character.identity"];
  if (!data) return "";
  const has = (key: string) => Object.hasOwn(data, key);
  const who: string[] = [];
  if (has("level")) who.push(`Level ${num(data.level)}`);
  if (has("raceId")) who.push(named(name, "races", data.raceId, "race"));
  if (has("classId")) who.push(named(name, "classes", data.classId, "class"));
  const parts = who.length ? [`**${who.join(" ")}**`] : [];
  if (has("championPoints")) parts.push(`CP ${num(data.championPoints)}`);
  for (const [key, kind, noun] of [
    ["alliance", "alliances", "alliance"],
    ["gender", "genders", "gender"],
    ["lfgRole", "roles", "role"],
  ] as const) {
    if (has(key)) parts.push(named(name, kind, data[key], noun));
  }
  return parts.join(DOT);
}

/** The values of a stat topic by stat id. */
function values(topics: Data, id: string): Map<unknown, unknown> {
  const data = topics[id];
  return new Map(records(data?.stats ?? []).map((stat) => [stat.stat, stat.value]));
}

/** Two stats as one cell, written once when they are equal unless `always`. */
function pair(found: Map<unknown, unknown>, first: number, second: number, always = false): string {
  const shown = [first, second].filter((id) => found.has(id)).map((id) => num(found.get(id)));
  if (!shown.length) return NONE;
  if (!always && new Set(shown).size === 1) return shown[0]!;
  return shown.join(" / ");
}

// The DerivedStats ids of each attribute's maximum, recovery and idle recovery.
const RESOURCE_STATS: Partial<Record<number, number[]>> = {
  1: [7, 8, 9],
  2: [4, 5, 6],
  3: [29, 30, 31],
};

function glance(topics: Data): string[] {
  const identity = new Map(Object.entries(topics["character.identity"] ?? {}));
  const resources = new Map(
    records(topics["character.stats.resources"]?.resources ?? [])
      .flatMap((resource) => records(resource.stats))
      .map((stat) => [stat.stat, stat.value]),
  );
  const offense = values(topics, "character.stats.offense");
  const defense = values(topics, "character.stats.defense");
  const one = <K>(found: Map<K, unknown>, key: K) => (found.has(key) ? num(found.get(key)) : NONE);
  const cells = [
    one(identity, "level"),
    one(identity, "championPoints"),
    one(resources, 7),
    one(resources, 4),
    one(resources, 29),
    pair(offense, 35, 25),
    pair(offense, 16, 23),
    pair(offense, 33, 34),
    pair(defense, 22, 13, true),
  ];
  if (cells.every((cell) => cell === NONE)) return [];
  const headings = [
    "Level",
    "CP",
    "Health",
    "Magicka",
    "Stamina",
    "Weapon / Spell Damage",
    "Critical rating",
    "Penetration",
    "Physical / Spell Resist",
  ];
  return table(
    headings,
    [cells],
    headings.map((_, at) => at),
  );
}

// --- Gear -------------------------------------------------------------------------------------

const ITEM_ID = /\|H\d:item:(\d+)/;
// EquipSlot values, in the order each table lists them.
const ARMOR = [0, 3, 2, 16, 6, 8, 9];
const JEWELRY = [1, 11, 12];
const FRONT = [4, 5, 13];
const BACK_BAR = [20, 21, 14];
const GROUPS = [
  ["Armor", ARMOR],
  ["Jewelry", JEWELRY],
  ["Weapons: front bar", FRONT],
  ["Weapons: back bar", BACK_BAR],
] as const;
// WeaponType values that take both hands and count as two pieces of a set.
const TWO_HANDED = [4, 5, 6, 8, 9, 12, 13, 15];

type Column = readonly [string, (item: Each) => string];

const slotOf = (item: Each) => item.slot as number;

function level(item: Each): string {
  if (item.requiredChampionPoints) return `CP ${num(item.requiredChampionPoints)}`;
  return Object.hasOwn(item, "requiredLevel") ? num(item.requiredLevel) : NONE;
}

/** The name of an id the item may lack; 0 is the game's "none". */
function optional(item: Each, key: string, name: Name, kind: string, noun: string): string {
  return item[key] ? named(name, kind, item[key], noun) : NONE;
}

function itemTitle(item: Each, name: Name): string {
  const id = ITEM_ID.exec(item.link as string)?.[1];
  return id === undefined ? NONE : named(name, "items", id, "item");
}

const without = (value: string, suffix: string) =>
  value.endsWith(suffix) ? value.slice(0, -suffix.length) : value;

/** The gear tables' columns after the slot. A column shows only when some item fills it. */
function gearColumns(items: Each[], name: Name): Column[] {
  const has = (...keys: string[]) =>
    items.some((item) => keys.some((key) => Object.hasOwn(item, key)));
  const own = (key: string, show: (value: unknown) => string) => (item: Each) =>
    Object.hasOwn(item, key) ? show(item[key]) : NONE;
  const columns: [boolean, ...Column][] = [
    [true, "Item", (item) => itemTitle(item, name)],
    [has("setId"), "Set", (item) => optional(item, "setId", name, "sets", "set")],
    [has("trait"), "Trait", (item) => optional(item, "trait", name, "traits", "trait")],
    [has("requiredLevel", "requiredChampionPoints"), "Level", level],
    [
      has("displayQuality"),
      "Quality",
      own("displayQuality", (quality) => named(name, "qualities", quality, "quality")),
    ],
    [
      has("finalEnchantId"),
      "Enchant",
      (item) =>
        without(optional(item, "finalEnchantId", name, "enchants", "enchant"), " Enchantment"),
    ],
    [items.some((item) => Number(item.count ?? 1) > 1), "Count", own("count", num)],
    [has("condition"), "Condition", own("condition", (value) => `${num(value)}%`)],
    [has("charges"), "Charges", own("charges", num)],
  ];
  return columns.filter(([shown]) => shown).map(([, heading, cell]) => [heading, cell]);
}

/** The worn items by table: armor, jewelry, each bar's weapons, then any other slot. */
function gearGroups(items: Each[]): (readonly [string, Each[]])[] {
  const placed = GROUPS.flatMap(([, slots]) => slots);
  return [
    ...GROUPS.map(
      ([title, slots]) =>
        [title, slots.flatMap((slot) => items.filter((item) => item.slot === slot))] as const,
    ),
    ["Other", items.filter((item) => !placed.includes(slotOf(item)))] as const,
  ];
}

// The table's title already says which bar.
const slotName = (item: Each, name: Name) =>
  without(named(name, "equip_slots", item.slot, "slot"), " Backup");

function setLine(label: string, items: Each[], name: Name): string {
  const pieces = new Map<unknown, number>();
  for (const item of items) {
    if (!item.setId) continue;
    const worth = TWO_HANDED.includes(item.weaponType as number) ? 2 : 1;
    pieces.set(item.setId, (pieces.get(item.setId) ?? 0) + worth);
  }
  const shown = [...pieces].map(
    ([key, count]) =>
      `${named(name, "sets", key, "set")} (${count} piece${count === 1 ? "" : "s"})`,
  );
  return shown.length ? `**${label} sets:** ${shown.join(DOT)}` : "";
}

function gear(topics: Data, name: Name, sub: string): string[] {
  const data = topics["character.equipment.worn"];
  if (!data) return [];
  const items = records(data.items);
  if (!items.length) return ["None."];
  const columns = gearColumns(items, name);
  const bar = (label: string, other: number[]) =>
    setLine(
      label,
      items.filter((item) => !other.includes(slotOf(item))),
      name,
    );
  const lines = [bar("Front bar", BACK_BAR)];
  if (items.some((item) => BACK_BAR.includes(slotOf(item)))) lines.push(bar("Back bar", FRONT));
  const shown = lines.filter(Boolean);
  const blocks = [shown.length ? [shown.join("  \n")] : []];
  for (const [title, group] of gearGroups(items)) {
    if (!group.length) continue;
    const rows = group.map((item) => [
      slotName(item, name),
      ...columns.map(([, cell]) => cell(item)),
    ]);
    const headings = ["Slot", ...columns.map(([heading]) => heading)];
    blocks.push([`${sub} ${title}`, "", ...table(headings, rows)]);
  }
  return join(blocks);
}

export interface GearTable {
  headings: string[];
  /** Plain text, not escaped. The last cell of each row is the item link. */
  rows: string[][];
}

// The cells above are Markdown; a page wants the text.
const plain = (cell: string) => cell.replace(/\\(.)/g, "$1");

/**
 * The worn gear of `topics` as one table with each item's link, for a page to draw; undefined when
 * the topic was not exported.
 */
export function gearTable(topics: Topics, name: Name): GearTable | undefined {
  const data = (topics as Partial<Record<string, { data: Each }>>)["character.equipment.worn"]
    ?.data;
  if (!data) return undefined;
  const items = records(data.items);
  const columns = gearColumns(items, name);
  const rows = gearGroups(items)
    .flatMap(([, group]) => group)
    .map((item) => [
      plain(named(name, "equip_slots", item.slot, "slot")),
      ...columns.map(([, cell]) => plain(cell(item))),
      item.link as string,
    ]);
  return { headings: ["Slot", ...columns.map(([heading]) => heading), "Link"], rows };
}

// --- Skill bars -------------------------------------------------------------------------------

// The game counts an action bar's slots from 3; players call them 1 to 5, and 8 the ultimate.
const FIRST_SLOT = 3;
const ULTIMATE_SLOT = 8;
// HotBarCategory: primary and backup. Any other bar is shown by its number.
const BAR_NAMES: Partial<Record<number, string>> = { 0: "Front bar", 1: "Back bar" };

function slotLabel(index: number): string {
  if (index === ULTIMATE_SLOT) return "Ultimate";
  const ability = index >= FIRST_SLOT && index < ULTIMATE_SLOT;
  return text(ability ? index - FIRST_SLOT + 1 : index);
}

function skill(slot: Each, name: Name): string {
  const has = (key: string) => Object.hasOwn(slot, key);
  const crafted = () => named(name, "crafted_abilities", slot.craftedAbilityId, "crafted ability");
  let shown: string;
  if (has("abilityId")) shown = named(name, "abilities", slot.abilityId, "ability");
  else if (has("craftedAbilityId")) shown = crafted();
  else {
    shown = ["id", "type"]
      .filter(has)
      .map((key) => `${key} ${text(slot[key])}`)
      .join(", ");
  }
  const scripts = records(slot.scriptIds ?? []).map((id) => named(name, "scripts", id, "script"));
  if (!scripts.length) return shown;
  const prefix = has("craftedAbilityId") ? `${crafted()}: ` : "";
  return `${shown}<br><sub>${prefix}${scripts.join(", ")}</sub>`;
}

function bars(topics: Data, name: Name): string[] {
  const data = topics["character.skills.bars"];
  if (!data) return [];
  const found = records(data.bars);
  if (!found.length) return ["None."];
  const headings = found.map(
    (bar) => BAR_NAMES[bar.category as number] ?? `Bar category ${text(bar.category)}`,
  );
  const slots = found.map(
    (bar) => new Map(records(bar.slots).map((slot) => [slot.index as number, skill(slot, name)])),
  );
  const indexes = [...new Set(slots.flatMap((bar) => [...bar.keys()]))].sort((a, b) => a - b);
  const rows = indexes.map((index) => [
    slotLabel(index),
    ...slots.map((bar) => bar.get(index) ?? NONE),
  ]);
  return table(["Slot", ...headings], rows);
}

// --- Stats ------------------------------------------------------------------------------------

const MOUNT = [48, 49, 50];

function statTable(stats: Each[], name: Name): string[] {
  if (!stats.length) return ["None."];
  const rows = stats.map((stat) => [
    named(name, "stats", stat.stat, "id"),
    num(stat.value),
    num(stat.base),
  ]);
  return table(["Stat", "Value", "Base"], rows, [1, 2]);
}

function attributes(topics: Data, name: Name): string[] {
  const data = topics["character.stats.resources"];
  if (!data) return [];
  const rows: string[][] = [];
  const rest: Each[] = [];
  for (const resource of records(data.resources)) {
    const stats = records(resource.stats);
    const found = new Map(stats.map((stat) => [stat.stat, stat.value]));
    const ids = RESOURCE_STATS[resource.attribute as number] ?? [];
    const cells = ids.map((id) => (found.has(id) ? num(found.get(id)) : NONE));
    rows.push([
      named(name, "attributes", resource.attribute, "attribute"),
      num(resource.points),
      ...(cells.length ? cells : [NONE, NONE, NONE]),
    ]);
    rest.push(...stats.filter((stat) => !ids.includes(stat.stat as number)));
  }
  const headings = ["Resource", "Points", "Maximum", "Recovery", "Idle recovery"];
  let other = records(data.otherStats);
  const mount = new Map(other.map((stat) => [stat.stat, stat.value]));
  const line: string[] = [];
  if (MOUNT.every((id) => mount.has(id))) {
    const [most, combat, moving] = MOUNT.map((id) => num(mount.get(id)));
    line.push(`**Mount:** ${most} stamina${DOT}regen ${combat} in combat, ${moving} moving`);
    other = other.filter((stat) => !MOUNT.includes(stat.stat as number));
  }
  rest.push(...other);
  return join([
    [`Unspent points: ${num(data.unspentPoints)}`],
    rows.length ? table(headings, rows, [1, 2, 3, 4]) : [],
    line,
    rest.length ? statTable(rest, name) : [],
  ]);
}

function advancedStats(topics: Data): Map<number, Each> {
  const data = topics["character.stats.advanced"];
  return new Map(records(data?.stats ?? []).map((stat) => [stat.type as number, stat]));
}

function percent(stat: Each | undefined): string {
  return stat && Object.hasOwn(stat, "percent") ? `${num(stat.percent)}%` : "";
}

function offense(topics: Data, name: Name): string[] {
  const data = topics["character.stats.offense"];
  const advanced = advancedStats(topics);
  const critical = (
    [
      [23, "Critical Damage"],
      [22, "Critical Healing"],
    ] as const
  )
    .filter(([key]) => percent(advanced.get(key)))
    .map(([key, label]) => `**${label}:** ${percent(advanced.get(key))}`);
  return join([
    data ? statTable(records(data.stats), name) : [],
    critical.length ? [critical.join(DOT)] : [],
  ]);
}

// DerivedStats id, label, and the AdvancedStatDisplayType that holds its mitigation.
const RESISTANCES: readonly (readonly [number, string, number?])[] = [
  [22, "Physical"],
  [15, "Bleed", 27],
  [46, "Disease", 33],
  [47, "Poison", 37],
  [13, "Spell"],
  [44, "Magic", 41],
  [39, "Flame", 31],
  [42, "Frost", 36],
  [40, "Shock", 32],
  [41, "Oblivion"],
  [43, "Earth"],
  [37, "Generic"],
  [45, "Drowning"],
];
// The game has a second physical and spell resistance.
const PHYSICAL_AGAIN = 38;
const SPELL_AGAIN = 26;
const BLOCK_MITIGATION = 7;

function defense(topics: Data, name: Name, sub: string): string[] {
  const data = topics["character.stats.defense"];
  const stats = records(data?.stats ?? []);
  const found = new Map(stats.map((stat) => [stat.stat as number, stat.value]));
  const advanced = advancedStats(topics);
  const mitigation = (key: number | undefined) => {
    const stat = key === undefined ? undefined : advanced.get(key);
    return percent(stat) ? `${tenth(stat!.percent as number)}%` : NONE;
  };
  const resistances = RESISTANCES.filter(([id]) => found.has(id)).map(([id, label, key]) => [
    label,
    num(found.get(id)),
    mitigation(key),
  ]);
  const listed = new Set(RESISTANCES.map(([id]) => id));
  if (found.has(PHYSICAL_AGAIN) && found.get(PHYSICAL_AGAIN) === found.get(22)) {
    listed.add(PHYSICAL_AGAIN);
  }
  const other = stats
    .filter((stat) => !listed.has(stat.stat as number))
    .map((stat) => {
      const label = named(name, "stats", stat.stat, "id");
      const again = stat.stat === SPELL_AGAIN ? " (second entry)" : "";
      return [`${label}${again}`, num(stat.value)];
    });
  const block = percent(advanced.get(BLOCK_MITIGATION));
  if (block) {
    const at = other.findIndex(([label]) => label === "Critical Resistance") + 1;
    other.splice(at, 0, ["Block mitigation", block]);
  }
  const blocks: string[][] = [];
  if (resistances.length) {
    const made = table(["Type", "Rating", "Mitigation"], resistances, [1, 2]);
    blocks.push([`${sub} Resistances`, "", ...made]);
  }
  if (other.length) {
    blocks.push([`${sub} Other defensive stats`, "", ...table(["Stat", "Value"], other, [1])]);
  }
  if (data && !stats.length) blocks.push(["None."]);
  return join(blocks);
}

// AdvancedStatDisplayType ids, in the order listed, and the label when the export has no name.
const COSTS = [
  [2, "Bash"],
  [1, "Block"],
  [8, "Break Free"],
  [4, "Dodge Roll"],
  [5, "Sneak"],
  [24, "Sprint"],
] as const;
const MOVEMENT = [
  [45, "Block Move Speed"],
  [6, "Sneak Speed"],
  [9, "Sprint Speed"],
  [3, "Bash Damage"],
] as const;
const REWARDS = [
  [56, "Experience"],
  [57, "Gold"],
  [58, "Crafting Inspiration"],
  [59, "Alliance Points"],
  [60, "Tel Var"],
] as const;

function utility(topics: Data, name: Name, sub: string): string[] {
  const advanced = advancedStats(topics);
  const label = (key: number, fallback: string) => {
    const found = name("advanced_stats", key);
    return found === undefined ? fallback : text(found);
  };
  const flat = (key: number) => {
    const stat = advanced.get(key);
    return stat && Object.hasOwn(stat, "flat") ? num(stat.flat) : percent(stat);
  };
  const costs = COSTS.filter(([key]) => flat(key)).map(([key, fallback]) => [
    without(label(key, fallback), " Cost"),
    flat(key),
  ]);
  const movement = MOVEMENT.filter(([key]) => advanced.has(key)).map(([key, fallback]) => [
    label(key, fallback),
    percent(advanced.get(key)) || flat(key),
  ]);
  const rewards = REWARDS.filter(([key]) => percent(advanced.get(key))).map(([key, fallback]) => [
    label(key, fallback),
    `+${percent(advanced.get(key))}`,
  ]);
  return join(
    (
      [
        ["Action costs", ["Action", "Cost"], costs],
        ["Movement and combat", ["Stat", "Value"], movement],
        ["Reward bonuses", ["Reward", "Bonus"], rewards],
      ] as const
    ).map(([title, headings, rows]) =>
      rows.length ? [`${sub} ${title}`, "", ...table([...headings], rows, [1])] : [],
    ),
  );
}

// --- Progress and account ---------------------------------------------------------------------

function count(amount: number, noun: string): string {
  return `${num(amount)} ${noun}${amount === 1 ? "" : "s"}`;
}

const filledSlots = (data: Each) => count(records(data.slots).length, "filled slot");
const listed = (key: string, noun: string) => (data: Each) =>
  count(records(data[key]).length, noun);

function bags(data: Each): string {
  const found = records(data.bags);
  const items = sum(found.map((bag) => records(bag.items).length));
  return `${count(items, "item")} in ${count(found.length, "bag")}`;
}

function skillLines(data: Each): string {
  const found = records(data.lines);
  const abilities = found.flatMap((line) => records(line.abilities));
  const purchased = abilities.filter((ability) => ability.purchased).length;
  return `${count(found.length, "line")}, ${num(abilities.length)} abilities, ${num(purchased)} purchased`;
}

function championPoints(data: Each): string {
  const disciplines = records(data.disciplines);
  const stars = disciplines
    .flatMap((each) => records(each.stars))
    .filter((star) => Number(star.points) > 0);
  const spent = sum(disciplines.map((each) => each.spentPoints as number));
  return (
    `${num(data.pointsEarned)} earned, ${num(spent)} spent on ` +
    `${count(stars.length, "star")} in ${count(disciplines.length, "discipline")}`
  );
}

function companion(data: Each, name: Name): string {
  const items = count(records(data.gear).length, "item");
  const found = name("companions", data.companionId);
  const who = found === undefined ? `id ${text(data.companionId)}` : text(found);
  return `${who}, level ${text(data.level)}, ${items}`;
}

// What counts as done in each collection: id, label, the records, the test, a note on the label.
type Tallied = readonly [
  string,
  string,
  (data: Each) => Each[],
  (each: Each) => boolean,
  ((data: Each) => string)?,
];

const traits = (data: Each) =>
  records(data.crafts)
    .flatMap((craft) => records(craft.lines))
    .flatMap((line) => records(line.traits));
const flag = (key: string) => (each: Each) => Boolean(each[key]);
const of = (key: string) => (data: Each) => records(data[key]);

const TALLIED: readonly Tallied[] = [
  [
    "character.antiquities",
    "Antiquities",
    of("antiquities"),
    (each) => Number(each.recovered) > 0,
    (data) => ` (${count(records(data.antiquities).filter(flag("hasLead")).length, "lead")})`,
  ],
  ["character.crafting.recipes", "Recipes", of("recipes"), flag("known")],
  [
    "character.crafting.research",
    "Trait research",
    traits,
    flag("known"),
    (data) => {
      const active = traits(data).filter((trait) => Object.hasOwn(trait, "remaining")).length;
      return ` (${num(active)} in progress)`;
    },
  ],
  [
    "character.crafting.motifs",
    "Lore library",
    (data) => records(data.collections).flatMap((each) => records(each.books)),
    flag("known"),
  ],
  ["account.achievements", "Achievements", of("achievements"), flag("completed")],
  ["account.collectibles", "Collectibles", of("collectibles"), flag("unlocked")],
  ["account.housing", "Houses", of("houses"), flag("unlocked")],
  ["account.companions", "Companions", of("companions"), flag("unlocked")],
];

// The topics that get one row of detail, in this order: id, label, what to say about the data.
const COUNTED: readonly (readonly [string, string, (data: Each, name: Name) => string])[] = [
  ["character.skills.lines", "Skill lines", skillLines],
  ["character.champion_points.assigned", "Champion points", championPoints],
  ["character.champion_points.slotted", "Champion bar", filledSlots],
  ["character.effects", "Active effects", listed("effects", "effect")],
  ["character.equipment.quickslots", "Quickslots", filledSlots],
  ["character.wheels.ally", "Ally wheel", filledSlots],
  ["character.wheels.memento", "Memento wheel", filledSlots],
  ["character.wheels.emote", "Emote wheel", filledSlots],
  ["character.wheels.tool", "Tool wheel", filledSlots],
  ["character.currency", "Carried currencies", listed("currencies", "amount")],
  ["character.inventory.backpack", "Backpack", listed("items", "item")],
  ["account.currency", "Currencies", listed("currencies", "amount")],
  ["account.inventory.bank", "Bank", bags],
  ["account.inventory.house_storage", "House storage", bags],
  ["account.inventory.furnishing_vault", "Furnishing vault", bags],
  ["account.inventory.craft_bag", "Craft bag", listed("items", "material")],
  ["character.titles", "Titles", listed("titles", "title")],
  [
    "character.progression",
    "Progression",
    (data) =>
      data.xpMax
        ? `${num(data.xp)} of ${num(data.xpMax)} experience`
        : `${num(data.xp)} experience`,
  ],
  ["character.quests.journal", "Quest journal", listed("quests", "quest")],
  ["character.quests.completed", "Completed quests", listed("quests", "quest")],
  ["account.guilds", "Guilds", listed("guilds", "guild")],
  ["character.pvp", "Alliance War", (data) => `rank ${text(data.rank)}`],
  ["character.companion", "Companion", companion],
];

/** The collections as done-of-total rows, then one row for each other counted topic. */
function progress(topics: Data, name: Name, heading: string): string[] {
  const tallies = TALLIED.flatMap(([id, label, found, done, note]) => {
    const data = topics[id];
    if (!data) return [];
    const all = found(data);
    const finished = all.filter(done).length;
    const share = all.length ? `${Math.floor((100 * finished) / all.length + 0.5)}%` : NONE;
    return [[`${label}${note?.(data) ?? ""}`, num(finished), num(all.length), share]];
  });
  const details = COUNTED.flatMap(([id, label, describe]) => {
    const data = topics[id];
    return data ? [[label, describe(data, name)]] : [];
  });
  return join([
    tallies.length ? table(["Collection", "Done", "Total", "Complete"], tallies, [1, 2, 3]) : [],
    details.length ? table([heading, "Detail"], details) : [],
  ]);
}

// --- Appendix ---------------------------------------------------------------------------------

/** `value` on one line in a code block, fenced with more backticks than it contains. */
function fenced(value: string): string[] {
  const lines = value.split(LINE_BREAK);
  if (lines.at(-1) === "") lines.pop();
  const joined = lines.join(" ");
  const longest = Math.max(0, ...(joined.match(/`+/g) ?? []).map((run) => run.length));
  const fence = "`".repeat(Math.max(3, longest + 1));
  return [fence, joined, fence];
}

function details(summary: string, body: string[]): string[] {
  return ["<details>", `<summary>${summary}</summary>`, "", ...body, "", "</details>"];
}

function appendix(topics: Data, name: Name): string[] {
  const blocks: string[][] = [];
  const worn = records(topics["character.equipment.worn"]?.items ?? []);
  if (worn.length) {
    const links = join(
      worn.map((item) => [
        `**${named(name, "equip_slots", item.slot, "slot")}**: ${itemTitle(item, name)}`,
        "",
        ...fenced(item.link as string),
      ]),
    );
    blocks.push(details("Item links (for pasting in game)", links));
  }
  const advanced = topics["character.stats.advanced"];
  if (advanced) {
    const rows = records(advanced.stats).map((stat) => [
      named(name, "advanced_stats", stat.type, "id"),
      text(stat.format),
      text(stat.flat ?? ""),
      text(stat.percent ?? ""),
    ]);
    const made = rows.length ? table(["Type", "Format id", "Flat", "Percent"], rows) : ["None."];
    blocks.push(details("Advanced stats, as exported", made));
  }
  const defending = topics["character.stats.defense"];
  if (defending) {
    const rows = records(defending.stats).map((stat) => {
      const { value, base } = stat as unknown as Stat;
      return [named(name, "stats", stat.stat, "id"), text(value), text(base)];
    });
    const made = rows.length ? table(["Stat", "Value", "Base"], rows) : ["None."];
    blocks.push(details("Defense stats, as exported", made));
  }
  return join(blocks);
}

// --- The document -----------------------------------------------------------------------------

/** A character's sections that have something to show, `sub` marking their subheadings. */
function sections(topics: Data, name: Name, sub: string): [string, string[]][] {
  const all: [string, string[]][] = [
    ["At a glance", glance(topics)],
    ["Gear", gear(topics, name, sub)],
    ["Skill bars", bars(topics, name)],
    ["Attributes", attributes(topics, name)],
    ["Offense", offense(topics, name)],
    ["Defense", defense(topics, name, sub)],
    ["Utility and costs", utility(topics, name, sub)],
    ["Character progress", progress(topics, name, "Item")],
  ];
  return all.filter(([, body]) => body.length);
}

/** The anchor GitHub gives each heading. */
function anchors(headings: string[]): string[] {
  const seen = new Map([["contents", 1]]);
  return headings.map((heading) => {
    const slug = heading
      .toLowerCase()
      .replace(/[^\p{L}\p{M}\p{N} _-]+/gu, "")
      .replaceAll(" ", "-");
    const times = seen.get(slug) ?? 0;
    seen.set(slug, times + 1);
    return times ? `${slug}-${times}` : slug;
  });
}

/** `headings` are [text as written in Markdown, text as GitHub reads it]. */
function contents(headings: [string, string][]): string[] {
  const links = anchors(headings.map(([, read]) => read));
  return ["## Contents", "", ...headings.map(([shown], at) => `- [${shown}](#${links[at]})`)];
}

function dataOf(topics: object): Data {
  return Object.fromEntries(
    Object.entries(topics as Record<string, { data: Each }>).map(([id, entry]) => [id, entry.data]),
  );
}

/** The Markdown view of `data`, ending with a newline. Characters are ordered by name. */
export function toMarkdown(data: Export): string {
  const meta = data.meta as unknown as Each;
  const built = [
    ["addonVersion", "add-on"],
    ["apiVersion", "API"],
    ["gameVersion", "game"],
    ["server", "server"],
  ]
    .filter(([key]) => Object.hasOwn(meta, key!))
    .map(([key, label]) => `${label} ${text(meta[key!])}`)
    .join(", ");
  const name = namer(data);
  const account = progress(dataOf(data.account?.topics ?? {}), name, "Storage and membership");

  const characters = Object.entries(data.characters ?? {}).sort(
    ([idA, a], [idB, b]) => compareText(a.name, b.name) || compareText(idA, idB),
  );
  const single = characters.length === 1;
  let title = "ESO export";
  let top = "";
  const headings: [string, string][] = [];
  const body: string[][] = [];
  const section = (heading: string, lines: string[]) => body.push([`## ${heading}`, "", ...lines]);

  for (const [, character] of characters) {
    const topics = dataOf(character.topics);
    const shown = text(character.name);
    const found = sections(topics, name, single ? "###" : "####");
    if (single) {
      title = shown;
      top = header(topics, name);
      for (const [heading, lines] of found) {
        headings.push([heading, heading]);
        section(heading, [...lines, "", BACK]);
      }
    } else {
      const line = header(topics, name);
      const extra = appendix(topics, name);
      const blocks = [
        line ? [line] : [],
        ...found.map(([heading, lines]) => [`### ${heading}`, "", ...lines]),
        extra.length ? ["### Appendix: raw data", "", ...extra] : [],
      ];
      headings.push([shown, character.name.split(SPACES).filter(Boolean).join(" ")]);
      section(shown, [...join(blocks), "", BACK]);
    }
  }
  if (!characters.length) body.push(["No characters in this export."]);
  if (account.length) {
    headings.push(["Account", "Account"]);
    section("Account", [...account, "", BACK]);
  }
  if (single) {
    const extra = appendix(dataOf(characters[0]![1].topics), name);
    if (extra.length) {
      headings.push(["Appendix: raw data", "Appendix: raw data"]);
      section("Appendix: raw data", [...extra, "", BACK]);
    }
  }

  const lines = join([
    [`# ${title}`],
    top ? [top] : [],
    [`<sub>ESO export: ${built}</sub>`],
    headings.length ? contents(headings) : [],
    ...body,
  ]);
  return `${lines.join("\n")}\n`;
}
