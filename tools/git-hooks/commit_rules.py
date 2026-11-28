"""Commit message rules that the commit-msg and pre-push hooks share."""

from __future__ import annotations

import re

TYPES = ("feat", "fix", "docs", "test", "build", "chore", "refactor", "perf", "ci", "style", "revert")
CONVENTIONAL = re.compile(r"(?:" + "|".join(TYPES) + r")(?:\([^()\s]+\))?!?: \S")
AUTOSQUASH = re.compile(r"(?:fixup|squash|amend)! ")
FORBIDDEN_WORD = re.compile("codex", re.IGNORECASE)
CO_AUTHOR = re.compile(r"\s*co-authored-by:", re.IGNORECASE)
CI_SKIP = re.compile(r"\[(?:skip ci|ci skip|no ci|skip actions|actions skip)\]|^\s*skip-checks\s*:\s*true", re.IGNORECASE)
MERGE_EXAMPLE = 'git merge --no-ff -m "test(ui): merge the faster planning tests" <branch>'


def subject_of(message: str) -> str:
    return next((line.strip() for line in message.splitlines() if line.strip()), "")


def problems(message: str, allow_autosquash: bool) -> list[str]:
    """Return one reason for each rule that the message breaks."""
    found: list[str] = []
    subject = subject_of(message)
    core = subject
    if allow_autosquash:
        while AUTOSQUASH.match(core):
            core = core[AUTOSQUASH.match(core).end():]
    if not allow_autosquash and AUTOSQUASH.match(subject):
        found.append("squash this fixup!, squash!, or amend! commit before you push")
    elif not CONVENTIONAL.match(core):
        if core.startswith("Merge "):
            found.append(f"give the merge a Conventional message, for example: {MERGE_EXAMPLE}")
        elif core.startswith('Revert "'):
            found.append('write the revert subject as "revert: <subject>"')
        else:
            found.append(f"write the subject as type(scope): subject, with a type from: {', '.join(TYPES)}")
    for number, line in enumerate(message.splitlines(), start=1):
        if FORBIDDEN_WORD.search(line):
            found.append(f'line {number} contains the forbidden word "codex"')
        if CO_AUTHOR.match(line):
            found.append(f"line {number} is a Co-Authored-By trailer; remove it")
        if CI_SKIP.search(line):
            found.append(f"line {number} skips CI; remove the marker (AGENTS.md, Work and authority)")
    return found
