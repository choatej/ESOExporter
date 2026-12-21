from pathlib import Path

import pytest

import carry_notes

HEADER = "# Changelog\n\nIntro.\n\n"
DRAFT = "## [Unreleased]\n\nThe first release.\n\n### Added\n\n- A thing.\n\n"


def test_moves_the_draft_into_the_generated_section() -> None:
    text = HEADER + DRAFT + "## 0.1.0 (2026-12-21)\n\n### Features\n\n* generated (#1)\n"
    new, notes = carry_notes.carry_changelog(text, "0.1.0")
    assert notes == "The first release.\n\n### Added\n\n- A thing."
    assert new == HEADER + "## 0.1.0 (2026-12-21)\n\n" + notes + "\n"


def test_generated_section_above_the_draft_and_linked_heading() -> None:
    text = HEADER + "## [0.1.0](https://x/compare/a...b) (2026-12-21)\n\n* gen\n\n" + DRAFT
    new, notes = carry_notes.carry_changelog(text, "0.1.0")
    assert "[Unreleased]" not in new
    assert "* gen" not in new
    assert new.count(notes) == 1


def test_older_sections_are_kept() -> None:
    text = HEADER + DRAFT + "## 0.2.0 (d)\n\n* gen\n\n## 0.1.0 (d)\n\n* old\n"
    new, _ = carry_notes.carry_changelog(text, "0.2.0")
    assert "* old" in new
    assert "* gen" not in new


def test_nothing_to_carry_changes_nothing() -> None:
    text = HEADER + "## 0.1.0 (d)\n\n* gen\n"
    assert carry_notes.carry_changelog(text, "0.1.0") == (text, "")
    empty = HEADER + "## [Unreleased]\n\n## 0.1.0 (d)\n\n* gen\n"
    assert carry_notes.carry_changelog(empty, "0.1.0") == (empty, "")


def test_missing_generated_section_is_an_error() -> None:
    with pytest.raises(ValueError, match=r"0\.1\.0"):
        carry_notes.carry_changelog(HEADER + DRAFT, "0.1.0")


BODY = (
    ":robot: I have created a release *beep* *boop*\n---\n\n\n"
    "## [0.1.0](https://x) (2026-12-21)\n\n\n### Features\n\n* gen\n\n---\n"
    "This PR was generated with [Release Please](https://y). See [documentation](https://z)."
)


def test_body_notes_are_replaced_and_the_rest_kept() -> None:
    new = carry_notes.carry_body(BODY, "Hand written.")
    assert "Hand written." in new
    assert "* gen" not in new
    assert new.startswith(":robot: I have created a release")
    assert "## [0.1.0](https://x) (2026-12-21)" in new
    assert new.endswith("See [documentation](https://z).")
    assert carry_notes.carry_body(new, "Hand written.") == new


def test_body_without_notes_is_an_error() -> None:
    with pytest.raises(ValueError, match="release notes"):
        carry_notes.carry_body("nothing here", "x")


def test_command_line(tmp_path: Path) -> None:
    log = tmp_path / "CHANGELOG.md"
    log.write_text(HEADER + DRAFT + "## 0.1.0 (d)\n\n* gen\n", encoding="utf-8")
    assert carry_notes.main(["changelog", str(log), "0.1.0"]) == 0
    assert "A thing." in log.read_text(encoding="utf-8")
    again = log.read_text(encoding="utf-8")
    assert carry_notes.main(["changelog", str(log), "0.1.0"]) == 0
    assert log.read_text(encoding="utf-8") == again
    body = tmp_path / "body.md"
    body.write_text(BODY, encoding="utf-8")
    assert carry_notes.main(["body", str(body), str(log), "0.1.0"]) == 0
    assert "A thing." in body.read_text(encoding="utf-8")
