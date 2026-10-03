# Evidence

Date: 2026-10-03. Scope: native agent skills and their documentation.

## Delivered outcome

- Added `ios-motion-design`, `ios-motion-review`, `ios-ui-stress-test`, and
  `ios-ui-prototype` under the shared canonical skill directory.
- Extended local accessibility, privacy, and validation guidance. Added native
  UI quality and Swift-boundary references without changing imported specialists.
- Updated the inventory and seven local integrity entries. Normal automatic
  discovery and the relative Claude skill link remain intact.
- Updated the integrity test copy with the two linked project documents.
  The verifier, resource checks, and existing assertions remain unchanged.

The instructions are original project text under PolyForm-Noncommercial-1.0.0. No upstream
text, code, media, external product names, or external URLs were added to these
seven local skill folders. Source research and its coverage mapping stay in
ignored local output.

## TDD applicability

Production TDD is not applicable. No application, financial rule, or validation
tool behavior changed. The test fixture now includes real documents referenced
by the new skills. The initial fixture failure is not claimed as a production
red-to-green cycle. Representative agent tasks assess instruction behavior;
they do not establish native runtime acceptance.

## Structural and repository checks

| Command or check | Observed result |
| --- | --- |
| `./tools/openspec.sh validate integrate-native-design-skills --strict --no-interactive` | Passed before implementation; zero deltas accepted with `skip_specs: true` |
| `python3 ~/.codex/skills/.system/skill-creator/scripts/quick_validate.py .agents/skills/<name>` for all seven affected skills | All seven passed |
| `./tools/verify-skills.py` | Passed: inventory, licenses, resources, hashes, and discovery link |
| `python3 -m unittest discover -s tools/tests -p test_skill_integrity.py` | Four tests passed after updating the copied inputs |
| `./tools/check.sh` after the final skill corrections | Passed: 25 tooling tests, generated project check, skill integrity, privacy plist, strict lint, and two Swift Testing cases |
| Scoped `git diff --check` | Passed |
| Local-folder inspection | No new external URLs/product names; relative resources valid; imported lock entries unchanged; prototype/stress licenses match the project license |

The first repository gate failed in three integrity tests because the scratch
copy omitted `DESIGN.md` and `docs/development-workflow.md`. Those documents now
enter the copy. No link validation or assertion was removed. The final gate
verified 22 skills because six unrelated skills were added concurrently; this
change owns only the four new skills and three existing local skills above.
The final gate log is in ignored
`.local-output/skill-integration-evaluation/check-final.log`.

## Independent task exercises

Fresh evaluating agents received the current skills and synthetic raw inputs,
without proposed findings. Their reports stay in ignored local output.

| Skill | Representative task | Observed instruction outcome |
| --- | --- | --- |
| Motion design | Plan cash-flow expansion, period changes, rapid taps, and an approved decorative gradient | Native mechanisms, coherent state, immediate exact values, interruption, reduced motion, and lifecycle checks were specified; no invented financial result or runtime claim |
| Motion review | Inspect a synthetic SwiftUI source with an async save action | Found premature saved state and unowned repeated submissions; separated storage risks and unverified motion from source-proven failures; did not reject a fade or duration by rule alone |
| UI stress test | Inspect the available HomeView source and prepare future cash-flow/trip cases without running a Simulator | Produced a field map and ten prepared display cases; distinguished the shell from unimplemented financial views and source declarations from rendered evidence |
| UI prototype | Prepare two cash-flow variant briefs before constructing a harness | Preserved the same synthetic strings and product meaning; specified trade-offs and planned checks; did not build or integrate outside the request |

The UI evaluator identified missing preparation-only completion branches.
Both entrypoints now define those branches. The evaluator re-read them and
confirmed that the original requested deliverables are supported with no
remaining scope/completion issue. The motion exercise also motivated an explicit
deployment-floor availability rule in the local Swift reference. No imported
skill was changed to implement these corrections.

Reports:

- `.local-output/skill-integration-evaluation/motion-evaluation.md`
- `.local-output/skill-integration-evaluation/ui-evaluation.md`
- `.local-output/skill-integration-evaluation/recommendation-coverage.md`

## Limits and scope review

No new UI, financial model, real data access, dependency, app target, compiler
setting, or model/permission configuration was introduced. No build, Simulator,
VoiceOver, hardware haptic, or Instruments check of a new UI was needed or run.
The repository gate includes portable Swift tests, not runtime evidence for
future screens. Implementation ended before publication; commit and push follow
the separately authorized closeout.

Unrelated working-tree and staged changes were preserved. The shared inventory
and lock retain concurrent additions. This evidence describes observed local
checks and instruction exercises, not remote CI or application release status.
