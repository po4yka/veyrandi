#!/usr/bin/env python3
"""Select the iOS semantic analysis scope of a full CI run and the number of analysis parts.

The Sunday run and each manual run analyze all files. The other nights analyze the files
changed since the commit of the last run whose iOS analysis passed.
"""
import json
import math
import os
import pathlib
import subprocess
import sys
import time
from collections.abc import Callable, Iterable
from urllib.request import Request, urlopen

from analysis_platforms import needs_host
from analysis_scope import host_only, select

ROOT = pathlib.Path(__file__).resolve().parents[1]
FULL_SCHEDULE = "37 1 * * 0"
FULL_EVENTS = ("schedule", "workflow_dispatch")
# A hosted part analyzed 825 files in 89 to 104 minutes (runs 48586691952 and 48516164948).
FILES_PER_PART = 825
MAXIMUM_PARTS = 4
SEARCHED_RUNS = 100
# The workflow step stops after 3 minutes; one request waits at most 20 seconds.
SEARCH_SECONDS = 90
IOS_ANALYSIS_PREFIX = "Analyze iOS "


def full_scope(event: str, schedule: str) -> bool:
    return event != "schedule" or schedule == FULL_SCHEDULE


def part_numbers(files: int) -> list[int]:
    return list(range(1, min(MAXIMUM_PARTS, max(1, math.ceil(files / FILES_PER_PART))) + 1))


def last_pass(runs: Iterable[dict], jobs_of: Callable[[int], list[dict]],
              is_ancestor: Callable[[str], bool], current_run: int) -> str | None:
    """Return the commit of the newest earlier full run whose every iOS analysis job passed.

    A failed iOS analysis in a newer run returns None, so the next run analyzes all files
    and reports the finding again, also when the finding is in a file that did not change.
    """
    for run in runs:
        if run["id"] == current_run or run["event"] not in FULL_EVENTS:
            continue
        analysis = [job for job in jobs_of(run["id"]) if job["name"].startswith(IOS_ANALYSIS_PREFIX)]
        if any(job["conclusion"] == "failure" for job in analysis):
            return None
        if analysis and all(job["conclusion"] == "success" for job in analysis) and is_ancestor(run["head_sha"]):
            return run["head_sha"]
    return None


def plan(root: pathlib.Path, event: str, schedule: str,
         find_pass: Callable[[], str | None]) -> tuple[str, list[int], str]:
    """Return the base revision (empty for all files), the part numbers and the reason."""
    if full_scope(event, schedule):
        return "", part_numbers(MAXIMUM_PARTS * FILES_PER_PART), "all files: Sunday or manual run"
    base = find_pass()
    if base is None:
        return "", part_numbers(MAXIMUM_PARTS * FILES_PER_PART), "all files: no earlier passed iOS analysis"
    selected, reason = select(root, base)
    if not reason.startswith("changed since"):
        return "", part_numbers(MAXIMUM_PARTS * FILES_PER_PART), "all files: " + reason
    files = sum(1 for path in selected if not host_only(root, path) and not needs_host(path.read_text()))
    return base, part_numbers(files), f"{files} iOS files changed since {base}"


def read_api(repository: str, path: str) -> dict:
    request = Request(f"https://api.github.com/repos/{repository}/actions/{path}")
    request.add_header("Authorization", "Bearer " + os.environ["GH_TOKEN"])
    request.add_header("Accept", "application/vnd.github+json")
    with urlopen(request, timeout=20) as response:
        return json.load(response)


def hosted_pass(repository: str, current_run: int) -> str | None:
    deadline = time.monotonic() + SEARCH_SECONDS
    runs = read_api(repository, f"workflows/ci.yml/runs?branch=main&status=completed&per_page={SEARCHED_RUNS}")

    def jobs_of(run: int) -> list[dict]:
        if time.monotonic() > deadline:
            raise TimeoutError(f"the search took more than {SEARCH_SECONDS} seconds")
        return read_api(repository, f"runs/{run}/jobs?per_page=100")["jobs"]

    def is_ancestor(commit: str) -> bool:
        return subprocess.run(["git", "merge-base", "--is-ancestor", commit, "HEAD"], cwd=ROOT,
                              capture_output=True, check=False).returncode == 0

    return last_pass(runs["workflow_runs"], jobs_of, is_ancestor, current_run)


def main() -> int:
    repository = os.environ["GITHUB_REPOSITORY"]
    current_run = int(os.environ["GITHUB_RUN_ID"])

    def find_pass() -> str | None:
        try:
            return hosted_pass(repository, current_run)
        except (KeyError, OSError, ValueError) as error:
            print(f"Cannot read earlier analysis results ({error}); analyzing all files.")
            return None

    base, parts, reason = plan(ROOT, os.environ["GITHUB_EVENT_NAME"], os.environ.get("SCHEDULE", ""), find_pass)
    print(f"iOS semantic analysis in {len(parts)} parts, {reason}.")
    with open(os.environ["GITHUB_OUTPUT"], "a") as stream:
        stream.write(f"revision={base}\nparts={json.dumps(parts)}\ntotal={len(parts)}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
