"""Validate the scrubbed real exports in schema/fixtures/real/."""

from pathlib import Path

import pytest

from esoexporter import luadata
from esoexporter.schema import ROOT, export_validator

REAL = sorted((ROOT / "schema" / "fixtures" / "real").glob("*.lua"))


@pytest.mark.parametrize("path", REAL, ids=[p.name for p in REAL])
def test_real_fixture_is_valid(path: Path) -> None:
    export = luadata.load(path)["ESOExporterData"]
    errors = [e.message for e in export_validator().iter_errors(export)]
    assert errors == []
