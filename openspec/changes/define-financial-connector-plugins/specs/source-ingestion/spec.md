# Spec Delta

## Purpose

Turn authorized financial source evidence into precise, resumable, reviewable imports while preserving coverage, source identity, and user edits.

## ADDED Requirements

### Requirement: Exact scoped source evidence

Imported evidence MUST preserve exact amounts, units, scoped source identity, state, time precision and provenance. Unknown or invalid fields SHALL remain explicit; binary floating-point loss or guessed financial values SHALL NOT be accepted.

#### Scenario: Invalid monetary precision

- **WHEN** a source amount cannot be represented under its declared unit precision
- **THEN** the item is failed or explicitly partial and no guessed amount is committed

#### Scenario: Date-only source event

- **WHEN** a source supplies only a booking date
- **THEN** the evidence retains date-only precision and does not invent a precise time

### Requirement: Distinct balances and coverage

The system SHALL preserve source balance basis, timestamp and history coverage. An available balance SHALL NOT replace a ledger balance, and a position snapshot SHALL NOT be presented as complete activity history.

#### Scenario: Only available balance supplied

- **WHEN** a source supplies an available balance but no ledger balance
- **THEN** the result is labeled available and ledger balance remains unavailable

#### Scenario: Older history inaccessible

- **WHEN** the requested period exceeds source history limits
- **THEN** the missing period is shown as a coverage gap rather than successful complete history

### Requirement: Durable page progress

The system MUST persist staged page evidence and its accepted checkpoint consistently before advancing. Partial failures SHALL retain explicit coverage and recover without skipping unpersisted items or erasing accepted records.

#### Scenario: Checkpoint save fails

- **WHEN** the page/checkpoint persistence boundary fails
- **THEN** the run does not advance past that page and reports a recoverable failure

#### Scenario: Cursor expires

- **WHEN** a stored source cursor is no longer accepted
- **THEN** a bounded rescan uses normal identity reconciliation and does not delete history

#### Scenario: Malformed item in page

- **WHEN** a page includes an item that cannot be normalized
- **THEN** the run reports failed or partial coverage and does not silently mark the page complete

### Requirement: Replay and correction review

The system MUST reconcile repeated source IDs and revisions without unexplained duplicates. Explicit source changes SHALL preserve user edits and revision evidence. Uncertain cross-source links MUST be reviewed, and absent items SHALL NOT imply deletion without source evidence.

#### Scenario: Same page repeated

- **WHEN** a persisted page is returned again with the same scoped IDs and revisions
- **THEN** the same intended source records are retained without extra financial effects

#### Scenario: Equal purchases distinct

- **WHEN** two records have equal amounts without reliable shared identity
- **THEN** they remain distinct unless a reviewed match establishes linkage

#### Scenario: Pending record settles

- **WHEN** the source proves a pending-to-booked linkage and changes the amount
- **THEN** one intended payment retains the updated source evidence and conflicting user corrections receive review

#### Scenario: Record absent from partial page

- **WHEN** an accepted source item is not present in a later incomplete result
- **THEN** accepted history is not deleted

### Requirement: Linked asset activity

Exchange evidence MUST distinguish orders, fills, transfers, fees and holdings. It SHALL preserve exact quantity and source/network asset identity. Linked trade legs MUST use existing financial owners without duplicate cash effects; missing prices and unsupported activity SHALL remain explicit.

#### Scenario: Trade has third-asset fee

- **WHEN** a fill uses base/quote assets and a fee in a third asset
- **THEN** all supported quantities and the fee asset remain traceable without counting the cash movement twice

#### Scenario: Ticker ambiguous or price absent

- **WHEN** two assets share a ticker or an asset has no eligible price
- **THEN** identity is not collapsed by ticker and missing valuation is shown as unvalued

#### Scenario: Unsupported derivative returned

- **WHEN** a source returns an unsupported derivative event
- **THEN** the event is visible as unsupported and is not converted to a guessed ordinary expense

### Requirement: Bounded refresh and observable health

The system SHALL honor source limits, cancellation and connection generation. Refresh status MUST distinguish persisted progress, complete coverage, expired access, partial failure and unknown outcome. Background refresh SHALL NOT promise exact timing or continuous delivery.

#### Scenario: Disconnect during sync

- **WHEN** connection generation changes while a page is being fetched
- **THEN** the stale run cannot stage or commit the returned data

#### Scenario: Rate limit interrupts refresh

- **WHEN** the source rate-limits a paged read
- **THEN** accepted history remains and recovery follows bounded source-aware retry

#### Scenario: Request succeeds but import incomplete

- **WHEN** a network request succeeds while staging or later pages fail
- **THEN** freshness and coverage do not claim complete successful ingestion

### Requirement: Source-defined atomic change batches

The system MUST distinguish durable page progress from a final source batch cursor where the feed requires atomic multi-page acceptance. It SHALL restart mutated pagination from the declared batch boundary and reconcile cross-page replacements before publishing financial effects.

#### Scenario: Pagination mutates within a change batch

- **WHEN** the source requires restarting a change batch during pagination
- **THEN** the final cursor does not advance and recovery restarts from the declared batch boundary without duplicate financial effects

#### Scenario: Pending replacement spans pages

- **WHEN** a linked pending removal and booked addition arrive on different pages of an atomic source batch
- **THEN** incomplete pages do not publish duplicate replacement effects and the complete accepted batch reconciles one intended payment
