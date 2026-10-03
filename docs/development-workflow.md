# Specification-driven and test-driven development

Cost Of Life (CoL) uses **SDD through OpenSpec** to define the contract and **TDD** to
implement observable behavior. This policy applies to features and bug fixes.
The pre-release warning and data policy in `AGENTS.md` remain in force until the
first confirmed App Store publication.

## Install and use the project tools

```sh
mise install
npm ci --ignore-scripts --no-audit --no-fund
./tools/openspec.sh --version
```

Node 24.13.1 is pinned in `.mise.toml`. OpenSpec 1.14.0 is an exact npm development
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

The user's clear implementation request authorizes its scope. Resolve ambiguous
requirements or a new public contract with the owner before testing or coding.
Keep unrelated work outside the change. Specs describe requested behavior;
they do not claim that planned finance or AI features already exist.

```sh
./tools/openspec.sh validate <change-name> --strict --no-interactive
./tools/openspec.sh status --change <change-name>
./tools/openspec.sh instructions apply --change <change-name>
```

Pass strict validation before implementing behavior. OpenSpec checks structure;
it does not establish scope approval or prove behavior.

## 2. Implement one vertical TDD slice

1. Select one authorized scenario and its public test boundary from the design.
2. Write one behavior test. Use Swift Testing for portable Swift behavior and
   XCTest UI automation for application interaction. Use synthetic financial data.
3. Run the test and observe **red** for the expected missing or incorrect
   behavior. A compiler error, missing tool, or broken fixture is not that evidence.
4. Record the test name, exact command, expected failure, and observed result in
   `evidence.md`. Keep large logs and screenshots in `.local-output/`.
5. Write the smallest implementation that passes the same test. Run it and
   record **green**. Do not weaken assertions, skip tests, or hide failures.
6. Review and refactor with green tests; rerun affected checks. Select the next
   scenario only after this slice is complete.

Test behavior through public interfaces. Derive expected values from the spec
or an independent worked example. Cover failure paths and numeric boundaries
when relevant. Do not test private methods or mock internal collaborators only
to match the implementation. Do not write all tests, then all implementation.

Use the existing validation lanes in `README.md`. A focused test is useful for
a red/green cycle; it does not replace the required repository and app gates.
Read `docs/testing.md` when selecting unit, UI, e2e, and screenshot coverage.
For Swift or graph changes, run `./tools/analyze.sh`. Read `docs/code-quality.md`
for size budgets, analyzer scope and justified local exceptions.
For screen changes, compare reviewed images in the exact rendering environment.
Initial baseline recording is setup evidence, not a behavior red/green cycle.

## 3. Verify and archive

Map every scenario to its test or explicit manual check in `evidence.md`.
Record commands, observed outcomes, and unrun checks with their reasons. Mark
tasks complete only after their stated checks pass. Review the diff for scope,
privacy, incorrect data handling, and the current pre-release policy.

```sh
./tools/check.sh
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

Documentation and dependency changes still use a bounded OpenSpec change and
observed checks. If no spec-level contract changes, mark that change's
`.openspec.yaml` with `skip_specs: true`, as supported by the installed CLI;
do not invent product requirements merely to satisfy validation.

For a pure refactor, preserve existing scenario tests and run the affected gates.
For documentation or dependency-only work, record why production TDD is not
applicable. If tooling behavior changes, add regression tests at the existing
public tool boundary and observe the relevant failure before the fix.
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
