# J-174 — Inspect purchase patterns and add a commitment; cancel a pending loosening

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Read purchase patterns, set a spending cap, and cancel a pending change that would loosen it.

[F-264](../../features/purchase-decisions/f-264-purchase-patterns.md), [F-265](../../features/purchase-decisions/f-265-spending-commitments.md), [F-263](../../features/purchase-decisions/f-263-purchase-review-return-windows.md).

## Preconditions

The 22:00 to 06:00 band has 6 review answers; 4 are "Not worth it". Friday has 3 answers. In 30 days, 9 purchases below 15 total 96.

## Main path

1. Open Patterns. Inspect the late band: 4 ÷ 6 = 67%, shown as "4 of 6". Inspect Friday: "3 of 5 answers", with no rate.
2. Open small purchases with the threshold 15. Inspect the facts: 9 purchases, total 96. No savings projection appears.
3. Add a weekly cap of 100 for Shopping. A new cap is stricter, so it applies at once. Inspect the fixed delay of 48 hours.
4. On 12 Nov at 10:00, raise the cap to 150. Inspect "Takes effect 14 Nov at 10:00". The cap in force is still 100.
5. On 13 Nov, cancel the pending change. Inspect that the cap is 100 and nothing is pending.

## Result

The cap stayed 100. A Shopping week that reaches 110 is still recorded; the app shows "Over by 10" and does not block it.

## Recovery and alternatives

A failed save keeps the earlier cap. A group below 5 answers shows its count, not a rate. Lowering the cap to 80 applies at once. Pausing or deleting the cap waits 48 hours.

## Selected defaults and activation gates

The minimum sample is 5 answers. The loosening delay is 48 hours for every commitment; the user cannot change it. Commitments differ from classification rules. See [calculation rules](../../purchase-decisions/calculation-rules.md), [domain rules](../../domain-model.md), and [logical data](../../data-model.md).
