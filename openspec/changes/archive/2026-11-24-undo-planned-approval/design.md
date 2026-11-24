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
- **Reuse the banner component.** No new surface and no new timing value. The notice of an approval is a third kind of the record undo notice, so the record undo banner shows it with no change to its layout. The occurrence sheet shows that banner at its bottom edge, and the stack under the sheet shows the same notice after the sheet closes. Alternative rejected: a notice that the sheet owns, because Undo would go away when the sheet closes.
- **One announcement for two banners.** The stack under a sheet and the sheet hold the same banner. The notice gives the announcement to one banner for each notice text.
- **The receipt comes from the saved state.** After the save, the sheet reads the revisions of the record and the plan from the ledger and keeps the stored entry that the slot had before. The approve command does not change.
- **Test boundary:** the inverse command in the application tests (success, stale record, stale plan, save failure), and one UI test for the banner after Approve.

## Risks / Trade-offs

- An occurrence that had no stored entry before Approve gets one at approval. Undo must return it to the generated pending state, not leave an empty stored entry; a test covers this case. The ledger refused each plan update that drops a stored entry, and a plan cannot store an entry with no outcome. The ledger now lets an update drop an entry whose outcome is a record, but only when the same command moves that record to Trash. An entry with an obligation, or with a record that still has its financial effect, stays protected; a test covers both cases. The stored format does not change.
- An occurrence that had a stored entry before Approve (its earlier record is in Trash) gets the outcome of that entry back.
- A refund or a settlement that is linked to the created record is a newer change: Undo then changes nothing.
- Sync can change the record between Approve and Undo on another device. The revision check covers it: Undo then changes nothing.
