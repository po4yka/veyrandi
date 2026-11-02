# Tasks

## 1. Playback and Working

- [x] 1.1 Validate the processing-indicators specification with strict OpenSpec validation.
- [x] 1.2 Add motion test targets and observe a failing pause/resume behavior test; record red evidence.
- [x] 1.3 Implement monotonic playback, eligibility, phase reset, and Working geometry; pass motion tests.

## 2. Pattern coverage

- [x] 2.1 Add distinct-pattern and frame-boundary tests and observe the expected failure.
- [x] 2.2 Implement all nine original patterns and both profiles; pass deterministic geometry tests.
- [x] 2.3 Add the Canvas view and design contract; verify compilation and stopped timeline behavior.

## 3. Status and gallery

- [x] 3.1 Add native status/cancellation tests and observe the missing behavior failure.
- [x] 3.2 Implement localized status, adaptive Cancel, previews, and DEBUG gallery; pass native interaction tests.
- [x] 3.3 Verify normal launch and Release exclusion with UI tests and a Release build inspection.

## 4. Visual and integrated acceptance

- [x] 4.1 Add deterministic orb/status snapshots, record and inspect candidates, then pass comparison mode.
- [x] 4.2 Inspect iPhone/iPad motion, layout, lifecycle, accessibility, and rendering scope; record results and limits. Waived by owner 2026-11-02: VoiceOver speech and device energy need a physical device; see evidence.md.
- [x] 4.3 Run strict specs, check.sh, analyze.sh, and the full Simulator gate; review the final diff and evidence.

## 5. Complete audited choreography

- [x] 5.1 Validate the expanded motion contract and preserve the existing PR fixes.
- [x] 5.2 Implement independent Working orbits and role-specific depth with observed red/green sequence tests.
- [x] 5.3 Implement Searching, Solving, Listening, and Connecting choreography with observed red/green tests.
- [x] 5.4 Implement Weaving, Composing, Breathing, and Shaping choreography with observed red/green tests.
- [x] 5.5 Add timed render comparisons, review both-size and both-appearance candidates, and pass comparison mode.
- [x] 5.6 Inspect native iPhone/iPad motion and relevant lifecycle/Reduce Motion behavior; record actual checks and gaps.
- [x] 5.7 Run strict specs, check.sh, full analysis, and the full Simulator gate; commit and push verified slices to PR #7.
