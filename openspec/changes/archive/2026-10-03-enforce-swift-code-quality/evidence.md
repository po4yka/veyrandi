# Evidence

Observed on 2026-10-03 with Xcode 27.0 (27A266a), Swift 6.4 and SwiftLint 0.65.1.
No application behavior, stored data, account or production dependency changed.
The original integration did not commit, push, run hosted CI or interact with a
Simulator. A later commit/push request authorized publication.
Concurrent identity, design, test-environment and typography work was preserved.

## TDD applicability and observed red/green

Production TDD is not applicable to this development-tooling change. Tooling
behavior has regression tests at the real CLI and evidence-check command boundaries.

- `python3 -m unittest discover -s tools/tests -p test_code_quality.py` first failed
  `test_production_type_above_200_code_lines_fails`: the old policy accepted a
  210-line production type and produced no type-body violation. This was an
  observed missing-policy failure, not a compiler error or unavailable linter.
- After the 200-line budget, the same test passed. Later tests proved the exact
  200-line boundary, extension coverage, all other configured metrics, nested
  functions and test-only safety inheritance in all four test directories.
- The semantic regression first exposed a missed warning path through macOS's
  temporary-directory symlink. Resolving diagnostic paths fixed it; the same test
  now rejects the warning. Missing compiler inputs and zero analyzed files fail.
- `test_unused_import_fails_actual_semantic_analyzer` uses the real compiler and
  SourceKit analyzer: an unused Foundation import fails; a Foundation Date use
  passes. It confirms a parsed compiler invocation, not a zero-file success.

Logs: `.local-output/quality-type-red.log`, `quality-type-green.log`,
`quality-regressions.log`. Synthetic violation sources exist only in temporary
test directories; none ship in the app. No disabled or skipped tests were used.

## Observed validation

- `./tools/check.sh`: passed strict active/archive OpenSpec validation, 20 tooling
  tests, generated-project and skill-integrity checks, privacy plist, strict
  lint/format and two actual Swift Testing tests. The legacy XCTest runners show
  zero XCTest cases; both Swift Testing runs reported one test each.
- After adding the final nested-function regression, the focused quality suite
  passed all 9 tests. After archiving, all 21 tooling tests passed; strict active
  and archived spec validation, lint/format and project verification passed again.
  No runtime behavior changed after the full gate.
- `./tools/analyze.sh`: passed unsigned build-for-testing for the app, packages
  and all test targets, current compiler coverage for all 9 first-party Swift
  files, strict semantic analysis with 0 violations in those same 9 files, and
  final analysis-count verification. Logs are under the dedicated directory
  named by `.local-output/quality-analyze-result.log`.
- Initial build probing found conflicting global `-warnings-as-errors` and a
  dependency's `-suppress-warnings`. Final configuration applies compiler settings
  to owned Xcode targets, checks our package diagnostics separately, and leaves
  dependency settings intact. Final clean analysis passed without that conflict.
- `git diff --check`: passed. Final review found one accessor-coverage wording
  issue; documentation now states the actual rule scope. No further material
  quality-integration findings were reported by the independent reviewer.

## Scenario mapping and limitations

Production budget and test override scenarios use the real SwiftLint regression
suite. Missing-source and zero-file scenarios use `verify-analysis.py`; unknown
command input is rejected by `analyze.sh` before build tools. Unused-import
rejection uses compiled temporary Swift and the actual semantic rule. The normal
current graph is covered by the full clean semantic build.

CI calls the same commands and retains their logs, but remote execution was not
observed. No UI/e2e/screenshot runtime was needed for tooling/configuration only;
all targets were compiled, and existing comparison/recording behavior was retained.
Analyzer coverage does not prove complete dynamic dead-code reachability. No
Periphery commercial license/account integration was introduced.

## Validation of the publication scope

The quality-only staged tree was exported with the repository's directory name.
`./tools/check.sh` passed there: 21 tooling tests, one existing Swift Testing test,
spec/integrity checks, lint/format and generated project verification. A clean
`./tools/analyze.sh` passed with all 7 indexed first-party Swift files and zero
violations. Typography and its screenshot references remain outside this commit.
Xcode source entries explicitly exclude nested lint configuration files from
bundle resources. This fixes their inclusion detected during staged-tree validation.
