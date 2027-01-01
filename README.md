# ESOExporter

![ESOExporter logo: a scroll with an arrow rising out of it](assets/logo.svg)

[![CI](https://github.com/choatej/ESOExporter/actions/workflows/ci.yml/badge.svg)](https://github.com/choatej/ESOExporter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/github/license/choatej/ESOExporter)](LICENSE)
![Status: alpha](https://img.shields.io/badge/status-alpha-orange)
![Lua 5.1](https://img.shields.io/badge/Lua-5.1-2C2D72?logo=lua&logoColor=white)

An Elder Scrolls Online add-on that extracts character and account data into
structured Lua tables, plus tools that turn that data into whatever format you
need (Markdown, JSON, and more).

> **Status: alpha.** Releases are marked as pre-releases. It has been checked in game on Windows,
> Linux and macOS; checks on Steam Deck and with a controller are still to come.

## How it works

ESO add-ons cannot write files. The one way data leaves the game is the SavedVariables file, which
the client writes on `/reloadui`, logout or quit. The add-on stores the data you chose there, and
post-processors outside the game read that file and do the formatting. The design is in
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Components

| Component | Purpose |
|---|---|
| Add-on | Settings screen, topic selection, extraction, login reminders about stored data |
| `LibExportStore` | Splitting, sanitizing and versioned storage in SavedVariables; reusable by other add-ons |
| Schema | The versioned data contract shared by every post-processor |
| Viewer | The default post-processor: one HTML file that runs in a browser and uploads nothing |
| `esoexport` | Python command line for scripting and automation |

The add-on is for the game on PC, macOS, Linux and Steam Deck, not consoles, and is in English only
for now.

## Install and use

Download the add-on zip from the [releases page](https://github.com/choatej/ESOExporter/releases)
and open your saved data in the [viewer](https://choatej.github.io/ESOExporter/). The
[user guide](docs/USER_GUIDE.md) has the steps, and the
[Python README](exporters/python/README.md) covers the `esoexport` command line.

## Contributing

Contributions are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md) for the
workflow (branches and squash-merged pull requests).

## Acknowledgments

ESOExporter is inspired by [CharacterMarkdown](https://github.com/solaegis/CharacterMarkdown)
by solaegis and its contributors, the add-on that showed how useful a character
export can be. ESOExporter is an independent project with its own architecture
and shares no code with it.

Some ideas in the roadmap come from reading
[Fury's Character Tracker](https://github.com/AlbertHoffpauir/FurysCharacterTracker) by
AlbertHoffpauir, an in-game character board with an offline viewer. No code from it is used.

## Disclaimer

This add-on is not created by, affiliated with or sponsored by ZeniMax Media Inc.
or its affiliates. The Elder Scrolls® and related logos are registered
trademarks or trademarks of ZeniMax Media Inc. in the United States and/or other
countries. All rights reserved.

## License

[MIT](LICENSE)
