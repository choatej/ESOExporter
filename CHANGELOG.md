# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and
the project follows [Semantic Versioning](https://semver.org/) once it is released.

## [0.2.0](https://github.com/choatej/ESOExporter/compare/v0.1.2...v0.2.0) (2026-12-27)


### ⚠ BREAKING CHANGES

* **addon:** require LibAsync ([#135](https://github.com/choatej/ESOExporter/issues/135))

### Features

* **addon:** require LibAsync ([#135](https://github.com/choatej/ESOExporter/issues/135)) ([04bfe95](https://github.com/choatej/ESOExporter/commit/04bfe954537a9e21809aa4238d0255aa54d6d5b3))

## [0.1.2](https://github.com/choatej/ESOExporter/compare/v0.1.1...v0.1.2) (2026-12-27)


### Bug Fixes

* fill the gear's item and quality cells with the quality color ([#131](https://github.com/choatej/ESOExporter/issues/131)) ([41f2aef](https://github.com/choatej/ESOExporter/commit/41f2aefaf039cf0306602fb0216e46cfbfd167d1))

## [0.1.1](https://github.com/choatej/ESOExporter/compare/v0.1.0...v0.1.1) (2026-12-27)


### Features

* add the ESOExporter logo to the viewer, settings screen and README ([#128](https://github.com/choatej/ESOExporter/issues/128)) ([607327a](https://github.com/choatej/ESOExporter/commit/607327a9f86e9ded2e92282ddf603d82975da9e3))
* **addon:** open the converter from the settings screen ([#125](https://github.com/choatej/ESOExporter/issues/125)) ([8db32f2](https://github.com/choatej/ESOExporter/commit/8db32f255771f4275bf193a71a799d844d7b0d07))
* lay out the Markdown view for reading, with item level and quality ([#127](https://github.com/choatej/ESOExporter/issues/127)) ([9daa6e8](https://github.com/choatej/ESOExporter/commit/9daa6e8c310ce455223018beefb51014925a631c))
* show the view as HTML in the viewer, with an HTML download ([#129](https://github.com/choatej/ESOExporter/issues/129)) ([85c2f6d](https://github.com/choatej/ESOExporter/commit/85c2f6dd639803a3e0a76f1e1e723d855f53fcb4))

## 0.1.0 (2026-12-26)

The first release, 0.1.0, is an **alpha**. Checked in game on Windows, on API 101051 (game 12.1.7).
Not yet checked on Steam Deck, Linux or macOS, nor the viewer in Safari.

### Added

- **The add-on** exports character and account data to its own SavedVariables file,
  `ESOExporterData.lua`, as raw ids with the game's names for them:
  - identity, stats and advanced stats, skills and skill bars, champion points, worn gear,
    quickslots, radial wheels and active effects;
  - currencies, the backpack, bank, craft bag, house storage and furnishing vault;
  - achievements, collectibles, titles and antiquities;
  - crafting knowledge, experience and quests;
  - guild memberships, houses, companions and Alliance War rank.
- A settings screen with a checkbox for every group and topic, the Default, Everything and
  ESO-Hub build presets, and a "Save and reload" button. It needs LibAddonMenu-2.0, which is
  optional; LibAsync, also optional, spreads a save across frames.
- `/esoexport` (or `/eox`) with `help`, `save`, `status`, `names` and `clear`.
- House storage and the furnishing vault are saved by themselves in a house you own, when switched on.
- A login reminder about stored data, and optional auto-clear after 7 or 30 days.
- One export file holds one server's and one game account's data.
- **The viewer**, one HTML file that runs in a browser and uploads nothing: a Markdown view of each
  character, JSON and Markdown downloads, redaction and ESO-Hub Build Editor links.
- **`esoexport`**, a Python command line with the same outputs.
- **`LibExportStore`**, the library that splits and sanitizes data so SavedVariables can hold it.
- A [user guide](https://github.com/choatej/ESOExporter/blob/main/docs/USER_GUIDE.md): install, save, open, share safely and troubleshoot.

The add-on is in English only.
