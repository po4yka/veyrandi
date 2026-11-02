# Design

## Context

See proposal.md. The design-index contract is documented in docs/design/README.md.
The existing test loader stops before startup readHash. Its DOM is not a browser.
The owner accepts GHSA-vfj7-8cjw-p6xm and requires waiting for upstream.

## Goals / Non-Goals

Restore review navigation and state. Apply the exact accepted audit exception.
Do not replace braces, update packages, change app behavior, or redesign cards.

## Decisions

- Restore the header link, readHash/writeHash functions, control write, startup
  read, and hashchange listener removed by 65612b1. Keep the new card design.
- A Node CLI runs the original whole-lock npm audit with scripts disabled and
  parses its JSON. Accept only the High braces advisory with the exact GHSA URL
  and affected range <=3.0.3. Follow dependent-package references transitively.
  A dependent entry is accepted only if all its advisory leaves are accepted.
- Unknown advisories, missing references, cycles, malformed reports, and audit
  retrieval errors fail closed. Low/Moderate findings keep npm's High threshold.
- Emit an explicit accepted-risk warning. A green policy result does not mean
  npm reports zero vulnerabilities or that the advisory is fixed.
- Test the policy with a captured real audit report and additional negative cases,
  then run it against the live registry. Inspect mockup state in a real browser.

## Risks / Trade-offs

- braces remains vulnerable. The owner accepted this development-tool risk on
  2026-10-07. Remove the exception after a reviewed upstream fix is installed.
- npm report format can change. Unknown or incomplete structure must fail rather
  than silently accept risk. No telemetry or credentials are needed.
- Template checks do not prove browser rendering. Native UI is unchanged.

## Validation boundary

Use existing design-index red/green tests. Add policy tests before implementation,
including unrelated High/Critical and mixed findings. Run the real audit policy,
strict OpenSpec validation, ./tools/check.sh, and git diff --check.
Dependency versions stay unchanged. No production Swift TDD is required.
