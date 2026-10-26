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
- Store rule entities in the ledger catalog and typed tag links in event content. Rules use category, account unit, tag and exclusion actions. An account unit selects both account and currency. A different currency clears raw monetary inputs instead of reinterpreting them or inventing a conversion. Payee text means the current payee name, with case/accent-insensitive containment. Destination-space actions need a separate authority contract and are outside this local slice. Do not expose a nonworking action.
- Extend EntryTemplate with an explicit currency, including for a blank optional amount. Reuse AddSheet for template use, as record correction already does; the selected template opens its own unsaved entry session above Settings. Keep original template context inspectable when an explicit account preference requires a different currency. A raw draft's input currency follows deliberate account changes, with incompatible money/conversion fields cleared.
- Split entry preference mutations by ownership: person-wide mode and current-space account. Retain revision checks and unrelated fields. Existing combined editing is replaced; no compatibility control remains in the root Settings form. Update the owning settings-field documentation with the implementation.
- The shared manual/template entry form uses its existing ScrollViewReader to reveal the failure section after a failed Save. Anchor the section itself so the native lazy Form can locate it. Keep the original prepared command, draft values and explicit retry/discard routes.
- The failure message uses the existing ShellSecondaryLabel token and its own text accessibility identifier. The retry control uses the existing localized Retry key so its title stays on one line. Its handler still retries the retained command; the outcome message and review explain that original operation.
- Keep the existing RU failure key but shorten its translation to fit the complete message at the largest accessibility text size. Keep the review instruction and the account or record context.

## Native deviations from mockup

| Mockup | Native | Reason |
| --- | --- | --- |
| CSS rows, menus and sheets | List, Form, NavigationLink and native sheet | Native layout, keyboard and accessibility |
| Single-line selected account value | Menu with a native Picker and a wrapping account label | Keep the full selected name and currency readable at accessibility sizes. |
| Amount and toolbar ink | A native amount section with a stable scroll anchor; the existing palette symbol renderer shared by Add and the method chooser | Keep active input above the keyboard and preserve measured ink in native toolbar chrome. |
| Rule review account value | A native labeled row with an unconstrained text height | The full conditions/actions context compresses the value to an ellipsis without this height. |
| In-memory session catalog | Reviewed durable ledger commands | Real replay, failure and restart |
| Scope headings with space name | Native section headings and current space identity | Scope remains visible |
| Review controls | Isolated test inputs only | No test controls in product |
| Current-space export shortcut | Existing Local data page in the person-wide group | This working page selects books and owns encrypted backup, restore and retained deliveries. Keep its explicit multi-space scope visible. |

## Risks / Trade-offs

Catalog format changes invalidate unreleased archives; no compatibility is authorized. Concurrent unrelated edits stay untouched. Full Simulator and compiler gates can be long; preserve their actual outcomes separately from focused red/green runs.

## Remaining native integration repairs

The Goal fixtures must match complete independent spoken-currency literals on unique native owners, with strict positive token boundaries. Keep the original target, funding, cash, correction and restart values. Reuse the relevant oracle correction from the current spoken-fixture work without importing its separate input/rotation work.

The Investment hang starts at the keyboard-toolbar Done while entering quantity. Move that same focus-clearing command into the native confirmation toolbar only while a field is focused, in both creation and opening correction. Keep the existing Save/Review controls, handlers, eligibility and exact financial inputs. Validate the four original Investment opening methods and the four affected Goal methods, then run the complete gate on the frozen combined committed input. Preserve the separate ongoing accessibility/rotation candidates in the primary checkout.
