# Design

## Context

`NativeEntryCategoryChips.chips(for:in:)` filters the active categories that the record type permits, counts the classifications of each category in the active events of the book, orders by the count and then by the localized name, and returns six. It reads the ledger book and stores nothing. The owner decisions of 2026-11-22 and 2026-11-23 add the period: the last 90 days (DESIGN.md section 6).

## Goals / Non-Goals

**Goals:**

- A contract for the order that the code has, so that a later change cannot reorder the chips without a requirement.
- One place for the period when the owner decides it.

**Non-Goals:**

- No stored order, no usage counter in the data model, and no per-person order in a shared space.
- No change to the chip view, to the All picker, or to the payee rule that shows its result as selected.

## Decisions

- **Count from the records at read time.** The order is a pure function of the book and the record type. Alternative rejected: a stored counter, because the owner decided that the data needs no new field.
- **A tie orders by name.** The code does this, and the owner confirmed it on 2026-11-23.
- **The period is 90 calendar days that end today.** The function takes today as a financial date of the space, so that a test can set it. A record dated 89 days before today is in the period; a record dated 90 days before today is not. Alternative rejected: read the clock inside the function, because the result is then not testable.
- **Test boundary:** the function, in the application tests.

## Risks / Trade-offs

- A person who records seldom can have fewer than six categories in the period. The other chips then follow by name.
- A large book makes the count a full scan on each form open. Measure it on the large fixture; cache only if the measurement needs it.
