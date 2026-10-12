# Design

## Decisions

Export the upstream `swiftdata-pro` folder with `git archive` at the full
revision. The revision is the upstream `HEAD`. The folder name matches the
frontmatter name, so the verifier accepts the upstream layout. Keep
`.claude/skills` as the existing relative discovery link.

Keep all upstream files unchanged. The upstream license is at the repository
root, so copy it into the folder. The skill has no `allowed-tools` line, no
relative links, and no scripts. Generate the file and tree hashes in
`skills-lock.json` with the rules in `docs/skills.md`.

The skill text conflicts with project documents in three places. It states that
the user prefers SwiftData everywhere; `storage-and-sync.md` owns the persistence
choice. Its review example moves a fetch into a class that holds a `ModelContext`;
the storage document keeps persistence models behind an app-specific adapter.
Its CloudKit reference describes automatic SwiftData sync; the storage document
forbids that sync for plaintext financial models. `docs/skills.md` records each
owner. The earlier inventory sentence deferred data-layer skills until a
persistence contract exists. The user requested this skill, so the sentence now
defers only cloud skills.

Apple owns the content of the Xcode 27 skills and of documentation-generated
references. The repository does not track or lock them. `docs/skills.md` states
that they are optional and that project routes and the installed SDK take
priority.

## Validation

Verify resources, the license, the name, hashes, and the discovery link with the
existing verifier. Run the integrity tests and the repository gate.

This is a vendoring and documentation change. Production TDD does not apply;
the existing integrity regression tests exercise the unchanged public verifier.
