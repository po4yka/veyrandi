# Proposal

## Why

A person who uses a coding agent (Claude Code, Codex) cannot let it work with the personal book. The only automation today is the Shortcuts token actions, which read a date range and open one expense for review. The Mac app holds the full book and the ledger already accepts complete commands, so the Mac can serve the book to a local agent through the Model Context Protocol (MCP).

## What Changes

- The Mac app serves MCP on the standard streams of a process that the agent starts. It opens no network listener.
- The server accepts MCP revision 2026-07-28 (stateless) and the handshake revisions 2025-11-25 and 2025-06-18, and depends on no optional client feature.
- A grant token authorizes each request. A grant holds one book and one level: read, propose, or edit. Propose is the default.
- Read tools return the book summary, records, each entity kind, the trash groups, and reports that the app calculates.
- Write tools add, change, trash, and restore records, and apply the 22 operation kinds that save or reorder an entity. They use the command builders of the app.
- A write carries an operation identifier and the revision of each entity that it changes, so a repeated request changes nothing and a stale request fails. A preview flag shows the result without a change.
- An add that looks like a duplicate of an existing record fails unless the row states that the duplicate is intended.
- A write under a propose grant, and a write of more than 20 entities under an edit grant, waits in a review queue. The Mac app gets a Review page that shows each proposal with its values before and after, to approve or reject.
- Write limits stop a runaway agent: 60 writes in one minute, 500 entities in one call, and 50 waiting proposals for each grant.
- The server supplies its bookkeeping rules to the agent as instructions and as a skill, and returns record text only as data.
- The Mac app gets a page to make and revoke grants. The page shows the token once with the command for each agent, and states that the agent sends what it reads to its model provider.
- The Mac window shows agent changes and new proposals without a restart.
- The `veyrandi` command-line tool serves the same tools for a development book folder.
- A record that an agent created holds an AI-handled mark and the grant name.
- History import: during setup or later, an agent stages the earlier history of the person from statements and messages as rows of an import. The rows are dated before the opening of their account, so they give analytics its past periods and change no balance. The person reviews the import on the Mac, with duplicate and balance checks, and approves all or a part of it.
- Each imported record holds its origin: the AI-handled mark, the import, the source kind and label, a short quote, and the fields that the agent inferred. Analytics mark each value that uses imported history, and the person can exclude imported history or remove an import.
- An import can also hold month-end capital values of earlier years and plan archived accounts and categories for old sources.
- **BREAKING** Three product decisions get a new path beside them: "financial application needs an approved complete command" (input and automation, rows 76–82), "each change applies only through the reviewed Apply" (Ask AI proposal types), and "AI proposes selected changes for review, never writes by itself" (AI, rows 90–95). An edit grant lets an external agent commit a change of at most 20 entities without a review in the app. Ask AI inside the app does not change, and history import always goes through review.
- **BREAKING** The stored ledger event gets an origin field and the capital value gets an imported origin. The formats change directly, with no migration.

Not in this change: a network transport, confirmation through MCP elicitation, the 14 operation kinds that a review flow of the app makes, MCP Tasks, subscriptions, file uploads, MCP prompts, MCP Apps, a screen for past agent commands, agent access on iPhone or iPad, reading of statement files or messages by the app for an agent, historical exchange rates, detection of repeating payments in history, a history that moves the opening balance of an account, and review of an import on iPhone or iPad.

## Capabilities

### New Capabilities

- `agent-access`: local agent access to the personal book through MCP, with grants, read and write tools, write safety, the review queue, and the grant page.
- `agent-history-import`: staged import of earlier history by an agent, with origin marks, duplicate and balance checks, review on the Mac, marked analytics, and removal.

### Modified Capabilities

No existing capability changes. A search of `openspec/specs/` on 2026-11-27 found no requirement for the Personal data API or its grants; they are recorded in `docs/adr/0008-automation.md` and `docs/architecture/security-and-recovery.md` only.

## Impact

- Code: a new agent server, proposal store, and import staging store in `Sources/VeyrandiPersistence/Agent`, the grant model and `NativeEntryDuplicate` in `Sources/VeyrandiApplication`, the grant page in `Sources/VeyrandiUI/Automation`, the Mac entry point, window, and new pages in `Mac/`, and a new verb in `Sources/VeyrandiCLI`.
- History import code: the origin of `LedgerEvent` and the imported origin of `CapitalSnapshot` in `Sources/VeyrandiCore`, their wire forms in `Sources/VeyrandiPersistence/Ledger`, the row, evaluation, command, and undo types of `Sources/VeyrandiApplication/Import`, the report selection and analytics input in `Sources/VeyrandiApplication/Reporting`, and the analytics and record detail screens in `Sources/VeyrandiUI`, which the iPhone and iPad app also show.
- Dependencies: none added. The stdio protocol layer is project code.
- Entitlements: none added when the sandbox spike passes. When it fails, the second path needs an owner decision on signing.
- Documents: `docs/architecture/security-and-recovery.md` (the Personal data API paragraph and the disclosure rules), `docs/architecture/ai-and-insights.md` (disclosure to an external model provider), `docs/product-decisions.md` (a dated row and the two rows above), `docs/adr/0008-automation.md`, `docs/architecture.md` (the agent server), `docs/testing.md` (the Mac ledger section, when a test command changes), `docs/domain-model.md` and `docs/data-model.md` (the record origin and the history boundary), `docs/architecture/integrations.md` (the agent as an import source), and the `veyrandi-cli` skill. `DESIGN.md` applies to the two Mac pages and gets an edit only when a page needs a new pattern.
- Privacy: no new collected data. The grant form adds a disclosure statement. The privacy manifest needs a review and no expected edit.
- External facts, read on 2026-11-27: the MCP revision 2026-07-28 specification (stdio, tools, elicitation, security, caching, versioning), its Skills extension, the Claude Code and Codex MCP documents, and public reports of comparable finance servers.
