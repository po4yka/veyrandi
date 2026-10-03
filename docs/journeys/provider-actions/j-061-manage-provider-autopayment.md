# J-061 — Pause an autopayment and recover a failed execution

Status: Planned.

## Goal and linked features

Control an external mandate and reconcile each execution. Features: F-036–F-039, F-066, F-090–F-092, F-130, F-131.

## Preconditions

A supported provider mandate exists. Its funding account, payee, amount limit, next trigger, and current state are visible.

## Main path

1. Review the next obligation and choose pause. Show that disabling an app reminder does not pause the mandate.
2. Confirm at the provider; refresh its effective state. Keep any already-started execution visible.
3. Resume or edit the mandate through the same confirmed route. Review the changed date, account, and limit.
4. If an execution fails for insufficient funds, show failure and the provider retry state. After confirmed payment, match the feed to that occurrence.

## Result

The mandate state is provider-confirmed. The calendar can still show an unpaid obligation while execution is paused or failed.

## Recovery and alternatives

If the provider result is unknown, reopen its status before sending another request. A payment already in progress may complete after pause. A retry and its original attempt must not create two paid records. Unsupported actions open the provider with clear manual instructions.

## Decisions

Provider-owned mandates are separate from local recurrence and retain effective state plus execution references. Do not repeat an uncertain provider mutation; inspect its status first. Provider retry ownership, pause effective times and status APIs need live evidence. Conditional future scope.
