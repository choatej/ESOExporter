"""The API name check (tools/scripts/check_api_names.py), on made-up inputs."""

from pathlib import Path

import pytest

import check_api_names

LUACHECKRC = """files["src/ESOExporter/"] = {
    globals = { "ESOExporter" },
    read_globals = {
        "GetThing",
        "LibAsync",
    },
}
files["tests/"] = {
    read_globals = {
        "describe",
    },
}
"""


def test_declared_names_are_the_add_ons_only() -> None:
    assert check_api_names.declared_names(LUACHECKRC) == {"GetThing", "LibAsync"}


def test_a_luacheckrc_without_the_block_is_refused() -> None:
    with pytest.raises(ValueError, match="read_globals"):
        check_api_names.declared_names("std = 'lua51'")


def test_constant_names_are_the_upper_case_strings() -> None:
    source = 'x = { "EQUIP_SLOT_HEAD", "BAG_BANK", "player", "slots", "ESOExporter" }'
    assert check_api_names.constant_names([source]) == {"EQUIP_SLOT_HEAD", "BAG_BANK"}


def test_string_id_prefixes_are_not_constants() -> None:
    assert check_api_names.constant_names(['GetString("SI_ITEMTRAITTYPE", id)']) == set()


def test_missing_names_ignore_libraries_and_need_whole_words() -> None:
    documentation = "* GetThingCount()\n* [BAG_BANK|#BAG_BANK]\n"
    names = {"GetThing", "GetThingCount", "BAG_BANK", "LibAsync"}
    assert check_api_names.missing_names(names, documentation) == ["GetThing"]


def test_documentation_is_chosen_by_its_api_version(tmp_path: Path) -> None:
    (tmp_path / "ESOUIDocumentationP1.txt").write_text("h1. API Version 1\n", encoding="utf-8")
    newer = tmp_path / "ESOUIDocumentationP2.txt"
    newer.write_text("\nh1. API Version 2\n", encoding="utf-8")
    assert check_api_names.find_documentation([tmp_path], "2") == newer
    assert check_api_names.find_documentation([tmp_path], "3") is None
