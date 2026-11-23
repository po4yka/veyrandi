# Design

## Context

`NativeEntryCategoryChips.chips(for:in:)` filters the active categories that the record type permits, counts the classifications of each category in the active events of the book, orders by the count and then by the localized name, and returns six. It reads the ledger book and stores nothing. The owner decision adds "recently"; no rule gives its period (DESIGN.md section 15).

## Goals / Non-Goals

**Goals:**

- A contract for the order that the code has, so that a later change cannot reorder the chips without a requirement.
- One place for the period when the owner decides it.

**Non-Goals:**

- No stored order, no usage counter in the data model, and no per-person order in a shared space.
- No change to the chip view, to the All picker, or to the payee rule that shows its result as selected.

## Decisions

- **Count from the records at read time.** The order is a pure function of the book and the record type. Alternative rejected: a stored counter, because the owner decided that the data needs no new field.
- **A tie orders by name.** The code does this, and it gives a stable order. The owner has not confirmed it; section 15 lists it as open. The requirement states it so that the order is deterministic and testable.
- **The period is a parameter of the function.** When the owner gives the length, the function counts only the records in that period, and the scenarios get dates. Until then the count covers all records.
- **Test boundary:** the function, in the application tests.

## Risks / Trade-offs

- With all records in the count, an old habit keeps its chip for a long time. This is the reason for the period.
- A large book makes the count a full scan on each form open. Measure it on the large fixture; cache only if the measurement needs it.

## Open Questions

Owner decisions (DESIGN.md section 15). The first one blocks task 2.1.

- What is the period of "recently"?
- Is the order of a tie by name correct?
