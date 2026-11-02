# Evidence

Date: 2026-10-07. Working branch: main. Starting revision: 0b9ead9.

## Card catalogs

- `python3 -m unittest discover -s tools/tests -p test_design_index.py`:
  before repair, seven failures (links, address listeners, and loader startup);
  after repair, seven tests passed. Both catalogs retain the new card design.
- Browser inspection over local HTTP: both catalogs opened at Ink/Russian/440/
  Verdant from their addresses. Clicking Dark wrote mode=dark and kept the other
  keys. Changing the same document address to Light/English/375/Copper updated
  the pressed review controls. Both catalogs' index links opened the design
  documentation. Both restored links were present in the browser DOM.
- Inspected the card catalog dark render and Difference light render. The link,
  header, controls, and representative card were readable. Browser error logs
  were empty. These are HTML checks, not native iOS acceptance.

## Accepted security risk

The owner explicitly rejected dependency replacement and accepted
GHSA-vfj7-8cjw-p6xm while waiting for upstream. No fork, package update, override,
or lock change was applied.

- `tools/tests/fixtures/npm-audit-braces.json` is the captured live npm audit
  report for the unchanged lock. It has four High dependency entries rooted
  in the one accepted braces advisory.
- `python3 -m unittest discover -s tools/tests -p test_npm_audit.py`: observed
  behavioral red with the original High/Critical policy (all four accepted entries
  still blocked), then green with the exact exception. The initial missing-module
  error was not counted as behavioral red.
- Regression cases cover unrelated High and Critical findings, a mixed braces
  finding, a different affected range, unresolved references, cycles, malformed
  reports, inconsistent severity counts, severity escalation, empty reports, and the Moderate threshold.
- `node tools/audit-npm.mjs`: exit 0; reported the accepted GHSA and all four affected
  entries. No unaccepted High/Critical finding. Raw npm audit remains vulnerable;
  this is risk acceptance, not remediation or a clean security baseline.

## Integration

- `./tools/openspec.sh validate repair-main-ci --strict --no-interactive`: passed.
- `./tools/check.sh`: passed, including specs, workflow validators, secret scan,
  159 tooling tests, generated project/skill/privacy checks, lint/format, and 506 Swift tests.
  Log: `.local-output/ci-repair/check.log`.
  Browser capture: `.local-output/ci-repair/difference-card.png`.
- `git diff --check`: passed. Final scope reviewed; package.json and package-lock.json
  are unchanged. No Swift, signing, app graph, permissions, or stored-data change.
- No app build, Simulator tests, commit, push, or new remote CI run was performed.
  The changed boundary is HTML review integration and the development audit policy.
