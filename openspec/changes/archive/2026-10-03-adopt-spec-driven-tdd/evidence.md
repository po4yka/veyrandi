# Setup evidence

Observed on 2026-10-03. This change adds a development workflow; no application
behavior or Swift production dependency changes.

## Scenario coverage

| Contract | Observed check |
| --- | --- |
| Specification before behavior changes | The setup change was authored and passed strict validation before the agent-policy and validation integration changes |
| Test-first implementation | Tooling regression tests were run before adding generated-skill support; the same suite passed after the change |
| Truthful evidence | Commands and actual results below; no application TDD, device, signing, or remote CI result is claimed |
| Reproducible tooling | Pinned CLI version, npm clean install, generated integrations, provenance, and local gates checked |
| Pre-release policy | All three warning banners remain identical; config and generated apply instructions include the App Store constraint |

## Tooling red and green

Public test boundary: the existing `tools/verify-skills.py` command, with copies
of real repository inputs. Four regression cases cover valid generated skills,
an altered skill, an altered discovery marker, and generator version mismatch.

- Red command: `python3 -m unittest discover -s tools/tests`.
- Observed red: four failures. The existing CLI rejected the new generated
  inventory before it could verify the valid case or the specific tamper cases.
  The failure was `Skill inventory differs from lock`, not a missing dependency
  or fixture error.
- Green command: the same unittest discovery command.
- Observed green: four tests passed after generated-source and marker support.
- `python3 tools/verify-skills.py`: all twelve skills and their licenses,
  resources, content hashes, generator provenance, and discovery metadata passed.

Production TDD is not applicable: this change adds no application behavior.
The tooling tests are regression evidence; existing app tests are smoke evidence
for the unchanged shell, not retroactive test-first evidence for its creation.

## Installation and integration

- `npm install --ignore-scripts --no-audit --no-fund`: 70 packages installed.
- `mise install node@24.13.1`: pinned Node runtime already installed.
- `npm ci --ignore-scripts --no-audit --no-fund`: clean locked install succeeded.
- `./tools/openspec.sh --version`: reported `1.14.0`.
- Local CLI `init` in a temporary project with `--tools claude,codex --profile
  core`: generated six skills for each tool and six Claude commands. One
  canonical skill tree was copied into the project; the Claude directory link
  still points to that tree. MIT licenses were retained.
- CLI `instructions tasks` and `instructions apply`, with JSON output for this
  change: both included the project TDD and App Store pre-release rules.
- `./tools/openspec.sh validate adopt-spec-driven-tdd --strict --no-interactive`:
  passed.
- `./tools/check.sh`: strict active-change validation, tooling tests, Xcode
  project freshness, skill checks, privacy plist, SwiftLint, swift-format, and
  the existing single Swift Testing test passed.
- `actionlint .github/workflows/ci.yml`: passed.
- `bash -n tools/check.sh tools/check-specs.sh tools/openspec.sh`: passed.

- Clean-copy smoke: the first copy omitted `project.yml` and stopped at the
  XcodeGen freshness check. This was a smoke-input error, not a project regression.
  The corrected copy included the project specification; clean npm installation,
  local CLI version, strict specs, all four tooling tests, all twelve skills,
  and the full repository gate passed without existing caches or node_modules.
- `mise exec -- node --version`: reported `v24.13.1`.
- Warning-banner, Claude-import, and changed-document link checks: passed.
- Final strict change validation and project-authored whitespace checks: passed.
  Copied upstream MIT license files retain their original extra EOF blank line.
At this pre-commit validation stage, remote CI, application Simulator tests,
signing, and App Store publication were not run for this workflow change. No Swift or app graph changes require another
Simulator run.

## Archive result

All seven setup tasks were complete before archiving. The local CLI archived
`adopt-spec-driven-tdd` as `2026-10-03-adopt-spec-driven-tdd` and created the
canonical `development-workflow` spec with five requirements. `npm run
spec:check` then passed strict canonical-spec and archived-task validation.
