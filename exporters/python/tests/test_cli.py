"""The `esoexport` command, the redaction and the Markdown view."""

import copy
import json
import shutil
from pathlib import Path
from typing import Any

import pytest

from esoexporter import markdown
from esoexporter.cli import main
from esoexporter.model import load_export, to_json
from esoexporter.redact import redact
from esoexporter.schema import ROOT, export_registry, export_validator

FIXTURES = ROOT / "schema" / "fixtures"
HAND_BUILT = FIXTURES / "hand-built" / "ESOExporterData.lua"
ONE = "4500000000000001"


def hand_built() -> Any:
    return load_export(HAND_BUILT).export


def test_the_default_is_json_on_standard_output(capsys: pytest.CaptureFixture[str]) -> None:
    assert main([str(HAND_BUILT)]) == 0
    captured = capsys.readouterr()
    assert captured.out == to_json(hand_built())
    assert "left out unknown topics: account.currency" in captured.err


@pytest.mark.parametrize("option", ["-o", "--output"])
def test_output_to_a_file(tmp_path: Path, capsys: pytest.CaptureFixture[str], option: str) -> None:
    path = tmp_path / "out.json"
    assert main([str(HAND_BUILT), option, str(path)]) == 0
    assert capsys.readouterr().out == ""
    assert path.read_bytes() == to_json(hand_built()).encode("utf-8")


def test_markdown_format(capsys: pytest.CaptureFixture[str]) -> None:
    assert main([str(HAND_BUILT), "--format", "markdown"]) == 0
    assert capsys.readouterr().out == markdown.to_markdown(hand_built())


def test_the_input_is_never_overwritten(tmp_path: Path, capsys: pytest.CaptureFixture[str]) -> None:
    path = tmp_path / "ESOExporterData.lua"
    shutil.copyfile(HAND_BUILT, path)
    assert main([str(path), "-o", str(path)]) == 1
    assert "not overwriting" in capsys.readouterr().err
    assert path.read_bytes() == HAND_BUILT.read_bytes()


@pytest.mark.parametrize(("content", "message"), [(None, "No such file"), ("x(", "not a Saved")])
def test_a_file_that_cannot_be_read(
    tmp_path: Path, capsys: pytest.CaptureFixture[str], content: str | None, message: str
) -> None:
    path = tmp_path / "file.lua"
    if content is not None:
        path.write_text(content, encoding="utf-8")
    output = tmp_path / "out.json"
    assert main([str(path), "-o", str(output)]) == 1
    captured = capsys.readouterr()
    assert captured.out == ""
    assert captured.err.startswith("esoexport: ")
    assert message in captured.err
    assert not output.exists()


def test_redact_replaces_names_ids_and_server(capsys: pytest.CaptureFixture[str]) -> None:
    export = hand_built()
    assert main([str(HAND_BUILT), "--redact"]) == 0
    output = capsys.readouterr().out
    result = json.loads(output)
    assert list(result["characters"]) == ["1", "2"]
    assert [c["name"] for c in result["characters"].values()] == ["Character 1", "Character 2"]
    assert result["characters"]["1"]["topics"] == export["characters"][ONE]["topics"]
    assert "server" not in result["meta"]
    assert export["meta"]["server"] not in output
    assert ONE not in output
    assert "Test Character" not in output
    assert not list(export_validator().iter_errors(result))


def test_redact_does_not_change_its_input() -> None:
    export = hand_built()
    before = copy.deepcopy(export)
    redact(export)
    assert export == before


def test_markdown_holds_the_build_summary() -> None:
    export = hand_built()
    view = markdown.to_markdown(export)
    topics = export["characters"][ONE]["topics"]
    for item in topics["character.equipment.worn"]["data"]["items"]:
        assert f"`{item['link']}`" in view
    for heading in ("Identity", "Attributes", "Offense", "Defense", "Gear", "Skill bars"):
        assert f"\n### {heading}\n" in view
    assert "\n## Test Character One\n" in view
    assert "\n## Test Character Two\n" in view
    assert "\n- Skill lines: " in view
    assert "\n- Tool wheel: 0 filled slots\n" in view
    assert "\n\n\n" not in view


def test_every_topic_with_a_schema_is_shown() -> None:
    envelope, _ = export_registry()
    written_out = {
        "character.identity",
        "character.equipment.worn",
        "character.skills.bars",
        "character.stats.resources",
        "character.stats.offense",
        "character.stats.defense",
        "character.stats.advanced",
    }
    assert written_out | set(markdown._COUNTED) == set(envelope["$defs"]["topics"]["properties"])


@pytest.mark.parametrize("path", sorted((FIXTURES / "real").glob("*.lua")), ids=lambda p: p.stem)
def test_markdown_renders_every_real_fixture(path: Path) -> None:
    assert markdown.to_markdown(load_export(path).export).startswith("# ESO export\n")


def test_markdown_escapes_strings_from_the_file() -> None:
    export = hand_built()
    export["characters"][ONE]["name"] = "<img src=x>\n# *bold*"
    worn = export["characters"][ONE]["topics"]["character.equipment.worn"]["data"]
    worn["items"][0]["link"] = "|H`x`\n# heading"
    view = markdown.to_markdown(export)
    assert r"## \<img src=x\> \# \*bold\*" in view
    assert "``|H`x` # heading``" in view


def test_markdown_of_an_export_with_no_characters() -> None:
    export: Any = {"meta": hand_built()["meta"]}
    assert "No characters in this export." in markdown.to_markdown(export)
