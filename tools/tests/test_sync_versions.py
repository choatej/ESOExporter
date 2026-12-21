from pathlib import Path

import pytest

import check_hygiene as hygiene
import sync_versions

ROOT = Path(__file__).resolve().parents[2]


@pytest.mark.parametrize(
    ("version", "expected"),
    [("0.1.0", 100), ("0.1.1", 101), ("0.2.0", 200), ("1.2.3", 10203), ("10.0.0", 100000)],
)
def test_add_on_version_formula(version: str, expected: int) -> None:
    assert hygiene.add_on_version(version) == expected


@pytest.mark.parametrize("version", ["1.0", "1.0.0-rc.1", "1.100.0", "1.0.100", ""])
def test_add_on_version_rejects(version: str) -> None:
    with pytest.raises(ValueError, match=r"."):
        hygiene.add_on_version(version)


def test_sync_rewrites_only_the_add_on_version() -> None:
    text = (
        "## Title: X\n# start\n## Version: 1.2.3\n# end\n## AddOnVersion: 100\n## APIVersion: 5\n"
    )
    assert sync_versions.sync_text(text) == text.replace("AddOnVersion: 100", "AddOnVersion: 10203")


def test_sync_needs_both_lines() -> None:
    with pytest.raises(ValueError, match="Version"):
        sync_versions.sync_text("## AddOnVersion: 1\n")
    with pytest.raises(ValueError, match="AddOnVersion"):
        sync_versions.sync_text("## Version: 1.0.0\n")


def test_check_reports_a_mismatch_and_the_repository_agrees(tmp_path: Path) -> None:
    folder = tmp_path / "src" / "A"
    folder.mkdir(parents=True)
    (folder / "A.txt").write_text("## Version: 0.2.0\n## AddOnVersion: 100\n", encoding="utf-8")
    assert sync_versions.main(["--root", str(tmp_path), "--check"]) == 1
    assert sync_versions.main(["--root", str(tmp_path)]) == 0
    assert sync_versions.main(["--root", str(tmp_path), "--check"]) == 0
    assert sync_versions.main(["--root", str(ROOT), "--check"]) == 0


def test_hygiene_flags_a_mismatched_add_on_version() -> None:
    problems = hygiene.check_add_on_version("m", {"Version": "0.2.0", "AddOnVersion": "100"})
    assert len(problems) == 1
    assert hygiene.check_add_on_version("m", {"Version": "0.1.0", "AddOnVersion": "100"}) == []
