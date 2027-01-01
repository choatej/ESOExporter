# Schema

The versioned contract between the add-on and every post-processor.

| Path | What |
|---|---|
| `v1/export.schema.json` | The storage envelope of schema version 1 (JSON Schema draft 2020-12) |
| `v1/tree.json` | The topic tree: every group and topic a user can switch on or off |
| `v1/tree.schema.json` | The shape of `tree.json` |
| `fixtures/hand-built/ESOExporterData.lua` | A fixture written by hand to the schema; no real data |
| `v1/topics/*.schema.json` | The shape of each topic's data |
| `fixtures/real/*.lua` | Scrubbed output from the game |
| `fixtures/expected/` | What every post-processor must produce from each fixture: the normalized model (`*.json`), the Markdown view (`*.md`) and ESO-Hub links (`esohub*.txt`) (ARCHITECTURE.md 3.4) |
| `fixtures/allowed-names.txt` | The invented names a fixture may hold |

Topic shapes are not part of the envelope. Each topic adds its own schema in the pull
request that adds the topic, as `v1/topics/<topic id>.schema.json`, and the envelope's
`$defs/topics` points at it by id; until then an entry's `data` is any sanitized value.
`character.identity` is the first. Scrubbed real output goes in `fixtures/real/`
(`tools/scripts/scrub_export.py` makes it), and the Python tests validate whatever is there.

Post-processors generate their data models from the envelope and topic schemas, so a topic
property in the envelope has a `title` (`<topic id> entry`) that names its generated type.

## The envelope and the tree

The layout of an export, its rules and the meaning of the tree's nodes are described in
[ARCHITECTURE.md](../docs/ARCHITECTURE.md), sections 4 and 6.

## The topic tree

The schema cannot state that ids are unique, that each id is its parent's id plus one segment,
or that a topic's scope is its root; the Python tests and the Lua loader check those.

The game cannot read JSON, so `src/ESOExporter/TopicTreeData.lua` is generated from `tree.json`:

```sh
python3 tools/scripts/gen_tree_lua.py          # rewrite it after editing tree.json
python3 tools/scripts/gen_tree_lua.py --check  # fail if it is out of date
```

A test (`test_lua_copy_is_current`) fails when the two disagree.

## Versioning

A breaking change adds `v2/` next to `v1/` and increments `meta.schema`
([ARCHITECTURE.md](../docs/ARCHITECTURE.md), section 9).

## Checking

```sh
task test:python        # needs uv; or `uv run pytest` in exporters/python
```

The Python tests parse the fixture with a safe reader (`exporters/python/src/esoexporter/luadata.py`,
which never executes the file), validate it, and confirm that deliberately broken copies fail.
`task test` checks the same fixture from the Lua side.

## Fixtures

Fixtures are scrubbed or invented. Real SavedVariables files and personal data never enter
the repository. The hand-built fixture holds every topic with invented values; the files in
`fixtures/real/` are scrubbed output from the game.
