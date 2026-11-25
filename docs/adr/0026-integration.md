# 0026. Decisions in Integration

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiCore: Access control

- RoleGrant records product rights only. It does not prove enforcement by a remote service. (`Sources/VeyrandiCore/Domain/Integration/IdentityAccess.swift`)
- Invitation validation checks that the inviter may still invite these permissions and that the identity may accept. It proves no remote enforcement and does not change the invitation state. (`Sources/VeyrandiCore/Domain/Integration/IdentityAccess.swift`)

### VeyrandiCore: Analysis authorization

- validate is the single authorization gate of a run. The caller supplies the principal that it authenticated. (`Sources/VeyrandiCore/Domain/Integration/AnalysisRecords.swift`)
- The run has no time zone. The cutoff check accepts any day that some zone could place before the cutoff: the UTC day plus one day. (`Sources/VeyrandiCore/Domain/Integration/AnalysisRecords.swift`)
- AnalysisProposal is a versioned draft only. It has no execution or confirmation method. (`Sources/VeyrandiCore/Domain/Integration/AnalysisRecords.swift`)
- Usage is billed to the payer that the run authorized. (`Sources/VeyrandiCore/Domain/Integration/AnalysisRecords.swift`)

### VeyrandiCore: Analysis context

- The computed basis names only the snapshot space. A reference in another space would leave it uncovered, so every reference must be in the snapshot space. (`Sources/VeyrandiCore/Domain/Integration/ResolvedContextInput.swift`)
- The query period alone does not bound the retained values. A captured input can lie outside it. (`Sources/VeyrandiCore/Domain/Integration/ResolvedContextInput.swift`)

### VeyrandiCore: Archive coverage

- The family mapping is closed. Unknown target types have no archive coverage. Every DomainEntity type is in exactly one family list or in the non-restorable list. RecordFamilyCoverageTests enforces this. (`Sources/VeyrandiCore/Domain/Integration/RecordFamilyCoverage.swift`)
- Device, credential and sync-state records, and public-dataset observations, are not restorable. The restoring device rebuilds them, so no archive family covers them. (`Sources/VeyrandiCore/Domain/Integration/RecordFamilyCoverage.swift`)

### VeyrandiCore: Archive transfer

- Drafts are a subset of the source evidence family. includesDrafts therefore needs that family. (`Sources/VeyrandiCore/Domain/Integration/TransferRecords.swift`)

### VeyrandiCore: Automation

- An invocation ran against one access revision. Any other revision or space makes it stale. (`Sources/VeyrandiCore/Domain/Integration/AutomationRecords.swift`)
- An approval holds only while every record that it covered keeps the revision that the reviewer saw. (`Sources/VeyrandiCore/Domain/Integration/AutomationRecords.swift`)

### VeyrandiCore: Calendar numbering

- firstWeekday uses ISO numbering: Monday is 1 and Sunday is 7. Recurrence rules use this numbering. Calendar.firstWeekday needs foundationFirstWeekday. (`Sources/VeyrandiCore/Domain/Integration/ExperienceRecords.swift`)
- foundationFirstWeekday converts the ISO weekday to the Foundation numbering: Sunday is 1 and Saturday is 7. (`Sources/VeyrandiCore/Domain/Integration/ExperienceRecords.swift`)

### VeyrandiCore: Dashboard

- A block kind appears at most once in a layout. An empty or fully hidden layout is valid. The design gives that state its own screen. (`Sources/VeyrandiCore/Domain/Integration/ExperienceRecords.swift`)

### VeyrandiCore: Entitlements

- EntitlementEvidence is metadata only. Constructing it does not validate a StoreKit transaction. (`Sources/VeyrandiCore/Domain/Integration/ExperienceRecords.swift`)

### VeyrandiCore: Evidence matching

- A review key is the stable identity of an observation, else its own ID. A decision keyed this way survives a provider refresh. (`Sources/VeyrandiCore/Domain/Integration/EvidenceMatchingEngine.swift`)
- Observations sort by instant, then external revision (nil first), then ID. The latest observation comes last. (`Sources/VeyrandiCore/Domain/Integration/EvidenceMatchingEngine.swift`)
- Decisions must be consistent. A separation names a pair, one evidence item has one event, and no pair is both separated and matched. (`Sources/VeyrandiCore/Domain/Integration/EvidenceMatchingEngine.swift`)
- requiresReview flags data with more than one amount or financial date. Recorded decisions never clear it. (`Sources/VeyrandiCore/Domain/Integration/EvidenceMatchingModels.swift`)
- At most one active binding may claim an external account. (`Sources/VeyrandiCore/Domain/Integration/EvidenceMatchingModels.swift`)
- Evidence without a non-zero amount or a financial date can join an identity group. It never forms a fingerprint candidate. (`Sources/VeyrandiCore/Domain/Integration/EvidenceMatchingModels.swift`)

### VeyrandiCore: Integration connections

- The connector, connection profile, dataset and region must agree with the source capability. The connector identifier is the service identifier of the connection. (`Sources/VeyrandiCore/Domain/Integration/ConnectionRecords.swift`)

### VeyrandiCore: Integration regions

- A region code is a two-letter ASCII code. No code expands to others: EU does not include DE. (`Sources/VeyrandiCore/Domain/Integration/ConnectionRecords.swift`)

### VeyrandiCore: Integration security

- CredentialReference is a local secure-storage identifier. It is never the credential value. (`Sources/VeyrandiCore/Domain/Integration/ConnectionRecords.swift`)

### VeyrandiCore: Key management

- ProtectedPayload holds opaque bytes and a public format identity. No cryptographic verification occurs here. (`Sources/VeyrandiCore/Domain/Integration/SecurityRecords.swift`)
- Every textual form of ProtectedPayload shows only the format ID and byte count. Logs and test output never carry wrapped key or recovery bytes. Equality still compares the bytes. (`Sources/VeyrandiCore/Domain/Integration/SecurityRecords.swift`)
- A pending key epoch is a rotation that started and has not finished. A pending epoch cannot back a key grant. (`Sources/VeyrandiCore/Domain/Integration/SecurityRecords.swift`)
- Key recipient records are current local records without remote proof. A member is bound to the role grant that holds its access revision. (`Sources/VeyrandiCore/Domain/Integration/SecurityRecords.swift`)
- issueTimeTolerance of 300 seconds allows clock skew between the issuing device and the epoch record time. A strict comparison would reject honest grants. The value is a conservative round bound, not a protocol value. (`Sources/VeyrandiCore/Domain/Integration/SecurityRecords.swift`)
- A write needs the current epoch. A historical read may use a retired epoch, because old envelopes keep the epoch that sealed them. (`Sources/VeyrandiCore/Domain/Integration/SecurityRecords.swift`)

### VeyrandiCore: Reminders

- ReminderTimeOfDay is a local wall-clock time. The instant is computed later from the date, this time and the schedule time zone. Daylight-saving rules therefore stay in one place. (`Sources/VeyrandiCore/Domain/Integration/ReminderRecords.swift`)
- Delivery validation checks the definition, space and enabled state. For a day schedule it also checks the day and time. A recurrence schedule needs the rule expanded first, so only definition and space are checked. (`Sources/VeyrandiCore/Domain/Integration/ReminderRecords.swift`)

### VeyrandiCore: Statistics

- Money metrics need money in the reporting currency. Time metrics need a duration. A date, a free-form quantity and an unknown value carry no comparable unit. (`Sources/VeyrandiCore/Domain/Integration/StatisticsRecords.swift`)
