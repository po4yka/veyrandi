#!/usr/bin/env python3
"""Classify the exact event diff and select source checks on GitHub Actions."""
import json
import os
from pathlib import Path
import re
import subprocess
import sys


SHA = re.compile(r"[0-9a-f]{40}")
PROPOSAL = re.compile(
    rb"openspec/changes/(?!archive/)[a-z0-9][a-z0-9-]*/"
    rb"(?:\.openspec\.yaml|proposal\.md|design\.md|tasks\.md|specs/(?:[a-z0-9][a-z0-9-]*/)+spec\.md)"
)


def git(*args):
    return subprocess.check_output(["git", *args], stderr=subprocess.PIPE)


def event_range():
    event = os.environ.get("GITHUB_EVENT_NAME")
    if event not in {"push", "pull_request"}:
        return None
    try:
        payload = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_bytes())
        head = os.environ["GITHUB_SHA"]
        if event == "push":
            base = payload["before"]
            if payload["after"] != head:
                return None
        else:
            base = payload["pull_request"]["base"]["sha"]
            tip = payload["pull_request"]["head"]["sha"]
            # GitHub checks the proposed merge. Include the entire PR history in the range.
            if git("show", "-s", "--format=%P", "HEAD").decode().split() != [base, tip]:
                return None
        if not all(isinstance(value, str) and SHA.fullmatch(value) for value in (base, head)):
            return None
        if base == head or git("rev-parse", "HEAD").decode().strip() != head:
            return None
        git("merge-base", "--is-ancestor", base, head)
        return base, head
    except (KeyError, TypeError, ValueError, OSError, subprocess.CalledProcessError):
        return None


def source_scope(revisions):
    if not revisions:
        return "full"
    # A rename is a deletion and an addition. Inspect both paths, both modes and all statuses.
    entries = git("diff", "--raw", "--no-renames", "-z", *revisions, "--").split(b"\0")[:-1]
    if not entries or len(entries) % 2:
        return "full"
    for meta, path in zip(entries[::2], entries[1::2], strict=True):
        old, new, _old_oid, _new_oid, status = meta.removeprefix(b":").split()
        if (status not in {b"A", b"M", b"D"} or not PROPOSAL.fullmatch(path)
                or {old, new} - {b"100644", b"000000"}):
            return "full"
    return "specs"


def scan_secrets(revisions):
    if git("rev-parse", "--is-shallow-repository").strip() != b"false":
        sys.exit("Fetch complete history before scanning incoming commits.")
    log_options = "--all --full-history -m"
    if revisions:
        base, head = revisions
        log_options = f"--full-history -m {base}..{head}"
    return subprocess.call(["gitleaks", "git", "--no-banner", "--redact", "--exit-code", "1",
                            "--config", ".gitleaks.toml", "--log-opts=" + log_options, "."])


if __name__ == "__main__":
    if sys.argv[1:] == ["scope"]:
        print(source_scope(event_range()))
    elif sys.argv[1:] == ["secrets"]:
        sys.exit(scan_secrets(event_range()))
    else:
        sys.exit("Usage: python3 tools/ci-source.py {scope|secrets}")
