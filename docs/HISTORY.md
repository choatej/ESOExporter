# History

What is worth remembering from finished work. It is a record, not instructions: the design is in
[ARCHITECTURE.md](ARCHITECTURE.md) and what is ahead is in [PROJECT_PLAN.md](PROJECT_PLAN.md) and [ROADMAP.md](ROADMAP.md).

The full plan up to 0.1.0, with every milestone, pull request row, decision and in-game check, is
in git: `git show c1bdf0d:docs/PROJECT_PLAN.md`.

## 0.1.0 (2026-12-26)

The first release, an alpha GitHub pre-release with the viewer on GitHub Pages (pull requests up
to #120). Release notes are in [CHANGELOG.md](../CHANGELOG.md).

| Milestone | What it delivered |
|---|---|
| M0 to M2 | Scaffold, `LibExportStore`, schema v1, the topic tree and the add-on skeleton |
| M3, M7 | An extractor for every topic in the tree |
| M4 | Settings screen, presets, login reminder and clearing |
| M5, M6 | The Python command line and the single-file browser viewer, with identical output |
| M7.5 | Names for ids, and the in-game checks |
| M8, first part | Packaging, release automation, user guide, GitHub Pages |

It was checked in game on Windows with API 101051 (game 12.1.7), and the viewer in Firefox and
Brave. The ESO-Hub link was compared with the character and matched.

## What the game taught us

Seen in game with API 101051. Check again after a game update before relying on any of it.

### Files and saving

- The game does not write a SavedVariables file whose global is `nil`, so a clear leaves a table
  holding only `meta`.
- A wayshrine loading screen does not write the file.
- A LibAddonMenu panel creates a global control with the panel's name, which once replaced the
  saved settings table.
- NA and EU share one `live` folder and file. `GetWorldName` on EU returns `EU Megaserver`.
- An Everything save takes under a second once names are stored. It can make the file about 10 to
  18 MB, which may add a few seconds to loading a character (two tries each).

### Bags and houses

- Outside an owned house the furnishing vault reads as 500 slots with none used. The bank reads
  away from a banker.

### Characters and effects

- `GetPlayerCurseType` answers 1 for a vampire and 2 for a werewolf.
- Vampire stages 1 to 4 are effects 135397, 135399, 135400 and 135402. Lycanthropy is 35658.
- Food and drink show as clickable bonus effects; the experience scroll (66776) is not clickable.
  `statusEffectType` does not mark the curse.
- With Overload active, `GetActiveHotbarCategory` is 0: there is no separate bar. In werewolf form
  it is 8.
- A group role cannot be unset in the game. 1 is damage.
- The game answers a default nickname for a collectible nobody named. Companions cannot be renamed.
- A discipline's id is not its index.

### Collections and other ids

- Collectible category types: 3 non-combat pet, 5 memento, 8 assistant, 10 hat, 27 companion.
- Lore category 4 is "Crafting Motifs". Antiquities and leads are account-wide. The game shows the
  number of leads only as "over 100".
- The 26 advanced stat types outside the game's panel have no name, and ten unlearned recipes have
  none either.
- Alliance War veterancy (in the PvP tab's tooltip) is a system separate from rank.

### ESO-Hub

- It drops a shield that has no set, and reads food by item id, which the active effect does not
  give.

## Never checked

- A character with the champion system locked, and a second save refused while one runs. Both are
  covered by offline tests only.

## Library survey (2026-11-21)

From the ESOUI Libraries category (newest four pages of eight). Versions and dates are as shown
there that day. What the add-on uses now is in [ARCHITECTURE.md](ARCHITECTURE.md) section 10.

| Library | Version, updated | Verdict |
|---|---|---|
| LibAsync | 3.1.6, 2026-11-15 | Use |
| LibCharacterKnowledge | 3.1.4, 2026-11-20 | Use at export time only (later dropped) |
| LibItemSets | 1.0.1, 2026-08-27 | Optional (later dropped) |
| LibAddonMenu-2.0 | 2026-05-12 | Use for settings |
| LibSets | 0.9.4, 2026-09-28 | Skip at runtime; set data resolved outside the game |
| LibSavedVars | 6.1.1, 2026-09-28 | Skip; login errors reported after the last update |
| LibSlashCommander | last seen 2020 | Skip |
| LibSetDetection, LibSkillsFactory, LibItemLinkDecoder | various | Skip |

No existing library serializes structured data or splits long strings for SavedVariables, which is
the gap `LibExportStore` fills.
