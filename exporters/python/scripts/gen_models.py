#!/usr/bin/env python3
"""Generate the Python TypedDict models from schema v1.

Writes exporters/python/src/esoexporter/models/, which is git-ignored: the schema is the only
committed definition of the data. A content hash of everything that shapes the output is
stored beside it, so a run with nothing changed does nothing.

    uv run python scripts/gen_models.py            # generate if out of date
    uv run python scripts/gen_models.py --force    # generate regardless
"""

import argparse
import hashlib
import shutil
import subprocess
import sys
import tempfile
from importlib.metadata import version
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1]
SCHEMA_DIR = PROJECT.parents[1] / "schema" / "v1"
MODELS_DIR = PROJECT / "src" / "esoexporter" / "models"
HASH_FILE = ".input-hash"

OPTIONS = [
    "--input-file-type=jsonschema",
    "--output-model-type=typing.TypedDict",
    "--target-python-version=3.11",
    "--use-title-as-name",
    "--disable-timestamp",
    "--formatters=builtin",
]


def schema_files(schema_dir: Path) -> list[Path]:
    """The schemas that describe an export. The topic tree and its schema are not data models."""
    return [schema_dir / "export.schema.json", *sorted((schema_dir / "topics").glob("*.json"))]


def input_hash(schema_dir: Path) -> str:
    """Hash of the schemas, this script and the generator's version."""
    digest = hashlib.sha256()
    parts = [("generator", version("datamodel-code-generator").encode())]
    parts.append(("script", Path(__file__).read_bytes()))
    parts += [
        (p.relative_to(schema_dir).as_posix(), p.read_bytes()) for p in schema_files(schema_dir)
    ]
    for name, content in parts:
        digest.update(f"{name}\0{len(content)}\0".encode())
        digest.update(content)
    return digest.hexdigest()


def generate(
    schema_dir: Path = SCHEMA_DIR, out_dir: Path = MODELS_DIR, force: bool = False
) -> bool:
    """Bring out_dir up to date with schema_dir. Returns whether anything was written."""
    marker = out_dir / HASH_FILE
    wanted = input_hash(schema_dir)
    if not force and marker.is_file() and marker.read_text(encoding="utf-8") == wanted:
        return False
    if out_dir.exists() and not marker.is_file() and any(out_dir.iterdir()):
        raise RuntimeError(f"{out_dir} holds files this script did not generate; not replacing it")

    with tempfile.TemporaryDirectory() as temporary:
        source = Path(temporary) / "schema"
        for path in schema_files(schema_dir):
            target = source / path.relative_to(schema_dir)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, target)
        built = Path(temporary) / "models"
        command = [sys.executable, "-m", "datamodel_code_generator", *OPTIONS]
        subprocess.run(
            [*command, f"--input={source}", f"--output={built}"],
            check=True,
        )
        (built / HASH_FILE).write_text(wanted, encoding="utf-8")
        # The old output is removed only once the new one has been built.
        shutil.rmtree(out_dir, ignore_errors=True)
        shutil.move(built, out_dir)
    return True


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--force", action="store_true", help="generate even if up to date")
    arguments = parser.parse_args()
    written = generate(force=arguments.force)
    print(f"models {'generated' if written else 'up to date'}: {MODELS_DIR}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
