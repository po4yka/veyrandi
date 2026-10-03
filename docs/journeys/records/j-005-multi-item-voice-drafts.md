# J-005 — Multi-item voice drafts

Status: Planned.

## Goal and linked features

Turn spoken input into separately reviewable one-time and recurring records. Uses F-014, F-076, F-089, F-005, F-007, F-036, and F-037.

## Preconditions

The user selected a destination account and language. The chosen processing mode is available. Voice processing consent and microphone permission are unresolved before the first request.

## Main path

1. Open voice entry and inspect the processing disclosure. Accept the selected mode and grant microphone access when required.
2. Speak a synthetic sentence: coffee 4.00 today, lunch 12.00 today, and internet 30.00 each month.
3. Inspect the transcript and separate one-time and recurring drafts. Check currency, account, dates, and recurrence.
4. Correct the lunch category. Reject the coffee draft. Select the lunch and internet drafts.
5. Confirm the selection, then open the ledger and recurring-rule details.

## Result

The ledger contains one 12.00 expense. The internet item creates a reviewed recurring rule under its chosen posting policy. The rejected 4.00 item contributes nothing.

## Recovery and alternatives

Denied permission offers text or manual entry. Unclear currency or recurrence requires correction. Timeout, quota exhaustion, or cancellation saves no unaccepted draft.

## Decisions

Choose provider, supported languages, retained audio, and whether a recurring draft includes its first occurrence.
