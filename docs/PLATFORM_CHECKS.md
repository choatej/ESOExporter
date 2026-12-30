# Platform support checklist

The checks to finish before ESOExporter is listed on ESOUI (milestone M8, see the
[plan](PROJECT_PLAN.md)). The release-by-release checks of what the add-on saves are in
[IN_GAME_CHECKS.md](IN_GAME_CHECKS.md).

For each run, record the system, how the game was installed (ZOS launcher or Steam), the game
version, the add-on version and the result. A failed or skipped item stays unticked, with a note.
Results can name your characters, so keep them and any file copies in the git-ignored `.local/`.

## On every system the game runs on

Run this block once each on Windows, Steam Deck, Linux (Proton) and macOS. Install from the release
zip, as a user would, not with `task deploy`.

| Check | Windows | Steam Deck | Linux | macOS |
|---|---|---|---|---|
| The zip unzips into `AddOns` as three folders | | | | |
| The add-on list shows all three, with no errors at login | | | ✓ | ✓ |
| The settings screen opens, and a preset and checkboxes work | | | ✓ | ✓ |
| **Save and reload** writes `SavedVariables/ESOExporterData.lua` | | | ✓ | ✓ |
| `/eox save`, `/eox status` and `/eox help` work | | | ✓ | ✓ |
| The game folder matches the [user guide](USER_GUIDE.md) | | | ✓ | ✓ |
| The viewer loads the file, and the downloads and **Copy Markdown** work | | | ✓ | ✓ |
| **Open in ESO-Hub** opens the build | | | ✓ | ✓ |
| Without LibAddonMenu, the hint appears once and the commands work | | | ✓ | ✓ |

Runs recorded:

- **Linux** (2026-12-27): Steam, game 12.1.7 (API 101051), a build from before 0.2.0 installed with
  `task deploy`; no problems. The release zip row needs an install from the zip. The build may
  predate LibAsync becoming required
  ([#135](https://github.com/choatej/ESOExporter/pull/135)).

- **macOS** (2026-12-30): a build installed with `task deploy`; all rows run passed, with the
  developer setup and the viewer and command line checks below. The release zip row needs an
  install from the zip. How the game was installed, its version and the add-on version were not
  recorded.

## Controller and gamepad mode

On Windows with a controller, and again on the Steam Deck. Do these without touching the mouse or
keyboard, and note where you had to.

| Check | Windows | Steam Deck |
|---|---|---|
| The game is in gamepad mode | | |
| The add-on loads with no errors | | |
| The ESOExporter settings screen can be found and opened | | |
| Every control can be reached and changed, including **Save and reload** | | |
| If there is no settings screen: `/eox save` can be typed with the on-screen or physical keyboard | | |
| Chat lines from the add-on are readable | | |

The LibAddonMenu panel could not be reached with a controller (2026-12-27). Whether
[LibGamepad](ROADMAP.md#libgamepad) helps is not yet tried.
If it fails, the plan's fallback is a small custom panel.

### What a controller on Windows covers

A Bluetooth controller is enough for the Windows column. The checks are about the game's gamepad
interface, not about how the controller is connected.

- An Xbox controller is the simplest choice: the game reads XInput. A PlayStation controller may
  need native support or Steam Input, so a problem with one may not be the add-on's.
- If the game does not see the controller over Bluetooth, use a cable. That is not a finding.
- It does **not** cover the Steam Deck: Proton, the folder paths, the small screen, the built-in
  controls and the on-screen keyboard need a Deck or another Linux handheld.

## Where the answers are unknown

- [x] macOS: the game folder is `~/Documents/Elder Scrolls Online/live`.
- [ ] Linux: the Proton prefix path in [DEVELOPMENT.md](DEVELOPMENT.md), for native Steam, and
      Flatpak Steam if available.
- [ ] Public test server: which SavedVariables folder it uses.
- [ ] Public test server: what `GetWorldName()` returns (`/script d(GetWorldName())`).

## Viewer and command line

| Check | Windows | Linux | macOS |
|---|---|---|---|
| Viewer in Firefox or a Chromium browser, hosted and downloaded copies | | | ✓ |
| Viewer in Safari | n/a | n/a | ✓ |
| The wheel installs with `uv tool install`, and `esoexport` converts a real file | | | ✓ |
| A character name with non-ASCII letters reads correctly | | | ✓ |

## Developer setup

For a fresh clone on macOS, native Windows and WSL 2.

| Check | macOS | Windows | WSL 2 |
|---|---|---|---|
| `tools/dev-setup.sh` reports what is missing, correctly | ✓ | | |
| `task check` passes | ✓ | | |
| `lua5.1 tests/lua/run.lua` passes | ✓ | | |
| `task deploy -- --dry-run` finds the game folder | ✓ | | |
| With `ESO_LIVE_DIR` set to a folder with no `AddOns`, deploy says so or creates it | ✓ | | |

The setup and deploy tools are bash scripts, so native Windows is expected to fail until they are
ported.
