> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Icon documentation evidence

Date: 2026-10-04. Base commit: `3f53c26`.

## Scope and review

The owner approved SF Symbols for navigation and actions, Lucide for categories
and contexts, and native icon animation and feedback conditions. DESIGN.md owns
that decision. docs/iconography.md owns asset preparation, source notices,
interaction conditions, and future implementation checks. README.md links it.

Two workers prepared the design and technical guide. A separate combined review
found a Reduce Motion wording mismatch; the final documents both remove
nonessential movement and preserve clear static state or restrained local fades.
Parent review checked icon roles, native feedback, prepared internal geometry,
actual-save success, interruption, cancellation, and immediate financial values.

No assets, packages, Swift source, or generated Xcode files changed in this scope.
Production TDD is not applicable: this change records design policy and changes
no executable behavior. Native rendering and interaction tests remain required
when a screen imports or animates the selected assets.

## Observed checks

- `./tools/openspec.sh validate document-iconography-motion --strict --no-interactive`:
  passed. Documentation-only metadata skips spec deltas.
- `git diff --cached --check`: passed for the intended documentation paths.
- Local-link check of DESIGN.md, README.md, and docs/iconography.md: 48 local
  links checked, zero missing targets in the isolated checkout.
- `./tools/check.sh` in the shared checkout: stopped at generated Xcode project
  verification. Concurrent numerical source and test work was present and was
  excluded from this documentation change.
- The first isolated check used a checkout directory named `checkout` and also
  stopped at generated project verification. Diagnostic generation showed only
  the local package reference changing from `veyrandi` to `checkout`. The
  validation copy was renamed to `veyrandi`; diagnostic output was discarded.
- `./tools/check.sh` in the isolated `veyrandi` checkout with the base commit
  plus the intended documentation patch: passed. It validated 21 current
  specifications/changes and six archived changes, passed 25 tooling tests,
  verified the generated project and skill integrity, checked privacy and Swift
  lint/format, and passed 117 Swift tests in 33 suites.

The isolated checkout and large logs are under ignored
`.local-output/iconography-closeout/`. The shared checkout's unrelated numerical
documentation, source, tests, and OpenSpec changes were not staged for this work.

## Limits

This is documentation acceptance, not application motion or asset acceptance.
No Simulator, visual comparison, VoiceOver session, signing, or publication was
performed for this change. Commit and push are separately authorized by the
current user request; their outcome must be confirmed from Git.
