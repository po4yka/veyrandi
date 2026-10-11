# Design

## Context

Subscriptions already have effective-dated terms, access intervals, trials, prepaid coverage, expected charges, and linked actual payments (`docs/domain-model.md`). A charge issue compares against effective terms (`docs/product-decisions.md`). Actual association accepts only actuals with the counterparty of the subscription when it has one (`planning-models`: Subscription actual association). The root screen mockup (`docs/design/mockups/root-screens.html`, lanes `sub-track` and `sub-viz`) shows the review page and the cost views.

## Goals / Non-Goals

**Goals:** rules for decision points, the charge check, the usage review, the subscription type and overlaps, and payment exposure, with defaults that a person can see and that tests can check.

**Non-Goals:** automatic links, automatic cancellation or pause, inference of use from device or provider data, provider card updates, notifications, or a native screen.

## Decisions

- A decision point has a decide-by date: the trial end, the day before a price change or a large renewal, the fixed-term end, or the account expiry. The horizon is 60 days from today. A large renewal has four or fewer charges a year, because such a charge is large enough to decide on before it lands.
- The charge check is a review, not evidence. It compares each expected slot from the start of the month to today with accepted unlinked expenses in the same space and currency, with the subscription counterparty when it has one and otherwise the same payee name, within 3 days of the nominal slot date. It reports matched, amount differs (against the effective term), more than one candidate, waiting (inside the window), or not found. It creates no link and asserts no payment; linking stays a user action.
- The usage review stores the answer of the person and its date on the subscription. It asks again when there is no answer or the last yes is older than 90 days. A no shows the yearly cost under Could save. It never changes the lifecycle; pause and cancel stay explicit actions.
- The subscription type is a stored value from a fixed list (video, music, cloud storage, mobile, internet, software, learning, fitness, food, transport, insurance, other). A service template sets it, a custom subscription starts as other, and the person can change it. Two or more live subscriptions of one type are an overlap, except other and insurance, where duplicates are normal.
- Payment exposure groups charging subscriptions by paying account with their normalized monthly reporting amount, and lists subscriptions in another currency with the converted amount or an unavailable rate. An account can carry an optional expiry date; a charging subscription paid from an account that expires inside the horizon is a decision point.
- A what-if that leaves subscriptions out is view state only and changes no record.

## Risks / Trade-offs

- A payee name match can miss a payment recorded under another name or from an account outside the space. The check says so and offers no automatic action.
- The thresholds are defaults, not user settings yet. A later change can make them settings without changing the record shapes.
