# J-175 — Run a no-spend month; a correction changes the status

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Track a no-spend period from actuals and see a draft and a correction change its status.

[F-266](../../features/purchase-decisions/f-266-no-spend-challenges.md), [F-058](../../features/planning/f-058-habit-weekend-savings.md).

## Preconditions

No Eating out or Shopping records exist for November. A Wallet capture route creates drafts.

## Main path

1. On 1 Nov, create "November no-spend". Set 1 to 30 Nov, scope Eating out and Shopping, allowance 0. Inspect "On track".
2. On 4 Nov, a Wallet draft of 18 in Eating out arrives and stays unreviewed. On 11 Nov, inspect "Unknown · 1 draft to review". Day states: 10 avoided, 1 unknown (4 Nov), 0 consumed, and 19 upcoming (12 to 30 Nov); 10 + 1 + 0 + 19 = 30.
3. Confirm the draft as an Eating out expense of 18. Inspect "Over". The page lists the record: 18 − 0 = 18 over the allowance. Day states: 10 avoided, 1 consumed (4 Nov), 0 unknown, and 19 upcoming.
4. The tap was a test. Delete the record. Inspect "On track". Day states: 11 avoided, 0 consumed, 0 unknown, and 19 upcoming.
5. Open the page on 30 Nov. Inspect that the status comes from actuals in scope, not from check-ins.

## Result

The status followed the records: On track, Unknown, Over, then On track after the correction. The page shows no badge.

## Recovery and alternatives

A failed correction keeps the status Over. A rejected draft leaves the scope and restores On track. A challenge with an empty scope cannot be saved. Denied notifications leave the status visible in the app. A challenge creates no not-spent amount, and an avoided day is not money.

## Selected defaults and activation gates

The challenge reuses only the day state names of F-058 and derives each day from actuals. Status values are On track, Over, and Unknown. This scope has no badges or levels. See [calculation rules](../../purchase-decisions/calculation-rules.md), [domain rules](../../domain-model.md), and [logical data](../../data-model.md).
