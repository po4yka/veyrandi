# Proposal

## Why

A review of the AI entry, provider, cost, attachment, and spending work found
places where the code and the contract disagree, and gaps without tests.

## What Changes

- Ask AI shows the dated estimate in its review on a cloud route, as the
  contract asks. The router supplies the prices of the reviewed model.
- Save selected stops at the first card that fails, keeps that card's draft and
  the cards after it, and the next Save selected tries them again. The contract
  now says so; the code already did, because a failed save can leave the review
  basis stale.
- Monthly totals add each completed answer. A refused or truncated answer has no
  reported usage, so it is not in the total; the provider account has the charge.
- The spending model sees the 20 largest changes, and each section names at most
  five categories. The contract now says so.
- Attachments: photos are stored only as JPEG and documents as PDF; an add or a
  remove stops when the record page closes; a store that cannot open says so on
  the record page.
- Tests for the kept receipt image, the pending trip link, and the stopped save.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: AI cost and usage, draft review save, and the spending model
  boundary.

## Impact

No stored-format change. No new dependency.
