#!/usr/bin/env python3
"""Fail an OpenSpec strict JSON report on every error and warning except the requirement-length advice."""
import json
import sys

# OpenSpec 1.14.1 added this advice; the existing contracts predate it.
LENGTH_ADVICE = "Requirement text is very long"


def blocking(report):
    return [
        f"{item['id']}: [{issue['level']}] {issue['path']}: {issue['message']}"
        for item in report["items"]
        for issue in item["issues"]
        if issue["level"] == "ERROR" or (issue["level"] == "WARNING" and LENGTH_ADVICE not in issue["message"])
    ]


def main():
    scope = sys.argv[1] if len(sys.argv) > 1 else "report"
    report = json.loads(sys.stdin.read())
    failures = blocking(report)
    for failure in failures:
        print(failure, file=sys.stderr)
    print(f"{scope}: {len(report['items'])} items, {len(failures)} blocking issues")
    return 1 if failures or not report["items"] else 0


if __name__ == "__main__":
    sys.exit(main())
