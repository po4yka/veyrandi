# Design

## Decisions

Use the project skill installer with an explicit Git revision and a temporary
destination. Review the fetched files, then copy only the six skill folders into
`.agents/skills`. Keep `.claude/skills` as the existing relative discovery link.

Preserve upstream content. Record the repository, source path, revision, license,
file hashes, and tree hash in `skills-lock.json`. Keep project use boundaries in
`docs/skills.md`, which the agent guide already links to.

The HTML skills are for standalone artifacts. They do not change native SwiftUI
implementation, app validation, product scope, or publication authority.
Optional upstream sharing tools are not installed by this task.

## Validation

Verify all resources, licenses, names, hashes, and both discovery paths with the
existing verifier. Run existing tooling tests and the repository gate. Validate
the intended Git tree separately to exclude concurrent skill and UI work.

This is a vendoring and documentation change. Production TDD does not apply;
existing integrity regression tests exercise the unchanged public verifier.
