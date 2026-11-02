# Design

## Context

Ask AI is a pushed Analytics page. Its existing fixture answers, provider failure,
and change preview are explicit offline examples. DESIGN.md sections 7 and 10
require readable, cancellable processing with no decorative loops.

## Goals / Non-Goals

Use the actual upstream engine in the existing self-contained root HTML. Keep
native implementation independent. No new screen layout, AI service, automatic
progress sequence, or financial write is part of this change.

## Decisions

Embed the React-free engine from `thinking-orbs` 0.3.2 with its MIT license and
integrity. The public repository revision checked is
`b7f44b8744f4e09ff088d824719636a513110e2a`. A small Canvas adapter owns lifecycle,
30 Hz scheduling, saved elapsed time, appearance, and visibility. This avoids a
React runtime and a network import in an offline artifact.

Use the existing Ask AI page. A labeled example starts processing; review controls
outside the app select the pattern and outcome. No timer invents progress. Cancel,
completion, and failure replace the row immediately. The existing response and
change-preview actions retain their behavior. Status is localized EN/RU; Canvas
is decorative, with Cancel separate and text able to wrap.

Test public rendered actions with the existing Node mockup harness. Test the
adapter lifecycle with controlled browser events and time, then inspect real
browser renders. Native TDD is not applicable: no native code changes. The handoff
proposes owner-level integration tests for later native work.

## Risks / Trade-offs

- Browser motion differs from SwiftUI: the handoff selects the native API and
  makes no native acceptance claim.
- A copied engine can drift: keep its license, hash, source, and deterministic
  embedding check with the artifact.
- Review settings rebuild the screen: save phase independently from the Canvas;
  stop the old controller before replacing the DOM.
