"""The package builder. Installing the built wheel needs the network, so that is `--check`."""

import tarfile
import zipfile
from pathlib import Path

import pytest

import build_packages as packages
from check_hygiene import tracked_files

ROOT = Path(__file__).resolve().parents[2]


def test_the_zip_holds_the_add_ons_and_nothing_else(tmp_path: Path) -> None:
    target = packages.build_addon_zip(ROOT, tmp_path)
    with zipfile.ZipFile(target) as archive:
        names = set(archive.namelist())
    assert {name.split("/")[0] for name in names} == set(packages.ADDONS)
    for addon in packages.ADDONS:
        assert {f"{addon}/{addon}.txt", f"{addon}/LICENSE"} <= names
    assert "ESOExporter/CHANGELOG.md" in names
    sources = {p.removeprefix("src/") for p in tracked_files(ROOT) if p.startswith("src/")}
    assert sources <= names
    assert len(names) == len(sources) + len(packages.ADDONS) + 1


def test_the_zip_is_the_same_every_time(tmp_path: Path) -> None:
    first = packages.build_addon_zip(ROOT, tmp_path).read_bytes()
    assert packages.build_addon_zip(ROOT, tmp_path).read_bytes() == first


def test_the_python_packages_hold_the_schema_and_models(tmp_path: Path) -> None:
    wheel, sdist = packages.build_python(ROOT, tmp_path)
    wanted = {
        "esoexporter/_schema/v1/export.schema.json",
        "esoexporter/_schema/v1/topics/character.identity.schema.json",
        "esoexporter/models/export_schema.py",
        "esoexporter/py.typed",
    }
    with zipfile.ZipFile(wheel) as archive:
        names = set(archive.namelist())
    assert wanted <= names
    assert any(name.endswith("LICENSE") for name in names)
    with tarfile.open(sdist) as archive:
        members = {name.split("/", 1)[1] for name in archive.getnames() if "/" in name}
    assert {f"src/{name}" for name in wanted} <= members
    # Nothing was left behind in the source tree.
    assert not (ROOT / packages.PYTHON_PROJECT / "src" / "esoexporter" / "_schema").exists()


def test_the_licence_copy_matches_the_repository_licence() -> None:
    copy = ROOT / packages.PYTHON_PROJECT / "LICENSE"
    assert copy.read_bytes() == (ROOT / "LICENSE").read_bytes()


def test_versions_must_agree(tmp_path: Path) -> None:
    manifest = tmp_path / "src" / "ESOExporter" / "ESOExporter.txt"
    manifest.parent.mkdir(parents=True)
    manifest.write_text("## Version: 0.2.0\n", encoding="utf-8")
    project = tmp_path / packages.PYTHON_PROJECT / "pyproject.toml"
    project.parent.mkdir(parents=True)
    project.write_text('[project]\nversion = "0.1.0"\n', encoding="utf-8")
    with pytest.raises(packages.PackageError, match=r"0\.2\.0"):
        packages.release_version(tmp_path)


def test_the_viewer_version_must_agree(tmp_path: Path) -> None:
    manifest = tmp_path / "src" / "ESOExporter" / "ESOExporter.txt"
    manifest.parent.mkdir(parents=True)
    manifest.write_text("## Version: 0.2.0\n", encoding="utf-8")
    project = tmp_path / packages.PYTHON_PROJECT / "pyproject.toml"
    project.parent.mkdir(parents=True)
    project.write_text('[project]\nversion = "0.2.0"\n', encoding="utf-8")
    web = tmp_path / packages.WEB_PACKAGE
    web.parent.mkdir(parents=True)
    web.write_text('{"version": "0.1.0"}\n', encoding="utf-8")
    with pytest.raises(packages.PackageError, match="viewer"):
        packages.release_version(tmp_path)
