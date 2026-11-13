# Tasks

## 1. Native wide-phone navigation

- [x] 1.1 Add and observe a failing installed-app wide-phone sidebar and retained-page regression.
- [x] 1.2 Implement width-based iPhone placement with one native container and observe the regression pass.

## 2. Native toolbar adaptation

- [x] 2.1 Supply a semantic Add label and verify localized action identity, entry presentation, and approved ink.
- [x] 2.3 Reproduce the large-text search title collision, use native title placement to clear the sidebar control, and verify the result.

## 3. Duo acceptance and delivery

- [x] 3.0 Observe a failing exact-toolchain regression, pin SDK 27.1 for the native build and CI, then observe green.
- [x] 3.0a Record and inspect the separate SDK 27.1 screenshot profile, then pass comparison mode.
- [x] 3.0b Observe failing runner tests for external artifact routing and isolated logs, implement the output root, and restart native validation on the external volume.
- [x] 3.0c Observe the Closed first-account visibility failure, expose the opening field with native scrolling, and pass the positive account journey before repeating the affected Duo acceptance.
- [ ] 3.0d Capture the largest-text currency-row obstruction before a tap, expose the row with native scrolling, and verify the affected Russian entry journey.
- [x] 3.0e Observe the missing entry Cancel on the actual vertical bar, supply semantic command labels, and verify the focused raw input and command continuity.
- [x] 3.0f Verify a separate native editor's Cancel and Done, and preserve its existing native presentation when those commands are already reachable.
- [x] 3.0g Reproduce the compact search audit's offscreen-title rejection, verify native scroll collapse with complete search controls, and retain the wide sidebar collision assertions.
- [x] 3.2 Run applicable repository checks, review the diff, and record actual evidence and remaining gaps.
- [x] 3.0h Fix the confirmed compact horizontal Add caption regression without weakening the existing toolbar assertion, then verify reference toolbar, ink, and Duo vertical Add.
- [x] 3.0i End source-window editing before any required privacy cover, then pass the unchanged two-cycle Add draft E2E and root/Settings privacy checks.

## Final check

Owner decision (2026-11-13): the check tasks 2.2, 3.1 are replaced by the one final check below. The checks that `evidence.md` already records stay valid.

- [ ] Final check: run lint, the package or tool tests that cover this change, and only the affected UI test classes on one dedicated Simulator; record the commands and results in `evidence.md`.
