# Validation evidence

Observed 2026-10-03. Documentation-only planning change. No financial fact,
statistical client, production formula, or app screen was implemented.
Production TDD and UI rendering are not applicable to this change.

## Delivered outcome

- Fourteen Planned features F-140–F-153 and fourteen Planned journeys J-070–J-083.
- Separate overview, calculation rules, and official statistical source catalog.
- Registry totals: 127 features and 77 journeys, with every feature linked to a path.
- Reused existing job, wishlist, and period-review scope through explicit crosslinks.
- Comparison and time-cost sources were reviewed in parallel. Research and
  response samples remain ignored; public links identify statistical sources.

## Observed checks

- `python3 .local-output/insight-planning/verify.py`: passed. Checks unique IDs,
  file ownership, required sections, local links and references, every-feature
  journey coverage, source-name/media boundaries, whitespace, conflict markers,
  approved statistical URL domains, and ignored research files.
- Eight independent synthetic examples were checked with exact rational or decimal
  arithmetic: salary months, hourly pay, work hours, annual income fraction,
  saving months, matched population count, recurring work hours, and CPI ratio.
  These validate document examples, not app runtime behavior.
- Two bounded public GET research requests returned HTTP 200. The source catalog
  records query scope, response shape, reference year, transport metadata, cache
  directives, and missing release identity. No private financial inputs were sent.
  No production reliability, source license, percentile grid, or coverage guarantee
  follows from these samples.
- `git diff --check -- docs/features docs/journeys docs/insights docs/product-brief.md openspec/changes/define-personal-financial-insights`:
  passed; new files also passed direct whitespace and conflict checks.
- `./tools/openspec.sh validate define-personal-financial-insights --strict --no-interactive`:
  passed with `skip_specs: true` because no implemented contract changes.
- `./tools/check.sh`: passed, exit 0. Active and archived OpenSpec checks, 11
  tooling tests, project graph, skill inventory, privacy checks, and the shared
  Swift identity test passed. This is repository evidence, not insight acceptance.

## Remaining decisions

Source candidates are not production approvals. Exact metric rights, selected
countries, source precedence, reference-year matching, stale limits, interpolation,
cohorts, tie handling, retention, update cadence, and wording require implementation
contracts. WID reuse clearance is unresolved in the checked primary pages.
Income/consumption/wealth and work/salary/saving equivalents remain separate.
There is no real-time population rank, personal result, external financial write,
new dependency, platform target, commit, or push in this task.
