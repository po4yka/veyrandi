> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Design baseline evidence

Date: 2026-10-03. Artifact: root DESIGN.md.

## Scope and review

The completed owner interview defines the baseline. DESIGN.md records all
confirmed choices, including iPhone and iPad, five sections, the modular dashboard,
combined cash flow, palette selection, animated gradients, system appearance,
entry modes, reports and AI dialogue, confirmed changes, contexts, setup, motion,
spaces, and optional protection. The identity is Veyrandi.

README.md, AGENTS.md, and architecture device guidance now agree with the
confirmed first-release iPhone and iPad scope. Their earlier future-iPad wording
was superseded by the owner's interview decision. No platform target was added.

Selected defaults are marked explicitly. Financial calculations, providers,
sharing authority, and release scope remain with the existing functional
contracts. The document states that its future screens are not implemented.

A separate read-only agent review found no material mismatch with owner choices
or Apple motion/accessibility research. Parent review confirmed the table and
acceptance flows against the interview. All 11 local document links resolve.
The design contains no competitor names, store URLs, or social-post URLs.
Research reports, screenshots, videos, and original transcripts remain ignored
under .local-output/. docs/research/ is also ignored.

## Observed checks

- `./tools/openspec.sh validate define-product-design --strict --no-interactive`:
  passed. This documentation change uses skip_specs because it adds no runtime
  behavior or financial calculation contract.
- `./tools/check.sh`: passed before the later Xcode profile update; 10 current
  specs/changes and two archived changes validated, 11 tooling tests passed,
  generated graph, 12 skill integrity entries, privacy, lint/format, and the
  shared Swift identity test passed.
- Final `./tools/check.sh` after the Xcode update and documentation alignment:
  passed; 11 current items, two archived changes, 12 tooling tests, generated
  graph, skill integrity, privacy, lint/format, and shared identity passed.
- Local link and reference scan: 11 links, zero missing targets, no competitor
  names or source-media links in DESIGN.md.
- `git diff --check`: passed at review.

Production TDD is not applicable to this document. Runtime identity and Xcode
configuration changes have their own specification and observed test evidence
in ../standardize-product-identity/evidence.md.

## Limits

No planned financial screen was implemented, rendered, or accepted by these
checks. Real-device accessibility, chart contrast, custom spring tuning, and
future iPhone/iPad flows must be validated during their implementation.
No commit, push, hosted run, signing, or publication was performed.
