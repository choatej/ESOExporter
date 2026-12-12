# esoexporter (Python post-processor)

Reads an ESOExporter SavedVariables file outside the game, validates it against the
schema in `../../schema`, and writes it as JSON or as a Markdown summary. It is a
[uv](https://docs.astral.sh/uv/) project. It reads the schema from the repository, so run it
from a checkout.

## Command line

From this directory (from the repository root, use `uv run --package esoexporter esoexport`):

```sh
uv run esoexport ESOExporterData.lua                        # JSON to standard output
uv run esoexport ESOExporterData.lua -o export.json         # JSON to a file
uv run esoexport ESOExporterData.lua --format markdown -o build.md
uv run esoexport ESOExporterData.lua --redact               # safe to share
```

| Option | Meaning |
|---|---|
| `--format json\|markdown` | `json` (default) is the whole normalized model. `markdown` is a summary per character: identity, stats, worn gear, skill bars, and a count for each other topic. |
| `-o FILE`, `--output FILE` | Write to a file instead of standard output. It refuses to overwrite the input. |
| `--redact` | Character names become "Character 1", "Character 2" and so on, character ids "1", "2", and the server name is left out. Item links are unchanged. |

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
`UPDATE_EXPECTED=1 uv run pytest tests/test_model.py` and review the diff.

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
