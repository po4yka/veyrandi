# J-007 — Invoice to recorded payment

Status: Planned.

## Goal and linked features

Keep an unpaid invoice separate from an actual payment and link evidence when payment arrives. Uses F-016, F-004, F-022, F-017, and F-076.

## Preconditions

A synthetic readable invoice states 80.00 due on an exact future date and has no payment confirmation. The user can use document processing and has selected a destination account.

## Main path

1. Select the invoice and review the processing disclosure.
2. Inspect the extracted amount, currency, due date, payee, and supporting passage.
3. Choose Planned because the invoice is unpaid. Save the reviewed plan and source attachment.
4. When a payment candidate arrives, open review and compare its amount, date, and payee with the plan.
5. Link the accepted 80.00 payment to the plan and inspect the account and upcoming list.

## Result

The unpaid invoice initially contributes no confirmed payment. After acceptance, one 80.00 payment affects the account and the plan shows its linked payment state.

## Recovery and alternatives

An encrypted or unsupported file offers manual entry without hidden records. Uncertain payment evidence keeps the plan unpaid. A mismatched or partial payment requires an explicit review decision.

## Decisions

Document formats remain an adapter gate. Many partial payments may cover one obligation and one actual may cover several obligations within exact eligible limits. Extraction and payment acceptance are separate actions. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
