import json
from pathlib import Path

import pytest

import check_api_version as watch

ROOT = Path(__file__).resolve().parents[2]
LIVE = watch.Release("live", "12.1.7", 101051)
PTS = watch.Release("pts", "12.2.4", 101052)


def test_repository_manifest_is_readable() -> None:
    assert watch.supported_api((ROOT / watch.MANIFEST).read_text(encoding="utf-8")) >= 101051


def test_manifest_with_two_versions_takes_the_newest() -> None:
    assert watch.supported_api("## Title: x\r\n## APIVersion: 101051 101052\r\n") == 101052


def test_readme_line() -> None:
    readme = "text\n**Last update: 12.2.4 (API 101052) on 30 Nov 2026.**\n"
    assert watch.parse_readme("pts", readme) == PTS


@pytest.mark.parametrize("parse", [watch.supported_api, lambda t: watch.parse_readme("live", t)])
def test_missing_line_is_an_error(parse) -> None:
    with pytest.raises(ValueError, match="no '"):
        parse("something else")


@pytest.mark.parametrize(
    ("supported", "releases", "titles"),
    [
        (101051, [LIVE, PTS], ["API 101052 is on PTS"]),
        (101051, [PTS._replace(branch="live"), PTS], ["API 101052 is live"]),
        (101052, [LIVE, PTS], []),
    ],
)
def test_newer_releases(supported: int, releases: list[watch.Release], titles: list[str]) -> None:
    newer = watch.newer_releases(supported, releases)
    assert [watch.issue_title(r) for r in newer] == titles


@pytest.mark.parametrize(
    ("release", "link"),
    [(PTS, "/compare/live...pts"), (PTS._replace(branch="live"), "/blob/live/ESOUIDoc")],
)
def test_issue_body(release: watch.Release, link: str) -> None:
    body = watch.issue_body(release, 101051)
    assert "**Update:** 52\n" in body
    assert "**Game version:** 12.2.4\n" in body
    assert "**Release date:** not known yet\n" in body
    assert watch.WIKI_URL in body
    assert link in body


@pytest.mark.parametrize(("existing", "created"), [([], 1), (["API 101052 is on PTS"], 0)])
def test_issue_is_opened_once(
    monkeypatch: pytest.MonkeyPatch, existing: list[str], created: int
) -> None:
    calls: list[tuple[str, ...]] = []

    def fake_gh(*args: str) -> str:
        calls.append(args)
        return json.dumps([{"title": t} for t in existing]) if args[1] == "list" else "url\n"

    monkeypatch.setattr(watch, "gh", fake_gh)
    monkeypatch.setenv("GITHUB_REPOSITORY_OWNER", "someone")
    watch.open_issues([PTS], 101051)
    creates = [c for c in calls if c[1] == "create"]
    assert len(creates) == created
    assert all(c[-2:] == ("--assignee", "someone") for c in creates)
