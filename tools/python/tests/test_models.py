"""The generated TypedDict models follow the schema (scripts/gen_models.py)."""

import importlib
import json
import shutil
import sys
from typing import NotRequired, get_args, get_origin, get_type_hints

import pytest

import gen_models

ENVELOPE = json.loads((gen_models.SCHEMA_DIR / "export.schema.json").read_text(encoding="utf-8"))
TOPIC_IDS = sorted(ENVELOPE["$defs"]["topics"]["properties"])


def load_models(directory, monkeypatch):
    """Import the package generated into directory, dropping any earlier import of that name."""
    monkeypatch.syspath_prepend(str(directory.parent))
    for name in list(sys.modules):
        if name.split(".")[0] == directory.name:
            monkeypatch.delitem(sys.modules, name)
    importlib.invalidate_caches()
    return importlib.import_module(f"{directory.name}.export_schema")


def keys(model):
    """(all keys, required keys) of a TypedDict.

    Read from the hints: __required_keys__ is wrong under postponed annotations.
    """
    hints = get_type_hints(model, include_extras=True)
    return set(hints), {k for k, hint in hints.items() if get_origin(hint) is not NotRequired}


@pytest.fixture(scope="module")
def generated(tmp_path_factory):
    directory = tmp_path_factory.mktemp("generated") / "models_under_test"
    assert gen_models.generate(out_dir=directory)
    return directory


def test_every_topic_has_a_named_entry(generated, monkeypatch):
    models = load_models(generated, monkeypatch)
    entries = get_type_hints(models.Topics)
    assert sorted(entries) == TOPIC_IDS
    for topic_id, entry in entries.items():
        # The name comes from the "title" each topic property carries in the envelope schema.
        assert entry.__name__.endswith("Entry"), topic_id


@pytest.mark.parametrize("topic_id", TOPIC_IDS)
def test_topic_data_matches_its_schema(topic_id, generated, monkeypatch):
    models = load_models(generated, monkeypatch)
    path = gen_models.SCHEMA_DIR / "topics" / f"{topic_id}.schema.json"
    schema = json.loads(path.read_text(encoding="utf-8"))
    entry = get_type_hints(models.Topics)[topic_id]
    data = get_args(get_type_hints(entry)["data"])[0]
    assert keys(data) == (set(schema["properties"]), set(schema.get("required", [])))


def test_regenerates_only_when_the_schema_changes(tmp_path, monkeypatch):
    schema_dir = tmp_path / "schema"
    shutil.copytree(gen_models.SCHEMA_DIR, schema_dir)
    out_dir = tmp_path / "models_changed"
    assert gen_models.generate(schema_dir, out_dir)
    assert not gen_models.generate(schema_dir, out_dir)

    path = schema_dir / "topics" / "character.identity.schema.json"
    identity = json.loads(path.read_text(encoding="utf-8"))
    identity["properties"]["added"] = {"type": "integer"}
    path.write_text(json.dumps(identity), encoding="utf-8")

    assert gen_models.generate(schema_dir, out_dir)
    models = load_models(out_dir, monkeypatch)
    assert "added" in get_type_hints(models.CharacterIdentity)


def test_leaves_a_directory_it_did_not_generate(tmp_path):
    (tmp_path / "mine.py").write_text("", encoding="utf-8")
    with pytest.raises(RuntimeError):
        gen_models.generate(out_dir=tmp_path)
    assert (tmp_path / "mine.py").exists()
