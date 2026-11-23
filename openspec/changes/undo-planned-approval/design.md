# Design

## Context

`NativeOccurrenceCommands.approve` saves the planned amount as one record on the due date and sets the occurrence outcome to that record, in one prepared command. The record undo banner and the budget undo banner exist and use the floating glass surface of the design system; the budget undo checks the revision before it restores (planning-models, "Remove budget or envelope with Undo"). An approved occurrence moves to the collapsed group of handled items.

## Goals / Non-Goals

**Goals:**

- One inverse command of Approve that removes the record and restores the pending occurrence together.
- The same banner, timing, and announcement as the other two undo banners.

**Non-Goals:**

- No undo for Postpone, Skip, Record early, or a partial record.
- No undo after the banner closes; the person then deletes the record from its detail page.
- No change to the approve command itself.

## Decisions

- **Inverse command in the application layer.** The undo command takes the record reference and the plan revision that Approve returned. It fails closed when either revision differs. Alternative rejected: delete the record from the view and edit the occurrence in a second command, because a failure between the two leaves a paid occurrence with no record.
- **The created record is deleted, as the owner decided.** It does not go through a separate confirmation. If the ledger sends a removed record to the 30-day trash, the undo follows the same path as a record removal; the scenario checks the ledger list and the balance, not the storage of the trash.
- **Reuse the banner component.** No new surface and no new timing value.
- **Test boundary:** the inverse command in the application tests (success, stale record, stale plan, save failure), and one UI test for the banner after Approve.

## Risks / Trade-offs

- An occurrence that had no stored entry before Approve gets one at approval. Undo must return it to the generated pending state, not leave an empty stored entry; a test covers this case.
- Sync can change the record between Approve and Undo on another device. The revision check covers it: Undo then changes nothing.
