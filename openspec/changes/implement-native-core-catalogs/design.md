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
| Failure feedback after long Investment facts | Outcome and recovery beside the existing pinned Save | Keep the failed operation and its safe next action visible without scrolling. |
| Current-space export shortcut | Existing Local data page in the person-wide group | This working page selects books and owns encrypted backup, restore and retained deliveries. Keep its explicit multi-space scope visible. |

## Risks / Trade-offs

Catalog format changes invalidate unreleased archives; no compatibility is authorized. Concurrent unrelated edits stay untouched. Full Simulator and compiler gates can be long; preserve their actual outcomes separately from focused red/green runs.

## Remaining native integration repairs

The Goal fixtures must match complete independent spoken-currency literals on unique native owners, with strict positive token boundaries. Keep the original target, funding, cash, correction and restart values. Reuse the relevant oracle correction from the current spoken-fixture work without importing its separate input/rotation work.

The Investment hang starts at the keyboard-toolbar Done while entering quantity. Move that same focus-clearing command into the native confirmation toolbar only while a field is focused, in both creation and opening correction. Keep the existing Save/Review controls, handlers, eligibility and exact financial inputs. Validate the four original Investment opening methods and the four affected Goal methods, then run the complete gate on the frozen combined committed input. Preserve the separate ongoing accessibility/rotation candidates in the primary checkout.


The complete native gate also exercises retained Investment save failure, hidden-account reachability and device notification state. Reuse the qualified Investment feedback placement from the Overview branch: keep the failed reviewed operation and its recovery action beside the unchanged pinned Save. Require complete visible feedback at normal and largest text sizes; preserve the original facts, recovery, cash and ownership checks. Reveal the existing lazy Overview account before its privacy assertions. Notification fixtures must distinguish actual first authorization from an already authorized device, which is independent of a new ledger store. Give each Settings detail Form its own stable identity and measure that Form below its own navigation bar instead of selecting a background collection or inventing a 140-point viewport inset.


Additional aggregate diagnostics establish two validation boundaries. Keep every native action frame, enabled, hittable and keyboard-clear assertion. Read initial readiness before starting the bounded transition waiter, because one actual AX discovery took 12.5 seconds and returned true after the waiter's deadline. Search Close also waits for its existing native action to become ready after focus; it retains one normal activation, query, result, tab and reopen checks. The transaction layout retains the existing vertical accessibility design. Its three complete facts are read in sequence through the native scroll viewport; financial formatting and data remain unchanged.


Root positioning reuses the existing Overview pan implementation and its small shared geometry helper. Each start has a complete 44-point target, each endpoint stays inside the measured viewport, and observed movement calibrates later travel within the unchanged eight-movement limit. Keep complete point and raster containment, hittability and finite bounds. Current Main b7914943 retains the immediate-neighbor comparison policy; import that commit and keep regression cases beyond one neighbor negative. Do not import the Overview branch's wider shared-edge tolerance. The captured native69 11-point overflow must still request movement. Regenerate the Xcode graph for the helper and its tests, then run fresh complete semantic analysis.


The owner selected the existing vertical AX5 layout on 2026-10-26. Remove the horizontal production candidate. The Search fixture checks each complete original text leaf in the clear viewport, retains the query, unique record identity and selected tab, and opens that record through a measured complete 44-point activation region. The detail must retain the same three facts; Back must retain the query. Whole-frame point and raster checks remain on bounded root controls and on each text leaf. A composite row may be taller than the viewport.

The native76 activation red shows a real row hit-region gap: the accessible button fills the list row, but its HStack content shape has only intrinsic content width. Expand that existing label to the row width before its content shape. Retain the vertical AX5 layout and the measured 44-point activation test.

Native84 reaches the record and Back, then exposes the expanded banner's long scroll distance. Use a normal fast native fling only while the target is unrealized; once it is realized, retain slow measured interior positioning. Keep all eight-movement, point/raster, field, query, record and exit assertions.

The Analytics list needs its own stable native identity. Its Difference card is lazy content, so it cannot identify the scroll container at AX5 landscape. Keep the original accepted-card assertion: reveal that card through the identified list before checking it, and use the list identity for header viewport geometry. Other bounded controls retain whole-frame checks.

After revealing a lazy report, materialize the space header before its exact-one count. The count, selected-root, complete header, banner and menu checks remain unchanged.

The owner approved a 0.000001-point allowance on 2026-10-27, with mandatory complete raster containment. Apply it only to the root-control visibility predicate. Retain the shared immediate-neighbor policy for other callers, raw gesture coordinates, the eight-movement bound, vertical AX5 layout, and the real 0.25-point and 11-point/33-pixel clipping failures.

The full native109 run exposes the existing consecutive catalog input scenario: after saving a category, the second editor's keyboard Done accepts a tap but does not end tag input at RU AX5. The RU AX5 rule and template journeys fail at the same keyboard completion boundary. Move the same focus-clearing commands into the native confirmation toolbar while their editor input is focused. Keep raw values, Review, Save and keyboard-dismissal assertions. Give the catalog and rule completion controls explicit identifiers; measure template input below the navigation bar and above the keyboard.

Native113 captures a setup placement timeout with complete visible input and keyboard geometry. Use the existing native-action initial-observation pattern for the setup placement predicate before its transition waiter. Retain the same timeout, full containment, keyboard-clear action, movement bound and single activation.

## Core reveal drag in the full-screen Settings host

On d6615e9c the reveal drag from fba67f5d failed six catalog methods in Settings. A probe showed that XCUITest reports `isHittable` false for both the full-screen `native.settings.form` CollectionView and the covered `native.accounts` root, while the visible Settings buttons are hittable. A container under the viewport therefore qualifies when it is hittable or when one of its buttons or switches intersects the viewport and is hittable; the covered root has none. At the largest text size every Settings row spans the content width, so the only free band is the section header near the top. When no free 44-point box allows the full drag, `ShellRootPanGeometry.shortenedStart` uses the first free box from the same edge and shortens the drag so the moved box stays inside the viewport, with at least 44 points of travel. The full-distance rule still applies first, and the search still fails closed without a free box. Once the header band scrolls off, the rows tile the viewport and no free box remains. For that pass only, the user chose on 2026-11-01 a fast press-and-drag (0.1-second press, default velocity, no hold) that may start on a row, avoiding only a rendered target. A fast drag breaks away from a Menu row before the Menu reacts, and tiled rows are not the momentum-overshoot case that the slow drag covers. A review Form whose rows contain only text has no buttons or switches, so a hittable cell also qualifies a container.
