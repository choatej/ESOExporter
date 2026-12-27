"""tools/deploy.sh, always with ESO_LIVE_DIR set so that it cannot reach a real game folder."""

import os
import subprocess
import sys
from pathlib import Path

import pytest

pytestmark = pytest.mark.skipif(sys.platform == "win32", reason="bash script; Windows uses WSL")

SCRIPT = Path(__file__).resolve().parents[1] / "deploy.sh"


def deploy(
    live: Path, *args: str, stdin: int = subprocess.DEVNULL
) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["bash", str(SCRIPT), *args],
        env={**os.environ, "ESO_LIVE_DIR": str(live)},
        stdin=stdin,
        capture_output=True,
        text=True,
        timeout=60,
    )


def answer(live: Path, reply: str) -> subprocess.CompletedProcess[str]:
    """Run with a terminal on stdin that holds the reply."""
    controller, terminal = os.openpty()
    try:
        os.write(controller, f"{reply}\n".encode())
        return deploy(live, stdin=terminal)
    finally:
        os.close(controller)
        os.close(terminal)


def test_copies_into_an_existing_addons_folder(tmp_path: Path) -> None:
    (tmp_path / "AddOns").mkdir()
    assert deploy(tmp_path).returncode == 0
    assert (tmp_path / "AddOns" / "ESOExporter" / "ESOExporter.txt").is_file()


def test_a_missing_game_folder_is_an_error_and_nothing_else_is_used(tmp_path: Path) -> None:
    result = deploy(tmp_path / "nowhere")
    assert result.returncode == 1
    assert "not a folder" in result.stderr


def test_without_a_terminal_a_missing_addons_folder_is_not_created(tmp_path: Path) -> None:
    assert deploy(tmp_path).returncode == 1
    assert not (tmp_path / "AddOns").exists()


def test_dry_run_only_says_it_would_ask(tmp_path: Path) -> None:
    result = deploy(tmp_path, "--dry-run")
    assert result.returncode == 0
    assert "would ask to create" in result.stdout
    assert not (tmp_path / "AddOns").exists()


def test_yes_creates_the_addons_folder(tmp_path: Path) -> None:
    assert answer(tmp_path, "y").returncode == 0
    assert (tmp_path / "AddOns" / "ESOExporter").is_dir()


def test_any_other_answer_copies_nothing(tmp_path: Path) -> None:
    assert answer(tmp_path, "").returncode == 1
    assert not (tmp_path / "AddOns").exists()
