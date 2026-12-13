# esoexporter (Python post-processor)

Reads an ESOExporter SavedVariables file outside the game, validates it against the
schema in `../../schema`, and writes it as JSON, as a Markdown summary or as ESO-Hub Build Editor links. It is a
[uv](https://docs.astral.sh/uv/) project. It reads the schema from the repository, so run it
from a checkout.

## Command line

From this directory (from the repository root, use `uv run --package esoexporter esoexport`):

```sh
uv run esoexport ESOExporterData.lua                        # JSON to standard output
uv run esoexport ESOExporterData.lua -o export.json         # JSON to a file
uv run esoexport ESOExporterData.lua --format markdown -o build.md
uv run esoexport ESOExporterData.lua --redact               # safe to share
uv run esoexport ESOExporterData.lua --format esohub --character "My Character"
```

| Option | Meaning |
|---|---|
| `--format json\|markdown\|esohub` | `json` (default) is the whole normalized model. `markdown` is a summary per character: identity, stats, worn gear, skill bars, and a count for each other topic. `esohub` is one [Build Editor](https://eso-hub.com/en/build-editor) link per character, one per line. |
| `--character NAME` | Only the character with this name, ignoring case. |
| `--lang en\|de\|fr\|ru\|es` | The language of the ESO-Hub page (default `en`), with `--format esohub` only. |
| `-o FILE`, `--output FILE` | Write to a file instead of standard output. It refuses to overwrite the input. |
| `--redact` | Character names become "Character 1", "Character 2" and so on, character ids "1", "2", and the server name is left out. Item links are unchanged. |

## ESO-Hub links

Open the link in a browser; the build appears in ESO-Hub's editor. Save in game with the "ESO-Hub
build" preset first. A character without identity data gets no link, and other missing topics leave
their part empty; both are reported on standard error. The link holds no character name or id.
ESO-Hub does not document the format, so some values (curse, food, shields, poisons) are not yet
confirmed: compare the build with your character.

Names of items, sets, abilities and the like are not resolved yet, so the Markdown view shows
the game's ids and item links. Errors and skipped topics go to standard error.

## From Python

`esoexporter.luadata` is a safe SavedVariables reader and `esoexporter.model` the normalized
model (ARCHITECTURE.md 3.4).

```python
from esoexporter.model import load_export, to_json

result = load_export("ESOExporterData.lua")  # raises ExportError if it cannot be read
print(to_json(result.export))
print(result.skipped_topics)  # topics this version has no schema for
```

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

From the repository root, `task python:check` runs all of the above.
