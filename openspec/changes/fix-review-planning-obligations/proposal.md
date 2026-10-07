# Proposal

## Why

A code review of the planning obligations area (obligation calendar, recurrence, planning validation, arithmetic and capture in VeyrandiCore) produced 30 verified findings, 29 confirmed and 1 uncertain. They show that archived and trashed records change the calendar in ways the docs do not allow, that recurrence terms fail to expand when two terms share an edit counter, that a terms edit makes the whole calendar throw, that timed schedules use a Julian calendar before 1582, that preparation reuses one revision for unrelated records, and that status and totals mix directions or skip the cutoff. Several test gaps hide these defects.

## What Changes

- Require an explicit recurrence anchor that is not after the terms' effective start, and bound `every` so a valid schedule never fails on a seek overflow. (G-planning-obligations-1, F403, F410, F411)
- Give archived rules, terms and occurrences their financial effect, and give trashed occurrences none. Keep processed occurrences visible when a retroactive terms change no longer generates their slot. (F407, F397, F399)
- **BREAKING**: identify recurrence terms in an occurrence key by the terms record, not by its edit counter. Match overrides by the nominal slot, so a terms edit remaps them instead of failing the calendar. Reject a skipped override that also carries a date or an amount. (F749, F398, F419)
- Resolve timed schedules with the proleptic Gregorian day and the zone offset, only for slots that can be prepared, so dates before 1582 and sub-minute offsets resolve and paused slots cost nothing. (F402, G-x-crash-surface-13, G-planning-obligations-7, F412)
- **BREAKING**: preparation takes the existing occurrence list explicitly, takes a separate expected revision for the previous occurrence, creates new records at the initial revision, and reports a stale timestamp as a conflict. (G-planning-obligations-2, F396, F414)
- **BREAKING**: status filters coverage by actual date against the cutoff, bounds a dispute by the standing claim (paid plus remaining) and not by remaining, and calendar totals report disputed amounts per direction. (F401, F392, F393)
- Make coverage validation deterministic and linear, and ignore trashed coverage with a missing basis. Reuse the common ledger capture for planning inputs. Convert coverage through the common exact quantization. (F703, G-x-crash-surface-15, F408, G-planning-obligations-4, F404, F640)
- **BREAKING**: remove the unused `DuePostingPolicy` and `RecurrenceSettings.posting`. Rename the key-only uniqueness check and add a real economic-slot check. (F406, G-planning-obligations-6)
- Add the missing calendar and planning boundary tests with exact error values. (F420, F842)

The conversions in `CrossSpaceTransfer` and `RefundAllocation` that F640 names belong to the ledger area (F80, F81) and are not changed here.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: ADDED requirements for the recurrence anchor and bounds, calendar lifecycle effect, retained occurrence visibility, terms-independent slot identity and overrides, the proleptic local clock, preparation revisions, status cutoff and dispute bound, per-direction disputed totals, deterministic coverage validation, one conversion path for coverage, and planning ledger capture of movements.

## Impact

- Code: `Sources/VeyrandiCore/Domain/Planning/ObligationCalendar*.swift`, `Recurrence.swift`, `Obligations.swift`, `PlanningValidation.swift`, `PlanningEngineCapture.swift`, `FundingConsumptionState.swift`. Two mechanical call-site edits outside the area: `FinancialPlanningRead.validatePlanning` (the `status` call) and `ForecastRunState.captureObligations` (the dispute cap).
- Tests: `Tests/VeyrandiCoreTests/Planning/` calendar, boundary and planning tests.
- Docs: `docs/financial-engines.md`, `docs/domain-model.md`, `docs/data-model.md`, `docs/business-models.md`.
- Pre-release policy: no migration or compatibility shim. Every call site changes with its contract.
