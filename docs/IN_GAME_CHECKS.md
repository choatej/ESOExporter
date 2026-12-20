# In-game checks: round 1

**Run on 2026-12-19.** The results are recorded in [PROJECT_PLAN.md](PROJECT_PLAN.md). Kept for the
steps, to reuse before a release.

The open checks of M7.5 and "Confirm before release" in [PROJECT_PLAN.md](PROJECT_PLAN.md).
Fill in a copy of this file, not this one: the results can name your characters. Copy it to the
git-ignored `.local/` (see "Set up").

For each check, tick the box once you have done it (also when it failed) and write what you saw
after **Result:**. "OK" is enough when it matched. Do the parts in order: the later ones remove data
the earlier ones need. A step that says *snapshot* keeps a copy of the export file for the session
that reads your results, so you do not have to read Lua.

Game version: ______  Date: ______

## Set up

Run these in the repository's main checkout, in WSL. Define `snap` again if you open a new shell.

```sh
mkdir -p .local/checks
cp -n docs/IN_GAME_CHECKS.md .local/checks/results.md   # fill in this copy; never overwrites it
snap() { cp /mnt/c/Users/*/OneDrive/Documents/"Elder Scrolls Online"/live/SavedVariables/ESOExporterData.lua ".local/checks/$1.lua" && echo "saved $1"; }
```

The game writes the export file only on `/reloadui`, logout or quit, so always do one of those
before `snap`. The add-ons installed on 2026-12-19 match the repository; after a later change to
`src/`, run `task deploy` first.

## Part A: Everything save and names

Use the character with the most data. Settings > Add-Ons > ESOExporter > Preset: **Everything**.

- [ ] **A1. Save time.** Type `/eox save`. Time from "saving N topics in the background..." to
  "saved N topics...". Note whether the game stutters. Note any "failed" or "dropped" in the line.
  - Result (seconds, stutter, chat line):
- [ ] **A2. Second save refused.** Type `/eox save` again, and once more while it is still running.
  Expected: "a save is already running."
  - Result:
- [ ] **A3. Repeat save time.** The second save of A2 is a repeat on the same character: time it.
  - Result (seconds):
- [ ] **A4. Second character.** Log in to another character, `/eox save`, time it, then
  `/reloadui`. Choose one that knows recipes the first does not, if you have one.
  - Result (seconds, character):
- [ ] **A5. Reread names.** Back on the first character, type
  `/eox names recipes recipe_lists lore_books`, wait for "read N names again", then
  `/eox names sets`. Then `/reloadui` and `snap A-everything`.
  - Result (the two chat lines):
- [ ] **A6. Load time, large file.** Log out to character select and time from choosing the
  character until you can move. Do it twice. (Compared in E2.)
  - Result (seconds, seconds):

### Names against the game

This needs the snapshot from A5. If you have not made it, `/reloadui` in game, then run
`snap A-everything` (the function from "Set up"). Then:

```sh
uv run --package esoexporter esoexport .local/checks/A-everything.lua --format markdown -o .local/checks/A.md
```

Open `.local/checks/A.md` beside the game. A bare id where a name belongs is a finding, and so is a
wrong name.

| # | Compare | OK? | What was wrong |
|---|---|---|---|
| A7 | Race, class, alliance, gender, group role | | |
| A8 | Health, magicka, stamina headings | | |
| A9 | Offense and defense stat names; spot-check five values against the character sheet | | |
| A10 | Advanced stat names (some show as ids; note any that the game's panel does name) | | |
| A11 | Gear: slot names, item names | | |
| A12 | Gear: set, trait and enchant names | | |
| A13 | Skill bar ability names, and scribed skill script names | | |

The Markdown view only counts these, so write down what the game shows and they will be looked up
in the snapshot:

- [ ] **A14.** Three lore book titles this character has read:
  - Result:
- [ ] **A15.** Three recipes that the character from A4 knows and this one does not:
  - Result:
- [ ] **A16.** Two achievements, two champion stars and one active quest:
  - Result:

## Part B: houses and nicknames

- [ ] **B1. House count.** Write the number of houses you own, from Collections > Housing.
  - Result:
- [ ] **B2. House ids.** In two or three owned houses that are **not** your primary house, type
  `/script d(GetCurrentZoneHouseId())`.
  - Result (house name = number):
- [ ] **B3. Nicknames.** In Collections, rename one pet or mount, and a house and a companion if the
  game offers it. Then `/eox save account.collectibles account.housing account.companions`,
  `/reloadui`, `snap B-nicknames`. You can remove the names afterwards.
  - Result (what you renamed, to what, and what could not be renamed):

## Part C: states your characters may or may not have

Each save below names its topic, so it changes only that topic. Write "no character for this" where
that is so.

- [ ] **C1. Empty champion bar.** Remove every star from the champion bar and confirm. Then
  `/eox save character.champion_points.slotted character.champion_points.assigned`, `/reloadui`,
  `snap C1-empty-bar`. Put your stars back.
  - Result:
- [ ] **C2. Overload bar** (sorcerer with Overload). Activate Overload and, while its bar shows,
  `/eox save character.skills.bars`, `/reloadui`, `snap C2-overload`.
  - Result (what was on the bar):
- [ ] **C3. Vampire stages 2 to 4** (stage 1 is seen). At each stage you can reach,
  `/eox save character.effects`, `/reloadui`, `snap C3-stage2` (then `stage3`, `stage4`).
  - Result (stages reached, buff names as shown):
- [ ] **C4. Food.** Eat a food, ideally with an experience scroll also running.
  `/eox save character.effects`, `/reloadui`, `snap C4-food`.
  - Result (names of the food and any other buffs):
- [ ] **C5. Drink.** The same with a drink: `snap C5-drink`.
  - Result (name of the drink):
- [ ] **C6. Campaign name.** On a character with a home campaign (assign one in the Alliance War
  menu if needed), `/eox save character.pvp`, `/reloadui`, `snap C6-campaign`. No campaign name has
  been read yet, because no saved character had one.
  - Result (campaign name, your Alliance War rank):

## Part D: ESO-Hub link and the web viewer

### Viewer in Firefox

Build the page from the main checkout, then print the Windows paths of the page and of the file:

```sh
(cd exporters/typescript && npm ci && npm run models && npm run build)
wslpath -w exporters/typescript/dist/esoexporter.html
wslpath -w .local/checks/A-everything.lua
```

- [ ] **D1.** Open the page in Firefox and choose the file. It loads and shows each character.
  - Result (seconds to load, anything odd):
- [ ] **D2.** **Download JSON** and **Download Markdown** both give a file.
  - Result:
- [ ] **D3.** "Redact names, ids and server" removes them from what is shown.
  - Result:
- [ ] **D4.** **Open in ESO-Hub** opens the Build Editor.
  - Result:
- [ ] **D5.** Optional, on the Mac: D1, D2 and D4 in Safari.
  - Result:

### ESO-Hub build

Choose the character with the most to check: a shield, a poison on the backup bar, a scribed skill,
and vampire or werewolf. Equip those and eat food. Set Preset to **ESO-Hub build**, press
**Save and reload**, `snap D-esohub`. This removes the other topics from this character's saved
data; the snapshot from A5 still has them.

```sh
uv run --package esoexporter esoexport .local/checks/D-esohub.lua --format esohub --character "NAME"
```

Open the link and compare the build with the character.

| # | Compare | OK? | What was wrong |
|---|---|---|---|
| D6 | Class, race, attribute points | | |
| D7 | Skills on both bars, and the scribed skill's scripts | | |
| D8 | Passives and class skill lines | | |
| D9 | Champion points: the slotted stars and the other stars' points | | |
| D10 | Mundus | | |
| D11 | Gear: sets, traits, enchants, weapon and armor types | | |
| D12 | The shield | | |
| D13 | The backup bar poison | | |
| D14 | Food: the right one, and no experience scroll or other bonus sent as food | | |
| D15 | Curse: vampire shows as vampire | | |
| D16 | Curse: werewolf shows as werewolf (link from your werewolf) | | |

- [ ] **D17. Tank and healer roles.** Set your role to tank in the Group Finder,
  `/eox save character.identity`, `/reloadui`, `snap D17-tank`, open a new link. Then healer
  (`snap D17-healer`).
  - Result (role ESO-Hub showed each time):

## Part E: clearing (last, it removes the exports)

- [ ] **E1.** Set Preset to **Default**. Press **Clear all exports** (or `/eox clear all`), then
  `/reloadui`.
  - Result (chat line):
- [ ] **E2. Load time, small file.** As A6, twice.
  - Result (seconds, seconds):
- [ ] **E3. Auto-clear.** Set "Clear old exports automatically" to **After 7 days**. `/eox save`,
  then **quit the game**. Make one stored topic look old:

  ```sh
  sed -i '0,/\["timestamp"\] = [0-9]*/s//["timestamp"] = 1700000000/' /mnt/c/Users/*/OneDrive/Documents/"Elder Scrolls Online"/live/SavedVariables/ESOExporterData.lua
  ```

  Start the game and log in. Expected: "cleared 1 stored topic", and the reminder still counts the
  rest. Set auto-clear back to what you want.
  - Result (chat lines):

## Decisions

Answer yes or no; the recommendation for each is yes.

- [ ] **Q1.** Close "champion system locked" unchecked? It opens for the whole account once
  unlocked, and offline tests cover it.
  - Answer:
- [ ] **Q2.** Close any Part C check you have no character for, with that as the reason?
  - Answer:
- [ ] **Q3.** Close the antiquity lead count as it stands? The game shows only "over 100" (the
  export held 205).
  - Answer:
- [ ] **Q4.** Ship the advanced stats that have no name in the game's panel as ids?
  - Answer:
- [ ] **Q5.** Close the public test server check? It is not installed here (there is no `pts`
  folder), so its folder and server name cannot be seen without installing it.
  - Answer:

## Not in this round

- Already answered from the export file of 2026-12-18, nothing to do: two characters have distinct
  16-digit ids, each add-on writes its one saved global, and only the `campaigns` name table is
  empty (see C6).
- Steam Deck (with gamepad mode), Linux and macOS checks: M8, just before the release.
- Anything that fails above, and checks that depend on it, go to round 2.

## Anything else you noticed
