"""The script that scrubs a real export into a fixture (tools/scripts/scrub_export.py)."""

import copy
from pathlib import Path

import scrub_export
from esoexporter import luadata
from esoexporter.schema import export_validator

ROOT = Path(__file__).resolve().parents[2]
HAND_BUILT = luadata.load(ROOT / "schema/fixtures/hand-built/ESOExporterData.lua")[
    "ESOExporterData"
]


def test_scrub_keeps_one_character_under_a_fake_id_and_name() -> None:
    real = copy.deepcopy(HAND_BUILT)
    real["characters"] = {"8800000000000009": {"name": "Somebody Real", "topics": {}}}
    scrubbed = scrub_export.scrub(real)
    assert scrubbed["characters"] == {
        scrub_export.FAKE_ID: {"name": scrub_export.FAKE_NAME, "topics": {}}
    }


def test_dump_round_trips_through_the_safe_reader() -> None:
    again = luadata.loads(scrub_export.dump(HAND_BUILT))["ESOExporterData"]
    assert again == HAND_BUILT
    assert not list(export_validator().iter_errors(again))
