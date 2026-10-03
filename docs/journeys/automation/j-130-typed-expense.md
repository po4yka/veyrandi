# J-130 — Build and test a typed expense action

Status: Planned.

## Goal and linked features

Build and test a typed expense action. Features: F-021, F-220, F-223, F-224, F-232.

## Preconditions

A synthetic account/category exists; no live event or payment is required.

## Main path

1. Choose the app expense action in Shortcuts and set a synthetic 8.00 amount, explicit currency, account, book, and date.
2. Inspect the summary and choose draft or separately approved complete-input recording.
3. Run the action and inspect its typed result, source, and destination.
4. If reviewing a draft, confirm through its normal flow and inspect one ledger record.

## Result

The action validates the same input as manual entry and creates one intended result.

## Recovery and alternatives

Missing fields, incompatible currency, revoked book, or failed save returns a defined outcome. A replay uses operation identity; the test proves the action path only.

## Decisions

Use typed exact money, explicit space/account currency unit and financial date with optional category. Foreground review and durable command replay follow [action contracts](../../automation/action-contracts.md). Required-input prompts and result shape need SDK/runtime evidence.
