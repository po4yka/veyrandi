# Adoption evidence

Observed on 2026-10-12. Upstream `twostraws/SwiftData-Agent-Skill`, revision
`922d989473a9914210b41529a1ac5636aff4b8c1` (upstream `HEAD`, 2026-03-11).

## Source and review

The upstream repository has one skill folder, `swiftdata-pro`, with `SKILL.md`,
five references, agent metadata, and two icons. The root license is MIT,
copyright Paul Hudson. The folder has no symbolic links, scripts, relative links,
or `allowed-tools` line. No reference describes migrations.

Conflicts with project documents are routed in `docs/skills.md`: the stated
SwiftData preference, the `ModelContext` example outside an adapter, `@Query` in
views, and automatic CloudKit sync. Owners are `storage-and-sync.md`,
`security-and-recovery.md`, and the pre-release policy in `AGENTS.md`.

The review of `Prisma-Labs-Dev/apple-skills` found that most of its content is
generated from Apple documentation. Xcode 27.0 (27A266a) contains the
Apple-authored skill templates in `IDEIntelligenceChat.framework`, but this Mac
has no `xcode-skills-export` tool. This change does not track that content.

## Installation

`git archive` exported the folder at the full revision. A recursive diff against
upstream shows only the added `LICENSE` copy. The lock has one new entry with
10 file hashes, the tree hash, the path, the revision, and the MIT license.

## Observed checks

- `./tools/verify-skills.py` passed with 34 skills.
- `python3 -m unittest tools.tests.test_skill_integrity` passed.
- `git diff --check` passed for the changed lock and inventory.
- `./tools/openspec.sh validate adopt-swiftdata-pro-skill --strict --no-interactive`
  passed, with `skip_specs: true`.
- `./tools/check.sh` in the shared working tree failed in
  `test_root_mockup_settings` (4 failures) and `test_root_mockup_sub_setup`
  (1 failure). Concurrent uncommitted work changes
  `docs/design/mockups/root-screens.html`; this change does not touch it.
- An isolated export of `HEAD` plus only this change ran `./tools/check.sh`,
  which passed. Production line coverage was 93.13%, and the floor is 93.08%.

## Scope and limitations

This is skill vendoring and documentation. Production TDD is not applicable;
the verifier and application behavior did not change. The user-level
installation of Apple reference skills is outside the repository. Concurrent
work in the shared checkout was preserved.
