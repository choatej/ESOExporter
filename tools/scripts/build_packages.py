"""Build the release packages: the add-on zip, and the Python wheel and sdist.

The zip holds the three add-on folders with their tracked files. The wheel needs the schema,
which lives outside the Python project, so the project is copied to a temporary directory,
the schema and the generated models are added there, and `uv build` runs on the copy. Nothing
is written into the source tree.

With ``--check`` the built wheel is also installed into a fresh environment and made to convert
a fixture from an empty directory, so a wheel that only works from a checkout fails.

Usage: ``uv run python tools/scripts/build_packages.py [--check] [--out DIR]``
(or: ``task package``). Needs uv.
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import tempfile
import tomllib
import zipfile
from pathlib import Path

from check_hygiene import parse_manifest, tracked_files

ROOT = Path(__file__).resolve().parents[2]
ADDONS = ("ESOExporter", "ESOExporterData", "LibExportStore")
# Where the changelog goes; LICENSE goes into every add-on folder.
CHANGELOG_ADDON = "ESOExporter"
# What an add-on folder may hold. ESOUI takes code and textures; .txt is a manifest and .md a
# library's README. Anything else is probably a stray file.
ADDON_SUFFIXES = {".lua", ".xml", ".dds", ".txt", ".addon", ".md"}
# A fixed time, so the same files always give the same zip.
ZIP_TIME = (1980, 1, 1, 0, 0, 0)
PYTHON_PROJECT = "exporters/python"
WEB_PACKAGE = "exporters/typescript/package.json"
# Where the installed package looks for the schema (esoexporter/schema.py).
PACKAGED_SCHEMA = "src/esoexporter/_schema/v1"
FIXTURE = "schema/fixtures/hand-built/ESOExporterData.lua"
EXPECTED = "schema/fixtures/expected/hand-built.json"


class PackageError(RuntimeError):
    """The packages cannot be built, or a built one does not work."""


def release_version(root: Path) -> str:
    """The repository's one version, which the add-on and both post-processors must agree on."""
    manifest = root / "src" / "ESOExporter" / "ESOExporter.txt"
    addon = parse_manifest(manifest.read_text(encoding="utf-8"))[0].get("Version")
    project = root / PYTHON_PROJECT / "pyproject.toml"
    python = tomllib.loads(project.read_text(encoding="utf-8"))["project"]["version"]
    if addon != python:
        raise PackageError(f"the add-on is version {addon} but the Python project is {python}")
    web = json.loads((root / WEB_PACKAGE).read_text(encoding="utf-8"))["version"]
    if addon != web:
        raise PackageError(f"the add-on is version {addon} but the viewer is {web}")
    return python


def addon_files(root: Path) -> dict[str, Path]:
    """{name in the zip: file to read} for every file the add-on download holds."""
    tracked = tracked_files(root)
    files: dict[str, Path] = {}
    for addon in ADDONS:
        prefix = f"src/{addon}/"
        found = [path for path in tracked if path.startswith(prefix)]
        for path in found:
            if Path(path).suffix.lower() not in ADDON_SUFFIXES:
                raise PackageError(f"{path}: not a file type the add-on download may hold")
            files[path.removeprefix("src/")] = root / path
        manifest = f"{addon}/{addon}.txt"
        if manifest not in files:
            raise PackageError(f"src/{manifest} is missing or not tracked")
        listed = parse_manifest(files[manifest].read_text(encoding="utf-8"))[1]
        missing = [name for name in listed if f"{addon}/{name}" not in files]
        if missing:
            raise PackageError(f"src/{manifest} lists untracked files: {', '.join(missing)}")
        files[f"{addon}/LICENSE"] = root / "LICENSE"
    files[f"{CHANGELOG_ADDON}/CHANGELOG.md"] = root / "CHANGELOG.md"
    return files


def build_addon_zip(root: Path, out: Path) -> Path:
    target = out / f"ESOExporter-{release_version(root)}.zip"
    with zipfile.ZipFile(target, "w") as archive:
        for name, source in sorted(addon_files(root).items()):
            info = zipfile.ZipInfo(name, date_time=ZIP_TIME)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o100644 << 16
            archive.writestr(info, source.read_bytes())
    return target


def stage_python(root: Path, stage: Path) -> None:
    """Copy the Python project to `stage`, with the schema and freshly generated models."""
    project = root / PYTHON_PROJECT
    for path in tracked_files(root):
        if path.startswith(PYTHON_PROJECT + "/"):
            target = stage / Path(path).relative_to(PYTHON_PROJECT)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(root / path, target)

    subprocess.run(
        [sys.executable, str(project / "scripts" / "gen_models.py")], check=True, cwd=project
    )
    shutil.copytree(
        project / "src" / "esoexporter" / "models",
        stage / "src" / "esoexporter" / "models",
        ignore=shutil.ignore_patterns("__pycache__", ".input-hash"),
    )

    schema = root / "schema" / "v1"
    for path in [schema / "export.schema.json", *sorted((schema / "topics").glob("*.json"))]:
        target = stage / PACKAGED_SCHEMA / path.relative_to(schema)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, target)


def build_python(root: Path, out: Path) -> tuple[Path, Path]:
    """Build the sdist, then the wheel from the sdist, and return (wheel, sdist)."""
    version = release_version(root)
    with tempfile.TemporaryDirectory() as temporary:
        stage = Path(temporary) / "esoexporter"
        stage_python(root, stage)
        subprocess.run(["uv", "build", "--out-dir", str(out.resolve()), str(stage)], check=True)
    wheel = out / f"esoexporter-{version}-py3-none-any.whl"
    sdist = out / f"esoexporter-{version}.tar.gz"
    for path in (wheel, sdist):
        if not path.is_file():
            raise PackageError(f"uv build did not write {path.name}")
    return wheel, sdist


def check_wheel(root: Path, wheel: Path) -> None:
    """Install the wheel on its own and convert the hand-built fixture with it."""
    with tempfile.TemporaryDirectory() as temporary:
        empty = Path(temporary)
        environment = empty / "venv"
        subprocess.run(
            ["uv", "venv", "--quiet", "--python", sys.executable, str(environment)], check=True
        )
        binaries = environment / ("Scripts" if sys.platform == "win32" else "bin")
        subprocess.run(
            ["uv", "pip", "install", "--quiet", "--python", str(binaries / "python"), str(wheel)],
            check=True,
        )
        shutil.copyfile(root / FIXTURE, empty / "ESOExporterData.lua")
        result = subprocess.run(
            [str(binaries / "esoexport"), "ESOExporterData.lua"],
            cwd=empty,
            capture_output=True,
            encoding="utf-8",
            check=False,
        )
        if result.returncode != 0:
            raise PackageError(f"the installed esoexport failed: {result.stderr.strip()}")
        expected = json.loads((root / EXPECTED).read_text(encoding="utf-8"))
        if json.loads(result.stdout) != expected:
            raise PackageError("the installed esoexport did not give the expected output")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=(__doc__ or "").splitlines()[0])
    parser.add_argument("--out", type=Path, default=ROOT / "dist", help="default: dist/")
    parser.add_argument("--check", action="store_true", help="also install and run the wheel")
    arguments = parser.parse_args(argv)
    out: Path = arguments.out
    try:
        out.mkdir(parents=True, exist_ok=True)
        addon = build_addon_zip(ROOT, out)
        wheel, sdist = build_python(ROOT, out)
        if arguments.check:
            check_wheel(ROOT, wheel)
    except (PackageError, OSError, subprocess.CalledProcessError) as error:
        print(f"package: {error}", file=sys.stderr)
        return 1
    for path in (addon, wheel, sdist):
        print(f"package: built {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
