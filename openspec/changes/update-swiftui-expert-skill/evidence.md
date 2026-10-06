> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Update evidence

Observed on 2026-10-04. Upstream release 5.2.1, revision
`9897311e3e42cc77e87603226e74bea711092fbd`. The previous pin was release 4.2.0,
revision `9692ec5c3e78a0acc7757de2dbe8e64e519a72fb`.

## Source and review

The skill-installer GitHub helper downloaded `skills/swiftui-expert-skill` with
the full `--ref` and a temporary `--dest`. At the time of the update, the
release revision was also the upstream `HEAD`. The upstream root MIT license at
the same revision is byte-identical to the installed license copy.

The comparison with 4.2.0 found 17 changed files and 7 new references:
`document-apps.md`, `environment-patterns.md`, `iphone-duo.md`,
`modifier-patterns.md`, `styled-text-editing.md`, `toolbar-patterns.md`, and
`webkit-integration.md`. No file was removed. `scripts/` and `assets/` are
byte-identical to 4.2.0, so no executable code changed.

The `SKILL.md` diff was inspected. The topic router replaces the removed
reference list, and every router path exists. A scan of the new folder found no
package installation, download, or privileged command. External links go to
Apple, Swift, an example domain, and one simulator tool site. The
`~/Desktop` trace output paths were already present in 4.2.0. Local project
skills link only to `swiftui-expert-skill/SKILL.md`, which remains.

Some references describe iOS 27 and iOS 27.1 APIs. The deployment target is
iOS 26.0, and the local Simulator SDK is iOS 27.0. `docs/skills.md` records the
availability rule for these APIs.

## Installation

The folder was replaced by a byte-identical copy of the reviewed temporary
folder. The `swiftui-expert-skill` lock entry now has 52 file hashes, the new
tree hash, and the new revision. The license, source path, repository, schema,
metadata hashes, and all other lock entries are unchanged. The lock file keeps
its sorted two-space JSON format.

## Observed checks

- `python3 tools/verify-skills.py` passed with 22 skills.
- `python3 -m unittest tools.tests.test_skill_integrity` passed all 4 tests.
- `git diff --check` passed for the changed skill, lock, and inventory paths.
- `./tools/openspec.sh validate update-swiftui-expert-skill --strict` passed.
- `./tools/check.sh` in the shared working tree stopped at
  `tools/verify-project.py` with a stale `project.pbxproj`. Regeneration in a
  temporary copy showed that the difference comes from concurrent untracked
  test files, such as `RemainingPlanFixture.swift`. This change does not touch
  `project.yml`, sources, or tests.
- An isolated export of `HEAD` plus only this change, in a folder named
  `veyrandi`, ran `./tools/check.sh`. Spec checks (23 and 7 items),
  25 tooling tests, the Xcode project check, the skill verifier, the privacy
  plist, and lint passed. `swift test` failed once with 1 issue in 257 tests:
  `resolvedSnapshotIntegrity` at `AnalysisRecordsTests.swift:67` caught
  `.invalidValue("removal timestamp")`.
- The same test passed 5 times in isolation, and two later full
  `swift test -Xswiftc -warnings-as-errors` runs passed 257 tests in 69 suites.
  The failure is a timing flake in existing code, not in this change: the test
  passes `.trashed(removedAt: Date())` explicitly, and the default `createdAt`
  value can be evaluated later, which breaks `removal >= createdAt`.

## Scope and limitations

This is skill vendoring and documentation. Production TDD is not applicable;
the verifier and application behavior did not change. The flaky test is
reported and not fixed here. The updated skill becomes available after agent
discovery refreshes on the next turn or a new session.

Concurrent source, test, design, and project work in the working tree was
preserved. No device, signing, publishing, or live financial data action was
needed.
