# Proposal

## Why

A code review of the integration-a area (account binding, AI analysis records and scope, automation, connections, identity and access, provider actions in VeyrandiCore) produced 32 findings. Most of them show records that store a safety field but never enforce it: lifecycle state, acting principal, funding payer, expiry, review versions, provider references and source evidence. The specification says that model validation rejects unauthorized consent, wrong-lifecycle references and impossible outcomes, so these gaps let an unauthorized or stale operation pass validation.

## What Changes

- AI analysis: `AnalysisRun.validate` checks the run, conversation and run state, the acting principal, the AI profile and provider, and reports consent failures per axis. The manifest checks domain coverage, the exact disclosed domain set and the context cutoff. Proposals check target and change compatibility, evidence and a validated run. Usage records check the funding payer. (F527, F550, F752, G-integration-a-2, F530, F552, F529, F553, F531, F554, F535, F533, F556)
- Automation: an inactive profile does not authorize an action, an invocation rejects stale access, an approved review checkpoint needs bound versions and a currency check, and an outcome checks its command result against the invocation. (F536, F539, F538, F537)
- Connections: provider profiles reject contradictory authentication, region codes are normalized, feed progress rejects contradictory cursors, a checkpoint must be active to be current, feed scopes validate against a source capability, and one external account binds to one account. (F566, F565, F545, G-integration-a-13, G-integration-a-14, F544)
- Identity and access: an invitation must expire and is validated against the inviter's grant and the accepting identity. (F526, F525)
- Provider actions: terms check entry precision and kind-specific fields, quotes expire, a confirmed or pending result needs a provider reference, and an accepted ledger event needs source evidence and a financial-effect result. (F541, F559, F542, F543)
- Identifiers: add one text helper that trims and rejects blank or hidden-character identifiers, and use it in the owned records. (G-x-invariants-api-10)
- Tests: add accepted-path and boundary tests for source capability, feed checkpoint, invitation, role grant, automation profile and provider evidence. (F839, F811)
- **BREAKING**: `AnalysisRun.init` gains an acting principal. `AnalysisRun.validate` takes the AI profile and provider profile. `SnapshotReference.domain` becomes `domains`. `AnalysisProposal.init` throws for empty evidence and for an incompatible target and change. `AnalysisScope.init` throws when private documents are included without the attachments domain. `SourceEligibility.init` rejects region codes that are not two ASCII letters. Every call site changes in the same commit; the app is unpublished.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: ADDED requirements for AI run authorization, context manifest completeness, proposal and usage consistency, automation authorization and review, connection and feed consistency, invitation authority, provider action consistency and identifier text.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Integration/` (AccountBinding, AnalysisRecords, AnalysisScope, AutomationRecords, ConnectionRecords, IdentityAccess, IntegrationValidation, ProviderActionRecords) and tests in `Tests/VeyrandiCoreTests/Integration/`. Docs: `docs/architecture/ai-and-insights.md`, `docs/architecture/integrations.md`, `docs/architecture/security-and-recovery.md`, `docs/automation/action-contracts.md`. No new production dependency, target, migration or compatibility path.

Not changed here: records owned by integration-b (security, transfer, statistics, experience, reminder, evidence matching, resolved context). They can reuse the new identifier helper in their own change. The design records this.
