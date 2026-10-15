## ADDED Requirements

### Requirement: Failed native restore preparation can be authoritatively abandoned
A failed protected-intent retention SHALL preserve its immutable original candidate and SHALL offer deliberate discard. Discard SHALL submit that exact review to the actual authoritative recovery store. The store SHALL check current registry basis and original source store/principal/access binding under ordered gates. An exact missing intent SHALL receive a durable cancellation marker. A mismatched digest, foreign scope or blocked write SHALL reject without clearing the candidate or another intent.

#### Scenario: Retention fails before save
- **WHEN** preparation captures the original candidate and protected-intent persistence fails before save
- **THEN** deliberate discard cancels the same reviewed operation durably, unlocks only its input, and never restores financial records

#### Scenario: Retention acknowledgement is lost
- **WHEN** retention saves the original intent but acknowledgement fails
- **THEN** discard uses its original operation/digest and removes only that protected input without minting a replacement

#### Scenario: Original restore already accepted
- **WHEN** authoritative discard finds a same-digest accepted receipt
- **THEN** the Session reconciles Saved and preserves that original receipt instead of cancelling accepted financial records

#### Scenario: Abandonment is blocked
- **WHEN** cancellation persistence fails or source identity/access changes
- **THEN** the original candidate remains and file/name choices stay bound for original retry or checked discard

#### Scenario: Different review or another pending intent
- **WHEN** a review reuses an operation identity with different canonical payload or another original is pending
- **THEN** the mismatched review is rejected and unrelated pending inputs are preserved

### Requirement: Preparation retry inspects the authoritative original before resealing
The Session SHALL inspect the exact original review under the source, registry and intent gates before a repeat retention. The checked outcome SHALL distinguish absence, pending input, cancellation, accepted receipt and deleted receipt. Unavailable lookup SHALL not mean absence. Pending input SHALL be decrypted with the user-held code and matched to the original review, artifact and ciphertext before publication. A saved original SHALL reconcile without dispatch.

#### Scenario: Before-save retry
- **WHEN** the first retention fails before save and checked inspection finds the exact original absent
- **THEN** explicit retry retains that original review without changing its operation or private destinations

#### Scenario: Lost acknowledgement retry and restart
- **WHEN** the original retention saved and acknowledgement failed
- **THEN** retry and later restart recover the exact protected carrier and ciphertext without resealing or financial dispatch

#### Scenario: Blocked or cancelled original
- **WHEN** inspection is unavailable, the recovery code is wrong, the source access changed, or an original cancellation/deletion marker exists
- **THEN** retry preserves the candidate and never treats that outcome as absence or reuses cancelled authority

### Requirement: Opening a reconciled restore selects its exact destination
A reconciled accepted restore SHALL preserve its original receipt. Explicit Open restored space SHALL publish a current registry read selecting the first exact destination in that receipt. If another book is selected, the Session SHALL use the authoritative registry selection boundary with current source and destination identities. Missing, deleted, foreign or changed destination identities SHALL reject without publishing an unrelated book or replaying financial writes.

#### Scenario: Retry reconciles after a different book is selected
- **WHEN** retention acknowledgement was lost, the original restore was accepted, another book was selected, and preparation retry finds the accepted original
- **THEN** Saved preserves that original receipt and explicit Open restored space selects its exact destination without changing either ledger

#### Scenario: Discard reconciles after a different book is selected
- **WHEN** checked discard finds the accepted original after another book was selected
- **THEN** it reconciles Saved and explicit Open restored space selects the original receipt destination, preserving its identity and both ledgers

#### Scenario: Destination selection fails before save
- **WHEN** explicit Open prepares the exact receipt-destination selection and persistence fails before save
- **THEN** retry submits the same reviewed selection operation, changes registry selection once, and opens that receipt destination without repeating restore or financial writes

#### Scenario: Destination selection acknowledgement is lost
- **WHEN** selection is saved but its first acknowledgement is lost
- **THEN** explicit retry replays the same selection operation and receipt, does not advance registry revision again, and opens the exact restored destination
