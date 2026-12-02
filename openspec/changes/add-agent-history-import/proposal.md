# Proposal

## Why

A person who sets up the book needs the earlier years of spending in the analytics. Today the person enters the history by hand or imports a file. An agent can read statements and messages and can stage rows from them. The agent access of the change `add-mac-agent-access` gives the agent a way to work with the book, but it has no path for history. History needs its own rules: it must change no balance, the person must review it before it counts, and the analytics must show which values use it.

This change builds on `add-mac-agent-access`. That change delivered the agent server with its grant, read, write, proposal, and review flow, the record origin with the grant name, the duplicate check with transfers, and the skill mechanism. This change adds the history import on top of them.

## What Changes

- During setup or later, an agent stages the earlier history of the person from statements and messages as rows of an import. The rows are dated before the opening of their account, so they give analytics its past periods and change no balance.
- The person reviews the import on the Mac, with duplicate and balance checks, and approves all or a part of it. An import always goes through review.
- Each imported record holds its origin: the AI-handled mark, the import, the source kind and label, a short quote, and the fields that the agent inferred.
- Analytics mark each value that uses imported history, and the person can exclude imported history or remove an import.
- An import can also hold month-end capital values of earlier years and plan archived accounts and categories for old sources.
- Three history tools (`history_stage`, `history_check`, `history_submit`) and the skill `veyrandi-history-import` guide the agent.
- **BREAKING** The record origin of `LedgerEvent` grows from the grant name to the import fields, and the capital value gets an imported origin. The formats change directly, with no migration.

Not in this change: reading of statement files or messages by the app for an agent, historical exchange rates, detection of repeating payments in history, a history that moves the opening balance of an account, and review of an import on iPhone or iPad. The limits of `add-mac-agent-access` (no network transport, no MCP elicitation, and the others) apply here too.

## Capabilities

### New Capabilities

- `agent-history-import`: staged import of earlier history by an agent, with origin marks, duplicate and balance checks, review on the Mac, marked analytics, and removal.

### Modified Capabilities

No existing capability changes. This change uses the capability `agent-access` (`openspec/specs/agent-access/spec.md`), which `add-mac-agent-access` added, and changes none of its requirements.

## Impact

- Code: the origin fields of `LedgerEvent` and the imported origin of `CapitalSnapshot` in `Sources/VeyrandiCore`, their wire forms in `Sources/VeyrandiPersistence/Ledger`, the import staging store and the three history tools in `Sources/VeyrandiPersistence/Agent`, the row, evaluation, command, and undo types of `Sources/VeyrandiApplication/Import`, the report selection and analytics input in `Sources/VeyrandiApplication/Reporting`, the import review and setup offer in `Mac/`, and the analytics and record detail screens in `Sources/VeyrandiUI`, which the iPhone and iPad app also show.
- Dependencies: none added.
- Entitlements: none added.
- Documents: `docs/domain-model.md` and `docs/data-model.md` (the record origin and the history boundary), and `docs/architecture/integrations.md` (the agent as an import source). `docs/testing.md` gets an edit only when a test command changes. `DESIGN.md` applies to the import review and the analytics mark, and gets an edit only when a screen needs a new pattern.
- Privacy: no new collected data. The files that the agent reads reach the model provider of the agent, which the setup offer states. The privacy manifest needs a review and no expected edit.
- External facts: the same as for `add-mac-agent-access`.
