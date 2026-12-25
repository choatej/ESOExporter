"""Refuse to publish a release unless the tagged commit is clean.

Two conditions (docs/CI_AND_RELEASES.md, "Security and supply chain"):

1. CI and CodeQL ran on the commit and succeeded. Both start on the same push as the release, so
   the script waits for them.
2. No Dependabot, code scanning or secret scanning alert is open. A dismissed alert does not count.

Anything that cannot be read counts as a failure. Standard library only.

Usage: ``GH_TOKEN=... SCAN_TOKEN=... python3 tools/scripts/release_gate.py --repo o/r --sha SHA``.
``GH_TOKEN`` reads workflow runs; ``SCAN_TOKEN`` reads the alerts.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import time
import urllib.error
import urllib.request
from collections.abc import Callable
from typing import Any

API = "https://api.github.com"
# What must have run on the commit: {label: (workflow path, events that count)}.
WORKFLOWS = {
    "CI": (".github/workflows/ci.yml", ("push", "workflow_dispatch")),
    "CodeQL": ("dynamic/github-code-scanning/codeql", ("dynamic",)),
}
ALERTS = {
    "Dependabot": "dependabot/alerts",
    "code scanning": "code-scanning/alerts",
    "secret scanning": "secret-scanning/alerts",
}
POLL_SECONDS = 30

Get = Callable[[str, str], Any]


class GateError(RuntimeError):
    """The release must not be published."""


def get_json(url: str, token: str) -> Any:
    request = urllib.request.Request(
        url,
        headers={
            "Accept": "application/vnd.github+json",
            "Authorization": f"Bearer {token}",
            "X-GitHub-Api-Version": "2022-11-28",
        },
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)


def judge_runs(runs: list[dict[str, Any]]) -> tuple[list[str], list[str]]:
    """(still waiting for, failed) among the required workflows, from the commit's runs.

    The newest run of each workflow counts.
    """
    waiting: list[str] = []
    failed: list[str] = []
    for label, (path, events) in WORKFLOWS.items():
        found = [run for run in runs if run["path"] == path and run["event"] in events]
        if not found:
            waiting.append(label)
            continue
        latest = max(found, key=lambda run: run["id"])
        if latest["status"] != "completed":
            waiting.append(label)
        elif latest["conclusion"] != "success":
            failed.append(f"{label} ({latest['conclusion']})")
    return waiting, failed


def wait_for_runs(
    repo: str,
    sha: str,
    token: str,
    timeout: float,
    get: Get = get_json,
    sleep: Callable[[float], None] = time.sleep,
    clock: Callable[[], float] = time.monotonic,
) -> None:
    end = clock() + timeout
    while True:
        answer = get(f"{API}/repos/{repo}/actions/runs?head_sha={sha}&per_page=100", token)
        waiting, failed = judge_runs(answer["workflow_runs"])
        if failed:
            raise GateError(f"did not succeed on {sha}: {', '.join(failed)}")
        if not waiting:
            return
        if clock() >= end:
            raise GateError(f"gave up waiting for {', '.join(waiting)} on {sha}")
        print(f"release gate: waiting for {', '.join(waiting)}", flush=True)
        sleep(POLL_SECONDS)


def check_alerts(repo: str, token: str, get: Get = get_json) -> None:
    problems: list[str] = []
    for label, path in ALERTS.items():
        try:
            alerts = get(f"{API}/repos/{repo}/{path}?state=open&per_page=100", token)
        except urllib.error.HTTPError as error:
            problems.append(f"cannot read the {label} alerts (HTTP {error.code})")
            continue
        if not isinstance(alerts, list):
            problems.append(f"unexpected answer for the {label} alerts")
        elif alerts:
            # Numbers only: a public log must not repeat what an alert says.
            problems.append(f"{len(alerts)} open {label} alert(s)")
    if problems:
        raise GateError("; ".join(problems))


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=(__doc__ or "").splitlines()[0])
    parser.add_argument("--repo", required=True, help="owner/name")
    parser.add_argument("--sha", required=True, help="the tagged commit")
    parser.add_argument("--timeout", type=float, default=3600, help="seconds to wait for runs")
    arguments = parser.parse_args(argv)
    token = os.environ.get("GH_TOKEN", "")
    scan_token = os.environ.get("SCAN_TOKEN", "")
    try:
        if not token:
            raise GateError("GH_TOKEN is not set")
        if not scan_token:
            raise GateError("SCAN_TOKEN is not set: run tools/set-release-token.sh --scan")
        wait_for_runs(arguments.repo, arguments.sha, token, arguments.timeout)
        # After the runs, so that what CodeQL found on this commit is already an alert.
        check_alerts(arguments.repo, scan_token)
    except (GateError, OSError, KeyError, ValueError) as error:
        print(f"release gate: {error}", file=sys.stderr)
        return 1
    print("release gate: CI and CodeQL passed and no alerts are open")
    return 0


if __name__ == "__main__":
    sys.exit(main())
