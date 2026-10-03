# J-135 — Capture a selected message or invoice email

Status: Planned.

## Goal and linked features

Capture a selected message or invoice email. Features: F-225, F-014, F-016, F-022, F-224.

## Preconditions

The user selects a source communication or configures an eligible sender/subject trigger.

## Main path

1. Choose restrictive source criteria or a bounded selected retrieval action.
2. Forward only eligible content and available metadata to the finance extraction action.
3. Inspect whether the content describes payment, invoice, refund, transfer, or an informational balance.
4. Correct unresolved fields and confirm the intended record or unpaid item through its normal flow.

## Result

Source text remains evidence for a candidate, not an automatic statement import or payment proof.

## Recovery and alternatives

Unmatched sender, denied access, unknown currency, or absent body saves no inferred expense. Historical retrieval is separately selected and does not promise complete inbox coverage.

## Decisions

Only selected content becomes protected evidence and recoverable drafts; remote AI requires explicit field/recipient consent. Sender filters and mappings are versioned profile settings. Supported payload fields and source formats need runtime evidence under [action contracts](../../automation/action-contracts.md).
