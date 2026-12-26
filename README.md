# ESOExporter

![ESOExporter logo: a scroll with an arrow rising out of it](assets/logo.svg)

[![CI](https://github.com/choatej/ESOExporter/actions/workflows/ci.yml/badge.svg)](https://github.com/choatej/ESOExporter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/github/license/choatej/ESOExporter)](LICENSE)
![Status: alpha](https://img.shields.io/badge/status-alpha-orange)
![Lua 5.1](https://img.shields.io/badge/Lua-5.1-2C2D72?logo=lua&logoColor=white)

An Elder Scrolls Online add-on that extracts character and account data into
structured Lua tables, plus tools that turn that data into whatever format you
need (Markdown, JSON, and more).

> **Status: alpha.** Releases, starting with 0.1.0, are marked as
> pre-releases. It has been checked in game on Windows; checks on Steam Deck, Linux and macOS, and
> of the viewer in Safari, are still to come. The design is in
> [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and the plan in
> [docs/ROADMAP.md](docs/ROADMAP.md).

## Why

ESO add-ons cannot write files. The one way data leaves the game is the
SavedVariables file, which the client writes on `/reloadui`, logout or quit.
ESOExporter treats that as the contract:

1. **The add-on** extracts the data you chose (in-game settings screen, no
   command line needed) as plain nested Lua tables.
2. **A small export library** stores them safely in SavedVariables (the game
   silently drops any single string of 2000 characters or more, so long text is
   split, and unsupported values are reported instead of lost).
3. **Post-processors** read the SavedVariables file outside the game and do the
   formatting. Formatting never runs inside the game.

## Components

| Component | Purpose |
|---|---|
| Add-on | Settings screen, topic selection, extraction, login reminders about stored data |
| `LibExportStore` | Splitting, sanitizing and versioned storage in SavedVariables; reusable by other add-ons |
| Schema | The versioned data contract shared by every post-processor |
| Viewer | The default post-processor: one HTML file that runs in a browser and uploads nothing |
| `esoexport` | [Python command line](exporters/python/README.md) for scripting and automation |

The add-on is for the PC, macOS and Steam Deck game, not consoles, and is in English only for now.

## Install

Each
[release](https://github.com/choatej/ESOExporter/releases) holds:

- **The add-on zip.** Unzip it into `Documents/Elder Scrolls Online/live/AddOns`; it adds
  `ESOExporter`, `ESOExporterData` and `LibExportStore`. Two libraries from ESOUI are optional:
  LibAddonMenu-2.0 for the settings screen, and LibAsync to spread a save across frames.
- **The viewer**, one HTML file to open in a browser. The latest release's copy is also hosted at
  <https://choatej.github.io/ESOExporter/>.
- **The Python package**, for the `esoexport` command.

## Use

The [user guide](docs/USER_GUIDE.md) has the full steps. In short:

1. In game, choose topics in the add-on's settings and press **Save and reload**, or type
   `/eox save` and then `/reloadui`. `/eox help` lists the commands.
2. Open `SavedVariables/ESOExporterData.lua`, beside the `AddOns` folder, in the viewer or with
   `esoexport`.
3. Use redaction before sharing an export: it replaces character and guild names and ids, and
   leaves out the server and nicknames.

## Contributing

Contributions are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md) for the
workflow (branches and squash-merged pull requests).

## Acknowledgments

ESOExporter is inspired by [CharacterMarkdown](https://github.com/solaegis/CharacterMarkdown)
by solaegis and its contributors, the add-on that showed how useful a character
export can be. ESOExporter is an independent project with its own architecture
and shares no code with it.

Some ideas in the plan come from reading
[Fury's Character Tracker](https://github.com/AlbertHoffpauir/FurysCharacterTracker) by
AlbertHoffpauir, an in-game character board with an offline viewer. No code from it is used.

## Disclaimer

This add-on is not created by, affiliated with or sponsored by ZeniMax Media Inc.
or its affiliates. The Elder Scrolls® and related logos are registered
trademarks or trademarks of ZeniMax Media Inc. in the United States and/or other
countries. All rights reserved.

## License

[MIT](LICENSE)
