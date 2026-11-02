# Design

## Context

Reference: `docs/design/mockups/root-screens.html` at `d6726249` and the four owner screenshots of 2026-10-15. DESIGN.md sections 2 to 5, 8 to 13 and the product/domain/data/numerical contracts own meaning. Current native Overview has a report card and account rows. Context and work-equivalent domain values exist, but lack native durable owners.

## Decisions

- Application builds a deterministic `NativeOverviewSnapshot` from `FinancialEngineRead`, an explicit period/today/week start/currency/rates/valuation instant, and existing Core engines. Money stays exact and quantizes only at the display contract. Double is geometry only. Same-generation source identities accompany details.
- A scoped Overview content store holds noncash dashboard preferences, trip links and work-equivalent inputs. It has one revision and compare-and-save; links validate against accepted scoped reads. It does not duplicate ledger movements or invent persisted historical balances. Use the existing SwiftData adapter pattern and fresh test stores; no compatibility or migration code.
- Views receive scoped projections; screen state owns selected month/day, local detail navigation and the customization draft. App injects the concrete store. Scope replacement clears old financial presentation immediately. Source edits refresh from the accepted read.
- Store changes are local protected data. Use local owner/space identities, bounded decoded input, revision comparison and atomic saves. No network, secret, new permission or production dependency.
- The screen includes functional trip/event and work-equivalent creation/edit/link routes because those blocks otherwise have no positive native capability. These routes stay limited to Overview needs.

## Mockup to native deviations

| Mockup element | Native choice | Reason |
| --- | --- | --- |
| Drawn tab bar, toolbar and sheet glass | Existing TabView, navigation toolbar, Menu and sheet | Real system chrome and accessibility |
| Synthetic September fixtures | Accepted local records and actual date scopes | No example figures in production |
| JavaScript financial arithmetic | Core engines and Application exact projection | Exactness and provenance |
| Daily columns and Top spending ring | Swift Charts; exact labels outside geometry | Native selection and scale |
| Flow bands and one-row strips | SwiftUI shapes with equivalent accessible lists | Swift Charts has no Sankey form |
| Fixed two-column tiles | Width-aware grid, one column at accessibility sizes | Native window adaptation |
| In-memory layout, trip and work inputs | Scoped revisioned durable store | Relaunch and failed-save behavior |
| Static loan/asset histories | Only dated accepted evidence | Never fabricate a trend |
| Unaccepted Ink variant and review controls | Paper and accepted palette tokens | DESIGN.md takes priority |

## Motion plan

The owner additionally requested test data and a first-launch visual dataset, and selected a separate labeled demonstration space with Start with my data. A shared deterministic fixture seeds real local stores in a separate namespace. Production personal data is never seeded. Existing installations bypass the demonstration; a saved local choice returns new users to their own setup. Tests opt into the same fixture explicitly. The demonstration uses an explicit example date rather than presenting September figures as today's finances.

Native navigation, sheets and reorder use native motion. Month/mode selection replaces data with no cross-scope interpolation. Over time columns rise in calendar order only after an explicit month step or switch to Over time (18 ms stagger, 350 ms settle); average and income marks then fade. A consumed request prevents replay on first appearance, return, selection, hover or shown amounts. A new input cancels the old sequence, and hidden mode or Reduce Motion shows the final state immediately. Hide/show and block layout use a soft settle without overshoot; Reduce Motion updates immediately. Chart selection updates exact labels immediately and uses native selection feedback. No decorative loop or new signature motion. Repeated actions and cancellation never delay or change financial acceptance.

## Public tests and validation

Application projection tests cover reports, refunds/transfers, missing rates, week/month boundaries, percentages, capital cutoffs and supported upcoming events. Store tests cover owner/space isolation, stale revision, relaunch, invalid links, rejected inputs and atomic failed writes. Native tests cover positive creation and detail routes, customization, cancellation, privacy, source correction and relaunch. Run repository gate, full semantic analysis, full dedicated Simulator gate and iPad interaction; inspect light/dark, RU, AX5, Reduce Motion/Transparency. Independent critique uses the owner's supplied images and native captures in two rounds. Record actual commands and gaps in evidence.md.

## Risks and trade-offs

- A broad screen crosses projection, persistence and UI: use explicit worker file ownership and parent integration review.
- Native data inventory and docs have stale claims: actual owning code and fresh tests decide completion.
- Some historical source bases are absent: show unavailable components and dates, never duplicate today's state into past periods.
- Existing browser test shutdown failures can fail the repository gate: preserve assertions and report exact fresh outcomes.

## Accepted first-launch choice and source semantics

The user selected a separate demonstration space, labeled Example data, with Start with my data.
The example uses its own owner, space, SQLite files, and preferences. Its explicit date is
24 September 2026. Ordinary existing stores bypass it. Starting personal recording keeps
example files and opens the unseeded personal setup. The same accepted command dataset is
used by public tests and the first-launch composition.

Upcoming uses the accepted subscription schedule owners and future accepted records. The
native ledger has no persisted general planned-payment owner. The demonstration therefore
uses three actual subscription owners (EUR 36.89), rather than misclassifying groceries or
rent as subscriptions to reproduce the screenshot's six payments. Schedule estimates do
not prove payment. Future recorded operations remain visibly distinct from unpaid plans.
Category identity colors stay stable across ranking and period changes. The current category
record has no glyph preference; categories use the existing tag symbol. No category name is
interpreted as a financial or style instruction.

Liability change compares total owed today with total owed at the first complete balance basis:
the latest required account opening or debt opening date in the accepted economic sources.
A balance before its opening is unknown, not evidence that the account did not exist, so a
later positive checking opening also advances this basis. Both dated captures include every
known negative balance, including a bank account that becomes an overdraft after a positive
opening and is later repaid. Repaid sources contribute zero owed today; overpayments remain
assets and do not reduce another source's debt. Linked debt and account records remain one
economic position. Both values use the same accepted read and explicit reporting basis.
If any required opening, sign, or conversion is unavailable, the aggregate comparison stays
unavailable. DebtPlan stores actual settlements and interest terms, but no next-payment schedule.
Debt payoff requests and installment inputs are not retained ledger owners. The Overview does
not turn a funding deadline or an actual settlement into a planned next debt payment.


## Fractional chart geometry correction

The renderer's geometric input boundary must use unrounded exact rational
quantities. Display-money rounding remains separate. A module-local geometry
projection shared by the actual chart views is testable on the host; its tests
cover the accepted two-half-cent counterexample, Flow source/target ratios,
large rational components and nonfinite handling. Extract the existing
conversion without changing behavior first, observe the numeric counterexample
red, then correct the conversion and observe the same assertions green. The
complete source gates and installed native charts must validate integration.


## Stable account presentation host

Overview owns the additional-account presentation state and sheet at its stable
root, alongside the existing customization and rate sheets. The lazy Accounts
block requests that presentation through a closure. It does not register its
own modal host inside the dashboard's lazy ForEach. The same NativeSetupView
accepts the account and dismisses after acceptance; scope, row identity and
financial acceptance stay unchanged. The native account privacy/identity tests
are the public regression boundary for the observed presentation hang.


## Stable dashboard composition

Use a regular VStack for the finite dashboard section composition. Filter visible
block entries to section starts before ForEach. Each entry emits one ordinary
block or one consecutive tile group, with the first tile kind as its identity.
Retain persisted order and independent block identities.

Measure each bounded tile group with NativeOverviewTileLayout. Measure every tile
at the proposed cell width, use the largest cell height for its row, and place
cells from the top leading corner. Retain the 160/220 pt minimum widths, 12 pt spacing,
AX single column and wider iPad column counts. Use no geometry state or preference
writeback.

Keep unlimited account, optional budget/subscription/debt, selected-day category
and currency-total rows in their own LazyVStacks within the single ScrollView.
Account rows wrap the button and divider in one stable unit container. Section
headers, Add account and optional creation buttons stay outside lazy rows; modal
hosts remain stable. Add no row limit, nested scrolling or fixed list height.
The exact native privacy/identity methods verify responsive return from Settings,
original account identities, explicit reveal and relaunch. Earlier layout
experiments and their failed results remain in evidence.md.

### Host OCR validation environment

The card render oracle keeps real pixels, languages and every positive/negative
assertion. An explicit CPU selection did not resolve the host execution failure
and is removed. Free only this task's obsolete compiler outputs when validation
runs exhaust local disk space; retain raw logs, xcresults, images and current
builds. Re-run the unchanged oracle after the resource correction before a new
complete repository check. Do not substitute expected text, catch failures or
change assertions.


### Native acceptance fixture navigation

Tests that inspect an accepted account on Overview must use the shared Overview
reveal helper. Form-specific CollectionView positioning remains limited to the
Analysis forms it measures. Preserve the exact account opening, complete visible
frame, real pixel measurement and4.5:1contrast floor. A longer dashboard does not
permit a fixture to measure an off-screen element or skip source acceptance.

### Current design accessibility defaults

The published Main integration adds explicit accessibility layout defaults.
At accessibility text sizes, cash-flow mode uses two vertical native choices
with selected traits and the same durable mode command. Daily and compact tile
charts omit axis ticks and labels; the daily average line keeps its relationship
without a capsule. The outlier callout scales at about half the body size.
Upcoming rows place the amount below their text. Ordinary-size layouts keep
their native segmented control and chart labels.

Observe a native regression test fail at the vertical-mode interaction boundary
before changing production presentation. Verify the same interaction, selected
state and persistence on green, then inspect the changed chart and row renders.
These checks supplement the completed five critique rounds; they do not start
another critique round. Manual work inputs must explicitly describe the viewing
person's own supplied earnings and hours. They do not claim automatic job data
or shared-space membership support.

## Past quote freshness and uncounted trip links

A past capital cutoff judges provider quote age at the end of its own financial day, never at
today's instant. The query carries an explicit time zone for that mapping; the screen passes the
device zone. A trip's recorded expense counts the linked records that the report counts. Linked
records dated after today or excluded from reports stay linked, are named as uncounted, and do
not make the expense unavailable.

## Post-integration native acceptance

The full phone action on 60315fb0 completed with 2907 passes and 27 failures, no skips or expected failures. Existing Main already records the Budget contrast and space-menu activation failures. These remain explicit limits. The exact Daily average zero-value accessibility issue is a production regression: combine only its localized role and default value. Keep selected-day identity and all monetary formatting unchanged. The More and lazy account fixtures must reach the actual current dashboard before their unchanged privacy and identity assertions.

A retained opening save must report its outcome beside the pinned action. Before moving its feedback, an installed native diagnostic must distinguish an offscreen known failure from a Save tap that never ran. The earlier exported facts alone do not decide that cause. Candidate footer code remains unapplied until this boundary is observed.
