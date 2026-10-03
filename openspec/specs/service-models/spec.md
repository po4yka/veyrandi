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
