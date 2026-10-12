# Adoption evidence

Observed on 2026-10-12. Upstream `AvdLee/Core-Data-Agent-Skill`, revision
`855ca7d0df50e82b00c12881dd9cd23c19ef5f49` (release 1.0.0, 2026-03-02).
`git ls-remote origin refs/heads/main` returned this revision.

## Source and review

The repository has one skill folder, `core-data-expert`, with `SKILL.md` and 15
references. The root license is MIT, copyright Antoine van der Lee. The folder
has no `allowed-tools` line, scripts, symbolic links, relative links, or install
commands.

`docs/skills.md` routes the skill to the SwiftData commit evaluation and a
possible Core Data adapter in `storage-and-sync.md`. It excludes `migration.md`
and the migration behavior rule under the pre-release policy, and it excludes
`cloudkit-integration.md` under the prohibition of automatic sync for plaintext
financial models.

## Installation

`git archive` exported the folder at the full revision. A recursive diff against
a second upstream export shows only the added `LICENSE` copy. The lock has one
new entry with 17 file hashes, the tree hash, the path, the revision, and the
MIT license.

## Observed checks

- `./tools/verify-skills.py` passed with 36 skills.
- `python3 -m unittest tools.tests.test_skill_integrity` passed.
- `git diff --check` passed for the changed lock and inventory.
- `./tools/openspec.sh validate adopt-core-data-expert-skill --strict --no-interactive`
  passed, with `skip_specs: true`.
- An isolated export of `HEAD` plus only this change ran `./tools/check.sh`,
  which passed. Production line coverage was 93.13%, and the floor is 93.08%.

## Scope and limitations

This is skill vendoring and documentation. Production TDD is not applicable;
the verifier and application behavior did not change. The persistence choice
did not change. Concurrent mockup work in the shared checkout was preserved.
