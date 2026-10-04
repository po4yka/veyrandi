# Icon documentation design

## Context

See proposal.md for the requested outcome. DESIGN.md owns product appearance and
interaction. The app has a native SwiftUI shell; this change documents future
category and context artwork without adding those screens.

## Goals / Non-Goals

**Goals:** Keep approved icon roles in DESIGN.md and detailed integration guidance
in docs/iconography.md. Make future animation and interaction checks observable.

**Non-Goals:** Importing assets, adding a package, changing the app shell, tuning
an animation in the Simulator, or claiming runtime acceptance.

## Decisions

- Use a linked technical guide rather than duplicate asset and license details
  across the design baseline and agent skills. Existing skills read DESIGN.md.
- Keep SF Symbols in system navigation and actions. Select Lucide content assets
  as needed, with their complete applicable license notices and source revision.
- Distinguish ordinary image transforms from internal path/layer motion and
  annotated custom symbols. A raw SVG does not gain symbol effects automatically.
- Tie feedback to control state or a completed operation. Define interruption,
  rapid repeat, cancellation, and reduced-motion results before implementation.
- Keep financial results independent of animation progress. View motion remains
  main-actor presentation state; this document changes no state ownership in code.

## Risks / Trade-offs

- Documentation can be mistaken for implemented behavior: state the asset and
  runtime limits explicitly and require evidence in each future screen change.
- A complete icon family can become a large unnecessary resource set: select
  only the assets needed by the approved screen.
- Browser artwork may differ after import: inspect actual native rendering,
  accessibility, and event behavior on iPhone and iPad during implementation.

## Validation boundary

Manual document review, local-link checks, strict OpenSpec validation, and
./tools/check.sh apply. Production red/green tests and Simulator lanes do not
apply because this change modifies no executable behavior or application asset.
