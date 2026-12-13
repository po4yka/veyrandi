## Context
The ledger owns scheduled charges and payment coverage. The editor owns uncommitted text.

## Goals / Non-Goals
Keep previews and confirmation consistent. Keep stored records and the trial access policy unchanged.

## Decisions
Use calendar dates and the outstanding amount from the plan. Preserve conversion information through presentation. Validate installment stages before confirmation. Keep money drafts separate by currency, and preserve new input before a currency is selected. Show independent fee changes only when visible.

## Risks / Trade-offs
Check partially paid and closed dates separately. Test the complete visible card, the actual single-record overview and recovery of unsaved fields.
