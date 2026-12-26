"""The `esoexport` command, the redaction and the Markdown view."""

import copy
import json
import os
import shutil
import tomllib
from pathlib import Path
from typing import Any
from urllib.parse import unquote

import pytest

from esoexporter import markdown
from esoexporter.cli import main
from esoexporter.esohub import TOPICS, esohub_link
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
    assert "left out unknown topics: fixture.dropped, fixture.long_text" in captured.err


@pytest.mark.parametrize("option", ["-o", "--output"])
def test_output_to_a_file(tmp_path: Path, capsys: pytest.CaptureFixture[str], option: str) -> None:
    path = tmp_path / "out.json"
    assert main([str(HAND_BUILT), option, str(path)]) == 0
    assert capsys.readouterr().out == ""
    assert path.read_bytes() == to_json(hand_built()).encode("utf-8")


def test_version(capsys: pytest.CaptureFixture[str]) -> None:
    project = tomllib.loads((ROOT / "exporters/python/pyproject.toml").read_text(encoding="utf-8"))
    with pytest.raises(SystemExit) as stopped:
        main(["--version"])
    assert stopped.value.code == 0
    assert capsys.readouterr().out == f"esoexport {project['project']['version']}\n"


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
        assert f"```\n{item['link']}\n```\n" in view
    for heading in ("At a glance", "Gear", "Skill bars", "Attributes", "Offense", "Defense"):
        assert f"\n### {heading}\n" in view
    assert "\n## Test Character One\n" in view
    assert "\n## Test Character Two\n" in view
    assert "\n| Skill lines | " in view
    assert "\n| Tool wheel | 0 filled slots |\n" in view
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
    assert written_out | set(markdown._COUNTED) | set(markdown._TALLIED) == set(
        envelope["$defs"]["topics"]["properties"]
    )


@pytest.mark.parametrize("path", sorted((FIXTURES / "real").glob("*.lua")), ids=lambda p: p.stem)
def test_markdown_renders_every_real_fixture(path: Path) -> None:
    assert "\n<sub>ESO export: " in markdown.to_markdown(load_export(path).export)


def test_markdown_escapes_strings_from_the_file() -> None:
    export = hand_built()
    export["characters"][ONE]["name"] = "<img src=x>\n# *bold*"
    worn = export["characters"][ONE]["topics"]["character.equipment.worn"]["data"]
    worn["items"][0]["link"] = "|H`x`\n# heading"
    view = markdown.to_markdown(export)
    assert r"## \<img src=x\> \# \*bold\*" in view
    assert "```\n|H`x` # heading\n```" in view


def test_markdown_of_an_export_with_no_characters() -> None:
    export: Any = {"meta": hand_built()["meta"]}
    assert "No characters in this export." in markdown.to_markdown(export)


def test_esohub_format_writes_the_expected_links(capsys: pytest.CaptureFixture[str]) -> None:
    assert main([str(HAND_BUILT), "--format", "esohub"]) == 0
    captured = capsys.readouterr()
    expected = FIXTURES / "expected" / "esohub.txt"
    if os.environ.get("UPDATE_EXPECTED"):
        expected.write_text(captured.out, encoding="utf-8")
    assert captured.out == expected.read_text(encoding="utf-8")
    assert "Test Character" not in captured.out
    assert ONE not in captured.out


def test_esohub_fields_from_real_exports() -> None:
    topics: dict[str, Any] = {}
    for path in sorted((FIXTURES / "real").glob("*.lua")):
        for character in load_export(path).export.get("characters", {}).values():
            topics |= character["topics"]
    link = esohub_link(topics, "de")
    assert link is not None
    assert link.missing_topics == []
    url, data = link.url.split("?addondata=")
    assert url == "https://eso-hub.com/de/build-editor"
    assert data.endswith("%3B%3B")
    fields = unquote(data).split(";")
    assert len(fields) == 16
    class_id, race_id, role, attributes, curse, mundus, lines, bar1, bar2 = fields[:9]
    passives, slotted, points, gear, food, potions, end = fields[9:]
    assert (class_id, race_id, role) == ("6", "3", "1")
    assert attributes == "0:25:39"  # stamina:magicka:health
    assert (curse, mundus, food) == ("1", "13975", "")
    assert lines == "22,27,28"
    assert bar1.split(",")[1] == "215731:5:24:64"  # a scribed skill and its scripts
    assert len(bar1.split(",")) == len(bar2.split(",")) == 6
    assert len(passives.split(",")) > 0
    assert slotted == "8,12,3,32,2,34,35,270,88,78,92,66"  # disciplines 1, 2, 3
    assert all(":" in entry for entry in points.split(","))
    assert gear.startswith("4:11:207:2:10,5:11:207:3:24,20:15:207:3:10,0:2:640:18:19,")
    assert (potions, end) == ("", "")


def test_esohub_without_optional_topics() -> None:
    identity = {"raceId": 3, "classId": 6, "lfgRole": 0}
    link = esohub_link({"character.identity": {"data": identity}})
    assert link is not None
    assert link.url == "https://eso-hub.com/en/build-editor?addondata=6;3;;;0" + "%3B" * 11
    assert link.missing_topics == list(TOPICS[1:])
    assert esohub_link({}) is None


@pytest.mark.parametrize(("curse_type", "expected"), [(None, "2"), (0, "0"), (1, "1")])
def test_esohub_prefers_the_games_curse_type(curse_type: int | None, expected: str) -> None:
    identity: dict[str, Any] = {"raceId": 3, "classId": 6}
    if curse_type is not None:
        identity["curseType"] = curse_type
    link = esohub_link(
        {
            "character.identity": {"data": identity},
            "character.effects": {"data": {"effects": [{"abilityId": 35658}]}},
        }
    )
    assert link is not None
    assert unquote(link.url).split(";")[4] == expected


def test_esohub_sends_the_skill_lines_ability_for_a_bar_slot() -> None:
    identity = {"raceId": 3, "classId": 6}
    slot = {"index": 3, "type": 1, "id": 39073, "abilityId": 39073, "progressionIndex": 28}
    line = {
        "type": 2,
        "abilities": [{"abilityId": 39052, "progressionIndex": 28, "passive": False}],
    }
    link = esohub_link(
        {
            "character.identity": {"data": identity},
            "character.skills.bars": {"data": {"bars": [{"category": 1, "slots": [slot]}]}},
            "character.skills.lines": {"data": {"lines": [line]}},
        }
    )
    assert link is not None
    assert unquote(link.url).split(";")[8] == "39052,0,0,0,0,0"


def test_esohub_leaves_poisons_out() -> None:
    items = [
        {"slot": 13, "link": "|H0:item:76827:36:50:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:0:6|h|h"},
        {"slot": 14, "link": "|H0:item:79690:6:1:0:0:0:0:0:0:0:0:0:0:0:0:36:0:0:0:0:0|h|h"},
    ]
    identity = {"raceId": 3, "classId": 6}
    link = esohub_link(
        {
            "character.identity": {"data": identity},
            "character.equipment.worn": {"data": {"items": items}},
        }
    )
    assert link is not None
    assert unquote(link.url).split(";")[12] == ""


def test_character_picks_one_by_name(capsys: pytest.CaptureFixture[str]) -> None:
    assert main([str(HAND_BUILT), "--character", "test character one"]) == 0
    assert list(json.loads(capsys.readouterr().out)["characters"]) == [ONE]


def test_an_unknown_character_is_an_error(capsys: pytest.CaptureFixture[str]) -> None:
    assert main([str(HAND_BUILT), "--format", "esohub", "--character", "Nobody"]) == 1
    captured = capsys.readouterr()
    assert captured.out == ""
    assert "no character named 'Nobody'" in captured.err


def test_lang_needs_the_esohub_format(capsys: pytest.CaptureFixture[str]) -> None:
    with pytest.raises(SystemExit):
        main([str(HAND_BUILT), "--lang", "de"])
    assert "only to --format esohub" in capsys.readouterr().err
