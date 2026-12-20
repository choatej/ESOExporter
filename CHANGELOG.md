# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and
the project follows [Semantic Versioning](https://semver.org/) once it is released.

## [Unreleased]

### Added

- Both post-processors say which version they are: `esoexport --version`, and a line at the foot
  of the viewer page.
- Release packages: the add-on zip, and a Python wheel and sdist that work without a checkout
  (they carry the schema). CI builds them and tests the installed wheel; `task package` does the
  same. Manifests are now also checked for an `## APIVersion` floor and known dependencies.
- `/esoexport help`, or `/esoexport` on its own, lists the commands.
- `/esoexport status` says how many topics are stored, for whom, how big and how old. Chat
  messages are shorter, and the commands in them are colored. `ESOExporterData` is marked as a
  library, so the add-on list shows it with the libraries.
- `/esoexport clear character` removes only the current character's stored topics, and removing
  everything is now `/esoexport clear all`; a bare `clear` removes nothing and names both. The login
  reminder, the chat replies and the settings screen's button, now "Clear all exports", say what a
  clear removes and that settings and downloaded files are kept.
- A daily workflow opens an issue when a newer game API version is on PTS or live.
- Without LibAddonMenu-2.0 the add-on says once that there is no settings screen and how to save
  from chat. The settings note and the large topics' tooltips say they can add megabytes to the file.
- The export holds the game's names for its ids, and both post-processors show them in the
  Markdown view. `/eox names` reads them again, all or one table.
- The furnishing vault is its own topic, saved by itself in a house you own and kept when you save
  elsewhere. The game reports it empty outside a house, so it used to be saved empty over the real
  contents whenever the bank was saved.
- With House storage switched on, it is saved by itself when you are in a house you own.
- House storage is its own topic and keeps its last saved contents when you save elsewhere; the
  summoned companion does the same when none is out.
- Exports of guild memberships, houses, companions and Alliance War rank. Redaction numbers guild names and drops nicknames.
- Exports of recipes, trait research, motifs and the lore library, experience, the quest journal and completed quests.
- Exports of achievements, collectibles, titles and antiquities. Redaction drops collectible nicknames.
- Exports of currencies (account and carried), the backpack, the bank and the craft bag.
- A save by another game account on the same PC starts an empty export and says so, so one file
  never mixes two accounts' data.
- The default post-processor is one self-contained HTML file whose Content-Security-Policy blocks
  network requests. A headless Chromium test in CI checks it against the Python tool's output.
- A browser page for the default post-processor: choose or drop a SavedVariables file to see each
  character's Markdown view, open it in ESO-Hub and download it as JSON or Markdown, optionally
  redacted. The file is not uploaded.
- The default post-processor writes the same Markdown view, ESO-Hub links and redacted exports as
  the Python tool.
- The default post-processor's data layer, in TypeScript (`exporters/typescript`): it reads a
  SavedVariables file and produces the same normalized model as the Python tool.
- `esoexport --format esohub` writes one ESO-Hub Build Editor link per character, `--lang` picks the
  page's language, and `--character` limits any format to one character. Some values in the link are
  not yet confirmed against the site.
- The Python post-processor's data models are generated from the schema.
- The post-processors live in `exporters/`, apart from the development scripts in `tools/`.
- The Python post-processor reads an export and produces the normalized model (raw ids, long
  strings joined, empty lists restored).
- The `esoexport` command: JSON to standard output by default or to a file with `-o`, a lean
  Markdown build summary with `--format markdown`, and `--redact` to remove character names, ids
  and the server name.
- A login reminder saying how many exported topics are stored, how big and how old (on by default),
  an optional auto-clear of exports older than 7 or 30 days, and clearing every stored export with
  `/esoexport clear all` or a confirmed button in the settings screen.
- Presets in the settings screen: Default, Everything and ESO-Hub build. Picking one sets the
  checkboxes, which can then be changed; the list shows "Custom" when they match no preset.
- The settings screen's choices are saved, account-wide, in `ESOExporter`'s own SavedVariables, and
  the screen has a "Save and reload" button, so an export needs no typing. After the reload, chat
  says what was written.
- Settings screen (`Settings.lua`), drawn by LibAddonMenu-2.0 (a new optional dependency), with a
  checkbox for every group and topic of the topic tree; `/esoexport save` exports what is switched on.
  Topics without an extractor are greyed out.
  A save with no topic names removes switched-off topics from the current character's and the
  account's saved data.
- `character.identity` records `lfgRole`, the selected group finder role as the raw `LFG_ROLE_*` value
  (`GetSelectedLFGRole`). Optional in the schema, so earlier exports still validate. Checked in game on
  API 101051, with a scrubbed real fixture.
- Active effects extractor (`Extractors/Effects.lua`): `character.effects` holds every buff and debuff on
  the player at save time as raw `GetUnitBuffInfo` records (ability id, times, stacks, type enums), the
  save's game time, and `mundus` on the buffs the game names as mundus stones. Schema, tree node,
  synthetic fixture entry and tests included. Checked in game on API 101051 (a mundus stone, food and
  vampire stage 2 active), with a scrubbed real
  fixture (`schema/fixtures/real/effects.lua`).
- `character.equipment.quickslots` records `categoryType` (GetCollectibleCategoryType) for collectible
  slots, as the wheel topics do. Checked in game on API 101051; the real equipment fixture now holds a
  six-slot quickslot wheel.
- Wheels extractors (`Extractors/Wheels.lua`): `character.wheels.ally`, `.memento`, `.emote` and
  `.tool` hold the filled slots of each radial wheel as raw `{ index, type, id }` records, plus
  `categoryType` for a collectible. Schemas, synthetic fixture entries and tests included. Checked in game on
  API 101051, with a scrubbed real fixture (`schema/fixtures/real/wheels.lua`).
- Champion points extractors (`Extractors/ChampionPoints.lua`): `character.champion_points.assigned`
  holds the points earned and, per discipline, the spent and unspent points and every champion star
  with its points (zeros included), and `character.champion_points.slotted` the filled champion bar
  slots, all as raw ids. Schemas, synthetic fixture entries and tests included. Checked in game on
  API 101051, with a scrubbed real fixture (`schema/fixtures/real/champion_points.lua`).
- Skills extractors (`Extractors/Skills.lua`): `character.skills.lines` holds every skill line and
  ability, bought or not, as raw ids, ranks and purchased state (with the base ability id and
  scribing scripts), and `character.skills.bars` the filled slots of the primary, backup, overload
  and werewolf bars. Schemas, synthetic fixture entries and tests included. Checked in game on API 101051, with a scrubbed real fixture
  (`schema/fixtures/real/skills.lua`).
- Equipment extractors (`Extractors/Equipment.lua`): `character.equipment.worn` holds one record per
  occupied equipment slot (slot, raw item link, armor, weapon, trait, set and enchantment ids,
  stack size, condition and charges), and `character.equipment.quickslots` the filled quickslot
  wheel slots. Schemas and synthetic fixture entries included. Checked in game on API 101051, with a scrubbed real fixture
  (`schema/fixtures/real/equipment.lua`).
- Advanced stats extractor (`character.stats.advanced`, `Extractors/AdvancedStats.lua`): walks the
  Advanced Stats panel's categories and then reads every other known
  `ADVANCED_STAT_DISPLAY_TYPE_*` constant, as raw `{ category, type, format, flat, percent }`
  records. Schema, synthetic fixture entry and a scrubbed real fixture
  (`schema/fixtures/real/advanced_stats.lua`) included. Checked in game on API 101051.
- Stats extractors (`src/ESOExporter/Extractors/Stats.lua`): `character.stats.resources` holds
  health, magicka and stamina, each with its spent attribute points and its max and regen stats,
  plus the unspent points and the mount's stamina stats; `character.stats.offense` (damage,
  critical, penetration, healing done, attack power) and `character.stats.defense` (resistances,
  mitigation, block, dodge, miss, healing taken, damage resistance by type) are lists of stats.
  Together they export every DerivedStats constant the game defines, not only what the character
  sheet shows, and a test checks that none is left out. Every stat is a raw record
  `{ stat, value, base }`: the game's DerivedStats id, `GetPlayerStat` with bonuses and without. Schemas in
  `schema/v1/topics/`, synthetic entries in the hand-built fixture, and a scrubbed real fixture
  (`schema/fixtures/real/stats.lua`). Checked in game on API 101051.
- `docs/BUILD_SITE_FORMATS.md`: which ESO build sites accept a build from a player and in what
  format, read from the source of the add-ons and servers involved. The ESO-Hub Build Editor
  import link (raw ids in one URL, as Combat Metrics produces it) is planned as the first
  build-site output of both post-processors, with a matching preset; UESP's character upload is
  recorded but not planned until UESP is asked. The plan gains an active-effects extractor, a
  presets row, an ESO-Hub format row and an open decision for other sites.
- `tools/dev-setup.sh` colors its output on a terminal (ok green, MISSING red, notes yellow;
  plain when piped or with `NO_COLOR` set) and ends with a summary that repeats every missing item
  and note, so they are not lost among the `ok` lines. When a check-only run finds something
  `--install` can fix (StyLua, Task or uv, the commit email, a missing or out-of-date skill), it
  offers to run `--install` now (y/N). The `--install` run never offers again, so a failure there
  cannot loop: it says to fix the cause and rerun `--install` by hand.
- The personal `deploy-eso-addon` Claude Code skill is tracked in `tools/claude-skills/` so it
  moves between machines. It stays a global skill (`~/.claude/skills`), since it is used in other
  repositories too: `tools/dev-setup.sh` reports whether it is installed and current, and
  `--install` asks before installing or updating it; declining, or running without a terminal,
  is noted and never fails the script. The tracked copy finds the game folder itself instead of
  naming a personal path.
- Async saves: `Runner.RunAsync(job, scheduler, onDone)` runs the same job as `Runner.Run` one
  topic per scheduled step, so a long save does not stall the game. With LibAsync installed
  (now an optional dependency, `## OptionalDependsOn: LibAsync`), `/eox save` schedules the
  steps on a LibAsync task, prints one line when it starts and the usual summary when it ends,
  and refuses a second save while one runs. Without LibAsync it runs in one go as before.
  Extractors now receive the task handle as a second argument (nil without LibAsync). The
  LibAsync calls were not checked in game yet.
- `task deploy` (`tools/deploy.sh`): copies `LibExportStore`, `ESOExporterData` and `ESOExporter`
  into the game's `AddOns` folder, replacing each whole; `-- --dry-run` previews. It replaces the
  personal `deploy-eso-addon` skill that `CLAUDE.md` used to name.
- The `character.identity` extractor (`src/ESOExporter/Extractors/Identity.lua`): race, class,
  gender and alliance ids, level and champion points earned, as raw numbers. Its schema is
  `schema/v1/topics/character.identity.schema.json`, referenced from the envelope by topic id
  (each topic PR adds one file under `topics/`). `/eox save` now stores it. The game calls it
  uses were checked in game (API 101051). Also a scrub script
  (`tools/scripts/scrub_export.py`) that turns a real SavedVariables file into a committable
  fixture for `schema/fixtures/real/`, which the Python tests validate; the first real output,
  `identity.lua`, is there.
- Add-on skeleton: the `ESOExporterData` data add-on, which owns the export's SavedVariables
  file and has no code; `ESOExporter.Registry` (an extractor per tree topic, checked at load);
  `ESOExporter.Runner` (runs extractors under `pcall`, stores sanitized entries at their
  schema v1 paths, reports stored, missing and failed topics); and `/esoexport save [ids]`
  with the alias `/eox`. No topic has an extractor yet, so a save writes only `meta`.
  ESOExporter now depends on `LibExportStore` and `ESOExporterData`.
- Topic tree v1 (`schema/v1/tree.json`, `tree.schema.json`): a fresh tree of groups and topics
  with full dotted snake_case ids, `account` or `character` scope and a `light` or `heavy`
  cost, where every node can be switched on or off on its own. Not ported from
  CharacterMarkdown's config. A generated Lua copy (`src/ESOExporter/TopicTreeData.lua`,
  `tools/scripts/gen_tree_lua.py`) is what the add-on loads, and a test keeps it current.
- `ESOExporter.TopicTree` (`src/ESOExporter/TopicTree.lua`): pure functions that index and
  validate the tree, derive effective state from overrides with the gate rules, list topics
  by scope or under a group, and compact overrides to the differences from the defaults. The
  add-on folder and manifest now exist but do nothing else yet; presets are deferred to M4.
- The export schema now requires topic keys to be full dotted snake_case paths, and the
  hand-built fixture's topics are renamed to match (`account.currency`, `character.identity`,
  and the synthetic `fixture.long_text` and `fixture.dropped`).
- An `open-pr` project skill for the order of PR bookkeeping, and hygiene checks that the plan's
  pull request rows are well formed (always) and match GitHub (`task hygiene:prs`).
- Design: the shared data models of both post-processors are generated from the schema and
  checked in CI; everything else in a post-processor stays static code. Recorded in the
  architecture (3.4, 11, 13, 14, 15) and the plan (M5, M6, risks, open decisions, roadmap).
- Project scaffold: README, license, contributing guide, issue and PR templates,
  and architecture notes.
- Project plan and a fuller architecture document.
- `LibExportStore` 0.1.0 (provisional name): sanitize and split structured data so
  SavedVariables can hold it, store entries at a path, and summarize what is stored.
- `CLAUDE.md` with the workflow, conventions and pointers an agent session needs.
  The handoff between sessions is the tracked kickoff notes in the project plan.
- Developer tooling: StyLua and Luacheck configuration, a Taskfile, and an
  offline Lua test runner (LuaJIT).
- Schema v1: a JSON Schema for the export envelope (`schema/v1/export.schema.json`), a
  hand-built fixture, and a Python project (`exporters/python`, managed with uv; Black, Ruff,
  Pyrefly, pytest) with a safe SavedVariables reader and tests that validate the fixture
  and reject broken copies.
- `main` is protected by one ruleset ("main checks") that requires the CI jobs; the classic
  branch protection is removed.
- CI: a GitHub Actions workflow (PR title check, Lua checks under LuaJIT and Lua 5.1, Python
  checks on Linux, Windows and macOS, repository hygiene), Dependabot for Actions and uv, and a
  hygiene script that blocks personal data, unknown fixture names and malformed manifests.
- The plan's roadmap now has a milestone status table (with what each needs) and pull request
  tables with links: milestone work in milestone order, and housekeeping kept separate.
- Next-step kickoff notes for CI and the topic tree, and a prompt for the next session, in
  the project plan.
- `docs/CI_AND_RELEASES.md`: a draft plan for CI, semver and conventional-commit releases,
  release artifacts and post-processor packaging.
- Development environment guide (`docs/DEVELOPMENT.md`) for working alone or with Claude Code,
  and `tools/dev-setup.sh` (`task setup`): checks every tool, login and per-machine item a
  session needs, and with `--install` puts pinned, checksum-verified StyLua, Task and uv in
  `~/.local/bin` without sudo. The ESO API documentation file is now git-ignored.
- `docs/RELATED_PROJECTS.md`: what is worth revisiting in other people's projects.

### Changed

- The TypeScript post-processor is formatted with Prettier and linted with ESLint, in `task check`
  and CI. Developing it now needs Node 22.13 or later.
- `tools/dev-setup.sh` checks for lychee, which `task markdown:check` needs, and `--install` asks
  whether to install the version CI uses. It is optional.
- The docs and `tools/dev-setup.sh` no longer assume where the repository is cloned: reference
  checkouts are looked for beside the primary checkout.
- The topic tree drops `character.stats.attributes`: attribute points are part of
  `character.stats.resources`, grouped with the stats of their resource.
- The ESO API reference is now `docs/ESOUIDocumentationP51.txt` (API 101051, the live version) and
  `docs/ESOUIDocumentationP50_2.txt` (updated API 101050, replacing the CharacterMarkdown copy).
  `CLAUDE.md`, `docs/DEVELOPMENT.md`, the plan and `tools/dev-setup.sh` point at them and at the
  ESOUI wiki page the files download from (a free ESOUI account is required).

### Fixed

- A destruction staff skill on a bar now shows in ESO-Hub. The export ties each bar slot to its
  skill line ability, and the link sends that one.
- The ESO-Hub link no longer sends food, drink, potions or poisons, which ESO-Hub did not import.
- An ESO-Hub link clicked in a terminal lost its last fields and imported nothing. Its trailing
  semicolons are now written as `%3B`.
- The export holds the game's curse type (none, vampire or werewolf), and the ESO-Hub link uses it
  instead of guessing from active effects.
- A save no longer mixes servers: an export stored from another one (NA, EU or the test server)
  is dropped, with a chat line saying so.
- `/esoexport clear` and auto-clear did not clear the file: the game does not write a SavedVariables
  file whose global is nil, so the old data loaded again. They now leave an empty export (`meta` only).
- Settings were lost on a UI reload: the settings panel had the same global name as the saved
  settings table and replaced it.
- The `pr-title` check accepts the `deps-dev` scope, which Dependabot uses for development
  dependency updates.
- A LibAsync save whose step raised outside an extractor's `pcall` (in the store or the summary)
  left the task suspended and the save marked as running, so every later `/eox save` said "a save
  is already running" until `/reloadui`. The LibAsync task now has an `OnError` handler that ends
  the save and prints `ESOExporter: the save stopped: <error>`. The LibAsync path was checked in
  game for the first time (LibAsync 3.1.6, API 101051).
- `tools/dev-setup.sh` exited 1 after a successful check (its cleanup trap returned the status
  of a false test), and suggested the `apt`/`brew` command even when only StyLua, Task or uv
  was missing.
