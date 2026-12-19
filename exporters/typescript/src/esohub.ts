/**
 * The ESO-Hub Build Editor link: a normalized export's character as a URL of raw ids. It follows
 * exporters/python's `esohub.py`, and both must write the same link for the same topics.
 *
 * The format is described in docs/BUILD_SITE_FORMATS.md. ESO-Hub does not document it; it was
 * learned from the add-on that produces it (Combat Metrics), so values marked "guess" below are not
 * yet confirmed against the site. docs/PROJECT_PLAN.md lists what to confirm before a release.
 */

import type {
  CharacterChampionPointsAssigned,
  CharacterChampionPointsSlotted,
  CharacterEquipmentWorn,
  CharacterSkillsBars,
  CharacterSkillsLines,
  CharacterStatsResources,
  Effect,
  Item,
  Slot5,
  Topics,
} from "./generated/models.ts";
import { list } from "./lists.ts";

export const LANGUAGES = ["en", "de", "fr", "ru", "es"] as const;
export type Language = (typeof LANGUAGES)[number];

// The game's enum values.
const STAMINA_MAGICKA_HEALTH = [3, 2, 1]; // Attributes
const SKILL_TYPE_TRADESKILL = 8;
const BARS = [0, 1]; // HotBarCategory: primary, backup
const BAR_SLOTS = [3, 4, 5, 6, 7, 8]; // five abilities and the ultimate
const CRAFTED_ABILITY = 3; // ActionBarSlotType
const UNSLOTTABLE_STAR = 0; // ChampionSkillType
// The champion bar's slots for disciplines 1, 2 and 3, in that order (seen in game).
const CHAMPION_SLOTS = [
  [5, 6, 7, 8],
  [9, 10, 11, 12],
  [1, 2, 3, 4],
];
// EquipSlot values in the order Combat Metrics sends them: weapons, apparel, jewellery.
const GEAR_SLOTS = [4, 5, 20, 21, 0, 3, 2, 16, 6, 8, 9, 1, 11, 12];
const POISON_SLOTS = [13, 14];

// Guess: the curse field is the game's CurseType (0 none, 1 vampire, 2 werewolf). An export without
// `curseType` falls back to these effect ids (the vampire stage buffs; lycanthropy).
const CURSE_EFFECTS = new Map([
  [135397, 1],
  [135399, 1],
  [135400, 1],
  [135402, 1],
  [35658, 2],
]);
// Guess: food and drink are the clickable bonus effects. An experience scroll may look the same.
const ABILITY_TYPE_BONUS = 5;

/** The topics the link is made of. `character.identity` is the one it cannot do without. */
export const TOPICS = [
  "character.identity",
  "character.stats.resources",
  "character.effects",
  "character.skills.lines",
  "character.skills.bars",
  "character.champion_points.slotted",
  "character.champion_points.assigned",
  "character.equipment.worn",
] as const;

export interface Link {
  url: string;
  /** Topics the export lacks for this character; their fields in the URL are empty. */
  missingTopics: string[];
}

function attributes(data: CharacterStatsResources): string {
  const points = new Map(list(data.resources).map((each) => [each.attribute, each.points]));
  return STAMINA_MAGICKA_HEALTH.map((attribute) => points.get(attribute) ?? 0).join(":");
}

const curse = (curseType: number | undefined, effects: Effect[]) =>
  curseType ?? Math.max(0, ...effects.map((effect) => CURSE_EFFECTS.get(effect.abilityId) ?? 0));

const mundus = (effects: Effect[]) =>
  effects
    .filter((effect) => effect.mundus)
    .map((effect) => effect.abilityId)
    .join(",");

const food = (effects: Effect[]) =>
  effects
    .filter(
      (effect) => effect.abilityType === ABILITY_TYPE_BONUS && effect.canClickOff && !effect.mundus,
    )
    .map((effect) => effect.abilityId)
    .join(",");

/** The active class skill lines. A class mastery line is not one of them. */
const skillLines = (data: CharacterSkillsLines) =>
  list(data.lines)
    .filter((line) => line.classId !== undefined && line.isActive && !line.isClassMastery)
    .map((line) => line.id)
    .join(",");

const passives = (data: CharacterSkillsLines) =>
  list(data.lines)
    .filter((line) => line.type < SKILL_TYPE_TRADESKILL)
    .flatMap((line) => list(line.abilities))
    .filter((ability) => ability.passive && ability.purchased && ability.abilityId)
    .map((ability) => ability.abilityId)
    .join(",");

function skill(slot: Slot5 | undefined): string {
  if (!slot) return "0";
  const abilityId = slot.abilityId ?? 0;
  if (slot.type === CRAFTED_ABILITY && abilityId && slot.scriptIds) {
    return [abilityId, ...slot.scriptIds].join(":");
  }
  return String(abilityId);
}

function bar(data: CharacterSkillsBars, category: number): string {
  const slots = new Map(
    list(data.bars)
      .filter((each) => each.category === category)
      .flatMap((each) => list(each.slots))
      .map((slot) => [slot.index, slot]),
  );
  return BAR_SLOTS.map((index) => skill(slots.get(index))).join(",");
}

/** Four star ids per discipline, the filled ones first and 0 for each empty slot. */
function slottedStars(data: CharacterChampionPointsSlotted): string {
  const stars = new Map(list(data.slots).map((slot) => [slot.index, slot.id]));
  return CHAMPION_SLOTS.flatMap((slots) => {
    const filled = slots.flatMap((index) => stars.get(index) ?? []);
    return [...filled, ...Array<number>(slots.length - filled.length).fill(0)];
  }).join(",");
}

/** `starId:points` for each star with points that has an effect: slotted or always on. */
function starPoints(data: CharacterChampionPointsAssigned, slotted: Set<number>): string {
  return [...list(data.disciplines)]
    .sort((a, b) => a.id - b.id)
    .flatMap((discipline) => list(discipline.stars))
    .filter((star) => star.points && (star.type === UNSLOTTABLE_STAR || slotted.has(star.id)))
    .map((star) => `${star.id}:${star.points}`)
    .join(",");
}

function poison(item: Item): string {
  // |H0:item:<itemId>:...:<craftEffects>|h|h
  const parts = item.link.split("|h")[0]!.split(":");
  const itemId = parts.length > 3 ? parts[2]! : "";
  if (!/^\d+$/.test(itemId)) return "";
  const effects = parts.at(-1)!;
  const withEffects = /^\d+$/.test(effects) && Number(effects) > 0;
  return [item.slot, itemId, ...(withEffects ? [effects] : [])].join(":");
}

function gear(data: CharacterEquipmentWorn): string {
  const worn = new Map(list(data.items).map((item) => [item.slot, item]));
  const equipped = GEAR_SLOTS.flatMap((slot) => {
    const item = worn.get(slot);
    if (!item) return [];
    const kind = item.armorType || item.weaponType;
    return [[slot, kind, item.setId ?? 0, item.trait, item.finalEnchantId].join(":")];
  });
  const poisons = POISON_SLOTS.flatMap((slot) => {
    const item = worn.get(slot);
    return item ? [poison(item)] : [];
  });
  return [...equipped, ...poisons].filter(Boolean).join(",");
}

/**
 * `data` with its trailing ";" percent-encoded. Terminals leave punctuation at the end of a link out
 * of what a click opens, and ESO-Hub imports nothing without the last, empty fields.
 */
function keepEnd(data: string): string {
  // A loop: the regular expression /;+$/ backtracks on a long run of ";" that is not at the end.
  let end = data.length;
  while (data[end - 1] === ";") end -= 1;
  return data.slice(0, end) + "%3B".repeat(data.length - end);
}

/**
 * The Build Editor link for one character's `topics`, or undefined without the identity topic.
 *
 * Only raw ids go into the URL: no character name, id or server.
 */
export function esohubLink(topics: Topics, lang: Language = "en"): Link | undefined {
  const identity = topics["character.identity"]?.data;
  if (!identity) return undefined;

  const resources = topics["character.stats.resources"]?.data;
  const effects = list(topics["character.effects"]?.data.effects ?? []);
  const lines = topics["character.skills.lines"]?.data;
  const bars = topics["character.skills.bars"]?.data;
  const slotted = topics["character.champion_points.slotted"]?.data;
  const assigned = topics["character.champion_points.assigned"]?.data;
  const worn = topics["character.equipment.worn"]?.data;
  const slottedIds = new Set(slotted ? list(slotted.slots).map((slot) => slot.id) : []);

  const values = [
    identity.classId,
    identity.raceId,
    identity.lfgRole || "", // 0 is "no role chosen"
    resources ? attributes(resources) : "",
    curse(identity.curseType, effects),
    mundus(effects),
    lines ? skillLines(lines) : "",
    ...BARS.map((category) => (bars ? bar(bars, category) : "")),
    lines ? passives(lines) : "",
    slotted ? slottedStars(slotted) : "",
    assigned ? starPoints(assigned, slottedIds) : "",
    worn ? gear(worn) : "",
    food(effects),
    "", // potions: not known outside a fight
    "",
  ];
  return {
    url: `https://eso-hub.com/${lang}/build-editor?addondata=${keepEnd(values.join(";"))}`,
    missingTopics: TOPICS.filter((topic) => !topics[topic]),
  };
}
