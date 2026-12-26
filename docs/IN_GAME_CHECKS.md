# In-game checks

What to check in game before a release that touches the add-on or the ESO-Hub encoder. Run the
parts the change affects. Record the game version and the result in the pull request. Checks for
Steam Deck, Linux, macOS and controllers are in [PLATFORM_CHECKS.md](PLATFORM_CHECKS.md).

The results can name your characters, so keep notes and file copies in the git-ignored `.local/`.

## Set up

Run these in the repository's main checkout, in WSL:

```sh
mkdir -p .local/checks
snap() { cp /mnt/c/Users/*/OneDrive/Documents/"Elder Scrolls Online"/live/SavedVariables/ESOExporterData.lua ".local/checks/$1.lua" && echo "saved $1"; }
```

The game writes the export file only on `/reloadui`, logout or quit, so do one of those before
`snap`. Deploy the code under test with `task deploy` first.

## Save and names

With the **Everything** preset, on the character with the most data:

- `/eox save` finishes with nothing failed or dropped, and without a noticeable stutter.
- `/eox names` reads the names again.
- `snap everything`, convert it and compare with the game's screens. A bare id where a name
  belongs, or a wrong name, is a finding:

  ```sh
  uv run --package esoexporter esoexport .local/checks/everything.lua --format markdown -o .local/checks/everything.md
  ```

  Race, class, alliance and role; attribute, offense, defense and advanced stats (spot-check five
  values); gear slots, items, sets, traits, enchants,
  required level and CP, and quality (`SI_ITEMDISPLAYQUALITY` names); skill bar and scribed script names.

## Converter button

On the settings screen, **Open the converter** asks for confirmation and then opens the hosted
viewer in the browser. The address under the button is readable and not cut off.

## Settings screen icon

The scroll icon shows at the top of the settings screen, sharp, with no black box around it.

## ESO-Hub link

ESO-Hub does not document its link format, so repeat this after any change to the encoder. Use a
character with a shield, a scribed skill and a curse. Set the preset to **ESO-Hub build**, press
**Save and reload**, `snap esohub`, then open the link:

```sh
uv run --package esoexporter esoexport .local/checks/esohub.lua --format esohub --character "NAME"
```

Compare class, race, attributes, role (tank, healer and damage), both skill bars, scribed scripts,
passives, champion points, mundus, curse, and gear with its sets, traits, enchants and types. Food,
drink, potions and poisons are not sent. ESO-Hub drops a shield with no set.

## Viewer

Build it, or use the release's copy, and open it in Firefox (and Safari on the Mac):

```sh
(cd exporters/typescript && npm ci && npm run models && npm run build)
wslpath -w exporters/typescript/dist/esoexporter.html
```

It loads the file and shows each character, both downloads work, redaction removes names, ids and
server, and **Open in ESO-Hub** opens the Build Editor.

## Clearing

Run these last, because they remove data.

- **Clear all exports** (or `/eox clear all`) leaves only `meta` in the file.
- Auto-clear: set it to 7 days, `/eox save`, quit, make one entry old, and log in. One stored topic
  is cleared.

  ```sh
  sed -i '0,/\["timestamp"\] = [0-9]*/s//["timestamp"] = 1700000000/' /mnt/c/Users/*/OneDrive/Documents/"Elder Scrolls Online"/live/SavedVariables/ESOExporterData.lua
  ```
