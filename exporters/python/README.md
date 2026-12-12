# esoexporter (Python post-processor)

Reads an ESOExporter SavedVariables file outside the game, validates it against the
schema in `../../schema`, and turns it into the normalized model; a command line and
Markdown output come in later steps.

It holds a safe SavedVariables reader (`esoexporter.luadata`), the normalized model
(`esoexporter.model`, described in ARCHITECTURE.md 3.4) and the schema tests. It is a
[uv](https://docs.astral.sh/uv/) project.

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
