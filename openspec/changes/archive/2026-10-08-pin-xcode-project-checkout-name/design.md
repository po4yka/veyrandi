# Design

## Context

See proposal.md for the motivation. XcodeGen 2.46.0 adds a folder reference for each local package. For `path: .` it names the reference after the last component of the absolute path, which is the checkout directory. The object IDs in `project.pbxproj` are hashed from that name, so a comparison cannot ignore it. `actions/checkout` puts the source in `<work>/veyrandi/veyrandi` on the runner, so CI generates under `veyrandi`.

## Decisions

- Generate in a scratch directory named `veyrandi` in both modes. The check already copies its inputs into a scratch directory, so only the name changes. The CI checkout and the main clone are both named `veyrandi`, so their result does not change.
- Add `--write` to the same tool instead of a second script. Then the check and the regeneration use one input list, one output list and one name. The write mode copies the two files that the check compares: `project.pbxproj` and the shared scheme. `xcodegen generate` changes nothing else that is tracked; `Package.resolved` comes from Xcode package resolution.
- Rejected: `excludeFromProject: true` on the local package. It removes the folder reference and makes the output identical for every directory name, but XcodeGen then also drops the `XCLocalSwiftPackageReference`, and the app target loses the package that provides `VeyrandiUI`.
- Rejected: regenerate under `veyrandi` and keep the tool. That fixes CI once, but the next regeneration in a worktree breaks it again, as it did four times before.
- Rejected: compare after removing the folder name. The name is also in hashed object IDs, so the comparison would need a pbxproj parser.

## Risks / Trade-offs

- [A contributor runs plain `xcodegen generate` in a worktree] → The check fails, and the message names the write command. The documentation and the `ios-build-test` skill name the write command.
- [The CI checkout name changes] → The check fails in CI on the first run, and `CHECKOUT_NAME` in the tool must change with it.

## Migration Plan

None. Rollback is reverting the commit.
