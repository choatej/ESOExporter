import email.message
import itertools
import urllib.error
from typing import Any

import pytest

import release_gate

CI = ".github/workflows/ci.yml"
CODEQL = "dynamic/github-code-scanning/codeql"


def run(path: str, conclusion: str | None = "success", run_id: int = 1) -> dict[str, Any]:
    return {
        "id": run_id,
        "path": path,
        "event": "dynamic" if path == CODEQL else "push",
        "status": "completed" if conclusion else "in_progress",
        "conclusion": conclusion,
    }


def test_both_succeeded() -> None:
    assert release_gate.judge_runs([run(CI), run(CODEQL)]) == ([], [])


def test_missing_and_unfinished_runs_are_waited_for() -> None:
    assert release_gate.judge_runs([run(CI, None)]) == (["CI", "CodeQL"], [])


def test_a_pull_request_run_does_not_count() -> None:
    other = run(CI) | {"event": "pull_request"}
    assert release_gate.judge_runs([other, run(CODEQL)]) == (["CI"], [])


def test_the_newest_run_counts() -> None:
    runs = [run(CI, "failure", 1), run(CI, "success", 2), run(CODEQL, "cancelled")]
    assert release_gate.judge_runs(runs) == ([], ["CodeQL (cancelled)"])


def test_waits_then_passes() -> None:
    answers = iter([[run(CI, None)], [run(CI), run(CODEQL)]])
    release_gate.wait_for_runs(
        "o/r",
        "abc",
        "t",
        60,
        get=lambda url, token: {"workflow_runs": next(answers)},
        sleep=lambda seconds: None,
    )


def test_gives_up_after_the_timeout() -> None:
    ticks = itertools.count(0, 40)
    with pytest.raises(release_gate.GateError, match="gave up"):
        release_gate.wait_for_runs(
            "o/r",
            "abc",
            "t",
            60,
            get=lambda url, token: {"workflow_runs": []},
            sleep=lambda seconds: None,
            clock=lambda: next(ticks),
        )


def test_no_alerts() -> None:
    release_gate.check_alerts("o/r", "t", get=lambda url, token: [])


def test_an_open_alert_blocks() -> None:
    def get(url: str, token: str) -> list[object]:
        return [{}] if "secret-scanning" in url else []

    with pytest.raises(release_gate.GateError, match="1 open secret scanning"):
        release_gate.check_alerts("o/r", "t", get=get)


def test_an_unreadable_alert_list_blocks() -> None:
    def get(url: str, token: str) -> list[object]:
        raise urllib.error.HTTPError(url, 403, "no", email.message.Message(), None)

    with pytest.raises(release_gate.GateError, match="cannot read the Dependabot"):
        release_gate.check_alerts("o/r", "t", get=get)


def test_missing_scan_token(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("GH_TOKEN", "t")
    monkeypatch.delenv("SCAN_TOKEN", raising=False)
    assert release_gate.main(["--repo", "o/r", "--sha", "abc"]) == 1
