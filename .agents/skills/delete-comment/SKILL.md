---
name: delete-comment
description: Remove the Swift comments that remain under the comment ratchet. Classify each comment as tautology, stale, excuse, or decision record, move decisions into area ADRs, list excuses as issues, strip the comments, and shrink tools/comment-baseline.json. Use for /delete-comment, when the comment check in tools/lint.sh fails, or when asked to remove comments from Swift code.
---

# Delete comments

Swift code has no comments ([ADR 0001](../../../docs/adr/0001-no-code-comments.md)).
`tools/swift_comments.py` finds, records, and removes them. Tool directives
(`swiftlint:`, `swift-tools-version`, `swift-format-ignore`) stay.

## Steps

1. Pick the scope: paths from the request, else the files in
   `tools/comment-baseline.json`, else the files that `check` reports.
   ```sh
   rm -rf .local-output/comments && mkdir -p .local-output/comments
   python3 tools/swift_comments.py count <paths>
   python3 tools/swift_comments.py extract <paths> > .local-output/comments/all.jsonl
   ```
   Paths can be files or folders. With no paths, `count` and `extract` cover the
   whole lint scope. Start from an empty folder, because `record` reads every TSV
   in it (it skips entries that are already in an ADR).
2. Classify each block. Each JSONL record has `id`, `file`, `lines`, `comment`, and
   `next` (the code after it). Write one TSV line per record:
   `<id>\t<T|S|E|D>\t<note>`.
   - `T` tautology: repeats the code, names, or types; `MARK:`; commented-out code.
     Empty note.
   - `S` stale: refers to code or behaviour that no longer exists. Empty note.
   - `E` excuse: admits a hack, workaround, `TODO`, temporary code, or a magic value.
     Note: `<issue title> — <what is hacky, where, and the proper fix>`.
   - `D` decision record: a non-obvious *why* that the code cannot show: a domain
     or money rule, a platform constraint, an invariant, a rejected option.
     Note: `<topic> — <the decision in one to three sentences>`.
   Be strict with `D`: if a capable Swift developer can read the reason from the
   code, it is `T`. Write notes in Simplified Technical English on one line.
   For more than about 500 blocks, split the JSONL by file into chunks and give
   each chunk to one subagent with these rules; check that each TSV has one line
   per record.
3. Record, then strip:
   ```sh
   python3 tools/swift_comments.py record .local-output/comments/*.tsv
   python3 tools/swift_comments.py strip <paths>
   python3 tools/swift_comments.py update
   ```
   `record` appends decisions to `docs/adr/NNNN-<area>.md` (one ADR for each feature
   folder, with a heading for each module and topic) and excuses to `docs/comment-issues.md`. Read the
   new ADR entries and merge duplicates by hand. `update` refuses a baseline that
   grows.
4. Check: `./tools/lint.sh` (it runs `swift_comments.py check`), then the compile
   check for the changed targets from `docs/testing.md`. A removed comment does not
   change behaviour, so a build is sufficient evidence. If `swift-format` reports
   spacing where a comment was inside a line, fix that line.
5. Report the removed line count (`git diff --shortstat`), the counts per category,
   the new ADR entries, and the new issues. Issues stay in the list until the owner
   files them.

## Limits

- Do not edit `tools/comment-baseline.json` by hand to allow a new comment.
- Do not keep a comment because a reason is "useful": move the reason to an ADR.
- The rule covers Swift only. Python, shell, and YAML comments stay.
