# 0001. No comments in Swift code

Status: Accepted, 2026-11-25

## Context

The Swift sources had about 9,400 comment blocks (12,400 lines). Most of them
repeated the code. Some of them excused a shortcut, so the next change copied the
shortcut. Some of them were stale. A small part recorded real decisions, but a
reader could not find these decisions outside the file that held them.

## Decision

Swift code has no comments. This includes `//`, `/* */`, `///` doc comments, and
`MARK:` lines. Names, types, and tests carry the meaning of the code.

- A non-obvious decision goes into an ADR in this folder. Area ADRs
  (`NNNN-<area>.md`) collect the decisions of one feature folder, such as
  `Planning`, from all modules; one heading for each module and topic. Test
  targets, `App`, `Widgets`, and `UITests` each have at most one area ADR; an
  area with no decision has none.
- A shortcut or known defect goes into an issue. It does not go into a comment.
- The reason for a change goes into the commit message.

Tool directives stay allowed, because a tool reads them:
`swiftlint:` directives, `swift-tools-version`, and `swift-format-ignore`. Give the
reason for a `swiftlint:disable` in the commit message.

## Enforcement

`tools/swift_comments.py check` runs in `tools/lint.sh`. It counts the comment
lines in each Swift file and compares the count with
`tools/comment-baseline.json`. A count above the baseline fails. A count below the
baseline also fails until `python3 tools/swift_comments.py update` shrinks the
baseline, so the baseline can only go down. The `update` command refuses to raise
a count, and it creates a missing baseline only with `--init`. Remove the comments
from a file before you rename it, because the baseline is kept by path.

The `/delete-comment` skill (`.agents/skills/delete-comment/SKILL.md`) repeats
the classification and removal for the files that still have comments.

## Consequences

- Decisions are in one searchable place, with the source file of each decision.
- A reader of the code gets no inline hints. Clear names and small functions must
  carry the intent.
- Python, shell, and YAML files are out of scope of this rule.
