## Context
Native editors own text before they prepare a command. Each financial service remains the authority for the command.

## Goals / Non-Goals
Protect the input before submission. Keep existing financial math, recovery, permissions and storage.

## Decisions
Keep draft state local to the editor. Bind money to the unit in which it was typed. Invalidate one-off quotes on pair changes to avoid rounding inverse rates. Compare edits with the loaded draft. Use retained values in private mode and require a visible reconciliation review.

## Risks / Trade-offs
A changed pair may need fresh input. Explain it at the affected field. Check native flow, text size, cancellation and existing recovery paths with targeted tests and Simulator inspection.
