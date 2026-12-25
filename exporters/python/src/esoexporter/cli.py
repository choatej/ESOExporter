"""The `esoexport` command: a SavedVariables file in; JSON, Markdown or ESO-Hub links out."""

from __future__ import annotations

import argparse
import os
import sys
from collections.abc import Sequence
from importlib.metadata import version
from pathlib import Path
from typing import TYPE_CHECKING

from esoexporter.esohub import LANGUAGES, esohub_link
from esoexporter.markdown import to_markdown
from esoexporter.model import ExportError, load_export, to_json
from esoexporter.redact import redact

if TYPE_CHECKING:
    from esoexporter.models.export_schema import Export

_FORMATS = {"json": to_json, "markdown": to_markdown}
_ESOHUB = "esohub"


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="esoexport",
        description="Read an ESOExporter SavedVariables file and write it as JSON, Markdown or "
        "ESO-Hub Build Editor links.",
    )
    parser.add_argument("--version", action="version", version=f"%(prog)s {version('esoexporter')}")
    parser.add_argument("file", type=Path, help="the ESOExporterData.lua SavedVariables file")
    parser.add_argument(
        "--format",
        choices=[*_FORMATS, _ESOHUB],
        default="json",
        help="output format (default: json); esohub writes one Build Editor link per character",
    )
    parser.add_argument("--character", metavar="NAME", help="only the character with this name")
    parser.add_argument(
        "--lang",
        choices=LANGUAGES,
        help="the language of the ESO-Hub page, with --format esohub (default: en)",
    )
    parser.add_argument(
        "-o", "--output", type=Path, help="write to this file instead of standard output"
    )
    parser.add_argument(
        "--redact",
        action="store_true",
        help="number character and guild names and ids; leave out the server name and nicknames",
    )
    return parser


def _fail(message: str) -> int:
    print(f"esoexport: {message}", file=sys.stderr)
    return 1


def _warn(message: str) -> None:
    print(f"esoexport: {message}", file=sys.stderr)


def _only(export: Export, name: str) -> Export:
    """`export` with only the characters called `name`, ignoring case."""
    characters = {
        character_id: character
        for character_id, character in export.get("characters", {}).items()
        if character["name"].casefold() == name.casefold()
    }
    if not characters:
        raise ExportError(f"the export has no character named {name!r}")
    return {**export, "characters": characters}


def _esohub(export: Export, lang: str) -> str:
    """One link per line, in the order of the character ids."""
    links: list[str] = []
    names: list[str] = []
    for _, character in sorted(export.get("characters", {}).items()):
        name = " ".join(character["name"].split())
        link = esohub_link(character["topics"], lang)
        if link is None:
            _warn(f"{name}: no character.identity data, so no link")
            continue
        if link.missing_topics:
            missing = ", ".join(link.missing_topics)
            _warn(f"{name}: parts of the link are empty; the export has no {missing}")
        links.append(link.url)
        names.append(name)
    if not links:
        raise ExportError("no character has the data for a link; save with the ESO-Hub preset")
    if len(names) > 1:
        _warn(f"links are in this order: {', '.join(names)}")
    return "".join(f"{url}\n" for url in links)


def _write_stdout(data: bytes) -> int:
    try:
        sys.stdout.buffer.write(data)
        sys.stdout.buffer.flush()
    except BrokenPipeError:
        # The reader, such as `head`, stopped early. Point stdout elsewhere so that Python's
        # own flush at exit does not report the same error.
        os.dup2(os.open(os.devnull, os.O_WRONLY), sys.stdout.fileno())
        return 1
    return 0


def main(argv: Sequence[str] | None = None) -> int:
    """Run the command and return its exit status."""
    parser = _parser()
    arguments = parser.parse_args(argv)
    if arguments.lang is not None and arguments.format != _ESOHUB:
        parser.error("--lang applies only to --format esohub")
    source: Path = arguments.file
    output: Path | None = arguments.output
    try:
        if output is not None and output.exists() and output.samefile(source):
            return _fail("the output file is the input file; not overwriting it")
        result = load_export(source)
        export = result.export
        if arguments.character is not None:
            export = _only(export, arguments.character)
        if arguments.redact:
            export = redact(export)
        if arguments.format == _ESOHUB:
            text = _esohub(export, arguments.lang or "en")
        else:
            text = _FORMATS[arguments.format](export)
        # Bytes, so the output is UTF-8 with "\n" line ends whatever the console's encoding is.
        data = text.encode("utf-8")
        if output is not None:
            output.write_bytes(data)
    except (ExportError, OSError) as error:
        return _fail(str(error))

    if result.skipped_topics:
        skipped = ", ".join(result.skipped_topics)
        _warn(f"left out unknown topics: {skipped}")
    return _write_stdout(data) if output is None else 0


if __name__ == "__main__":
    sys.exit(main())
