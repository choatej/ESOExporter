"""The `esoexport` command: a SavedVariables file in, JSON or Markdown out."""

from __future__ import annotations

import argparse
import os
import sys
from collections.abc import Sequence
from pathlib import Path

from esoexporter.markdown import to_markdown
from esoexporter.model import ExportError, load_export, to_json
from esoexporter.redact import redact

_FORMATS = {"json": to_json, "markdown": to_markdown}


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="esoexport",
        description="Read an ESOExporter SavedVariables file and write it as JSON or Markdown.",
    )
    parser.add_argument("file", type=Path, help="the ESOExporterData.lua SavedVariables file")
    parser.add_argument(
        "--format", choices=_FORMATS, default="json", help="output format (default: json)"
    )
    parser.add_argument(
        "-o", "--output", type=Path, help="write to this file instead of standard output"
    )
    parser.add_argument(
        "--redact",
        action="store_true",
        help="replace character names and ids with numbers and leave out the server name",
    )
    return parser


def _fail(message: str) -> int:
    print(f"esoexport: {message}", file=sys.stderr)
    return 1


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
    arguments = _parser().parse_args(argv)
    source: Path = arguments.file
    output: Path | None = arguments.output
    try:
        if output is not None and output.exists() and output.samefile(source):
            return _fail("the output file is the input file; not overwriting it")
        result = load_export(source)
        export = redact(result.export) if arguments.redact else result.export
        # Bytes, so the output is UTF-8 with "\n" line ends whatever the console's encoding is.
        data = _FORMATS[arguments.format](export).encode("utf-8")
        if output is not None:
            output.write_bytes(data)
    except (ExportError, OSError) as error:
        return _fail(str(error))

    if result.skipped_topics:
        skipped = ", ".join(result.skipped_topics)
        print(f"esoexport: left out unknown topics: {skipped}", file=sys.stderr)
    return _write_stdout(data) if output is None else 0


if __name__ == "__main__":
    sys.exit(main())
