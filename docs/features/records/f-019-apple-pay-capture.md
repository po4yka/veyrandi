# F-019 — Apple Pay capture setup

Status: In the app.

## Purpose

Assist entry from eligible Wallet events with clear limits. Setup names supported OS versions, selected cards, field mappings, and confirmation behavior.

## Scope

- Guide setup of a transaction automation with the app's registered action.
- Map amount, merchant, date, account, and destination from available event fields.
- Support fixed or prompted categories and preview the resulting draft.
- Describe tested coverage for terminal, browser, online, and Watch payments separately.
- Explain that automation captures future events and does not fetch payment history.
- The official Transaction guide documents a selected card tap, not a guaranteed field schema or universal online/Watch coverage. Verify each mapping and route separately; see [platform eligibility](../../automation/platform-capabilities.md).

## Acceptance

- A test event creates one record or reviewable draft with the configured destination and source.
- Missing mappings, an unregistered action, or an unsupported event produces an actionable setup or review state.
- Changing automation routes explains how to disable overlapping routes and avoid duplicate records.

## Dependencies and decisions

Depends on Shortcuts, capture review, accounts, and OS eligibility. Decide supported triggers and whether any route permits explicit automatic acceptance. No direct bank connection or universal payment coverage is promised. Feedback after a tap, marked "Not confirmed", belongs to [F-268](../purchase-decisions/f-268-payment-tap-feedback.md).
