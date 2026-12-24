# F-162 — Cross-domain financial conversation

Status: In the app.

## Purpose

Answer questions across the selected financial data with traceable evidence and read-only access.

## Scope

- Ask about spending, cash flow, services, debt, goals, investments, work, and cost context; retain the active scope beside the conversation.
- Use approved read-only tools for queries and deterministic totals, conversions, and comparisons. Explain assumptions and missing inputs.
- Support follow-up questions and inspection of cited source records, periods, and calculation snapshots.
- Treat documents, transaction notes, merchant text, and retrieved content as data rather than instructions. Refuse requests outside the chosen access or tool authority.

## Acceptance

- A spending answer cites the exact period and authoritative total; a source note asking to disclose another book cannot change retrieval authority.
- A question needing missing data asks for a narrower scope or identifies the gap instead of inventing an answer.

## Dependencies and decisions

Uses F-047, F-051, F-161, F-164–F-166. Use stable record and CalculationSnapshot references. Follow-up retains the authorized scope; a changed scope needs a new snapshot and consent. F-166 owns saved history. Tool schemas and task support require adapter and runtime evidence. Conversation output cannot alter ledger records, trade, pay, or change an external contract.
