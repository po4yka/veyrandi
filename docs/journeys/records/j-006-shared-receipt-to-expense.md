# J-006 — Shared receipt to expense

Status: Planned.

## Goal and linked features

Create a checked expense from an image shared by another application. Uses F-018, F-015, F-017, F-076, F-089, F-069, and F-001.

## Preconditions

A synthetic receipt image shows a 24.00 total. The user can access the destination space and account. Receipt processing is optional and requires its selected consent.

## Main path

1. Select the image in another application and open the system share flow.
2. Choose the capture action. Unlock or open the main app if the extension cannot access protected records.
3. Select the destination account and inspect processing and attachment retention choices.
4. Extract a draft. Compare amount, merchant, date, currency, and category with the image.
5. Correct an ambiguous field and explicitly confirm. Open the saved record and its retained evidence.

## Result

One accepted 24.00 expense appears in the chosen space. The record identifies its capture source. The attachment is retained only under the selected policy.

## Recovery and alternatives

An unreadable image, multiple possible totals, denied access, or processing failure leaves a reviewable state and offers manual entry. Cancelling the share flow creates no confirmed record.

## Decisions

Choose extension access, image retention, and processing location. Extracted text is a proposal rather than proof that payment occurred.
