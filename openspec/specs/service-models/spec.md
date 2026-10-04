# service-models Specification

## Purpose
Model service requests, permissions and outcomes while preserving local and backend-free operating boundaries.

## Requirements

### Requirement: Complete service record families
The domain SHALL model local identity, membership, invitations and grants; device authorization, key epochs, wrapped grants, encrypted envelopes and recovery descriptors; providers, opaque credential handles, source capabilities, bindings and checkpoints; external action intent/results; AI profiles, scoped consent, conversations/runs, manifests, proposals and usage; statistics, automation, settings, entitlements, reminders, exports and restore review.

#### Scenario: Opaque protection records
- **WHEN** a caller constructs a key grant or source profile
- **THEN** it holds wrapped/public descriptor values or an opaque credential handle, never a credential or plaintext key field

### Requirement: Service lifecycle and scope checks
Pure validation SHALL reject wrong-space references, expired grants, inconsistent key epochs, empty protected payloads, premature final cursors, unauthorized consent scope and impossible usage. Payer, recipient and authority SHALL remain independent. Model validation MUST NOT imply cryptographic verification, enforced remote roles or executed provider actions.

#### Scenario: Incomplete feed and consent
- **WHEN** an incomplete multi-page source batch tries to publish a final cursor, or an AI run exceeds selected consent
- **THEN** model validation rejects it
- **AND** no financial or remote operation occurs

### Requirement: Statistical compatibility
Core SHALL require matched metric, population, geography, vintage, gross/net, unit, period, coverage and declared price/normalization basis or an explicitly permitted transformation. Source activation and retrieval remain separate. Missing contract inputs MUST NOT be inferred from user language or country.

#### Scenario: Incompatible metric
- **WHEN** household gross income is compared with an individual net-income distribution without an approved transform
- **THEN** the comparison is unavailable with a reason.

### Requirement: Conservative distribution position
Core SHALL calculate empirical weighted strict-below/equal/above shares and approved threshold bands without invented interpolation or tail extrapolation. Weights are nonnegative with positive total. Population reach requires a matched population and preserves rank uncertainty with outward display bounds.

#### Scenario: Ties and grouped quantiles
- **WHEN** empirical values are 10,20,20,30 with equal weights and selected value 20
- **THEN** strictly below is 0.25, equal is 0.50 and above is 0.25; grouped 25%-50% thresholds remain a band.

### Requirement: Local evidence matching suggestions
Core SHALL group scoped stable external identities and preserve explicit match, different and correction decisions. Amount/date/merchant fingerprints produce review candidates only. Pending evidence MUST NOT become an accepted actual or overwrite a user correction.

#### Scenario: Fingerprint candidate
- **WHEN** two observations share amount/date but have different stable external identities
- **THEN** the result is a candidate rather than automatic deduplication or a posted movement.

### Requirement: Complete current archive record families
The current archive manifest SHALL classify every implemented domain record family, including accepted calculation links and forecast assumptions. Restore review SHALL accept correctly declared implemented records and reject a record declared in the wrong family.

#### Scenario: New planning and life record inventory
- **WHEN** an archive includes card reserve bindings and links, subscription actual links, forecast assumptions, component fulfilment, plan deposit settlements and bill settlements with correct families
- **THEN** restore coverage validates each implemented record without an unknown-family error.
