"""The expected Markdown and links in schema/fixtures/expected/.

The default post-processor's tests compare against the same files. After a deliberate change,
rewrite them with `UPDATE_EXPECTED=1 uv run pytest tests/test_outputs.py` and review the diff.
"""

import os
from typing import Any

import pytest

from esoexporter.esohub import esohub_link
from esoexporter.markdown import to_markdown
from esoexporter.model import load_export
from esoexporter.redact import redact
from esoexporter.schema import ROOT
from esoexporter.text import value_text

FIXTURES = ROOT / "schema" / "fixtures"
EXPECTED = FIXTURES / "expected"
HAND_BUILT = FIXTURES / "hand-built" / "ESOExporterData.lua"
REAL = sorted((FIXTURES / "real").glob("*.lua"))
SOURCES = {"hand-built": HAND_BUILT, **{path.stem: path for path in REAL}}


def check(name: str, text: str) -> None:
    path = EXPECTED / name
    if os.environ.get("UPDATE_EXPECTED"):
        path.write_text(text, encoding="utf-8")
    assert text == path.read_text(encoding="utf-8")


@pytest.mark.parametrize("name", SOURCES)
def test_markdown(name: str) -> None:
    check(f"{name}.md", to_markdown(load_export(SOURCES[name]).export))


def test_redacted_markdown() -> None:
    check("hand-built.redacted.md", to_markdown(redact(load_export(HAND_BUILT).export)))


def test_every_expected_markdown_file_has_a_fixture() -> None:
    names = {path.name for path in EXPECTED.glob("*.md")}
    assert names == {f"{name}.md" for name in SOURCES} | {"hand-built.redacted.md"}


def test_link_from_the_real_exports_together() -> None:
    """One character with every real topic, so the link has every field a fixture can fill."""
    topics: dict[str, Any] = {}
    for path in REAL:
        for character in load_export(path).export.get("characters", {}).values():
            topics |= character["topics"]
    link = esohub_link(topics)
    assert link is not None
    check("esohub-real.txt", f"{link.url}\n")


# The default post-processor's tests have the same table.
@pytest.mark.parametrize(
    ("value", "text"),
    [
        (5, "5"),
        (5.0, "5"),
        (-0.0, "0"),
        (0.5, "0.5"),
        (0.1 + 0.2, "0.30000000000000004"),
        (0.00001, "0.00001"),
        (-0.0000015, "-0.0000015"),
        (1.5e-7, "1.5e-7"),
        (1e16, "10000000000000000"),
        (1e21, "1e+21"),
    ],
)
def test_numbers_are_written_as_javascript_writes_them(value: float, text: str) -> None:
    assert value_text(value) == text


def test_redaction_removes_guild_names_and_nicknames() -> None:
    export = load_export(HAND_BUILT).export
    redacted = redact(export)
    topics: Any = redacted.get("account", {}).get("topics", {})
    guild = topics["account.guilds"]["data"]["guilds"][0]
    assert (guild["id"], guild["name"]) == (1, "Guild 1")
    text = str(redacted)
    assert "Test Guild One" not in text
    assert "nickname" not in text
    assert "Test Guild One" in str(export)
