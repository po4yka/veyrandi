# Design

## Decisions

Export the upstream folder with `git archive` at the full revision, which is the
upstream `main` head. The folder name matches the frontmatter name, so the
verifier accepts the upstream layout. Copy the upstream root license into the
folder. The skill has no `allowed-tools` line, scripts, symbolic links, or
relative links. Generate the hashes with the rules in `docs/skills.md`.

The skill does not change the persistence choice. `storage-and-sync.md` keeps
SwiftData as the candidate and owns the adapter boundary and the commit evidence
gate. The route states two uses: examine Core Data behavior under SwiftData
during that evaluation, and build a Core Data adapter only if the evaluation
selects one.

Two parts of the skill conflict with project rules. `migration.md` and the
behavior rule that prefers lightweight or staged migration conflict with the
pre-release policy in `AGENTS.md`. `cloudkit-integration.md` describes
`NSPersistentCloudKitContainer`; the storage document forbids automatic sync of
plaintext financial models. The route excludes both and keeps the upstream files
unchanged.

## Validation

Compare the installed folder with an upstream export. Verify resources, the
license, the name, hashes, and the discovery link with the existing verifier.
Run the integrity tests and the repository gate.

This is a vendoring and documentation change. Production TDD does not apply;
the existing integrity regression tests exercise the unchanged public verifier.
