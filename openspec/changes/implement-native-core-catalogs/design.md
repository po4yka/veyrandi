# Design

## Context

Reference: docs/design/mockups/root-screens.html and root-screens.handoff.md at c235fb2c; DESIGN.md sections 3, 6, 11 and 12 decide. NativeLedgerSession and NativeCorrectionSubmission already retain exact commands and recover unknown outcomes. LedgerCatalog currently retains only categories and counterparties.

## Goals / Non-Goals

Deliver runnable local catalog and Settings routes. Capture, bulk historical reclassification, shared transport, provider settings and Help content remain separate features; do not add placeholders for them.

## Decisions

- Extend the existing typed catalog and individual ledger operations, using existing entity references and revision checks. Do not create a parallel settings database for ledger-owned entities.
- Use the public Application preparation boundary, LedgerBook.applying and SwiftDataLedgerRepository commit/read for behavioral TDD. Use installed XCTest routes for native reachability and restart. These are the repository's specified public seams.
- Use NativeCorrectionSubmission for immutable reviews, retry and guarded abandonment. Main-actor UI owns raw input; accepted projections read the ledger.
- Category order is the persisted ordered category array of the space. An explicit reorder command requires every current category exactly once and advances their revisions atomically. Settings and entry consume the same array.
- Hide saved names, rule text and template values in hidden mode; ask to show details before editing. Do not log private inputs.
- Use the existing exact locale-aware entry parser and current-format wire types. Change schemas directly, with fresh isolated test stores and no data deletion.

## Native deviations from mockup

| Mockup | Native | Reason |
| --- | --- | --- |
| CSS rows, menus and sheets | List, Form, NavigationLink and native sheet | Native layout, keyboard and accessibility |
| In-memory session catalog | Reviewed durable ledger commands | Real replay, failure and restart |
| Scope headings with space name | Native section headings and current space identity | Scope remains visible |
| Review controls | Isolated test inputs only | No test controls in product |

## Risks / Trade-offs

Catalog format changes invalidate unreleased archives; no compatibility is authorized. Concurrent unrelated edits stay untouched. Full Simulator and compiler gates can be long; preserve their actual outcomes separately from focused red/green runs.
