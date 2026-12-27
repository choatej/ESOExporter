# Roadmap

Releases and ideas beyond the one being worked on, in likely order and not as a schedule. The
current effort, with its pull requests and next step, is in [PROJECT_PLAN.md](PROJECT_PLAN.md);
finished work is in [HISTORY.md](HISTORY.md).

When the current effort ships, move the next milestone from here into the plan and give its planned
pull requests rows there. The numbering continues from the 0.1.0 milestones.

| Milestone | Name | Needs |
|---|---|---|
| M9 | Ease of use | none |
| M10 | Internationalization and localization | the ESOUI listing (M8) |

## API 101052

Expected to release in Update 52 on 19 January 2027. It is not tied to a milestone; the plan for
supporting it is in [PLAN_101052.md](PLAN_101052.md)
([issue #96](https://github.com/choatej/ESOExporter/issues/96)).

## M9: Ease of use

Fewer steps between playing and reading the export. Not a release gate.

*Exit:* a user goes from the game to the viewer without looking for a file, and can choose the
rich view.

- An opt-in save of the light topics at logout (`EVENT_PLAYER_DEACTIVATED`). *(Verify that a save
  made there reaches the file.)* It never drops another server's or account's export.
- A launcher, shipped with the GitHub release, that finds the SavedVariables file and opens the
  viewer with it loaded, through the page's `preloaded` slot. Windows first. The page it writes
  holds the user's data, so it must say so and offer redaction. It must not run at sign-in or in
  the background. CI tests it on Windows and the user guide covers it.
- Rich output, as an option: links for items, sets and skills, emojis and a richer layout, in both
  post-processors, whose output stays identical. The lean view stays. Choose the sites the links go
  to when the work starts. CharacterMarkdown's link builders are a reference; port only what
  `git log` shows is the maintainer's own.
- Quickslot wheel entries to save and reload without typing, for Steam Deck, ROG Ally and other
  controller players ([notes](#quickslot-wheel)).
- Investigate LibGamepad for the settings screen with a controller ([notes](#libgamepad)).
- To consider: compare exports over time or between characters.
- To consider: make a warning such as "dropped the stored export" harder to miss.

### Quickslot wheel

[LibRadialMenu](https://www.esoui.com/downloads/info4297-LibRadialMenu-ConsoleLibrary.html) gives
add-ons their own radial wheel, apart from the game's quickslots. It offers only what add-ons
register, not arbitrary slash commands.

- Add `LibRadialMenu` to `## OptionalDependsOn`. Without it nothing changes.
- On `EVENT_PLAYER_ACTIVATED`, once, if the `LibRadialMenu` global exists, call
  `RegisterAddon(id, displayName)`, then
  `RegisterEntry(id, name, entryId, iconPath, callback, tooltip)` for each entry. These signatures
  come from another add-on's calls; confirm them in the library's source.
- Entries call the add-on's functions, not slash commands: save (`Exporter.Save({})`), save and
  reload (`Exporter.SaveAndReload`), and reload (`ReloadUI("ingame")`). Saving one group, such as
  `character`, can come later.
- Test the registration offline with a stub library, and add a line to the user guide.
- Verify in game, in gamepad mode on a handheld: the wheel opens, each entry works, and the chat
  reply is readable. A user comment on ESOUI reported an error on switching to the library's wheel;
  check that first.
- The settings screen could not be reached with a controller (2026-12-27), so consider doing this
  sooner.

### LibGamepad

[LibGamepad](https://www.esoui.com/downloads/info4441-LibGamepad.html) says it makes LibAddonMenu
panels usable in gamepad mode, with no change to the add-ons that register them. Untried. As read on
2026-12-27: version 1.0.8 for game 11.3.0, no license stated, and its author does not expect it to
last (LibVotan may replace it).

- Verify in game, with both its folders (`LibGamepad`, `LibGamepadLAM`) on: the panel opens, and the
  preset, checkboxes, submenus and buttons work, including the confirmation before removing exports.
- If it works, name it in the user guide as something controller players can try. It does not need a
  manifest entry.

## M10: Internationalization and localization

*Exit:* a user of a chosen language sees the add-on and the viewer in it.

- Move user-facing text in the add-on and the post-processors into string tables.
- Translate into the languages chosen at the start, including names for ids in the reader's
  language, and decide whether `meta` should record the game client's language.
- Decide what of the user guide and the listing is translated, and who reviews translations.

## Not scheduled

- Topics not yet exported: outfit selection, guild nameplate, Alliance War veterancy
  (`GetUnitVeterancyRank` and the `GetCurrentVeterancySeason...` functions), riding, armory builds,
  outfit styles, DLC access, world progress, location and item set collections.
- Build-site formats beyond ESO-Hub.
- Publishing `LibExportStore` on its own, once a second consumer exists or its API is stable.
- ESOUI upload automation and release candidates.
- A launcher for macOS and Linux.
- Asking ESOUI for an exception to ship the viewer in the add-on's download.

## Planned pull requests

| Milestone | Title |
|---|---|
| M9 | Opt-in save of the light topics at logout (`feat/logout-save`) |
| M9 | Launcher that opens the viewer with the saved data (`feat/launcher`) |
| M9 | Optional rich output: links, emojis and layout (`feat/rich-output`) |
| M9 | Save and reload from a quickslot wheel (`feat/radial-menu`) |
| M10 | String tables in the add-on and post-processors (`feat/i18n`) |
| M10 | Translations and translated names (`feat/l10n`) |

## Open decisions

- UESP's build format: only after asking UESP ([BUILD_SITE_FORMATS.md](BUILD_SITE_FORMATS.md)).
