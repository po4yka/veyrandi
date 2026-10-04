# Design

## Decisions

Use the skill-installer GitHub helper with the full release revision and a
temporary destination. Compare the fetched folder with the installed folder.
Then replace only `.agents/skills/swiftui-expert-skill`. Keep `.claude/skills`
as the existing relative discovery link.

Preserve upstream content. The upstream folder has no license file, so copy the
root MIT license at the same revision into the folder. Regenerate the file and
tree hashes in `skills-lock.json` with the rules in `docs/skills.md`.

Release 5.2.1 includes guidance for iOS 27 and iOS 27.1 APIs. The deployment
target is iOS 26.0, and the local Simulator SDK is iOS 27.0. The existing rule
in `docs/skills.md` applies: verify availability against the installed SDK
before use, and gate version-specific APIs with `#available`. The upstream
trace scripts and assets do not change; they stay optional tools.

## Validation

Verify resources, the license, the name, hashes, and the discovery link with
the existing verifier. Run the existing tooling tests and the repository gate.
Validate the intended paths separately from concurrent work in the tree.

This is a vendoring and documentation change. Production TDD does not apply;
existing integrity regression tests exercise the unchanged public verifier.
