# Build-site formats

Which ESO build and character sites accept a build from a player, what format they take, and what
the add-on must export to produce it. This informs the post-processor output formats (M5, M6) and
the presets (M4). Surveyed 2026-11-29.

## How this was surveyed

Web searches for ESO build editors, planners and character sites that import from the game. The
sites' own pages (eso-hub.com, uesp.net) refuse automated fetches, so each format below was read
from the public source code of the add-on or server that produces or reads it, at the commit dates
given. Nothing was copied from that code: it was only read to learn the format, and the project
writes its own implementation. Recheck a format against its source before building on it, since
neither site documents it as a stable interface.

## Summary

| Site | Accepts | Format | Produced today by | Fit | Recommendation |
|---|---|---|---|---|---|
| [ESO-Hub](https://eso-hub.com/en/build-editor) Build Editor | one build | URL query string of raw ids | Combat Metrics "ExportBuild" | close: raw ids only | support first |
| [UESP](https://esochars.uesp.net) character and build viewer | whole characters and builds | uploaded Lua file holding `uespCharData = {...}` | uespLog add-on | partial: mixes raw ids with display text | later, after asking UESP |
| ESO-Skillfactory | none found | no import path found | | | no |

Not build sites, so out of scope: Caro's Skill Point Saver (an in-game add-on that imports ESO-Hub
build strings into the game, the reverse direction), ESO Logs (combat logs), and in-game sharing
add-ons such as SuperStar.

## ESO-Hub Build Editor

ESO-Hub (run by Alcast) announced one-click import and export for its Build Editor. The import from
the game is a URL that the add-on opens in the browser; the build then appears in the editor, where
the player titles and saves it (an account is needed to keep it).

**Source.** [Solinur/CombatMetrics](https://github.com/Solinur/CombatMetrics),
`CombatMetrics/CombatMetricsUI.lua`, function `exportBuild` and its helpers (added 2026-02 to
2026-06, last changed 2026-08-05). Licence Artistic-2.0.

**Written by** `esoexporter.esohub` (`esoexport --format esohub`). Rechecked against Combat Metrics
on 2026-12-12, with [Solinur/LibCombat](https://github.com/Solinur/LibCombat), which fills most of
its values. The encodings below are what we send; those marked *(guess)* or *(verify)* are listed
under "Confirm before release" in [PROJECT_PLAN.md](PROJECT_PLAN.md).

**Format.** One URL:

```text
https://eso-hub.com/<lang>/build-editor?addondata=<fields joined with ";">
```

The trailing semicolons of the empty last fields are written as `%3B`: terminals leave them out of a
clicked link, and ESO-Hub then imports nothing (seen 2026-12-19; the encoded form imports).

`<lang>` is one of `en de fr ru es` (Combat Metrics falls back to `en`). The fields, in order, as
the source comment gives them
(`classId;RaceIds;combatRoleId;stamina:magicka:health;curse;mundusId;skillLine1Id,...;bar1skills;bar2skills;passives;slottedCp;passiveCp;gear;FoodIds;Potions;`):

| # | Field | Encoding | ESOExporter topic |
|---|---|---|---|
| 1 | class | class id | `character.identity` |
| 2 | race | race id | `character.identity` |
| 3 | role | the game's `GetSelectedLFGRole` value, empty for no role | `character.identity` (`lfgRole`) |
| 4 | attributes | `stamina:magicka:health` attribute points | `character.stats.resources` |
| 5 | curse | `GetPlayerCurseType`: `0` none, `1` vampire, `2` werewolf (seen on ESO-Hub 2026-12-19) | `character.identity` `curseType`; older exports fall back to `character.effects`: vampire stage buffs 135397, 135399, 135400, 135402 and lycanthropy 35658 |
| 6 | mundus | mundus id(s), comma-separated | `character.effects` (`mundus` records) |
| 7 | skill lines | the active class skill line ids, comma-separated (lets subclassed lines through), not the class mastery line | `character.skills.lines` |
| 8, 9 | bar 1, bar 2 | six entries per bar for slots 3 to 8, comma-separated: the skill line's ability id (matched by `progressionIndex`; a destruction staff skill is slotted as its element's version, which ESO-Hub does not show), or `abilityId:script1:script2:script3` for a scribed skill | `character.skills.bars` |
| 10 | passives | purchased passives' ability ids, crafting lines left out, comma-separated | `character.skills.lines` |
| 11 | slotted CP | four star ids per discipline in discipline id order, `0` for an empty slot, comma-separated | `character.champion_points.slotted` |
| 12 | other CP | `starId:points` for stars with points that are slotted or always on, comma-separated | `character.champion_points.assigned` |
| 13 | gear | per worn item `slotId:armorOrWeaponType:setId:traitId:enchantId` (`0` for no set; a shield is sent with its weapon type, and ESO-Hub drops one with no set); poisons are not sent (see below); comma-separated | `character.equipment.worn` |
| 14 | food | food or drink **item** id(s), comma-separated | not sent (see below) |
| 15 | potions | `itemId[:craftEffects]`, comma-separated | not sent (see below) |
| 16 | (empty) | trailing field | |

**Consumables are not sent** (decided 2026-12-19). ESO-Hub reads food by item id, while the active
effect only gives a buff id (seen: item id 68253 imports, buff id 61218 does not), and it has no
Crown food, drink or poison to choose.

Combat Metrics takes some fields (mundus, food, potions) from what it saw during a recorded fight.
ESOExporter exports a character at rest, so mundus, food and the curse come from the active
effects at save time, and potions are left empty.

**Fit.** Close. Every field is a raw id or number, which is what the add-on already emits, so the
post-processor only rearranges data and needs no name resolution. The string is small enough for
a URL. Both post-processors can produce it: the Python tool prints the link, and the browser tool
offers an "Open in ESO-Hub" button.

**Topic tree coverage.** Everything the format needs from the add-on is exported: active effects are
`character.effects`, the group role is `lfgRole` in `character.identity`, and scribed skills' script ids
are on the bars in `character.skills.bars`.

**Risks.** The format is not documented by ESO-Hub and is defined by one add-on; if ESO-Hub
changes it, the output breaks without warning. Keep the encoder small, test it against a fixture,
and recheck the Combat Metrics source when it changes.

## UESP character and build viewer

UESP shows uploaded characters at `esochars.uesp.net` and builds in its build viewer. Data reaches
it from the uespLog add-on's SavedVariables file, either uploaded by the uespLogMonitor program
(Windows) or by hand at `esochars.uesp.net/submit.php` (40 MB limit). Uploaded characters are
public by default, and a per-account password guards later overwrites.

**Source.** [uesp/uesp-esochardata](https://github.com/uesp/uesp-esochardata) (`submit.php`,
`parseBuildData.class.php`, `parseCharData.class.php`; MIT) and
[uesp/uesp-esoapps](https://github.com/uesp/uesp-esoapps) (`uespLog/uespLogCharData.lua`; MIT),
both pushed 2026-11-04.

**Format.** The server runs the uploaded file as Lua and looks for one of three globals:
`uespLogSavedVars` (a whole uespLog SavedVariables file; it reads each account's `charData`,
`buildData`, `bankData` and `craftBagData` sections), `uespBuildData` (a list of builds) or
`uespCharData` (one character). A post-processor could write a small file holding only
`uespCharData = { ... }`. The table is uespLog's own, with fields such as `CharName`, `Class`,
`Race`, `Level`, `ChampionPoints`, `Stats`, `Skills`, `ActionBar`, `EquipSlots` (each item with
`name`, `link`, `condition`, `icon` and `setcount`), `Buffs` (by name: the parser detects a
werewolf by the buff name `Lycanthropy`), `Inventory`, `Crafting`, `Research`, `Recipes`, `Books`,
`Collectibles`, `Achievements`, `Guilds`, currencies and more.

**Fit.** Partial. The table is broad and close to what ESOExporter's full tree covers, but it mixes
raw values with display text (item and buff names, icon paths, class and race names) and with
derived values (computed stats, set piece counts). Producing it needs the name resolution the
post-processors already plan, plus values the add-on does not export, because it emits raw data
only. Its shape is uespLog's internal one, undocumented and changed whenever uespLog changes.

**Etiquette.** It is a third-party upload endpoint built for UESP's own add-on. Ask UESP before
producing files for it, and make clear to users that an upload is public.

**Recommendation.** Do not plan it for the first release. Revisit after the ESO-Hub format works,
and only with UESP's agreement.

## Presets

A site preset is a topic selection that exports exactly what one format needs, so a player can
pick it and save without choosing topics by hand. With the tree as it is (presets are overrides
tables; see "Presets" in [PROJECT_PLAN.md](PROJECT_PLAN.md) open decisions), the ESO-Hub preset is:

- `character.identity`
- `character.stats.resources` (attribute points are part of it)
- `character.skills.lines`, `character.skills.bars`
- `character.champion_points.assigned`, `character.champion_points.slotted`
- `character.equipment.worn`
- `character.effects`

and everything else off. A UESP preset, if that format is ever supported, would be close to the
whole character scope.
