# Architecture

This describes the code as built. Update this document in the same
pull request as any change that affects it. Anything marked *(verify)* is an
assumption about the game that must be checked in game before relying on it.
The next release is planned in [PROJECT_PLAN.md](PROJECT_PLAN.md), later ones in [ROADMAP.md](ROADMAP.md).

## 1. Purpose and scope

ESOExporter extracts Elder Scrolls Online character and account data as nested
Lua tables and gets it out of the game through SavedVariables. Everything that
turns that data into a readable or shareable format happens outside the game.

The name is deliberately not "Character...": some data is account-level, and
anything the game exposes is in scope over time.

### Goals

- A settings screen in game, so users choose a default set of topics once and
  never type a long command line (important on Steam Deck).
- The add-on, not the post-processor, decides what is extracted. Unselected
  topics cost nothing: no extraction time, no SavedVariables size.
- Formatting never runs in the game.
- A reusable export library that other add-ons can adopt.
- Two post-processors against one versioned contract.

### Non-goals

- Writing files from the game (impossible) or any network access from the add-on.
- Console support. Consoles cannot reach SavedVariables files.
- Markdown or any display formatting inside the add-on.

## 2. Overview

```text
 in game                                          outside the game
 ┌─────────────────────────────────────────┐     ┌───────────────────────┐
 │ Add-on                                  │     │ Post-processors       │
 │  settings screen -> topic selection     │     │  default (local web)  │
 │  extractors -> plain nested tables      │     │  Python CLI           │
 │  login reminder about stored data       │ SV  │  both read the schema │
 │            |                            │---->│  and share fixtures   │
 │            v                            │file └───────────────────────┘
 │ Export library (own manifest)           │
 │  sanitize, split, size report           │
 └─────────────────────────────────────────┘
```

Data flows one way: game, SavedVariables file, post-processor, output file.

## 3. Components

### 3.1 Add-on (`ESOExporter`)

| Module | Responsibility |
|---|---|
| Core | Namespace, version, chat output, game calls, event and command registration (`ESOExporter.lua`) |
| Topic registry | Maps each topic id of the tree to its extractor; rejects ids that are not tree topics (`Registry.lua`) |
| Extractors | One per topic. Read the game, return a plain table of raw values |
| Runner | Run extractors under `pcall`, sanitize, store at the schema path, report (`Runner.lua`; `Run` is synchronous, `RunAsync` does one topic per step under a scheduler the game glue backs with LibAsync) |
| Settings | Saved defaults and the in-game settings panel |
| Commands | `/esoexport` (alias `/eox`) with `help`, `save`, `status`, `names` and `clear`; subcommands are added as needed (`Commands.lua` parses, selects topics and words replies) |
| Presets | Built-in named starting points for the topic choices (`Presets.lua`) |
| Cleanup | Size and age of stored exports, the login reminder, auto-clear and clearing (`Cleanup.lua`) |
| Names | Which ids in the stored data need a name, and asking the game for it (`Names.lua`, `NameResolvers.lua`; 4.4) |

An extractor must not format. It returns what the game said: IDs, enums,
numbers, raw item links, and strings as given. See "Raw data" below.

An extractor file is listed in the manifest after `ESOExporter.lua` and calls
`ESOExporter.Register("<topic id>", function(id) ... return { ... } end)`. Registering an id
that is not a topic of the tree, a group, or a topic twice raises at load. The runner calls the
extractor with its topic id; an error or a result that is not a table fails that topic only, and
a tree topic with no extractor is counted in the summary. `/esoexport save` with no ids runs the
effective topics (the tree's defaults plus the settings screen's choices); with ids, it runs every
topic at or below each one whatever its setting. A save with no ids also removes the stored entry
of every switched-off topic (the current character's and the account's), so the file matches the
choices; a save that names ids removes nothing. The choices are stored account-wide in the main add-on's
own SavedVariables (`ESOExporterSettings`), as are the reminder and auto-clear settings.

### 3.2 Export library (`LibExportStore`, name provisional)

A separate add-on folder with its own manifest (`## IsLibrary: true`,
`## AddOnVersion`; LibStub is deprecated for new libraries). It has **no
dependencies and declares no SavedVariables of its own.** A consuming add-on owns
its table and passes it in, so one consumer's data never loads for the others.

Responsibilities, all as pure functions over tables:

- `Sanitize`: copy a value into a form SavedVariables can store and report what
  was changed or dropped.
- `SplitText` / `JoinText`: cut text into parts under the string limit on UTF-8
  boundaries and rejoin it exactly.
- `Restore`: rejoin sanitized long strings.
- `NewEntry`, `Put`, `Remove`: build and maintain entries inside a container.
- `Summarize`: counts, ages and approximate size, for the login reminder.

It is published to ESOUI only after a second consumer exists or the API has
settled. Until then it lives in this repository.

### 3.3 Schema

The versioned contract between the add-on and every post-processor, kept in
`schema/`:

- The storage envelope (`schema/v1/export.schema.json`, JSON Schema draft 2020-12)
  and, as topics are added, the per-topic shapes. See `schema/README.md`.
- The topic tree (`schema/v1/tree.json`, shape in `tree.schema.json`): ids, labels,
  nesting, defaults, scope and cost class. It is the single source of truth for the settings
  screen and for the post-processors' topic selection. The game cannot read JSON, so the add-on
  loads a generated Lua copy (`src/ESOExporter/TopicTreeData.lua`); a test fails if the copy is
  out of date.
- Golden fixtures: scrubbed SavedVariables files plus the output every post-processor
  must produce from them (`schema/fixtures/expected/`).

### 3.4 Post-processors

The post-processors are a core part of the repository and live in `exporters/`, one folder per
language. `tools/` is only for what supports development.

Both read a SavedVariables file, validate it against the schema, rejoin
`$parts` strings, show ids by the names in the export (4.4), and write output formats.

- **Default:** written in TypeScript and built into one self-contained HTML file that runs
  locally in a browser, nothing to install. It parses the Lua table text in the page; the file
  never leaves the machine. It is distributed on the GitHub release, with the latest release's
  copy also hosted on GitHub Pages, and not in the add-on's download: the ESOUI wiki says not to "include any external files in the addons that are not lua,
  xml or dds (texture files)". ESOUI staff can allow other files on request (see the
  [release rules](https://www.esoui.com/forums/showthread.php?t=10790)).
- **Python:** a command-line tool for scripting, `esoexport`.

The two must produce the same normalized model from the same fixture. Output
formats (JSON, lean Markdown, build summaries) are added per tool.

#### The normalized model

The normalized model keeps the storage envelope's layout (section 4.1) and the game's raw
ids, so the generated `Export` type describes it and no second schema is needed. It keeps the
`names` table (4.4) as it is and resolves nothing; the output formats do the lookups. It undoes
what SavedVariables does to the data:

- Validate the stored form against the schema first; a file with another `meta.schema` is
  refused with a message that says so.
- Join every `$parts` table into one string.
- Write an empty table as `[]` where the schema allows a list and no non-empty object (read
  from the schema, through `$ref` and `anyOf`, ignoring `$defs/value`, which allows
  everything). Anything else stays `{}`.
- Leave out topics the envelope schema has no shape for, and report their ids.

`meta`, `timestamp` and `report` are kept. The expected output for every fixture is in
`schema/fixtures/expected/`; it is compared as parsed JSON, so key order, indentation and
`1` against `1.0` do not matter. The Python code is `esoexporter.model`.

#### The Python command line

`esoexport FILE` writes the normalized model as JSON to standard output; `-o` writes a file and
never the input file. `--format markdown` writes a readable view instead (`esoexporter.markdown`):
a title and contents, then per character an at-a-glance table (level, CP, resources, damage,
critical, penetration, resistances), worn gear in tables by group (with level and quality), skill
bars side by side (slots 1 to 5 and the ultimate), attributes, offense, defense, costs and
progress, then the account, then an appendix with item links and the advanced and defense stats as
exported. A file of one character is titled with the character; with more, each has a section.
Every other topic gets one row of counts. Names from the export are used where it has them and ids
otherwise. The stats in the summary tables are picked by the game's enum ids, so their fixed
English labels do not depend on the export's names. Strings from the file are escaped, since it may be
another person's. `--redact` (`esoexporter.redact`, off by default) applies to either format:
character names become "Character N", character ids "N" (digits, so the result still validates),
guild names and ids are numbered the same way, and `meta.server` and the nicknames given to
collectibles, houses and companions are dropped. The add-on records only nicknames the player
gave, not the game's default ones. `--character NAME` limits any format to one character. There is no account name in an export, and item links carry no maker's
name. Titles and the collection, quest and achievement records are kept.

Some outputs target build-sharing sites. The ESO-Hub Build Editor imports a build from one URL
of raw ids, so its encoder only rearranges exported data and needs no name resolution; the
format, the topics it needs and the sites not supported (UESP for now) are in
[BUILD_SITE_FORMATS.md](BUILD_SITE_FORMATS.md). A site format is fed by a preset that
selects exactly its topics. `esoexport --format esohub` (`esoexporter.esohub`) writes one link per
character; its expected output for the hand-built fixture is `schema/fixtures/expected/esohub.txt`,
which the default post-processor must match too.

#### The default post-processor

`exporters/typescript/src` holds the SavedVariables parser (`luadata.ts`), the schema validator
(`schema.ts`, an Ajv validator compiled at build time) and the normalization (`model.ts`). It does the same
steps as the Python code, and its tests compare against the same expected output. It uses no Node
API, and CI bundles it for the browser to keep it so. One difference: a JavaScript number cannot
hold every integer beyond 2^53, so such a literal is refused rather than rounded.

The output formats follow the Python modules of the same names (`markdown.ts`, `esohub.ts`,
`redact.ts`), and both must write the same text. Every fixture has an expected Markdown file in
`schema/fixtures/expected/`, beside the expected links; the Python tests write them. Where the
languages differ (how a float prints, what counts as whitespace, string order), both follow one
rule: JavaScript's number text (`esoexporter.text`), and Python's whitespace and code point order.

A view is built once, as a list of headings, paragraphs, tables, code and collapsible blocks
holding plain text (`markdown.ts` builds it). `document.ts` writes it as Markdown and `html.ts` as
HTML, so the two cannot differ, and each escapes the text for its own format. `html.ts` makes a
tree of nodes, not markup: the page builds elements from the tree, and the HTML download escapes it
into one file with the page's style and a policy that runs no script and loads nothing. The HTML view
is TypeScript only; the Python tool writes Markdown.

The page (`page.html` and `page.ts`) takes the file from a file picker or drag and drop and
uploads nothing. For each character it shows the HTML view, with an "Open in ESO-Hub" link, JSON,
Markdown and HTML downloads of that character alone and a button that copies the Markdown, under a
redact switch and an ESO-Hub language list. `view.ts` decides what is shown and has no DOM code, so
the tests cover it; `page.ts` puts strings from the file into the page only as text. Redaction applies to the
whole file before it is split by character, so two characters never both become "Character 1"
(`esoexport --character NAME --redact`, which filters first, does number its one character 1).

`npm run build` (`scripts/build-page.mjs`) writes one self-contained file, `dist/esoexporter.html`:
the bundled script and the style are inline. The script is a classic one, not a module, because
browsers do not load modules for a page opened from disk. A Content-Security-Policy
(`default-src 'none'`, with the hashes of that script and style, and `img-src data:` for the tab icon,
which is `assets/icon.svg` inlined at build time) stops the page from fetching,
posting or loading anything, and from running any other script. It does not stop navigation, such as
following the ESO-Hub link, which sends the build's ids to ESO-Hub. The policy also forbids `eval`,
so the schema validator is compiled by the model generator and not in the browser.

The page has an empty `<script type="text/plain" id="preloaded"></script>` for a planned launcher: a
SavedVariables file written there as base64 is read when the page opens.

`browser/page.pw.ts` (Playwright, Chromium) opens the built file from disk and compares its
downloads and links with the shared expected output, and checks that the policy blocks requests.
Firefox is checked by hand before a release.

#### Generated shared models

The shape of the data is defined once, in the schema, and the post-processors do not
hand-write it. The **shared data models** (the typed definitions of the envelope, the
topics and their fields) are **generated** from `schema/v1/`. Each post-processor owns its
own generator, so the output uses that language's idioms. The output is **not committed**:
it is git-ignored and generated when needed, and a content hash of the generator's inputs
makes a run with nothing changed do nothing.

- Python: `exporters/python/scripts/gen_models.py` runs `datamodel-code-generator` (pinned by
  `uv.lock`) to write `TypedDict`s into `src/esoexporter/models/`. They are types only, so
  runtime code imports them under `TYPE_CHECKING` and the `jsonschema` validator stays the
  check on real data.
- TypeScript: `exporters/typescript/scripts/gen-models.mjs` runs `json-schema-to-typescript`
  (pinned by `package-lock.json`) to write interfaces into `src/generated/`. It first merges the
  shared entry definition into each topic property, because the generator treats a `$ref` as
  replacing its neighbours. It also writes `schemas.ts`, which imports the schema files for the
  validator, so a new topic schema needs no list to be edited.

Only the shared data models are generated. Everything else is specific to a
post-processor and is ordinary static code that each one owns: the Lua table parser, the
`$parts` rejoin, name resolution, normalization, output formats and the command-line or
browser interface. Those are behavior, not shape, and the golden fixtures plus the
identical-output test are what keep them in agreement.

The generators' input is the envelope and topic schemas only (not the topic tree). Where the
schema cannot express something the models need (for example which raw integer enum values
map to which names), the fix is an annotation in the schema, not a hand-edited model. So far
the only annotations are the `title`s that name the generated types.

## 4. Data model

### 4.1 Storage layout (schema v1)

The export lives in its own global, `ESOExporterData`, owned by a small separate data
add-on so it gets its own SavedVariables file (see section 7). The envelope is
specified in `schema/v1/export.schema.json`.

```lua
ESOExporterData = {
  meta = {
    schema = 1,
    addon = "ESOExporter", addonVersion = "0.1.0",
    apiVersion = 101051, gameVersion = "eso.live.12.1.7.3318083",
    server = "NA Megaserver",
  },
  account = {                        -- account-level topics
    topics = { ["account.currency"] = <entry>, ... },
  },
  characters = {
    ["<characterId>"] = {            -- stable id, not the name
      name = "...",
      topics = { ["character.equipment.worn"] = <entry>, ... },
    },
  },
}
```

A topic key is the topic's full dotted id from the topic tree (section 6).

An `<entry>` is `{ kind = "data", timestamp = <epoch>, data = <table>, report = <table> }`
(what `LibExportStore.NewEntry` builds). Characters are keyed by character id, a
decimal string, because names can change and repeat across servers.
Account-level and character-level topics are separate scopes so the layout does not
assume "character".

Rules the schema enforces: `meta` is required and `meta.schema` is 1; the top level
holds only `meta`, `account`, `characters` and `names` (4.4); no string reaches 2000 characters; the
key `$parts` appears only in a long-string table (`{ ["$parts"] = { ... } }`, joined
with no separator). Empty tables arrive as `{}` whether they were lists or objects,
because Lua cannot tell them apart; readers must allow for that. Adding optional
fields inside `meta` is not a breaking change. Adding a top-level key is.

A file holds one server's data. `meta` and `account.topics` exist once each, so a save onto an
export whose `meta.server` differs (NA, EU or the test server `PTS`) starts an empty one and says
so in chat, instead of relabelling and mixing what was there. Keying the file by server was not
chosen: it needs a new schema, and exports are meant to be short-lived. Two game accounts on one PC
are handled the same way: the export holds no account name, so the add-on remembers who wrote it in
its own settings file (`ESOExporterSettings.exportAccount`) and starts an empty export when another
account saves.

### 4.2 Raw data

- Store IDs and enums as numbers, item links as the original string, and names
  in a record only where the game returns a name and no ID exists. What the game calls
  the ids goes beside the records, in `names` (4.4).
- Resolve names, bonuses and links in post-processing. This keeps the add-on
  free of set-data library dependencies and keeps display decisions out of the game.
- Use `nil` for absent values, not placeholder strings.
- Store values that are keyed by a game enum as a list of records carrying the id
  (`{ { stat = 7, value = 32506 }, ... }`), not as a table keyed by the id. A Lua table whose
  keys happen to be 1..n reads back as a list (attribute ids are 1, 2 and 3), so a map keyed by
  ids would change shape with the ids it holds.

### 4.3 Limits and the report

- A single string of 2000 characters or more is silently dropped by the game
  (confirmed by ZOS staff in 2020). `Sanitize` replaces a long string with
  `{ ["$parts"] = { ... } }`, each part at most 1900 bytes.
- Functions, userdata, threads, NaN, infinities, cycles, over-deep tables and
  keys that are not strings or numbers are dropped, and each is listed in the
  entry's `report`.
- Key counts are effectively unlimited since the 64-bit Lua VM. A modder reported
  about 130 MB as the practical ceiling before load times and crashes. The report
  includes an approximate byte count so size can be shown and capped.

### 4.4 Names

A post-processor has no game data, so the add-on also stores what the client calls each id in
the export. Records keep raw ids; the post-processors do every lookup.

```lua
ESOExporterData.names = {
  meta = { apiVersion = 101051, gameVersion = "eso.live.12.1.7.3318083", language = "en" },
  kinds = { races = { ["7"] = "..." }, sets = { ["19"] = "..." }, ... },
}
```

- One table per kind, shared by the account and every character. Keys are the ids as strings;
  ids that are only unique together are joined, such as `"3:12"` for a recipe list and index.
  Items are keyed by the item id in their link.
- A save looks up only the ids that have no name yet. A change of API version, game version or
  client language drops the tables and reads them again for everything stored.
- `/esoexport names` reads them all again, and `/esoexport names sets` only one.
- Names are stored as the game answers them. Post-processors strip the grammar suffix (`^F`)
  and show the id when there is no name.
- `Names.lua` (pure) walks the stored data, so every lookup works from stored values alone and
  another character's ids can be named. `NameResolvers.lua` asks the game. With LibAsync the
  lookups run in batches across frames.
- Clearing removes the tables with the export.

## 5. Extraction pipeline

1. Read the effective topic selection from settings (or from a command argument).
2. Take the selected topics in tree order. Topics have no dependencies on each other. Heavy
   topics (inventory, achievements and the like) are off by default.
3. Run each extractor under `pcall`. A failing extractor is recorded in the run
   report and never aborts the others.
   An extractor that cannot be answered right now (house storage outside an owned house, a
   companion not summoned) returns `Runner.KEEP`: nothing is stored, so the earlier entry stays,
   and the summary says so. It is not a failure.
   House storage and the furnishing vault can only be read in an owned house (outside one the game
   answers a vault of 500 slots with none used, which a save must not store over the real contents),
   so while their topics are switched on the add-on also saves them there by itself: two seconds after arriving or after an item moves in a chest
   (`ESOExporter.lua`). That save never drops another server's or account's export. The topics are
   account-wide, so any character's visit updates them. Checked in game (API 101051): the save ran on
   arriving in an owned house and recorded a change made to a chest.
4. Spread work across frames with LibAsync so the client never stalls. LibAsync is optional:
   `RunAsync` takes a scheduler function, the game glue passes a LibAsync task's `Call`, and
   without LibAsync the save runs in one go through `Run`. One chat line says a background save
   started, and the usual summary says it ended; a second save is refused while one runs.
   An extractor is called as `extractor(id, task)`, where `task` is the LibAsync task (nil
   without it), for the heavy topics that need to yield inside their own work. A step that
   raises outside an extractor's `pcall` ends the save through the task's `OnError` handler.
   Checked in game with LibAsync 3.1.6 (API 101051): start line, background run and summary.
   A save of every topic took under a second with no hitch once the names were stored.
5. Sanitize each result into an entry and `Put` it into the container.
6. Look up the names of any new ids (4.4).
7. Print a one-line summary (topics saved, removed, kept, failed and missing an extractor, and
   dropped values) and remind the user that the file is written on `/reloadui`, logout or quit.
   `/esoexport status` gives the size.

## 6. Settings and the topic tree

- **Nodes.** The tree is made of *groups* (they only gate what is below them) and *topics*
  (leaves; each is one stored entry). Every node has a full dotted `id` in snake_case
  (`character.stats.offense`), a label, and a `default`. The two roots are the scopes,
  `account` and `character`. A topic also has a `scope` (equal to its root; it says where the
  entry is stored) and a `cost` (`light` or `heavy`). Heavy topics are off by default and run
  only when asked for. Ids are unique, and each id is its parent's id plus one segment.
- **A topic's id is its storage key.** The entry lives at
  `characters[<characterId>].topics["character.stats.offense"]` (or under `account.topics`).
  The export schema applies the same id pattern to topic keys, so a key that is not a
  well-formed path is rejected. Keys the tree does not know are allowed, so a file from a
  newer add-on still validates and post-processors skip what they do not know.
- **Fine-grained control.** Every node, group or topic, can be switched on or off by itself.
  A user is never forced to pick a bundle.
- **Structure and values are separate.** The tree is fixed and never saved. Saved choices
  are one flat table, `id -> boolean` (overrides), and only entries that differ from the
  node's default are stored (`TopicTree.Compact`). SavedVariables cannot hold functions or
  cycles, which a parent-linked tree would need. A saved id that a later version removed is
  ignored.
- **Gate semantics.** A node is effective when it and every ancestor are on. A child's
  stored value survives its parent being switched off, and counts again when the parent is
  switched back on. The effective state is derived top-down in one pass and kept in memory
  only (`TopicTree.Resolve`).
- **Code.** `src/ESOExporter/TopicTree.lua` is pure Lua with no game calls: `Index` (loads
  and validates the tree), `Resolve`, `Value`, `Topics` (effective topic ids, optionally of
  one scope), `TopicsUnder` (a group's topics, for command arguments) and `Compact`.
- **Presets** (`Presets.lua`, pure) are built-in named starting points: Default, Everything and
  ESO-Hub build. Picking one writes its overrides into the user's choices, which can then be
  changed node by node; nothing about the preset is saved. The list shows the preset that exports
  the same topics as the current choices, else "Custom". A preset with a topic list switches off
  only the highest nodes holding none of its topics, so switching a group back on gives its
  defaults. There is no CharacterMarkdown-style config layer and no user-made presets.
- **Panel.** The settings screen uses LibAddonMenu-2.0, an optional dependency: without it there is
  no screen and the commands work as before; the add-on says so once in chat (the hint is kept in
  `Settings.lua`, and the saved settings remember it was said). Topics with `cost: heavy` say in their
  tooltips that they can add megabytes to the file. `Settings.lua` (pure) turns the tree into the control
  list: each root is a header, each group below it a submenu (nested as the tree is), and every node
  a checkbox. A node under a switched-off ancestor is greyed out and keeps its value; a topic with
  no extractor is greyed out. The checkboxes edit the overrides table, saved
  account-wide with `ZO_SavedVars`. A "Save and reload" button makes an export possible
  without typing. It reloads only when the
  save has finished (a LibAsync save spans frames), not at all if the save stops with an error, and
  keeps the summary in the settings to print after the reload, which empties the chat.
  An "Open the converter" button passes the hosted viewer's address to `RequestOpenUnsafeURL`, and
  the address is written under it, for when it cannot be opened from the game.
  The panel was checked in game on Windows. *(Verify: that it is reachable in gamepad mode on Steam
  Deck.)*
- **Commands** accept the same ids for one-off exports; a group id means every topic
  below it.

## 7. SavedVariables handling

- `SavedVariables/<AddOn>.lua` contains every global the add-on lists. Settings and exports therefore share one file unless the export
  data is owned by a separate small add-on. Splitting keeps the data file easy
  to find, parse and delete. **Decided: separate.** A small data add-on
  `ESOExporterData` (`src/ESOExporterData/`, which lists the `ESOExporterData` global and has
  no code, and marked `IsLibrary` so the add-on list shows it with the libraries; its file is still written and loaded, checked in game) owns the export file; the main add-on depends on it and on `LibExportStore`.
- SavedVariables are loaded into memory at login, so stored exports cost memory
  and load time until cleared. Exports are therefore meant to be short-lived.
- The file is written only on `/reloadui`, logout or quit, so a clear reaches
  the file on the next one of those.

## 8. Login reminder and clearing

Once per UI load, at the first `EVENT_PLAYER_ACTIVATED` (so also after a reload), `Cleanup.lua`
(pure) first removes entries older than the auto-clear setting (never, 7 or 30 days; never by
default), then, unless the reminder is switched off, prints one line if exports are stored: how
many topics and an estimated size, and the two commands that remove them (`/eox clear character` and
`/eox clear all`). `/esoexport status` adds who
they belong to and when the last was saved. The add-on cannot know
whether a post-processor ran, so it goes by age and size. `/esoexport clear all`, or a confirmed button
in the panel, removes every character's and the account's exports. `/esoexport clear character`
removes only the current character's, and leaves `meta`, which says whose server the rest is from;
there is no per-server scope, since a file holds one server's data. A bare `/esoexport clear`
removes nothing and names both commands, so the wider one has to be typed on purpose (a bare
`save` covers only the current character and the account). Auto-clear and both commands
keep the settings and cannot reach downloaded files; the bare `clear` reply and the button's warning say so.
Chat lines are kept short, with no setting for longer ones, and commands in them are colored rather
than quoted. The file on disk follows at the next reload, logout or quit. A clear leaves an export holding only `meta`,
never nil: the game does not write a SavedVariables file whose global is nil, so the old file would
stay and load again (found in game).

## 9. Versioning and compatibility

- `meta.schema` is an integer. A breaking change increments it; post-processors
  support the current and previous schema and say so when they cannot read a file.
- The add-on follows Semantic Versioning once released. The manifest's
  `## APIVersion` is bumped for each game update after checking the changelog.
  The live API version was 101051 (game 12.1.7) when this was written.
- `meta` records add-on, API and game versions so a bug report is reproducible.

## 10. Dependencies

| Library | Plan |
|---|---|
| LibAsync | Optional (`## OptionalDependsOn`): spread extraction across frames; a save runs in one go without it |
| LibAddonMenu-2.0 | Optional (`## OptionalDependsOn`): the settings screen; without it, the slash commands only |
| LibCharacterKnowledge | Not used: crafting knowledge comes from the game API, for the logged-in character |
| LibItemSets | Not used: set names come from the game API (4.4) |
| LibDebugLogger, LibChatMessage | Not used |

Policy: depend on a library only when it removes real work, check its license
and recent update history first, and prefer optional dependencies with a clear
fallback. No console-only libraries. The last survey of the ESOUI Libraries
category is in [HISTORY.md](HISTORY.md).

## 11. Testing

- **Offline Lua tests** under LuaJIT (Lua 5.1) for all pure code: the export
  library, the topic tree, extractors against stubbed game functions.
- **Schema validation** in Python (`jsonschema`, under pytest), run by `task test:python`: the
  fixture must validate and deliberately broken copies must not. The Lua side checks
  the same fixture loads the way the game loads it and that its reports match the
  library's. Both post-processors validate against the same schema file.
- **Golden fixtures** shared by both post-processors.
- **Generated models are built in CI,** before the type check, and tests confirm that each
  topic's model has the keys and required keys of its schema.
- **In-game checklist** for what cannot be stubbed: settings panel, login
  reminder, real extraction on a real character, SavedVariables round trip.

## 12. Security and privacy

- SavedVariables files from other people are untrusted input. Post-processors
  must parse them as data and never execute them.
- Exports can contain account and character names. Fixtures must be scrubbed,
  and post-processors should offer an option to redact identifiers.
- The add-on makes no network requests.

## 13. Repository layout

```text
src/ESOExporter/       the add-on (folder name must match its manifest name)
src/ESOExporterData/   the data add-on: owns the ESOExporterData SavedVariables, no code
src/LibExportStore/    the export library (own manifest, IsLibrary)
schema/                v1/ envelope schema, tree.json and its schema, topic schemas; fixtures/
exporters/python/      Python post-processor, a uv project (the SavedVariables reader, the normalized model, the `esoexport` command and schema tests)
exporters/typescript/  default post-processor
tools/                 development scripts, not shipped: hygiene checks, fixture scrubbing, topic tree, packaging,
                       release helpers, setup and deploy, and the tracked Claude Code skill
pyproject.toml         the uv workspace of the two Python projects, with one lock file (uv.lock)
tools/dev-setup.sh     checks a development machine and installs user-local tools (docs/DEVELOPMENT.md)
tests/lua/             offline Lua tests
.github/               CI, release and API version workflows, Dependabot, issue and PR templates
docs/                  this file, the plan, roadmap, history, user guide, development, release and research notes
```

## 14. Design rules

1. The add-on decides what is exported; settings are in game.
2. Formatting lives in post-processors only.
3. Two post-processors, one schema, shared fixtures.
4. The export library is separate, dependency-free and owns no SavedVariables.
   Export data lives in a separate small data add-on with its own SavedVariables file.
5. Data is stored raw; names and links are resolved outside the game.
6. Account-level and character-level scopes are first-class.
7. PC, macOS and Steam Deck only.
8. The shared data models are generated from the schema by each post-processor's own
   generator, are not committed, and are rebuilt when a content hash of the inputs changes.
   Nothing else is generated; the rest of each post-processor is static code.
9. The default post-processor is TypeScript, built into one self-contained HTML file.

## 15. Open questions

- The final name of the export library.
