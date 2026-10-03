# Evidence

## Scope and TDD applicability

Documentation-only change. The app, persistence, encryption, provider connections,
and financial commands are not implemented by this change. Production red/green
TDD is not applicable. The worked examples are future test oracles, not observed
runtime results.

The owner authorized full documentation reconciliation, new planning documents,
sub-agent work, and a commit on `main` followed by a push to `origin`. Preserve
unrelated typography, app graph, source, tests, and image work. The initial branch
was `main`; `git fetch origin` followed by
`git rev-list --left-right --count origin/main...main` returned `0 0`.

## Validation record

Observed on 2026-10-03:

- `./tools/openspec.sh validate define-financial-domain-data-contracts --strict --no-interactive`: passed; the documentation-only `skip_specs` declaration accepted zero deltas.
- `./tools/openspec.sh validate define-financial-connector-plugins --strict`: passed after the active planned connector boundary was reconciled. Its task and evidence files remain byte-identical to HEAD.
- `./tools/check.sh`: exit 0. Strict validation passed 15 active/spec items and 5 archived changes. All 25 tooling tests passed. Project graph, 22 skills, privacy manifest, SwiftLint, warnings-as-errors package build and both Swift Testing tests passed.
- `python3 .local-output/financial-documentation-validation/check-docs.py`: passed for 298 intended documentation/configuration files; 1,658 relative file links had no missing targets. The registries retain 190 unique feature IDs and 141 unique journey IDs, all Planned. Coverage ranges account for all 108 questionnaire areas once.
- Twelve independent Decimal arithmetic checks confirm the documented numeric results for balances, fees, splits, deficits, unpaid need, shared funding, refunds and half-even rounding. They check specification arithmetic only, not implemented financial behavior.
- `git diff --check`: passed.

- `~/.codex/skills/autoreview/scripts/autoreview --mode local --output /tmp/financial-doc-review.iUGUts/review.txt --json-output /tmp/financial-doc-review.iUGUts/review.json`: exit 0. TruffleHog was clean; the 538,689-byte documentation bundle completed two review passes with zero accepted/actionable findings at the default P0 threshold. The initial invocation rejected a repository-local JSON output path before review; the successful invocation used the required external path.
- Final candidate inspection: only the 298 intended Markdown/configuration files are eligible for staging. No source, font, image, test, generated project or dependency change is included. The independent typography commit is preserved.

Review output copies and the command log are kept in the ignored
`.local-output/financial-documentation-validation/` directory. Publication is
reported after the observed commit and push, rather than asserted in advance.

## Source and workspace review

The security worker rechecked Apple's CloudKit encrypted-field and CryptoKit
references and Anthropic's direct App Attest authentication contract. Primary
links are beside the supported statements in the documents. These references
support design prerequisites, not this application's runtime acceptance.

The independent typography task committed `fa5b7f4` while this task was running.
The financial documentation preserves that commit and its assets. The initial
snapshot is kept in ignored `.local-output/financial-documentation-baseline/`.
The publication candidate contains Markdown documents and two OpenSpec YAML
files only; it adds no app source, dependency, build graph or image file.

## Coverage and limits

Review covers the explicit financial questionnaire answers, delegated defaults,
the full feature/journey catalog, and local/direct/iCloud operating boundaries.
No paid provider request, credential use, Apple account action, cloud container,
device installation, encryption round trip, or Simulator acceptance is claimed.
