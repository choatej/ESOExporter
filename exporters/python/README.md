# esoexporter (Python post-processor)

Reads the SavedVariables file of the [ESOExporter](https://github.com/choatej/ESOExporter)
add-on for The Elder Scrolls Online outside the game, validates it, and writes it as JSON, as a
Markdown summary or as ESO-Hub Build Editor links. It needs Python 3.11 or newer.

## Install

Install the wheel from a release:

```sh
uv tool install ./esoexporter-X.Y.Z-py3-none-any.whl   # or: pipx install <the same file>
```

## Command line

```sh
esoexport ESOExporterData.lua                        # JSON to standard output
esoexport ESOExporterData.lua -o export.json         # JSON to a file
esoexport ESOExporterData.lua --format markdown -o build.md
esoexport ESOExporterData.lua --redact               # safe to share
esoexport ESOExporterData.lua --format esohub --character "My Character"
```

| Option | Meaning |
|---|---|
| `--format json\|markdown\|esohub` | `json` (default) is the whole normalized model. `markdown` is a readable summary: at a glance, gear, skill bars, stats, progress, account and an appendix of raw data, with a row of counts for each other topic. `esohub` is one [Build Editor](https://eso-hub.com/en/build-editor) link per character, one per line. |
| `--character NAME` | Only the character with this name, ignoring case. |
| `--lang en\|de\|fr\|ru\|es` | The language of the ESO-Hub page (default `en`), with `--format esohub` only. |
| `-o FILE`, `--output FILE` | Write to a file instead of standard output. It refuses to overwrite the input. |
| `--redact` | Character names become "Character 1", "Character 2" and so on and their ids "1", "2"; guilds are numbered the same way ("Guild 1"); the server name and your nicknames for collectibles, houses and companions are left out. Item links are unchanged. |
| `--version` | Print the version and exit. |

## ESO-Hub links

Open the link in a browser; the build appears in ESO-Hub's editor. Save in game with the "ESO-Hub
build" preset first. A character without identity data gets no link, and other missing topics leave
their part empty; both are reported on standard error. The link holds no character name or id.
ESO-Hub does not document the format, so compare the build with your character. It drops a shield
that has no set, and the link sends no food, drink, potions or poisons.

The Markdown view shows the game's names where the export holds them, and ids and item links
otherwise. Item level and quality appear only in exports saved by an add-on that records them. Errors and skipped topics go to standard error.

## From Python

`esoexporter.luadata` is a safe SavedVariables reader and `esoexporter.model` the normalized
model
([architecture](https://github.com/choatej/ESOExporter/blob/main/docs/ARCHITECTURE.md), 3.4).

```python
from esoexporter.model import load_export, to_json

result = load_export("ESOExporterData.lua")  # raises ExportError if it cannot be read
print(to_json(result.export))
print(result.skipped_topics)  # topics this version has no schema for
```

## From a checkout

This is a [uv](https://docs.astral.sh/uv/) project inside the ESOExporter repository. Run the
command without installing it with `uv run --package esoexporter esoexport`.

After a deliberate change to the model or a fixture, rewrite the expected output with
`UPDATE_EXPECTED=1 uv run pytest tests/test_model.py` (JSON), `tests/test_outputs.py` (Markdown and
links) or `tests/test_cli.py` (`esohub.txt`) and review the diff. The TypeScript tests read the
same files.

The `TypedDict` models in `src/esoexporter/models/` are generated from `../../schema`, are
git-ignored and are never edited. A content hash makes the generator do nothing when they are
current. Import them under `TYPE_CHECKING` only.

```sh
uv sync                      # create the workspace's .venv (at the repository root)
uv run python scripts/gen_models.py   # generate the models (before pyrefly)
uv run pytest                # tests (add --cov=esoexporter for coverage)
uv run ruff check            # lint
uv run black --check .       # formatting (`uv run black .` applies it)
uv run pyrefly check         # type check
```

From the repository root, `task python:check` runs all of the above, and `task package` builds the
wheel and sdist (a plain `uv build` leaves out the schema).
