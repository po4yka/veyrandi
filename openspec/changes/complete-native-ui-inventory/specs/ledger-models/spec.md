## ADDED Requirements

### Requirement: Durable local command acceptance
The application SHALL commit reviewed native financial commands durably and atomically, preserving Core scope, expected revisions, exact values and operation identity. A failed commit SHALL publish no accepted effect. Restart or lost acknowledgement SHALL preserve accepted results and identical replay without duplication. Invalid current-format input SHALL be rejected before mutation.

#### Scenario: Transfer fee and lost acknowledgement
- **WHEN** EUR 100 transfers from an opening of EUR 500 to EUR 100 with an EUR 2 fee and acknowledgement is interrupted after commit
- **THEN** restart and identical retry yield source EUR 398, destination EUR 200 and expense EUR 2 exactly once

#### Scenario: Save failure and stale correction
- **WHEN** storage fails or a correction names a stale expected revision
- **THEN** the accepted ledger remains unchanged and the entered values remain available for correction or retry

#### Scenario: Trusted local calculation read identity
- **WHEN** the configured private local owner reads or commits a budget or financial record
- **THEN** the adapter returns the accepted ledger and its persisted store identity, local principal and access revision from one atomic snapshot
- **AND** reopening retains that identity independently of the author device, another configured owner cannot read or mutate it, and a headerless current-format payload is rejected without assigning new ownership

### Requirement: Record location
A record SHALL refer to at most one saved place of its space. Setting, changing or removing the location SHALL be one correction of the record, and a new place SHALL be saved in the same command. A chosen search result SHALL keep its map position; a typed name without a result SHALL be a place without a map position.

#### Scenario: Two places with one name
- **WHEN** two search results with one name at different positions are chosen for two records
- **THEN** two places are saved and each record keeps its own place

#### Scenario: Remove keeps the saved place
- **WHEN** the location of a record is removed
- **THEN** the record has no place, the saved place stays for other records, and the change survives a relaunch, an archive and a restore
||||||| a2cf336f

### Requirement: Foreign deposit return cash
A return of a refundable deposit in another currency SHALL move the half-even total of the exact converted shares of the active returns of that deposit, at the cash minor unit, less the cash of the other active returns. The conversion SHALL use the rate that the deposit accepted, direct or as its exact inverse. Core SHALL check this when a command changes the money of a return, and every ledger read SHALL keep active settlements inside the amount and cash of their deposit. A restore SHALL move the restored return to the same difference when that difference is positive.

#### Scenario: Returns close a deposit at an inexact rate
- **WHEN** USD 100 at 0.915 paid EUR 91.50 and returns of USD 33.33, 33.33 and 33.34 are recorded
- **THEN** they move EUR 30.50, 30.49 and 30.51, and the account regains EUR 91.50

#### Scenario: Returns close a deposit at an exact inverse
- **WHEN** USD 100 with an accepted EUR to USD rate of 2 paid EUR 50 and returns of USD 33.33 and 66.67 are recorded
- **THEN** the account regains EUR 50

#### Scenario: Restore keeps the deposit on its cash
- **WHEN** USD 30 at 0.5 paid EUR 15, returns of USD 10.01 and 10.01 each moved EUR 5.00 and went to Trash, a return of USD 9.98 moved EUR 4.99, and both trashed returns are restored
- **THEN** the account regains exactly EUR 15

#### Scenario: Settlements above the deposit
- **WHEN** a ledger holds a return that moves more cash than its deposit took
- **THEN** the ledger is rejected
