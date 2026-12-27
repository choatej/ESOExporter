# ESOExporter user guide

ESOExporter copies information about your characters and account out of The Elder Scrolls Online
into a file, so you can read it, share it or turn it into a build link without typing it in. It has
two parts: an **add-on** that runs in the game, and a **viewer** (or a command line) that reads the
file outside the game.

This guide is for version 0.1.0. It covers the PC, macOS and Steam Deck game, not consoles, and the
add-on is in English only.

## How it works

ESO add-ons cannot write files. The game writes one file for each add-on, called SavedVariables,
only when you reload the UI (`/reloadui`), log out or quit. So the steps are always:

1. In game, choose what to save and save it.
2. Reload the UI, log out or quit, so the game writes the file.
3. Open the file in the viewer, or run `esoexport` on it.

The viewer runs in your browser and uploads nothing.

## Install

ESOExporter is in alpha: expect rough edges. It has been checked in game on Windows, but not yet on
Steam Deck, Linux or macOS.

Take the files from the newest entry on the
[releases page](https://github.com/choatej/ESOExporter/releases).

1. Unzip the add-on zip into the game's `AddOns` folder. It adds three folders: `ESOExporter`,
   `ESOExporterData` and `LibExportStore`.
2. Install **LibAsync** from [ESOUI](https://www.esoui.com/). The add-on does not load without it.
3. Optional, also from ESOUI: **LibAddonMenu-2.0** gives you the settings screen. Without it the
   add-on works through chat commands only.
4. Start the game and make sure add-ons are allowed on the character-select screen.

   ![The add-on list with ESOExporter ticked, showing LibExportStore and ESOExporterData as required add-ons](images/addon-list.png)

   *ESOExporter in the add-on list, with the two add-ons it requires.*

Where the game folder is (it holds `AddOns` and `SavedVariables`):

| System | Folder |
|---|---|
| Windows | `Documents\Elder Scrolls Online\live` (OneDrive may move `Documents`) |
| macOS | `~/Documents/Elder Scrolls Online/live` |
| Linux (Steam, Proton) | inside the game's Proton prefix, for example `~/.steam/steam/steamapps/compatdata/306130/pfx/drive_c/users/steamuser/Documents/Elder Scrolls Online/live` |
| Steam Deck | the Linux path above |

The macOS and Steam paths have not been checked on those systems yet. If yours differs, search for
`ESOExporterData.lua` after a first save.

## Save your data

### With the settings screen

Open **Settings > Add-Ons > ESOExporter**.

![The ESOExporter settings screen with the Save and reload and Open the converter buttons, the Everything preset and the account topics](images/settings-screen.png)

*The settings screen: **Save and reload**, **Open the converter**, the preset and the first topics.*

1. Pick a **preset**: *Default*, *Everything*, or *ESO-Hub build* (only what the ESO-Hub link
   needs). A preset only sets the checkboxes. Change any of them afterwards and the preset shows as
   *Custom*.
2. Tick or untick groups and topics. Your choices apply to all your characters.
3. Press **Save and reload**. The UI reloads and the game writes the file.
4. Press **Open the converter** to open [the viewer](#the-viewer) in your browser; the game asks
   you first. The address is also written under the button.

Saving also **removes what you have switched off** from the stored data of this character and of
the account, so the file matches your choices. Other characters' data is left alone.

Some topics can be large (the bank, backpack, craft bag, house storage, furnishing vault, achievements, collectibles,
antiquities, recipes, motifs and completed quests). They are off by default. Every topic that is on makes the file
bigger, and the game loads the file at every login, so switch large topics on only when you need
them.

![The Account storage group opened, with the bank, house storage, furnishing vault and craft bag switched off](images/settings-large-topics.png)

*Large topics, such as those under Account storage, are off by default.*

### With chat commands

`/esoexport` and `/eox` are the same command.

| Command | What it does |
|---|---|
| `/eox save` | Saves the topics that are switched on in settings. Then type `/reloadui`. |
| `/eox save character.stats` | Saves one topic or a whole group, whether or not it is switched on. Nothing is removed. The ids are in the [topic list](TOPICS.md). |
| `/eox status` | Says how much is stored, how big it is and how old. |
| `/eox names` | Reads the game's names for the stored ids again. `/eox names sets quests` does only those tables. |
| `/eox clear character` | Removes this character's stored export. |
| `/eox clear all` | Removes every stored export, for all characters and the account. |
| `/eox help` | Lists the commands. |

`/eox clear` on its own removes nothing; it says what the two forms remove. Your settings and any
files you have already downloaded are kept in every case.

![Chat lines saying 27 topics are being saved and were saved, and to type /reloadui](images/chat-save.png)

*`/eox save` in chat.*

![A chat line saying how many topics are stored, their size and when they were last saved](images/chat-status.png)

*`/eox status` in chat.*

### What is saved

Groups of topics, each of which you can switch on or off. The [topic list](TOPICS.md) has every
one, with the id to type after `/eox save`:

- **Character:** identity, stats (resources, offense, defense, advanced), worn gear and quickslots,
  active effects, ally, memento, emote and tool wheels, skill lines and skill bars, champion points
  (assigned and slotted), carried currencies, titles, antiquities, crafting knowledge, experience,
  quests, Alliance War rank, the summoned companion and the backpack.
- **Account:** currencies, the bank, house storage, the furnishing vault, the craft bag,
  achievements, collectibles, guild memberships, houses and companions unlocked.

The file keeps the game's ids and also stores the game's names for them, so the viewer can show
names. Everything the game will tell the add-on is saved, zeros included, not only what its own
screens show.

**House storage and the furnishing vault** can only be read inside a house you own. If they are
switched on, the add-on saves them by itself when you enter one.

### Things to know

- **One file holds one server's data and one game account's data.** Saving on another server or
  account replaces what was stored from the first, and says so in chat.
- A character's data is only as new as its last save. Characters you have not saved since changing
  something show the older data.
- At login a chat line says how much is stored. Switch that off with *Remind me at login*. *Clear
  old exports automatically* can remove topics saved more than 7 or 30 days ago.

## Open the file

The file is `ESOExporterData.lua`, in the `SavedVariables` folder beside `AddOns`. Copy it
somewhere if you like; the add-on never reads it back from there.

![The SavedVariables folder holding ESOExporter.lua and the much larger ESOExporterData.lua](images/saved-variables.png)

*`ESOExporterData.lua` is your export; `ESOExporter.lua` holds only your settings.*

### The viewer

Open <https://choatej.github.io/ESOExporter/> in a browser, then choose your file or drop it on the
page. The page reads the file on your computer and cannot send it anywhere. It is hosted on GitHub
Pages, so GitHub sees that you visited, as for any web page.

To use the viewer without a connection, download `esoexporter-viewer-X.Y.Z.html` from the
[releases page](https://github.com/choatej/ESOExporter/releases) and open that file in a
browser. It is the same page. The hosted copy is always the newest release, so update the add-on if
the two no longer match.

![The viewer before a file is loaded, with a file chooser, a Redact checkbox and the ESO-Hub language box](images/viewer-empty.png)

*The viewer before a file is loaded.*

- Each character gets a view with an at-a-glance table, gear with level and quality (the item and quality cells filled with the quality's color), skill bars,
  stats, progress, the account, and the item links at the end. Click a section's heading to close or
  open it.
- **Download HTML** saves that view as one file that opens in any browser, with nothing else needed.
- **Download Markdown** is the same view as Markdown text, and **Copy Markdown** puts it on the
  clipboard, to paste into a note or a chat.
- **Download JSON** is that character and the account data in structured form. Use it for your own
  scripts.
- **ESO-Hub:** a link per character that opens the build in the
  [ESO-Hub Build Editor](https://eso-hub.com/en/build-editor). The language box sets the language
  of that page.
- **Redact** replaces character and guild names and ids, and leaves out the server and nicknames.
  Tick it before you share an export.

It has been tried in Firefox and Brave on Windows. Safari has not been checked yet.

![The viewer with a redacted export loaded: an ESO-Hub link, download and copy buttons and the view of Character 1](images/viewer-loaded.png)

*A loaded export with **Redact** ticked.*

### The command line

For scripts and automation. It needs Python 3.11 or newer.

```sh
uv tool install ./esoexporter-0.1.0-py3-none-any.whl   # or: pipx install <the same file>
esoexport ESOExporterData.lua --format markdown -o build.md
esoexport ESOExporterData.lua --redact -o export.json
esoexport ESOExporterData.lua --format esohub --character "My Character"
```

All the options are in the [Python README](../exporters/python/README.md).

## ESO-Hub build links

1. Pick the **ESO-Hub build** preset, press **Save and reload**.
2. Open the file in the viewer (or run `esoexport --format esohub`) and open the character's link.
3. **Check the build.** ESO-Hub does not publish the link's format, so compare the result with
   your character.

What to expect: the link carries the role, curse, gear (sets, traits, enchants), skills and scribed
skills, passives, champion points and mundus. It carries **no** food, drink, potions or poisons, no
character name and no vampire stage. ESO-Hub drops a shield that has no set, and asks for a set when
you add equipment by hand. A character with no identity data gets no link.

![The ESO-Hub Build Editor's Skills page after an import, with both skill bars filled and a scribed skill listing its three scripts](images/esohub-skills.png)

*An imported link in the ESO-Hub Build Editor: both skill bars, with the scribed skill's scripts.*

![The ESO-Hub Build Editor's Equipment page after an import, listing armor and jewelry with their sets, traits and enchants](images/esohub-equipment.png)

*The same build's gear, with sets, traits and enchants.*

## Sharing an export safely

An export holds your character names, guild names, server, account-linked data and item links.
Before you post or send one:

- Use **Redact** in the viewer or `--redact` on the command line.
- Never post `ESOExporterData.lua` itself. It holds everything you saved, unredacted.
- Check the output; redaction covers names, ids and the server, and item links are unchanged.

## Asking an AI assistant about your export

An AI assistant can read an export and answer questions about your character. What you give it
leaves your computer and goes to that service, so tick **Redact** (or use `--redact`) first, and
never give it `ESOExporterData.lua`. See "Sharing an export safely" above.

### Which file to give it

| File | Holds | Use it for |
|---|---|---|
| **Markdown** (start here) | Identity, stats, worn gear and skill bars in full. Every other topic is one row of counts. | Questions about your build: gear, bars, stats. |
| **JSON** | Every saved topic in full. | Questions that need the details: champion point stars, passives, inventory, achievements, recipes, quests. |

The Markdown view is small. The JSON can be several megabytes with large topics on, which is more
than many assistants accept. Switch on only the topics your question needs, **Save and reload**,
and download again. (Switching a topic off and saving removes it from the file.)

To get the files, use the buttons in the viewer, or the command line:

```sh
esoexport ESOExporterData.lua --redact --format markdown -o build.md
esoexport ESOExporterData.lua --redact -o export.json
```

After redacting, characters are called `Character 1`, `Character 2` and so on. With `--character`,
give the real name; the output still says `Character 1`.

### How to ask

Attach the file, say what it is, say what you want, and tell the assistant what it may not assume.
For example:

> This is an export of my Elder Scrolls Online character, made by the ESOExporter add-on. I play a
> damage dealer in veteran dungeons. Look at my gear, skill bars and stats, and suggest up to three
> changes, with the reason for each. Use only what is in the file for what I have now. The Markdown
> gives only counts for some topics, so ask me rather than guess what is behind them. Tell me if
> your knowledge of the game may be older than the game version in the file.

With the JSON, add how it is laid out, so it can find things:

> Each topic's data is under `characters.<id>.topics.<topic>.data`, or `account.topics.<topic>.data`
> for account data. Ids are the game's ids; look their names up in `names.kinds.<kind>.<id>`.

### Questions to try

Ask about a goal, not only about what is in the file. Say which content you play and what you want
to get better at.

| Question | File to give it |
|---|---|
| "How should I change my gear for veteran dungeons?" | Markdown |
| "With my current setup, what is my best rotation for high-end content?" | Markdown, or JSON to include your passives |
| "My goal is X. Where should I spend my next skill point or champion points?" | JSON |
| "Which champion point stars have I spent points on?" | JSON |
| "Which crafting traits do I still have to research?" | JSON |

### When the answer may be wrong

**The assistant may not know about recent game changes.** It was trained at some point in the past,
so after an update it may give outdated advice, or not recognize what you mean. For example, it may
know nothing about the werewolf refresh if you ask:

> Given the recent werewolf refresh, how should I adjust my build?

Give it the details of the change: link to the patch notes, or paste the relevant part if it cannot
open links. Then ask it to base its answer on them.

It can also get set bonuses and ids wrong, so check the answer before you act on it. And the export
is only as new as your last save.

## Cleaning up

Stored data stays in SavedVariables until you remove it. `/eox clear character` and
`/eox clear all` (or the *Clear all exports* button) remove it. To stop the add-on completely,
delete or disable its three folders; the file `ESOExporterData.lua` can be deleted when the game is
closed.

## Troubleshooting

| Problem | What to try |
|---|---|
| No settings screen | LibAddonMenu-2.0 is missing. Install it, or use the chat commands. |
| `/eox` does nothing | LibAsync is missing, the add-on is not enabled for this character, or add-ons are off at character select. |
| The file is missing or old | The game writes it only on `/reloadui`, logout or quit. Reload, then look again. |
| The file is very large or logins are slow | Switch off large topics (bank, backpack, craft bag, house storage, achievements, collectibles), save again to remove them, and reload. |
| A topic is missing from the viewer | It was switched off, or the save said "not readable now", which keeps earlier data. Check the chat line printed after the save. |
| House storage is missing | Save while inside a house you own, with the topic switched on. |
| A name shows as an id | Run `/eox names`, then reload. Some ids never get a name: see below. |
| The viewer says it cannot read the file | Use the file from `SavedVariables/ESOExporterData.lua`, not `ESOExporterSettings.lua`, and make sure it is not empty. |

Two things stay as ids, because the game gives the add-on no name for them: the advanced stats
that the game's own stats panel does not show, and a few recipes you have not learned.

To report a problem, use the [issue tracker](https://github.com/choatej/ESOExporter/issues) and
attach a **redacted** export, not the original file.
