# Development workflow

OpenSpec defines product and workflow contracts. [Testing policy](testing.md)
owns coverage, validation, result reuse, and stopping. Use the smallest complete
implementation for the authorized scope. The pre-release data policy in
`AGENTS.md` remains in force.

## Install and use the project tools

```sh
mise install
npm ci --ignore-scripts --no-audit --no-fund
./tools/openspec.sh --version
```

Node 26.13.1 is pinned in `.mise.toml`. OpenSpec 2.2.0 is an exact npm development
dependency; `package-lock.json` pins its transitive packages and integrity values.
The wrapper uses only that local CLI, disables telemetry and update checks for
its process, and stops with installation instructions if the CLI is absent.
These tools are not linked into the Swift application.
`tools/check-specs.sh` validates strictly but lets OpenSpec's requirement-length
advice through, because the existing contracts predate it. Keep new requirements
under 500 characters; every error and other warning still fails.

The standard `spec-driven` schema is configured in `openspec/config.yaml`.
Project context and artifact rules route implementation and validation to the
shared project policy. Generated OpenSpec skills retain upstream provenance and the recorded local
adaptations in docs/skills.md; project policy stays in its owning documents.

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

SwiftUI code is the only design source. For a screen change, read the
DESIGN.md sections that its section map names. To compare design options, use
[ios-ui-prototype](../.agents/skills/ios-ui-prototype/SKILL.md); no HTML
artifact is made.

```sh
./tools/openspec.sh validate <change-name> --strict --no-interactive
./tools/openspec.sh status --change <change-name>
./tools/openspec.sh instructions apply --change <change-name>
```

Pass strict validation before implementing behavior. OpenSpec checks structure;
it does not establish scope approval or prove behavior.

## 2. Implement a bounded slice

Select the authorized behavior and inspect its callers and existing coverage.
Apply [test value](testing.md#test-value), make the smallest complete change,
and batch related edits before [selected checks](testing.md#select-local-checks).
Preserve meaningful assertions and failure handling; fix failures at their cause.

When test-first work is selected, observe the expected behavior failure, make
the smallest fix, and observe the same test pass. Record those actual results;
a compiler error or broken fixture is not a behavior failure. Other work does
not need an artificial red/green cycle or a TDD applicability statement.

For screen changes, inspect affected behavior and existing references. Snapshot
recording does not establish native behavior or a comparison pass.

## 3. Verify and archive

Keep `evidence.md` concise: list the relevant commands, outcomes, and material
gaps. For behavior changes, map scenarios to tests or manual checks; several
scenarios can share one result. Keep logs in `.local-output/`. Mark
tasks complete only after their stated checks pass. Review the diff for scope,
privacy, incorrect data handling, and the current pre-release policy.

Keep the final check of a change in the batch that implements it, and archive
the change in the session that completes its last task. A change does not stay
active only for its final check or its archive step. When a task needs a run that
the session cannot do, such as a live device or a complete lane, record the gap
in `evidence.md` and ask the owner to run it or to drop the task. The session
start hook names each active change whose tasks are all done.

Reuse valid local results. When ready to archive, validate any changed specs,
archive the completed change, and check the resulting specs:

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

For refactors, tooling, documentation and dependency edits, select checks by
the affected boundary under docs/testing.md. Keep actual results and material
gaps; do not add tests or evidence files solely to satisfy a generic template.

## CI and limitations

CI installs the pinned runtime through mise and npm dependencies through
`npm ci --ignore-scripts --no-audit --no-fund`. `tools/check.sh` runs strict spec
and archived-task checks, tooling regression tests, and the existing Swift gates.
An invalid spec or incomplete archived task fails the gate.

Review recorded evidence and scenario coverage. Report a remote CI pass, signed
device build, or App Store publication only after it is observed.

## Sources and upgrades

OpenSpec documentation was checked on 2026-10-03. The installed CLI help is the
source for supported flags at the pinned version. Primary upstream references:
[OpenSpec](https://github.com/Fission-AI/OpenSpec/tree/94ca9c1eb15d1b49c06c988419b75c3d95f8b2b5),
[CLI guide](https://github.com/Fission-AI/OpenSpec/blob/94ca9c1eb15d1b49c06c988419b75c3d95f8b2b5/docs/cli.md),
[Customization](https://github.com/Fission-AI/OpenSpec/blob/94ca9c1eb15d1b49c06c988419b75c3d95f8b2b5/docs/customization.md).

For an upgrade, change the exact npm dependency and lock, review the upstream
diff, and generate integrations in a temporary project with the pinned local
CLI and `--tools claude,codex --profile core --scope project`. Without
`--scope project`, OpenSpec 2.1 writes the skills into the home folder for all
projects; set `HOME` to a temporary folder for the generation. Merge the
difference between the stock skills of the two versions into the tracked copies,
so that the recorded local changes stay. Copy the generated shared skills
and the `.openspec-target` marker, retain their MIT licenses, and update `skills-lock.json` hashes
and provenance. Preserve the Claude directory link, existing skills, root guides,
and project context. Validate the regenerated instructions and run the gates.

## Checks

[Rules and their checks](rules.md) maps the rules of this document to these checks:
[`archived-tasks-done`](rules.md#repository-rules), [`no-html-design`](rules.md#repository-rules).
