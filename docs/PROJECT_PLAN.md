# Project plan

Status: **draft.** This is the delivery order, not a schedule: no dates, because
the work is done at the maintainer's pace. How the system fits together is in
[ARCHITECTURE.md](ARCHITECTURE.md). Update this file in the pull request that
completes or changes a row of the pull request roadmap.

## Working agreements

- Everything reaches `main` through a pull request, squash-merged. `main` is
  protected.
- Small pull requests. A pull request that depends on an unmerged one is
  **stacked** on its branch; see "Stacked pull requests" in
  [CONTRIBUTING.md](../CONTRIBUTING.md).
- Every code pull request carries its own tests, and in-game behaviour is
  verified in game and noted in the pull request.
- Real SavedVariables files and personal data never enter the repository. Only
  scrubbed fixtures do.
- Deploy to the game with `task deploy`, not by ad hoc copying.

## Milestones

Each milestone has an exit condition. A milestone is done when its condition is
met and its pull requests are merged.

### M0: Foundation

- Scaffold, license, contribution workflow, issue and PR templates.
- Architecture and plan documents.
- Developer tooling: StyLua, Luacheck, offline Lua test runner, task runner.
*Exit:* `task check` passes locally on a clean checkout.

### M1: Export library and schema v1

- `LibExportStore`: sanitize, split and join, put and remove, summarize, with
  tests (including a property test that no stored string reaches 2000 characters).
- Schema v1: storage envelope, entry shape, `meta`, and the `$parts` convention.
- Topic tree v1 (`tree.json`) with the starting topic catalog.
- A first fixture. It is hand-built to the schema, because no add-on output exists
  yet; it is replaced by scrubbed real output once M2 produces some.

*Exit:* the library passes its tests under LuaJIT, and the schema validates the
fixture.

### M2: Add-on skeleton

- Manifest with the live API version, namespace, safe-call and logging helpers.
- Topic registry and runner.
- First extractor (character identity) and a working `save` command.
- Deployed to the game and verified through a real `/reloadui` round trip.

*Exit:* a real SavedVariables file is produced in game and validates against the
schema.

### M3: First extractors

Character, stats, equipment, skills and skill bars, champion points. Async
extraction under LibAsync. Extractors tested against stubbed game functions and
checked in game.

These are also the topics a shared build needs. To export everything the ESO-Hub Build Editor
format takes ([BUILD_SITE_FORMATS.md](BUILD_SITE_FORMATS.md)), the skills extractor carries
scribed skills' script ids on the bars, identity carries the group role, and one more topic
records the active effects at save time (mundus, food, vampire or werewolf) as raw ability ids.

*Exit:* a real character exports these topics without errors and within a
reasonable time and size.

### M4: Settings and reminders

- In-game settings screen driven by the topic tree, with fine-grained control: every group
  and topic can be switched on or off on its own.
- Presets (named starting points) that a user can pick and then diverge from node by node.
  Their design is deferred to this milestone; see "Presets" in the open decisions. Besides
  general presets, there is one per supported build-site format that selects exactly the
  topics it needs, starting with ESO-Hub ([BUILD_SITE_FORMATS.md](BUILD_SITE_FORMATS.md)).
- Saved selection, applied by a no-argument `save`.
- Login reminder about stored exports, and clear.

*Exit:* a user can configure and run an export without typing any command
arguments, on desktop and on Steam Deck.

### M5: Python post-processor

Port the existing Python tools, adapt them to schema v1, and test them against the
golden fixtures. The shared data models are not ported by hand: this milestone adds the
Python model generator (schema to `TypedDict`s, generated when needed and not committed).
Output: normalized JSON
and a lean Markdown view, then build-site formats: first the ESO-Hub Build Editor import link
(raw ids only, so no name resolution), see [BUILD_SITE_FORMATS.md](BUILD_SITE_FORMATS.md).

*Exit:* the fixture from M2 or M3 converts to the expected outputs, and CI generates the
models from the schema before type checking and testing.

### M6: Default post-processor

TypeScript, built into one self-contained HTML file: browser-based, local, no installation.
Same fixtures and the same normalized model as the Python tool. Its data models come from its
own generator over the same schema, so only the parser, name resolution and
interface are written by hand. It offers the same build-site formats as the Python tool, for
example an "Open in ESO-Hub" button. The single file keeps a slot where a launcher can put the
SavedVariables text in (M9), so the viewer can open with the data already loaded.

*Exit:* both post-processors produce identical normalized output for every
fixture.

### M7: Remaining extractors

Inventory, achievements, collectibles, crafting knowledge, antiquities,
progression, currency, quests, housing, guilds, PvP, companions, titles, and
others as the tree grows. Heavy topics stay opt-in. Topics are added one pull
request at a time. Because every extractor calls new game functions, a local check comes early in
the milestone: each game name declared in `.luacheckrc` must appear in the API documentation (which
is git-ignored, so the check cannot run in CI).

*Exit:* the topic catalog in `tree.json` has an extractor, a schema, a fixture
and a post-processor mapping for each entry.

### M7.5: Close-out before release

What the extractors and tooling still owe, found by a review of the whole project (2026-12-13),
that is neither release work (M8) nor ease of use (M9).

- **Names for ids.** The outputs show raw ids ("Race id: 3", tables of bare stat ids), which makes
  the Markdown view hard to read and leaves an AI agent to guess. M5 put this off and no row held
  it. Decide the approach first (open decision 12), then do it in both post-processors. The user
  guide (M8) depends on the result.
- **In-game checks.** Close every item in the list below, or record why it cannot be checked (no
  such character, for example). Fix what they find.
- **Settings notes.** Without LibAddonMenu there is no settings screen and nothing says why (open
  decision 13). Say on the heavy topics that they make the file large.
- **TypeScript lint and format.** Done: Prettier and ESLint are in `task check` and CI.
- **Required checks.** Done: `typescript`, `markdown` and `dependency-review` are in the "main
  checks" ruleset (seen 2026-12-15; open decision 14).

In-game checks to close (gathered from the check record below; ESO-Hub, browser and platform checks
are in "Confirm before release"). Round 1 of [IN_GAME_CHECKS.md](IN_GAME_CHECKS.md), parts A to C,
was done on 2026-12-19 (API 101051, 12.1.7).

- [x] The M7 fixes: default nicknames are left out, a save outside a house keeps the house storage,
  and a save with no companion keeps the last one. (2026-12-19: nicknames given to a mount, a pet and
  a house were exported and no others; companions cannot be renamed.)
- [x] Whether a wayshrine loading screen writes the export file without `/reloadui`. It does not
  (2026-12-18: after a save and wayshrine travel, the file was still the one written by the reload
  before the save, a few minutes later).
- [x] The furnishing vault reads outside a house, and the bank reads away from a banker.
  (2026-12-15: the bank does, the vault does not; it became its own topic in #82, checked in game
  2026-12-18, see below.)
- [x] An Everything save: how long it takes, whether the game hitches, and what a large file does to
  load time. (2026-12-19: once the names are stored, a save takes under a second with no hitch; 36
  topics saved and 2 kept, away from a house. A character loaded in 30 and 25 seconds with an 18 MB
  file and in 21 and 23 seconds after a clear: perhaps a few seconds, from two tries each.)
- [x] Against the game's own screens: achievement points, which lore category is the crafting
  motifs, antiquity leads and whether antiquities are per character, house ids beyond the primary
  house. (2026-12-18: the 19445 achievement points match; lore category 4 is "Crafting Motifs";
  antiquities and leads are account-wide. 2026-12-19: 23 houses and two further house ids match.)
- [x] Trait research in progress, a worn title, and a group role of none (2026-12-15: both seen;
  the role cannot be unset in the game, so there is nothing more to check there).
- [x] An empty champion bar (2026-12-19: no slots, nothing spent). The locked champion system is
  closed unchecked, see below.
- [x] The overload and werewolf skill bars, and the werewolf effect. (2026-12-18: the werewolf bar
  and effect. 2026-12-19: with Overload active `GetActiveHotbarCategory` is 0, so there is no
  separate bar.)
- [x] Which collectible `categoryType` 8 is (Assistant, by the export's `collectible_categories` names,
  2026-12-15).
- [x] The food and vampire stage effect ids, confirmed by name (2026-12-19: vampire stages 1 to 4 are
  135397, 135399, 135400 and 135402. Two foods (61259, 68411) and a drink (84731) were clickable
  bonus effects; the experience scroll (66776) was not clickable).
- [x] Names (ARCHITECTURE.md 4.4). (2026-12-19: identity, stats, gear and skill bar names match the
  game, as do lore books, achievements, champion stars and a quest; another character's recipes are
  named; no name table is empty. The 26 advanced stat types outside the game's panel show as ids,
  and ship that way. Ten unlearned recipes have no name. A campaign name, Gray Host for id 102, was
  read once a home campaign was set.)
- [x] Alliance War rank. (2026-12-19: the export's rank 0, 0 points and no home campaign were right.
  The 1756 of 9897 in the PVP tab's tooltip is veterancy progress, a separate system that no topic
  exports.)
- [x] Auto-clear removes exports older than its limit. (2026-12-19: with one of 26 entries
  backdated, the 7 day limit removed that one and kept 25.)
- [x] Character ids are stable and unique, and every global in `## SavedVariables` is written to the
  add-on's one file. (2026-12-19, from the export file.)

Closed unchecked, to revisit if the chance comes (decided 2026-12-19):

- A character with the champion system locked: it opens for the whole account; covered offline.
- A second save being refused while one runs: a save ends too fast to try; covered offline.
- The number of antiquity leads: the game shows only "over 100".

*Exit:* the outputs name what they show (or the maintainer has chosen to ship ids and the outputs
and guide say so), every check above is ticked or explained, and TypeScript is linted in CI.

### M8: First release

- Packaging, versioning and changelog (see [CI_AND_RELEASES.md](CI_AND_RELEASES.md)). Another
  project's release steps are worth reading first ([RELATED_PROJECTS.md](RELATED_PROJECTS.md)).
- The security scans gate the release (see "Security and supply chain" there).
- ESOUI listing and a CI release workflow. The ZIP ships `LICENSE`, as many
  published add-ons do; if the upload is rejected for it, use a comment-only `license.lua` that no
  manifest lists. Describe any other non-code file (changelog, `LibExportStore/README.md`) in the
  listing, and check that the listing may link to the web tool.
- If it may, link to the download from the listing's description and from the settings screen, so a
  user can find the post-processor without knowing about GitHub.
- User documentation, which also gates the release (decided 2026-12-13): no release until the
  guide is written and matches what is being released.
  - Usage: install, configure, export, post-process, clear. Say where the export file is
    (`SavedVariables/ESOExporterData.lua`), since chat no longer names it, and list the commands as
    `/eox help` does.
  - What to do with the data:
    - where to upload it (ESO-Hub; other sites only once supported);
    - how to use the hosted viewer;
    - tips on sharing an export with an AI agent, and how to ask the agent about it;
    - what an export says about you, and redacting it before sharing.
  - Screenshots also gate the release (decided 2026-12-20): no release until the guide carries them.
    They live in `docs/images/` as PNG, each under about 200 KB, cropped to the
    relevant part and readable at page width, with alt text and a caption. Must have:
    1. the settings screen (preset, topic groups, **Save and reload**), with the large topics visible;
    2. the viewer with a loaded, redacted export (file picker, Markdown view, downloads, ESO-Hub
       link and language box, Redact);
    3. the viewer before a file is loaded.

    Should have: the chat output of `/eox save` and `/eox status`; the character-select add-ons list
    with the three folders ticked; `SavedVariables` showing `ESOExporterData.lua` beside
    `ESOExporterSettings.lua`; the ESO-Hub Build Editor with an imported link; redaction before and
    after. Skip the command line (a code block is clearer) and gamepad mode (unchecked).
    They must show no real character, account or guild names, no Windows user name in a path, and
    come from a scrubbed fixture or a throwaway character. The viewer ones can come from a fixture
    through the headless Chromium setup the browser tests use. Check that `task package` and the
    Markdown lint accept the images and that the links survive in the release files.
- A topic list, which also gates the release (added 2026-12-25). Done (`docs/topic-list`):
  [TOPICS.md](TOPICS.md), linked from the guide, is generated from
  [`tree.json`](../schema/v1/tree.json) by `tools/scripts/gen_topics_doc.py`, and a test fails when
  it is out of date (decided 2026-12-25).
- Topic selection in the Python command line (added 2026-12-25; wanted, but does not gate the
  release). The guide tells a user to give an AI assistant only what the question needs, so
  `esoexport` should take a list of topics and write only those. Proposed: the same ids as
  `/eox save`, a group covering everything under it; an id that does not exist is an error; a topic
  that the file does not hold is warned about and the rest are written, and it is an error when
  none are left. To decide when the work starts: the option's syntax, how it applies to the ESO-Hub
  link, and whether the viewer gets the same choice.
- Clearer clearing. Done (`feat/clear-scope`): `/eox clear all` removes everything in the export
  file (every character and the account data), `/eox clear character` only this character's export,
  and a bare `/eox clear` removes nothing and names both (decided 2026-12-20: a bare `save` covers
  only the current character, so a bare `clear` must not reach further). There is no per-server
  scope, since a file holds one server's data. The button's warning and the bare `clear` reply say
  what is removed and that settings and downloaded files are kept; other chat lines are kept short
  (`feat/brief-messages`, decided 2026-12-20).
- Platform support, before the ESOUI listing. It was to come before the first release (decided
  2026-12-13); since 2026-12-26, 0.1.0 goes out first as an alpha GitHub pre-release:
  - In-game checks on Steam Deck, Linux and macOS, including the deferred gamepad-mode check of the
    settings screen.
  - A repository that is friendly to developers on macOS and Windows, both native Windows and
    WSL 2 (the maintainer has a Mac to test on): find and remove the Linux assumptions.
    Known places to start: the setup and deploy tools are bash scripts, Windows is supported only
    through WSL 2, the macOS paths are untested, and `tools/deploy.sh` ignores an `ESO_LIVE_DIR`
    that has no `AddOns` folder. Proposed: port the scripts to Python rather than keep PowerShell
    copies, and try the Lua tools on native Windows first.
  - Which SavedVariables folder the public test server uses, and what `GetWorldName` returns there
    (moved from M7.5 on 2026-12-19; the test server is not installed).
- ESOUI topic and badges added to the repository once the listing exists.
- A Python package that works once installed. Done (`feat/packaging`): the built wheel holds the
  schema and models, the `package` job installs it and converts a fixture, and the package's
  README and metadata no longer assume a checkout. The add-on zip is built by the same script.
- The manifest checks in [CI_AND_RELEASES.md](CI_AND_RELEASES.md): the `## APIVersion` floor and
  known `## DependsOn` names are done (`feat/packaging`); `## AddOnVersion` matching `## Version`
  is done (`ci/release-please`).
- Both post-processors report their version (`esoexport --version`, a line at the foot of the page),
  which the bug template already asks for. Done (`feat/version-reporting`).
- Publish the viewer to GitHub Pages from the release. Done (`ci/pages`): `pages.yml` deploys the
  release's own viewer, and the guide describes the hosted copy.
- Bring the existing docs up to date for release. Done (`docs/release-cleanup`): `CHANGELOG.md` (statements that are no longer
  true, and what the 0.1.0 notes say), `README.md`, `CONTRIBUTING.md` ("planned" layout,
  "pre-alpha"), `SECURITY.md` (supported versions), `ARCHITECTURE.md` (status, answered open
  questions, *(verify)* marks settled by M7.5).
- The listing and the user guide say that the add-on is English only for now (M10), and that
  LibAddonMenu and LibAsync are optional downloads.
- One-time setup, the maintainer's to do: the PyPI trusted publisher and its `pypi` environment,
  GitHub Pages, the release pull request token, and the first ESOUI listing.

*Exit:* v0.1.0 installable from ESOUI.

### M9: Ease of use

Fewer steps between playing and reading the export. Not a release gate.

- An opt-in save of the light topics at logout (`EVENT_PLAYER_DEACTIVATED`), so an export does not
  have to be remembered. *(Verify that a save made there reaches the file.)*
- A launcher, shipped with the GitHub release, that finds the SavedVariables file and opens the
  viewer with it loaded. Windows first. The page it writes holds the user's data, so it must say so
  and offer redaction. It must not run at sign-in or in the background.
- To consider: compare several exports over time, or several characters, in the post-processor.
- To consider: make a warning such as "dropped the stored export" harder to miss. Login messages can
  push it out of view.
- The logout save follows the rule of the house storage save: it never drops another server's or
  account's export.
- The release workflow attaches the launcher, CI tests it on Windows, and the user guide covers it
  and the logout save.

- Rich output, as an option: links for items, sets, skills and the like, emojis and a richer layout,
  in both post-processors, whose output stays identical. The lean view stays, since emojis and URLs
  are noise when an export is pasted into an AI agent. Needs the names from M7.5. Choose the sites
  the links go to when the work starts. CharacterMarkdown's link builders are a reference; port only
  what `git log` shows is the maintainer's own.

*Exit:* a user goes from the game to the viewer without looking for a file, and can choose the rich
view.

### M10: Internationalization and localization

Added 2026-12-13. After the first release; until then everything is English.

- Internationalization: move the add-on's user-facing text (settings screen, topic labels, presets,
  chat lines) and the post-processors' (page, Markdown view, messages) into string tables.
- Localization: translations for the languages chosen at the start of the milestone, including
  names for ids (M7.5) in the reader's language, and decide whether `meta` should record the game
  client's language.
- Decide what of the user guide and the ESOUI listing is translated, and who reviews translations.

*Exit:* a user of a chosen language sees the add-on and the viewer in it.

### Not scheduled

Accounted for, with no milestone. Move one into a milestone when it is wanted.

- Outfit selection and guild nameplate: no topic has them (seen as unexported on 2026-12-15).
- Alliance War veterancy (season, rank and progress): no topic has it (seen on 2026-12-19). The API
  has `GetUnitVeterancyRank` and the `GetCurrentVeterancySeason...` functions.
- Extractors for riding, armory builds, outfit styles, DLC access, world progress, location and item
  set collections (put off at M7).
- Build-site formats beyond ESO-Hub (open decision 10).
- Publishing `LibExportStore` on its own (once a second consumer exists or the API is stable) and
  its final name (open decision 1).
- ESOUI upload automation and release candidates, if wanted
  ([CI_AND_RELEASES.md](CI_AND_RELEASES.md)).
- A launcher for macOS and Linux (M9 does Windows first).
- Asking ESOUI for an exception to ship the viewer in the add-on's download (open decision 3).

### Ideas from Fury's Character Tracker

M7 to M9 take ideas from reading
[Fury's Character Tracker](https://github.com/AlbertHoffpauir/FurysCharacterTracker) (2026-12-13):
the launcher and its data slot, the download link, saving without being asked, one button to save
and reload (done ahead of M9), the API documentation check, and history over time. Its license (PolyForm
Noncommercial) does not allow using its code here. Not taken: a board inside the game or formatting
there, which are non-goals, and running the SavedVariables file as Lua (ours is parsed).

## Order and dependencies

- M0, M1, M2, M3 run in that order. Housekeeping pull requests (CI, docs, handoff)
  belong to no milestone and can land at any point.
- M4 (settings), M5 (Python), and M7 (remaining extractors) can all start once
  M3 is done. M5 only needs real output from M2 or M3.
- M6 (default post-processor) follows M5, because it reuses its fixtures and model.
- M7.5 (close-out) follows M7.
- M8 (release) needs M4, M6 and M7.5 (which follows M7).
- M9 (ease of use) needs M6, and its rich output needs the names from M7.5. Its parts are
  independent and do not hold up M8.
- M10 (i18n and l10n) follows M8.

## Pull request roadmap

### Milestone status

Milestones are listed in order. "Needs" is what must be done before the milestone starts;
see "Order and dependencies" above.

| Milestone | Name | Needs | State | Milestone pull requests |
|---|---|---|---|---|
| M0 | Foundation | none | done | [#1](https://github.com/choatej/ESOExporter/pull/1), [#2](https://github.com/choatej/ESOExporter/pull/2), [#3](https://github.com/choatej/ESOExporter/pull/3) |
| M1 | Export library and schema v1 | M0 | done | [#4](https://github.com/choatej/ESOExporter/pull/4), [#7](https://github.com/choatej/ESOExporter/pull/7), [#14](https://github.com/choatej/ESOExporter/pull/14) |
| M2 | Add-on skeleton | M1 | done | [#15](https://github.com/choatej/ESOExporter/pull/15), [#18](https://github.com/choatej/ESOExporter/pull/18) |
| M3 | First extractors | M2 | done | [#20](https://github.com/choatej/ESOExporter/pull/20), [#23](https://github.com/choatej/ESOExporter/pull/23), [#24](https://github.com/choatej/ESOExporter/pull/24), [#27](https://github.com/choatej/ESOExporter/pull/27), [#28](https://github.com/choatej/ESOExporter/pull/28), [#29](https://github.com/choatej/ESOExporter/pull/29), [#31](https://github.com/choatej/ESOExporter/pull/31), [#32](https://github.com/choatej/ESOExporter/pull/32), [#33](https://github.com/choatej/ESOExporter/pull/33), [#36](https://github.com/choatej/ESOExporter/pull/36) |
| M4 | Settings and reminders | M3 | done | [#38](https://github.com/choatej/ESOExporter/pull/38), [#40](https://github.com/choatej/ESOExporter/pull/40), [#41](https://github.com/choatej/ESOExporter/pull/41), [#42](https://github.com/choatej/ESOExporter/pull/42), [#43](https://github.com/choatej/ESOExporter/pull/43), [#45](https://github.com/choatej/ESOExporter/pull/45), [#64](https://github.com/choatej/ESOExporter/pull/64) |
| M5 | Python post-processor | real output from M2 or M3 | done | [#47](https://github.com/choatej/ESOExporter/pull/47), [#48](https://github.com/choatej/ESOExporter/pull/48), [#53](https://github.com/choatej/ESOExporter/pull/53), [#55](https://github.com/choatej/ESOExporter/pull/55) |
| M6 | Default post-processor | M5 | done | [#56](https://github.com/choatej/ESOExporter/pull/56), [#57](https://github.com/choatej/ESOExporter/pull/57), [#58](https://github.com/choatej/ESOExporter/pull/58), [#67](https://github.com/choatej/ESOExporter/pull/67) |
| M7 | Remaining extractors | M3 | done | [#69](https://github.com/choatej/ESOExporter/pull/69), [#70](https://github.com/choatej/ESOExporter/pull/70), [#71](https://github.com/choatej/ESOExporter/pull/71), [#72](https://github.com/choatej/ESOExporter/pull/72), [#73](https://github.com/choatej/ESOExporter/pull/73), [#74](https://github.com/choatej/ESOExporter/pull/74), [#77](https://github.com/choatej/ESOExporter/pull/77) |
| M7.5 | Close-out before release | M7 | done | [#79](https://github.com/choatej/ESOExporter/pull/79), [#81](https://github.com/choatej/ESOExporter/pull/81), [#82](https://github.com/choatej/ESOExporter/pull/82), [#84](https://github.com/choatej/ESOExporter/pull/84), [#85](https://github.com/choatej/ESOExporter/pull/85), [#86](https://github.com/choatej/ESOExporter/pull/86), [#88](https://github.com/choatej/ESOExporter/pull/88), [#89](https://github.com/choatej/ESOExporter/pull/89) |
| M8 | First release | M4, M6, M7.5 | in progress | [#90](https://github.com/choatej/ESOExporter/pull/90), [#91](https://github.com/choatej/ESOExporter/pull/91), [#93](https://github.com/choatej/ESOExporter/pull/93), [#94](https://github.com/choatej/ESOExporter/pull/94), [#95](https://github.com/choatej/ESOExporter/pull/95), [#97](https://github.com/choatej/ESOExporter/pull/97), [#98](https://github.com/choatej/ESOExporter/pull/98), [#103](https://github.com/choatej/ESOExporter/pull/103), [#106](https://github.com/choatej/ESOExporter/pull/106), [#107](https://github.com/choatej/ESOExporter/pull/107), [#108](https://github.com/choatej/ESOExporter/pull/108), [#111](https://github.com/choatej/ESOExporter/pull/111), [#110](https://github.com/choatej/ESOExporter/pull/110), [#116](https://github.com/choatej/ESOExporter/pull/116), [#117](https://github.com/choatej/ESOExporter/pull/117) |
| M9 | Ease of use | M6, M7.5 for rich output | not started | |
| M10 | Internationalization and localization | M8 | not started | |

M4, M5 and M7 are independent of each other, so their rows below are in milestone
order, not delivery order.

### Pull requests

Every pull request is a row, with a link once it exists. Planned work has no number
until its pull request is opened; the pull request that opens it fills the number in.
Rows for M3 to M10 are an outline and are split or merged when the milestone starts.
A branch name is shown for planned work so it can be found; merged branches are deleted.

**Milestone work**, in milestone order. Rows within a milestone are in delivery order.

| PR | Title | Milestone | State |
|---|---|---|---|
| [#1](https://github.com/choatej/ESOExporter/pull/1) | Project scaffold and architecture notes | M0 | merged |
| [#2](https://github.com/choatej/ESOExporter/pull/2) | Architecture and project plan | M0 | merged |
| [#3](https://github.com/choatej/ESOExporter/pull/3) | Lua tooling and offline test runner | M0 | merged |
| [#4](https://github.com/choatej/ESOExporter/pull/4) | `LibExportStore` | M1 | merged |
| [#7](https://github.com/choatej/ESOExporter/pull/7) | Schema v1, a hand-built fixture, the Python project (uv), and the CI and release plan | M1 | merged |
| [#14](https://github.com/choatej/ESOExporter/pull/14) | Topic tree v1 and gate resolution | M1 | merged |
| [#15](https://github.com/choatej/ESOExporter/pull/15) | Add-on skeleton, data add-on, topic registry and runner | M2 | merged |
| [#18](https://github.com/choatej/ESOExporter/pull/18) | Character identity extractor, the first real output | M2 | merged |
| [#20](https://github.com/choatej/ESOExporter/pull/20) | Async extraction under LibAsync | M3 | merged |
| [#23](https://github.com/choatej/ESOExporter/pull/23) | LibAsync in-game check; end a save cleanly when a step raises | M3 | merged |
| [#24](https://github.com/choatej/ESOExporter/pull/24) | Stats extractors: resources (with attribute points), offense, defense | M3 | merged |
| [#27](https://github.com/choatej/ESOExporter/pull/27) | Advanced stats extractor | M3 | merged |
| [#28](https://github.com/choatej/ESOExporter/pull/28) | Equipment extractor | M3 | merged |
| [#29](https://github.com/choatej/ESOExporter/pull/29) | Skills and skill bars extractor, with scribing scripts | M3 | merged |
| [#32](https://github.com/choatej/ESOExporter/pull/32) | Wheels extractors: ally, memento, emote and tool, one topic each (`feat/topic-wheels`) | M3 | merged |
| [#31](https://github.com/choatej/ESOExporter/pull/31) | Champion points extractors | M3 | merged |
| [#33](https://github.com/choatej/ESOExporter/pull/33) | Active effects extractor (`feat/topic-effects`) | M3 | merged |
| [#36](https://github.com/choatej/ESOExporter/pull/36) | Group role in `character.identity` (`feat/identity-role`) | M3 | merged |
| [#38](https://github.com/choatej/ESOExporter/pull/38) | Settings screen driven by the topic tree (`feat/settings-panel`) | M4 | merged |
| [#40](https://github.com/choatej/ESOExporter/pull/40) | Saved selection and no-argument `save` (`feat/settings-selection`) | M4 | merged |
| [#41](https://github.com/choatej/ESOExporter/pull/41) | Presets, including one per build-site format (`feat/presets`) | M4 | merged |
| [#42](https://github.com/choatej/ESOExporter/pull/42) | Login reminder and clear (`feat/login-reminder`) | M4 | merged |
| [#43](https://github.com/choatej/ESOExporter/pull/43) | Fix settings lost on a UI reload (`fix/settings-global-name`) | M4 | merged |
| [#45](https://github.com/choatej/ESOExporter/pull/45) | Fix clear not clearing: leave an empty export, not nil (`fix/clear-empty-export`) | M4 | merged |
| [#64](https://github.com/choatej/ESOExporter/pull/64) | One "Save and reload" button in place of "Save now" and "Reload UI" (`feat/save-and-reload`) | M4 | merged |
| [#47](https://github.com/choatej/ESOExporter/pull/47) | Python model generator: `TypedDict`s from the schema, generated on demand (`feat/model-codegen`) | M5 | merged |
| [#48](https://github.com/choatej/ESOExporter/pull/48) | Python post-processor on the generated model; normalized JSON output (`feat/python-model`) | M5 | merged |
| [#53](https://github.com/choatej/ESOExporter/pull/53) | `esoexport` command, lean Markdown view and redaction (`feat/python-cli`) | M5 | merged |
| [#55](https://github.com/choatej/ESOExporter/pull/55) | ESO-Hub Build Editor import link (`feat/format-esohub`) | M5 | merged |
| [#56](https://github.com/choatej/ESOExporter/pull/56) | TypeScript data layer: model generator, SavedVariables parser, normalization (`feat/web-viewer`) | M6 | merged |
| [#57](https://github.com/choatej/ESOExporter/pull/57) | Outputs in TypeScript: Markdown view, ESO-Hub link, redaction (`feat/web-formats`) | M6 | merged |
| [#58](https://github.com/choatej/ESOExporter/pull/58) | Default post-processor: browser viewer page (`feat/web-page`) | M6 | merged |
| [#67](https://github.com/choatej/ESOExporter/pull/67) | Single-file build and headless browser test (`feat/web-packaging`) | M6 | merged |
| [#69](https://github.com/choatej/ESOExporter/pull/69) | Check the add-on's game names against the API documentation (`test/api-names`) | M7 | merged |
| [#70](https://github.com/choatej/ESOExporter/pull/70) | Currencies, backpack, bank and craft bag (`feat/topic-inventory`) | M7 | merged |
| [#71](https://github.com/choatej/ESOExporter/pull/71) | Achievements, collectibles, titles and antiquities (`feat/topic-collections`) | M7 | merged |
| [#72](https://github.com/choatej/ESOExporter/pull/72) | Crafting knowledge, progression and quests (`feat/topic-knowledge`) | M7 | merged |
| [#73](https://github.com/choatej/ESOExporter/pull/73) | Guilds, houses, companions and Alliance War (`feat/topic-social`) | M7 | merged |
| [#74](https://github.com/choatej/ESOExporter/pull/74) | In-game fixes, house storage topic and real fixtures (`fix/m7-in-game`) | M7 | merged |
| [#77](https://github.com/choatej/ESOExporter/pull/77) | Save house storage by itself in an owned house (`feat/house-autosave`) | M7 | merged |
| [#79](https://github.com/choatej/ESOExporter/pull/79) | Names for ids in the outputs (`feat/names`) | M7.5 | merged |
| [#84](https://github.com/choatej/ESOExporter/pull/84) | In-game checks and the fixes they need (`fix/in-game-checks`) | M7.5 | merged |
| [#81](https://github.com/choatej/ESOExporter/pull/81) | Settings notes: missing LibAddonMenu and large topics (`feat/settings-notes`) | M7.5 | merged |
| [#82](https://github.com/choatej/ESOExporter/pull/82) | The furnishing vault as its own topic, kept outside a house (`fix/vault-topic`) | M7.5 | merged |
| [#85](https://github.com/choatej/ESOExporter/pull/85) | TypeScript lint and format in `task check` and CI (`ci/typescript-lint`) | M7.5 | merged |
| [#86](https://github.com/choatej/ESOExporter/pull/86) | Record the in-game checks and close M7.5, with the checklist (`docs/in-game-checklist`) | M7.5 | merged |
| [#88](https://github.com/choatej/ESOExporter/pull/88) | ESO-Hub link: keep its end when clicked in a terminal, and leave consumables out (`fix/esohub-trailing`) | M7.5 | merged |
| [#89](https://github.com/choatej/ESOExporter/pull/89) | Send ESO-Hub the skill line's ability for a bar slot (`fix/esohub-bar-skills`) | M7.5 | merged |
| [#90](https://github.com/choatej/ESOExporter/pull/90) | `/eox clear character` and `clear all`, and wording that says what a clear removes (`feat/clear-scope`) | M8 | merged |
| [#91](https://github.com/choatej/ESOExporter/pull/91) | Shorter chat messages, colored commands, `/eox status` and `/eox help`, the data add-on listed as a library (`feat/brief-messages`) | M8 | merged |
| [#93](https://github.com/choatej/ESOExporter/pull/93) | Add-on and Python packaging, install test and manifest checks (`feat/packaging`) | M8 | merged |
| [#94](https://github.com/choatej/ESOExporter/pull/94) | Version reporting in both post-processors (`feat/version-reporting`) | M8 | merged |
| [#95](https://github.com/choatej/ESOExporter/pull/95) | Bring the existing docs up to date for release (`docs/release-cleanup`) | M8 | merged |
| [#103](https://github.com/choatej/ESOExporter/pull/103) | release-please versioning and release PRs (`ci/release-please`) | M8 | merged |
| [#107](https://github.com/choatej/ESOExporter/pull/107) | Release workflow: gate, build, attest and publish the release files (`ci/release-artifacts`) | M8 | merged |
| [#108](https://github.com/choatej/ESOExporter/pull/108) | Gear as a table, skill slots numbered 1 to 5 and named front and back bars in the post-processors (`feat/gear-table-slot-numbers`) | M8 | merged |
| [#111](https://github.com/choatej/ESOExporter/pull/111) | Both post-processors write JSON keys in the same order (`fix/name-key-order`) | M8 | merged |
| [#116](https://github.com/choatej/ESOExporter/pull/116) | List the topic ids in their own document, linked from the user guide (`docs/topic-list`) | M8 | merged |
| [#118](https://github.com/choatej/ESOExporter/pull/118) | Publish releases as alpha pre-releases, and move the platform checks to before the ESOUI listing (`ci/alpha-prerelease`) | M8 | merged |
| planned | PyPI trusted publishing (`ci/pypi`) | M8 | planned |
| [#117](https://github.com/choatej/ESOExporter/pull/117) | Publish the viewer to GitHub Pages (`ci/pages`) | M8 | merged |
| planned | Link to the download from the settings screen (`feat/download-link`) | M8 | planned |
| [#97](https://github.com/choatej/ESOExporter/pull/97) | User guide, and how to create and store the release PR token (`docs/user-guide`) | M8 | merged |
| [#98](https://github.com/choatej/ESOExporter/pull/98) | Mark the user guide merged and point the next step at its scope (`docs/release-please-handoff`) | M8 | merged |
| [#106](https://github.com/choatej/ESOExporter/pull/106) | Screenshots in the user guide, which gate the release (`docs/guide-screenshots`) | M8 | merged |
| [#110](https://github.com/choatej/ESOExporter/pull/110) | User guide: asking an AI assistant about an export (`docs/guide-ai-agents`) | M8 | merged |
| planned | Write only chosen topics from the Python command line (`feat/cli-topics`) | M8 | planned |
| planned | Platform support: developer setup on macOS and Windows, in-game checks on Steam Deck, Linux and macOS (`feat/platform-support`) | M8 | planned |
| planned | Opt-in save of the light topics at logout (`feat/logout-save`) | M9 | planned |
| planned | Launcher that opens the viewer with the saved data (`feat/launcher`) | M9 | planned |
| planned | Optional rich output: links, emojis and layout (`feat/rich-output`) | M9 | planned |
| planned | String tables in the add-on and post-processors (`feat/i18n`) | M10 | planned |
| planned | Translations and translated names (`feat/l10n`) | M10 | planned |

**Housekeeping.** Tooling, docs and handoff changes that belong to no milestone and
gate none. They happen whenever they are needed, which is why they are numbered between
milestone work. CI is here, not in M0, because M0 was done before it was planned.

| PR | Title | State |
|---|---|---|
| [#5](https://github.com/choatej/ESOExporter/pull/5) | `CLAUDE.md` for agent sessions | merged |
| [#6](https://github.com/choatej/ESOExporter/pull/6) | Make the tracked kickoff notes the handoff | merged |
| [#8](https://github.com/choatej/ESOExporter/pull/8) | Next-step kickoff notes, a session prompt, and `CLAUDE.md` as the single entry point | merged |
| [#9](https://github.com/choatej/ESOExporter/pull/9) | Tie the roadmap to pull requests and order it by milestone | merged |
| [#10](https://github.com/choatej/ESOExporter/pull/10) | CI workflow and checks: `ci.yml`, Dependabot, repo hygiene script, CI badge | merged |
| [#11](https://github.com/choatej/ESOExporter/pull/11) | Move `main` protection to the ruleset only; update `CLAUDE.md` | merged |
| [#12](https://github.com/choatej/ESOExporter/pull/12) | Generate the shared data models from the schema (design docs) | merged |
| [#13](https://github.com/choatej/ESOExporter/pull/13) | `open-pr` skill and a check that the plan's pull request rows match GitHub | merged |
| [#16](https://github.com/choatej/ESOExporter/pull/16) | Development environment guide and `tools/dev-setup.sh` | merged |
| [#17](https://github.com/choatej/ESOExporter/pull/17) | Fix `tools/dev-setup.sh` exiting 1 on success and its package hint | merged |
| [#19](https://github.com/choatej/ESOExporter/pull/19) | `task deploy` and `tools/deploy.sh` | merged |
| [#21](https://github.com/choatej/ESOExporter/pull/21) | Track the `deploy-eso-addon` skill in `tools/claude-skills/`; `tools/dev-setup.sh --install` offers it | merged |
| [#22](https://github.com/choatej/ESOExporter/pull/22) | Color `tools/dev-setup.sh` output, end it with a summary, and offer `--install` once from a check-only run | merged |
| [#25](https://github.com/choatej/ESOExporter/pull/25) | Build-site format survey (`docs/BUILD_SITE_FORMATS.md`); plan the ESO-Hub link, presets and an active-effects topic | merged |
| [#26](https://github.com/choatej/ESOExporter/pull/26) | Bump `amannn/action-semantic-pull-request` to 6.1.4 | merged |
| [#30](https://github.com/choatej/ESOExporter/pull/30) | Point the docs and `tools/dev-setup.sh` at the P51 and P50_2 API documentation files | merged |
| [#34](https://github.com/choatej/ESOExporter/pull/34) | Bump `astral-sh/setup-uv` to 10.4.2 | merged |
| [#35](https://github.com/choatej/ESOExporter/pull/35) | Bump `pyrefly` to 1.5.2 | merged |
| [#37](https://github.com/choatej/ESOExporter/pull/37) | Accept the Dependabot `deps-dev` scope in PR titles | merged |
| [#39](https://github.com/choatej/ESOExporter/pull/39) | Trim `CLAUDE.md` and run the `open-pr` skill on Sonnet | merged |
| [#44](https://github.com/choatej/ESOExporter/pull/44) | Record the M4 in-game check results | merged |
| [#46](https://github.com/choatej/ESOExporter/pull/46) | Close M4 and defer the Steam Deck check | merged |
| [#49](https://github.com/choatej/ESOExporter/pull/49) | Move the post-processors to `exporters/`; development scripts stay in `tools/`, one uv workspace (`refactor/exporters-layout`) | merged |
| [#52](https://github.com/choatej/ESOExporter/pull/52) | CI runs only the jobs a pull request affects (`tj-actions/changed-files`), `main` runs everything; `markdown` job (`ci/change-filters`) | merged |
| [#54](https://github.com/choatej/ESOExporter/pull/54) | Markdown lint config and fixes (`docs/markdown-lint`) | merged |
| [#50](https://github.com/choatej/ESOExporter/pull/50) | Bump `black` to 26.12.0 | merged |
| [#51](https://github.com/choatej/ESOExporter/pull/51) | Update the `uv-build` requirement | merged |
| [#59](https://github.com/choatej/ESOExporter/pull/59) | The linters read only the changed files on a pull request (`ci/markdownlint-changed`) | merged |
| [#60](https://github.com/choatej/ESOExporter/pull/60) | Keep the post-processor out of the add-on download (ESOUI file rules) | merged |
| [#61](https://github.com/choatej/ESOExporter/pull/61) | Dependency review in CI, and the repository's vulnerability scanning written down (`ci/dependency-review`) | merged |
| [#62](https://github.com/choatej/ESOExporter/pull/62) | Security scans and documentation gate a release (`docs/release-scan-gate`) | merged |
| [#63](https://github.com/choatej/ESOExporter/pull/63) | Do not mix exports from different servers (`fix/server-mixing`); add M9 and ideas from Fury's Character Tracker | merged |
| [#65](https://github.com/choatej/ESOExporter/pull/65) | Stop assuming where the repository is cloned (`docs/generalize-local-paths`) | merged |
| [#66](https://github.com/choatej/ESOExporter/pull/66) | Record the in-game server and "Save and reload" checks (`docs/server-check`) | merged |
| [#68](https://github.com/choatej/ESOExporter/pull/68) | `tools/dev-setup.sh` checks for lychee and offers to install it (`chore/dev-setup-lychee`) | merged |
| [#75](https://github.com/choatej/ESOExporter/pull/75) | Bump `ruff` to 0.17.7 | merged |
| [#76](https://github.com/choatej/ESOExporter/pull/76) | Update the `uv-build` requirement | merged |
| [#78](https://github.com/choatej/ESOExporter/pull/78) | Plan M7.5 (close-out) and M10 (i18n and l10n), and fill gaps in M8 and M9 (`docs/plan-m7.5-m10`) | merged |
| [#80](https://github.com/choatej/ESOExporter/pull/80) | Notes on what to revisit from related projects (`docs/related-project-notes`) | merged |
| [#83](https://github.com/choatej/ESOExporter/pull/83) | Record the session's in-game findings and the next step (`docs/session-notes`) | merged |
| [#87](https://github.com/choatej/ESOExporter/pull/87) | Daily workflow that opens an issue when a newer game API version is on PTS or live (`ci/api-version-watch`) | merged |
| [#92](https://github.com/choatej/ESOExporter/pull/92) | Hand off to `feat/packaging`: kickoff notes and merged rows (`docs/packaging-handoff`) | merged |
| [#99](https://github.com/choatej/ESOExporter/pull/99) | Bump `@playwright/test` to 1.66.1 | merged |
| [#100](https://github.com/choatej/ESOExporter/pull/100) | Bump two Python dev dependencies | merged |
| [#101](https://github.com/choatej/ESOExporter/pull/101) | Update the `uv-build` requirement to 0.14 | merged |
| [#102](https://github.com/choatej/ESOExporter/pull/102) | Record that screenshots in the user guide gate the release (`docs/screenshots-gate`) | merged |
| [#104](https://github.com/choatej/ESOExporter/pull/104) | Use the `choatej` handle as the author in manifests and package metadata (`docs/author-handle`) | merged |
| [#109](https://github.com/choatej/ESOExporter/pull/109) | Fix release links, local-file linting and stale docs after a review of the finished milestones (`chore/review-cleanup`) | merged |
| [#112](https://github.com/choatej/ESOExporter/pull/112) | Require Node 26 for the TypeScript tools (`chore/node-26`) | merged |
| [#113](https://github.com/choatej/ESOExporter/pull/113) | Bring the documentation up to date with the code (`docs/drift`) | merged |
| [#114](https://github.com/choatej/ESOExporter/pull/114) | Plan a topic list and command line topic selection for M8 (`docs/plan-topic-list`) | merged |
| [#115](https://github.com/choatej/ESOExporter/pull/115) | Plan support for API 101052 (`docs/plan-101052`) | merged |
| [#119](https://github.com/choatej/ESOExporter/pull/119) | Run the Windows and macOS Python tests nightly instead of on pull requests (`ci/nightly-os-tests`) | open |

The CI and release plan is [CI_AND_RELEASES.md](CI_AND_RELEASES.md). The release rows in
M8 come from it.

### Kickoff notes for the next step

Replace this section when the next step's PR merges. Before writing anything, ask
the maintainer the questions below in one batch, each with a recommendation.

**Next: M8, the first release, continued.** release-please (#103), the release workflow
(`release.yml`) and the Pages deployment (`pages.yml`) are in place; nothing has been released yet.
**Merging the release PR (#105) publishes 0.1.0 with no further question.**

**Before merging #105** (the maintainer's):

- Read the user guide and [TOPICS.md](TOPICS.md) against the add-on (not done as of 2026-12-26).
- Add the two screenshots: `SavedVariables` with both files, and the ESO-Hub Build Editor with an
  imported link (to be taken before #105, decided 2026-12-26).

Ask:

1. Which M8 row next? Recommendation: merge #105 once the items above are done, then
   `feat/download-link` (released as 0.1.1, which also first tests a normal version bump), then the
   platform checks and Safari, then the ESOUI listing. `ci/pypi` can follow.
2. What should the settings screen's download link open? Recommendation: the hosted viewer,
   <https://choatej.github.io/ESOExporter/>, which needs no download. The game may only be able to
   show or open a web address *(verify)*.
3. What is left of the guide review and screenshots, and did the 0.1.0 release run cleanly?

Decided 2026-12-26: 0.1.0 is an alpha, published as a GitHub pre-release, so the platform checks and
Safari move from before it to before the ESOUI listing. The guide review and screenshots still come
before it. Pages is set to deploy from GitHub Actions.

Decided 2026-12-25:

- API 101052 ([issue #96](https://github.com/choatej/ESOExporter/issues/96)): release 0.1.0 on
  101051 if M8 is met before the game update goes live, else bump after an in-game check. Support is
  otherwise expected after 0.1.0; its plan is [PLAN_101052.md](PLAN_101052.md).
- Add the two screenshots above before the release, and skip the redaction before-and-after pair.
- `feat/cli-topics` can follow 0.1.0; its open choices are listed under M8.

A review on 2026-12-25 found M8 work that the rows did not show:

- The user guide lacked the AI agent tips that M8 lists ([#110](https://github.com/choatej/ESOExporter/pull/110)) and how to use the
  hosted viewer (added with `ci/pages`).
- M4's exit condition names the Steam Deck, which is still unchecked. LibAddonMenu panels may not
  be reachable in gamepad mode *(verify)*, so do that check early.

`RELEASE_SCAN_TOKEN` was stored on 2026-12-24.

The release workflow has not run for real: `actionlint`, the gate's unit tests and a read of the
real runs and alerts passed, but attestation, upload and publish are first exercised by 0.1.0. If it
stops, the release stays a draft. The Pages deployment comes after publishing and can be repeated by
hand. README wording that says nothing is released changes when 0.1.0 is
out. Both release tokens expire; put their dates in your calendar.

Decided 2026-12-19: the changelog is generated by release-please, release pull requests use a
fine-grained personal access token, the Python matrix stays as CI has it, and 0.1.0 has no release
candidates (the Windows and macOS runs became nightly on 2026-12-26). Decided 2026-12-20:
`package` is a required check in the "main checks" ruleset (added that day).

The round 1 results and export snapshots are in the maintainer's `<primary>/.local/checks/`. They
are private and can be deleted once nobody wants to compare against them.

**The tree's topics all have extractors.** Later topics are under "Not scheduled". The tree's
ids and groups are a starting catalog: an extractor PR may split, merge or rename nodes, and changes `tree.json`, the
schema and the fixture together.

**Tooling gap.** The ESO API documentation files (git-ignored, `docs/ESOUIDocumentationP51.txt`
and `docs/ESOUIDocumentationP50_2.txt`) live in the primary checkout and are not in a worktree;
read them by absolute path from the primary checkout's `docs/`, and say if they are missing before
relying on any game function. They download from
<https://wiki.esoui.com/APIVersion#live_API_version> (a free ESOUI account is required). (The personal deploy skill is now tracked in `tools/claude-skills/` and offered by
`tools/dev-setup.sh --install`.)

#### Prompt for the next session

The standing instructions are in "Starting a session" in `CLAUDE.md`, so the prompt is:

```text
Read CLAUDE.md, ask the kickoff questions, then do the next step.
```

### Confirm before release

ESO-Hub does not document its link format, so the link was compared with the character before M8:
save with the ESO-Hub build preset, open the link and compare the build. Repeat after a change to
the encoder.

- [x] Role: tank, healer and damage show the same role on ESO-Hub (2026-12-19).
- [x] Curse: a vampire and a werewolf show as such (2026-12-19). The link carries no vampire stage.
- [x] Food: not sent, nor are drinks, potions and poisons (decided 2026-12-19, see
  [BUILD_SITE_FORMATS.md](BUILD_SITE_FORMATS.md)).
- [x] Gear: sets, traits, enchants and types match, and a shield imports when it has a set
  (2026-12-19, tried with stand-in values). ESO-Hub drops a shield with none, and asks for a set
  when equipment is added by hand.
- [x] Skills, scribed skills, passives, champion points and mundus match (2026-12-19, after #89 for a
  destruction staff skill).

Also in M8 (the unchecked ones before the ESOUI listing):

- [x] Open the built viewer in Firefox with a real export: it loads, both downloads work, redaction
  works and the ESO-Hub link opens (2026-12-19, Firefox 162 and Brave on Windows 11).
- [ ] The same in Safari, on the Mac.
- [ ] The platform checks in M8: Steam Deck (with the settings screen in gamepad mode), Linux and
  macOS, including the macOS and Steam paths marked *(verify)* in `DEVELOPMENT.md`.

### In-game check record

What has been seen in game, moved here from earlier kickoff notes. Its "not seen" and "not yet
checked" remarks are tracked in the M7.5 list and in "Confirm before release"; tick them there.

**Brief messages and the data add-on as a library** (`feat/brief-messages`, checked 2026-12-20,
12.1.7): `ESOExporterData` is listed under libraries and its file is still written and loaded. A
save, `clear character` and `clear all` each left the file as expected, and `/eox help` lists the
commands.

**Clearing by scope** (`feat/clear-scope`, checked 2026-12-20, 12.1.7): the login reminder names
both commands and a bare `/eox clear` removes nothing. `/eox clear character` left the other
character, the account data and the names unchanged, and `/eox clear all` and **Clear all exports**
each left only `meta`.

**Round 1 of the in-game checks ran on 2026-12-19** (API 101051, 12.1.7), from
[IN_GAME_CHECKS.md](IN_GAME_CHECKS.md). The results are ticked in the M7.5 list and in "Confirm
before release"; the older "not seen" remarks below are settled there.

**More was seen in game on 2026-12-15** (a second character, API 101051, 12.1.7): crafting research
in progress exported with its duration and time remaining (clothing, line 11, trait 14); a worn title
exported as `current`, the index of "Witch" in the titles list; and food was a clickable "Witchmother's
Potent Brew" while "Increased Experience" was not clickable, so an experience bonus is not food.

**The werewolf form ran in game** (API 101051, 12.1.7, 2026-12-18): `GetPlayerCurseType` answered 2,
and a later save exported it as `curseType` 2. A stage 1 vampire exported 1, with effect 135397
"Vampire Stage 1".
A save while transformed had `activeCategory` 8 and a werewolf bar holding only Werewolf
Transformation (32455), which matches the game, as the other five slots were empty. The effects held
35658 "Lycanthropy" and not 31068 "Sanies Lupinus", which the same character showed earlier, with the
disease but before completing Hircene's quest. The food was 84731 "Witchmother's Potent Brew"
(clickable); 66776 "Increased Experience" was not.

**The furnishing vault is not readable outside a house** (API 101051, 12.1.7, 2026-12-15): saved in
the maintainer's house, the vault read 201 of 500 slots; saved outside, `GetBagSize` still answered 500
but `GetNumBagUsedSlots` answered 0, and the bank save stored the empty vault over the full one. The
bank itself (66 and 1 items) read away from a banker. The vault became its own topic in #82.

**The furnishing vault topic ran in game** (API 101051, 12.1.7, 2026-12-18, #82). The automatic save
read all 8 chests and the 203 vault items on arriving in each of four houses: one with every chest and
the vault, one with only the vault, one with neither, and, as the first house after quitting the game,
one with 3 chests and no vault. So what is placed in a house does not matter, and a save in one house
does not drop another's chests. A manual save outdoors then updated the bank and kept the vault and
house storage.

**The settings notes ran in game** (API 101051, 12.1.7, #81): with LibAddonMenu-2.0 removed the hint
showed once and did not repeat after a reload; with it restored the settings screen and notes were as
expected. The maintainer notes that most add-ons, some popular ones, fail without LibAddonMenu, so
its absence is rare in practice.

**Champion points ran in game** (API 101051, 12.1.7): both topics saved and validate; 3 disciplines,
118 stars, 852 nodes, nothing dropped, and each discipline's spent points equal the sum of its stars'
points. The champion bar read works as written (12 slots, indexes 1 to 12, star ids found in
`assigned`, disciplines matching). A discipline's id is not its index, and the code uses each where
the API wants it. The scrubbed real fixture is `schema/fixtures/real/champion_points.lua`. Not
seen: a character with the champion system locked, or with an empty bar (covered offline only).

**The wheels ran in game** (API 101051, 12.1.7): all four topics saved and validate, nothing dropped.
The ally, memento and emote wheels came back with 8 slots each, the tool wheel with 4 (indexes 2 to
5). Collectible slots are type 7 and emote slots type 8; `categoryType` is 5 on every memento and
tool slot and 8 or 27 on the ally wheel. The quickslot wheel (7 filled of 8: food, a potion and four
collectibles, then a companion) gave `categoryType` 3, 5, 10 and 27. The export's
`collectible_categories` names (2026-12-15) say 3 is Non-Combat Pet, 5 Memento, 8 Assistant, 10 Hat
and 27 Companion, and the ally wheel's type 8 slots are four named assistants. Poisons are not slottable on the quickslot
wheel. All wheels have 8 slots. The scrubbed real fixtures are `schema/fixtures/real/wheels.lua`
and the quickslots in `schema/fixtures/real/equipment.lua`.

**The active effects topic ran in game** (API 101051, 12.1.7), twice: `character.effects` saved and
validates, nothing dropped. First save: 3 effects, a mundus stone (ability 13975, `abilityType` 5, flagged
`mundus`) and two permanent others (63569, and 135397 in slot 1). Second save, fed (vampire stage 2) and
just after a crown fortifying meal: 4 effects. 63569 and the mundus are unchanged. New: 68411
(`abilityType` 5, `canClickOff` true, 8400 s long), most likely the food, and 135399 in slot 1
(`abilityType` 0, not clickable, 14400 s long) in place of the earlier permanent 135397, most likely the
vampire stage buff. Neither mapping is confirmed by name, and `statusEffectType` was 0 on every effect, so
it does not mark the curse. The post-processor's reference data must confirm both ids (and the other
stages' ids) before relying on them. Permanent effects have `timeEnding` equal to `timeStarted`. The
scrubbed real fixture is the second save, `schema/fixtures/real/effects.lua`. Not seen: werewolf.

**The group role ran in game** (API 101051, 12.1.7): `character.identity` saved with `lfgRole` 1,
nothing dropped. The scrubbed real fixture is `schema/fixtures/real/identity.lua`. The character had
DPS selected, so 1 is `LFG_ROLE_DPS`. Not seen: the tank and healer values, or a character with no role
chosen. Whether ESO-Hub's role id is the same number is unconfirmed; the post-processor must check it.

**M3 is closed** (maintainer, 2026-12-08: a full save is acceptably quick and small).

**M4 is code complete** (settings screen, saved selection, presets, login reminder and clear). By the
maintainer's choice it was all merged before any in-game testing (2026-12-10). Decided for M4:
choices are account-wide; separate "Save now" and "Reload UI" buttons; the Default, Everything and
ESO-Hub build presets, applied once and then freely changed; the reminder on by default; auto-clear
off by default; a clear removes every export and keeps the settings.

**Checked in game** (API 101051, 2026-12-10 and 11):

- The panel opens; switching a group off greys its children; the Defaults button restores them.
- Choices survive `/reloadui`. They did not at first: the panel had the same global name as the saved
  table and replaced it (fixed in #43; LibAddonMenu creates a global control named after the panel).
- "Save now" and "Reload UI" work.
- A save removes switched-off topics, and the ESO-Hub build preset saved exactly its 8 topics.
- Choices carry over to another character, and the preset list's "Custom" works.
- The Everything preset saved every topic that has an extractor.
- The "Clear exports" button asks first, and a clear removed two characters' exports.
- The login reminder prints, reads well and can be switched off, and `/eox clear` empties the data. It did not at first: the clear set
  the export global to nil, and the game does not write a SavedVariables file whose global is nil,
  so the old file loaded again (fixed in #45: a clear leaves an export holding only `meta`).

**Not yet checked:**

- Auto-clear removing data older than its limit (needs a week to see; tested offline). The setting
  itself survives a reload.
- **Steam Deck, gamepad mode:** deferred by the maintainer (2026-12-12) until one is available.
  Another handheld, such as an Asus one, may stand in for it. A Windows handheld would check the
  settings panel in gamepad mode, not the Steam Deck's Linux setup. If the panel is not reachable in
  gamepad mode, decide about a custom panel.

**M4 is done** apart from those checks, which do not block M5.

**M5 and M6 are done** (ARCHITECTURE.md 3.4). Both post-processors write the normalized model,
the Markdown view, ESO-Hub links and redacted exports, and match on every shared fixture. Decided:
the normalized model keeps raw ids, with name resolution and its reference data in a later pull
request; redaction is off by default; `tools/cmdata` from CharacterMarkdown gives ideas only. The
web page is one HTML file whose Content-Security-Policy blocks network requests, tested with
Playwright in Chromium only; Firefox is checked by hand before release (2026-12-13). The page was
not tried with a real export from the game, or in Firefox or Safari.

The CI `typescript` job, which runs the browser test, is a required check since 2026-12-15.

**M7 is code complete** (2026-12-13): every topic in the tree has an extractor, a schema, specs, a
hand-built fixture entry and a Markdown line in both post-processors. Decided for M7:

- Scope is the areas the milestone names. The extras in CharacterMarkdown's catalog (riding, armory
  builds, outfit styles, DLC access, world progress, location) and item set collections wait.
- One pull request per area, squash-merged by the agent once CI is green.
- Guilds export the account's own membership only, no rosters or mail; redaction numbers guilds.
- Crafting knowledge comes from the game API only, not LibCharacterKnowledge.
- Large catalogs export every entry with its state, as compact id records, and are off by default.
- The Markdown view gets one line of counts per new topic.
- A change of game account is handled like a change of server (open decision 11).

**M7 ran in game** (API 101051, 12.1.7, 2026-12-13): a full save plus a bank save in an owned house
wrote all 36 topics, none failed, nothing dropped, and the file validates. It held 3913
achievements, 13211 collectibles, 4095 recipes, 6958 lore books and 772 antiquities, and was
**10.5 MB** (about 650 KB before M7), nearly all of it from the opt-in catalogs. Two bugs were found
and fixed afterwards: the game answers a default nickname for a collectible nobody named (now
compared with the default and left out), and the Markdown view read "of 0 experience" at the level
cap. House storage also became its own topic, so that a save elsewhere does not lose it. The
scrubbed, trimmed real fixtures are `schema/fixtures/real/{inventory,collections,knowledge,social}.lua`.

**The automatic house storage save ran in game** (API 101051, 2026-12-13, #77): chat announced it on
arrival, and the file, written after a `/reloadui`, held the eight chests with a change just made to
one. (The furnishing vault was part of the bank topic then, so this save did not update it; see
the vault entry below.)

**Not yet checked** (none blocks M8's start):

- ~~Whether a wayshrine loading screen writes the file, and whether the vault reads outside a house.~~
  Neither does (see M7.5 and the vault entry above).

- The fixes above, in game: nicknames, a save outside a house keeping the house storage, and a save
  with no companion keeping the last one.
- How long an Everything save takes and whether the game hitches, and what a 10 MB file does to
  load time.
- Against the game's own screens: achievement points (the save said 19365), which lore category is
  the crafting motifs, the number of antiquity leads (209) and whether antiquities are per
  character, house ids beyond the primary house, and the bank read away from a banker.
- Trait research in progress (the character had researched everything), and a worn title (none was).

**Checked in game** (API 101051, 12.1.7, 2026-12-13):

- Before the fix, a save on EU over an NA export left the NA character labelled `EU Megaserver`.
- With it, a save on NA dropped the EU export and said so, and a save on EU dropped the NA one: the
  file then held only the EU character, and it validated. The line was missed once on EU and seen on
  a retest; it had most likely scrolled out of view.
- "Save and reload" works: it replaces the separate "Save now" and "Reload UI" buttons chosen for M4
  (decided 2026-12-13). It works with and without LibAsync; without it the save is noticeably
  slower but usable.
- NA and EU share one `live` folder and SavedVariables file, and `GetWorldName` on EU returns
  `EU Megaserver`.

**Not yet checked:** which folder and server name the public test server uses (`task deploy` only
knows `live`).

**Skills ran in game** (API 101051, 12.1.7): both topics saved and validate; 105 lines, 756 abilities,
7612 nodes, nothing dropped. Not seen: the overload and werewolf bars (the character was in
neither form), the time the save takes (not measured), and the refusal of a second save while one
runs (covered offline only). Skills is large (the real fixture is 235 KB); raise its `cost` in the
tree if the save is felt.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| SavedVariables size or load time grows with exports | Report size, opt-in heavy topics, login reminder, clear command |
| Game updates change API results | Raw storage, `meta` records versions, per-extractor error isolation |
| Two post-processors drift apart | Shared schema, shared golden fixtures, identical-output test, and data models generated from the schema on every CI run |
| Generated models do not capture schema semantics (enums, nil, `$parts`) | Annotate the schema instead of editing models; keep behavior in hand-written code |
| LibAddonMenu panel not reachable in gamepad mode (Steam Deck, unchecked) | Fall back to a small custom panel; it expresses the topic tree on desktop |
| Dependency libraries break or go stale | Optional dependencies with fallbacks; check update history before adopting |
| Personal data leaks through fixtures or reports | Scrubbed fixtures only; `.gitignore` rules; redaction option |
| Scope creep across topics | One topic per pull request, each with schema, fixture and tests |

## Open decisions

1. Name of the export library (currently `LibExportStore`; kept for now, see
   [#7](https://github.com/choatej/ESOExporter/pull/7)).
2. ~~Whether export data lives in a separate small add-on to get its own file.~~
   Decided in [#7](https://github.com/choatej/ESOExporter/pull/7): separate.
3. ~~Technology and distribution of the default post-processor.~~ Decided 2026-12-12:
   TypeScript, one self-contained HTML file, on the GitHub release. It stays out of the add-on's
   download (2026-12-13): ESOUI's rules name only lua, xml and dds files there. Its staff can make
   exceptions (the [developer FAQ](https://www.esoui.com/forums/faq.php?faq=managing) does for some
   executables, with source code), so bundling can be reopened by asking them. A hosted copy
   on GitHub Pages is wanted too (2026-12-13).
4. ~~Schema language details and validation.~~ Decided in [#7](https://github.com/choatej/ESOExporter/pull/7): JSON Schema draft
   2020-12, validated with Python `jsonschema` in `task test:python`.
5. ~~Slash command names.~~ Decided in the add-on skeleton pull request: `/esoexport` with
   the alias `/eox`, and subcommands added only when needed (`save` so far).
6. ~~Model generator.~~ Decided 2026-12-12: each post-processor has its own generator and
   idioms; output is not committed and is rebuilt when a content hash of the inputs changes.
   Python: `datamodel-code-generator` writing `TypedDict`s.
7. ~~Name of the data add-on that owns `ESOExporterData`.~~ Decided in the add-on skeleton
   pull request: `ESOExporterData` (folder, manifest and SavedVariables global).
8. CI and release choices. Decided 2026-12-19: generated changelog, one repository version, a
   fine-grained token for release pull requests, no release candidates for 0.1.0. ESOUI uploads are
   by hand at first. See "Decisions" in [CI_AND_RELEASES.md](CI_AND_RELEASES.md).
9. ~~Presets (M4).~~ Decided 2026-12-10: built into the add-on (Default, Everything, ESO-Hub
   build), applied once and then freely changed, shown as "Custom" when diverged.
10. Build-site formats beyond ESO-Hub. UESP's character viewer accepts an uploaded
   `uespCharData` Lua file, but its format is uespLog's internal one, mixes in display text,
   and is UESP's own upload endpoint. Proposed: not before the first release, and only after
   asking UESP. See [BUILD_SITE_FORMATS.md](BUILD_SITE_FORMATS.md).
11. ~~Two game accounts on one PC share the export file.~~ Decided 2026-12-13: the account that
    wrote the export is remembered in the settings file, and a save by another account starts an
    empty export, as for another server.
12. ~~Names for ids (M7.5).~~ Decided 2026-12-14: the add-on also exports id-to-name tables, in
    the client's language, and the post-processors do the lookups. A save adds the missing names; a
    change of API version, game version or language reads them all again, as does `/eox names`.
    See ARCHITECTURE.md 4.4.
13. ~~Without LibAddonMenu-2.0 (M7.5).~~ Decided 2026-12-14: print a hint
    (`feat/settings-notes`).
14. ~~Required checks (M7.5).~~ Decided 2026-12-14: `typescript`, `markdown` and
    `dependency-review` become required. The maintainer added them (seen 2026-12-15).

## Assumptions to verify in game

- Which SavedVariables folder the public test server uses, and what `GetWorldName` returns there.
- The settings panel (LibAddonMenu-2.0) is reachable and usable in gamepad mode on Steam Deck.

## Appendix: library survey (2026-11-21)

Read from the ESOUI Libraries category (newest four pages of eight) and the file
pages of the libraries below. Versions and dates are as shown on ESOUI. The verdicts are those of
that day; what the add-on uses now is in [ARCHITECTURE.md](ARCHITECTURE.md) section 10.

| Library | Version, updated | Verdict |
|---|---|---|
| LibAsync | 3.1.6, 2026-11-15 | Use |
| LibCharacterKnowledge | 3.1.4, 2026-11-20 | Use at export time only |
| LibItemSets | 1.0.1, 2026-08-27 | Optional |
| LibAddonMenu-2.0 | 2026-05-12 | Use for settings |
| LibSets | 0.9.4, 2026-09-28 | Skip at runtime; set data resolved outside the game |
| LibSavedVars | 6.1.1, 2026-09-28 | Skip; login errors reported after the last update |
| LibSlashCommander | last seen 2020 | Skip |
| LibSetDetection, LibSkillsFactory, LibItemLinkDecoder | various | Skip |

No existing library serializes structured data or chunks long strings for
SavedVariables, which is the gap `LibExportStore` fills.
