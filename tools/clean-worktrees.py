#!/usr/bin/env python3
"""List the session worktrees under .claude/worktrees/ that are merged into main; --apply removes them.

A worktree whose commit is on the first-parent line of main has no commits of its own: it can be a new
session that still runs, so the script keeps it. Merges into main use --no-ff (AGENTS.md).
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path
from typing import Dict, List, Optional

BASE = "main"


def git(arguments: List[str], cwd: Path) -> subprocess.CompletedProcess:
    return subprocess.run(["git", *arguments], cwd=cwd, capture_output=True, text=True, check=False)


def worktrees(cwd: Path) -> List[Dict[str, str]]:
    listing = git(["worktree", "list", "--porcelain"], cwd)
    if listing.returncode != 0:
        raise SystemExit(listing.stderr.strip() or "git worktree list failed.")
    entries: List[Dict[str, str]] = []
    for block in listing.stdout.strip().split("\n\n"):
        entry: Dict[str, str] = {}
        for line in block.splitlines():
            key, _, value = line.partition(" ")
            entry[key] = value
        entries.append(entry)
    return entries


def size(path: Path) -> int:
    result = subprocess.run(["du", "-sk", str(path)], capture_output=True, text=True, check=False)
    try:
        return int(result.stdout.split()[0]) * 1024
    except (IndexError, ValueError):
        return 0


def readable(count: int) -> str:
    return f"{count / 10**9:.1f} GB" if count >= 10**9 else f"{count / 10**6:.0f} MB"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--apply", action="store_true",
                        help="run git worktree remove and delete the merged branch (default: dry run)")
    options = parser.parse_args()

    entries = worktrees(Path.cwd())
    root = Path(entries[0]["worktree"]).resolve()
    sessions = root / ".claude" / "worktrees"
    current = Path(git(["rev-parse", "--show-toplevel"], Path.cwd()).stdout.strip()).resolve()
    first_parent = set(git(["rev-list", "--first-parent", BASE], root).stdout.split())
    if not first_parent:
        raise SystemExit(f"The branch {BASE} is not in this repository.")

    merged = []
    for entry in entries[1:]:
        path = Path(entry["worktree"]).resolve()
        if path.parent != sessions or not path.is_dir() or path == current:
            continue
        commit = entry.get("HEAD", "")
        branch: Optional[str] = entry["branch"][len("refs/heads/"):] if "branch" in entry else None
        if commit in first_parent or branch == BASE:
            continue
        if git(["merge-base", "--is-ancestor", commit, BASE], root).returncode != 0:
            continue
        probe = git(["--no-optional-locks", "status", "--porcelain", "--untracked-files=normal"], path)
        dirty = probe.returncode != 0 or bool(probe.stdout.strip())
        merged.append((path, branch, commit, dirty, size(path)))

    if not merged:
        print(f"No worktree under {sessions} is merged into {BASE}.")
        return 0
    print(f"Worktrees under {sessions} merged into {BASE}:")
    for path, branch, commit, dirty, count in merged:
        print(f"  {readable(count):>8}  {path.name}  {branch or 'detached ' + commit[:9]}"
              + ("  (uncommitted changes: kept)" if dirty else ""))
    print(f"Total: {readable(sum(item[4] for item in merged))}.")
    print("The owner must make sure that the session of each worktree ended before --apply.")
    if not options.apply:
        print("Dry run. Run again with --apply to remove them.")
        return 0

    status = 0
    for path, branch, commit, dirty, _ in merged:
        if dirty:
            print(f"Kept {path.name}: it has uncommitted changes.", file=sys.stderr)
            status = 1
            continue
        if git(["rev-parse", "HEAD"], path).stdout.strip() != commit:
            print(f"Kept {path.name}: it has new commits since the scan.", file=sys.stderr)
            status = 1
            continue
        removed = git(["worktree", "remove", str(path)], root)
        if removed.returncode != 0:
            print(f"Kept {path.name}: {removed.stderr.strip()}", file=sys.stderr)
            status = 1
            continue
        print(f"Removed {path.name}.")
        if branch:
            deleted = git(["update-ref", "-d", f"refs/heads/{branch}", commit], root)
            print(f"Deleted the branch {branch}." if deleted.returncode == 0 else deleted.stderr.strip())
            status = status or deleted.returncode
    return status


if __name__ == "__main__":
    sys.exit(main())
