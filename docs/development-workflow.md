# Specification-driven and test-driven development

Veyrandi uses **SDD through OpenSpec** to define the contract and **TDD** to
implement observable behavior. This policy applies to features and bug fixes.
The pre-release warning and data policy in `AGENTS.md` remain in force until the
first confirmed App Store publication.

## Install and use the project tools

```sh
mise install
npm ci --ignore-scripts --no-audit --no-fund
python3 tools/mockup_browser.py install
./tools/openspec.sh --version
```

Node 24.22.0 is pinned in `.mise.toml`. OpenSpec 1.14.0 is an exact npm development
dependency; `package-lock.json` pins its transitive packages and integrity values.
The wrapper uses only that local CLI, disables telemetry and update checks for
its process, and stops with installation instructions if the CLI is absent.
These tools are not linked into the Swift application.

The standard `spec-driven` schema is configured in `openspec/config.yaml`.
Project context, artifact rules, and operation guidance add TDD and the current
privacy and pre-release constraints. Generated OpenSpec skills remain upstream
output; project policy stays in the config, agent guide, and this document.

## 1. Define the change

Read the relevant canonical specs in `openspec/specs/` and existing active changes.
Use one bounded change for the requested outcome:

```sh
./tools/openspec.sh list --specs
./tools/openspec.sh list --json
./tools/openspec.sh new change <change-name>
./tools/openspec.sh instructions proposal --change <change-name>
```

Prepare `proposal.md`, delta `specs/<capability>/spec.md`, `design.md`, and
`tasks.md` under `openspec/changes/<change-name>/`. Read each artifact's CLI
instructions before writing it. State the scope, observable requirements,
WHEN/THEN scenarios, public test boundaries, and completion checks. Reuse an
existing capability instead of creating a second name for the same contract.

The user's clear implementation request authorizes its scope. Ask only about
ambiguity that materially changes scope, correctness, or external impact.
Keep unrelated work outside the change. Specs describe requested behavior;
they do not claim that planned finance or AI features already exist.

When a screen change starts from an HTML artifact, read its companion
[native handoff](../.agents/skills/ios-html-mockup/references/native-handoff.md).
Use the source scenarios, exact expectations, and selected public checks to
prepare the bounded change. Keep proposed checks and simulated outcomes separate
from observed evidence; the artifact does not authorize production integration.
For the native implementation, follow
[ios-mockup-implementation](../.agents/skills/ios-mockup-implementation/SKILL.md).

```sh
./tools/openspec.sh validate <change-name> --strict --no-interactive
./tools/openspec.sh status --change <change-name>
./tools/openspec.sh instructions apply --change <change-name>
```

Pass strict validation before implementing behavior. OpenSpec checks structure;
it does not establish scope approval or prove behavior.

## 2. Implement one vertical TDD slice

1. Select one authorized scenario and its public test boundary from the design.
2. Apply the [test-value policy](testing.md#test-value): reuse an existing test
   or extend it for the uncovered behavior. Use Swift Testing for portable rules,
   XCTest UI automation for app interaction, and synthetic financial data.
3. Run the test and observe **red** for the expected missing or incorrect
   behavior. A compiler error, missing tool, or broken fixture is not that evidence.
4. Record the test name, exact command, expected failure, and observed result in
   `evidence.md`. Keep large logs and screenshots in `.local-output/`.
5. Write the smallest implementation that passes the same test. Run it and
   record **green**. Do not weaken assertions, skip tests, or hide failures.
6. Review and refactor with green tests. Batch related edits within the slice and
   use [local check selection and reuse](testing.md#select-local-checks). Select
   the next scenario only after this slice is complete.

Test behavior through public interfaces under the test-value policy. Keep the
vertical sequence; do not write all tests, then all implementation.

Use `docs/testing.md` to select local checks. A focused lane can complete a
bounded change; broad app changes and normal CI use the full Simulator gate.
Select `./tools/analyze.sh` when compiler-log evidence is needed under that
policy; `docs/code-quality.md` defines its scope and fresh-log requirement.
For screen changes, compare existing references when they are affected.
Initial baseline recording is setup evidence, not a behavior red/green cycle.

## 3. Verify and archive

Keep `evidence.md` concise: list the relevant commands, outcomes, and material
gaps. For behavior changes, map scenarios to tests or manual checks; several
scenarios can share one result. Keep logs in `.local-output/`. Mark
tasks complete only after their stated checks pass. Review the diff for scope,
privacy, incorrect data handling, and the current pre-release policy.

Run the selected local checks once, then:

```sh
./tools/openspec.sh validate <change-name> --strict --no-interactive
./tools/openspec.sh archive <change-name> --yes
npm run spec:check
```

Run app build or Simulator tests when the change affects those surfaces. Archive
only completed changes. Archive updates canonical specs and preserves the
proposal, tasks, design, and evidence in `openspec/changes/archive/`.
Use normal Git authority rules after validation; OpenSpec does not grant commit,
push, signing, release, or external-service authority.

## Changes without production behavior

Simple wording and link corrections need text and link review plus
`git diff --check`; they need no separate OpenSpec artifacts or evidence file.
Documentation that changes a product or workflow contract still uses a bounded
OpenSpec change. Dependency changes use a change and relevant checks.
If no spec-level contract changes in such a change, mark its
`.openspec.yaml` with `skip_specs: true`, as supported by the installed CLI;
do not invent product requirements merely to satisfy validation.

For a pure refactor, preserve behavior coverage under the test-value policy and
run the affected checks. Test cleanup needs no new test or artificial red cycle.
For documentation or dependency-only work, record why production TDD is not
applicable. If tooling behavior changes, use the relevant public-boundary
regression test and observe the expected failure before the fix.
Never claim a red/green cycle that did not run.

## CI and limitations

CI installs the pinned runtime through mise and npm dependencies through
`npm ci --ignore-scripts --no-audit --no-fund`. `tools/check.sh` runs strict spec
and archived-task checks, tooling regression tests, and the existing Swift gates.
An invalid spec or incomplete archived task fails the gate.

Automation cannot prove that tests were written first. Review recorded evidence
and scenario coverage. A remote CI pass, signed device build, or App Store
publication must be reported only after it is observed.

## Sources and upgrades

OpenSpec documentation was checked on 2026-10-03. The installed CLI help is the
source for supported flags at the pinned version. Primary upstream references:
[OpenSpec](https://github.com/Fission-AI/OpenSpec/tree/94ca9c1eb15d1b49c06c988419b75c3d95f8b2b5),
[CLI guide](https://github.com/Fission-AI/OpenSpec/blob/94ca9c1eb15d1b49c06c988419b75c3d95f8b2b5/docs/cli.md),
[Customization](https://github.com/Fission-AI/OpenSpec/blob/94ca9c1eb15d1b49c06c988419b75c3d95f8b2b5/docs/customization.md).

For an upgrade, change the exact npm dependency and lock, review the upstream
diff, and generate integrations in a temporary project with the pinned local
CLI and `--tools claude,codex --profile core`. Copy generated shared skills and
Claude commands, retain their MIT licenses, and update `skills-lock.json` hashes
and provenance. Preserve the Claude directory link, existing skills, root guides,
and project context. Validate the regenerated instructions and run the gates.
