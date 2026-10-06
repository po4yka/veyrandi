> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Evidence

## Scope and TDD applicability

This change updates agent instructions, references, workflow contracts, and local
skill integrity metadata. It changes no app behavior, build graph, dependencies,
or executable tooling logic. Production TDD is not applicable. The existing skill
integrity tests received only the source files needed by their isolated fixture.
No production red/green cycle is claimed.

## Observed checks

- `./tools/openspec.sh validate adapt-html-skills-for-ios --strict --no-interactive`:
  passed before adapter edits and again after implementation.
- `python3 tools/verify-skills.py`: passed; 23 skills, licenses, resource links,
  integrity metadata, and the shared discovery link verified.
- `python3 ~/.codex/skills/.system/skill-creator/scripts/quick_validate.py .agents/skills/ios-html-mockup`:
  passed. This is an authoring-time validator, not a new repository dependency.
- `python3 -m unittest discover -s tools/tests -p test_skill_integrity.py`:
  initially failed three checks because the isolated fixture omitted the new
  references' `project.yml` source. After copying all new linked owner documents,
  all four existing integrity checks passed. This was a fixture failure, not a
  missing product behavior red test.
- `./tools/check.sh`: passed with exit 0. It ran strict spec validation, workflow
  checks, tooling tests, project/skill verification, privacy manifest lint,
  Swift lint/format checks, and Swift package tests. Full log:
  `.local-output/skill-adaptation/check.log`. The tooling suite ran 28 tests;
  Swift test runs reported 1, 21, 475, and 8 passing tests (505 in total).
- Local Markdown resource links in the adapter and edited guides were checked
  with Python path resolution: passed.
- Independent Python `decimal.Decimal` calculation: source 398.00, destination
  200.00, combined 598.00, and negative-balance example -25.00: passed.
- Comparison with `git show HEAD:skills-lock.json`: only the `ios-html-mockup`
  entry changed. All six Effective HTML source directories and their lock entries
  remain unchanged.
- `git diff --check`: passed after implementation review.
- `./tools/openspec.sh archive adapt-html-skills-for-ios --yes`: completed with
  all five tasks done; added three requirements to the existing workflow spec
  and preserved its earlier content.
- `npm run spec:check`: passed after archive; 27 current items and 12 archived
  changes passed strict validation. Log:
  `.local-output/skill-adaptation/spec-check-after-archive.log`.

## Scenario review

The author completed and inspected brief-only exercises in
`.local-output/skill-adaptation/dry-runs.md`. These are instruction dry runs,
not independent model evaluation or native acceptance.

| Workflow scenario | Observed instruction review outcome |
| --- | --- |
| Compare a Veyrandi wireframe | Screen route selects the project adapter; the transfer brief keeps approved design and separates fixed frames from adaptive content |
| Explain a plan or architecture | Technical brief selects plan/diagram specialists, source commitments, and proposed work labels without requiring a device frame |
| Transfer with a fee | Independent exact calculation reconciles both accounts and the single fee; proposed checks cover all four native layers |
| Missing rate or unaccepted proposal | Scenario selection preserves incomplete conversion and unchanged accepted cash for unpaid renewal, plan, and AI proposal |
| Save fails or values are hidden | Brief retains draft and original accepted balances on failure; hidden presentation includes derived labels and chart cues |
| Hand off a bounded screen flow | Filled brief covers all handoff fields, the existing ledger contract, exact expectations, and the first proposed public TDD boundary |
| Decision depends on native interaction | Keyboard/VoiceOver brief routes to the native prototype workflow and explicitly leaves behavior unverified |

Component and adaptive guidance was checked against the current manifests and
primary Apple layout, navigation split view, and Liquid Glass documentation linked
in `native-component-map.md`. The app minimum remains iOS 26. The design reference
does not alter supported OS versions or the pre-release data policy.

## Limits

No HTML screen or app source was changed. Browser renders, Simulator tests,
unsigned app build, semantic analysis, VoiceOver, and native glass inspection
were not required or run for this instruction-only change. Proposed transfer
checks describe future authorized implementation, not existing test coverage.
Local checks do not establish remote CI or release acceptance.
