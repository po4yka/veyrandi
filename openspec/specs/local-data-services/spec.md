# local-data-services Specification

## Purpose
Define local data services on the device: export, backup, restore, and local source attribution. Keep financial facts exact and private, and give accurate recovery when an outcome is not confirmed.

## Requirements

### Requirement: Hidden local sources remain distinguishable without names or UUIDs
Local-book and export source selection SHALL show distinct localized neutral ordinal labels based on the complete registered descriptor order when hidden. A selected subset SHALL NOT renumber registered books. Visible mode SHALL keep each exact original descriptor name. The label projection SHALL reject duplicate, missing or foreign descriptors and SHALL confer no financial or registry authority.

#### Scenario: Two restored EUR books and one selected source
- **WHEN** two actual private restored books have adversarial same-currency names and the user hides amounts
- **THEN** local-book choices and export toggles have distinct full-registry ordinal labels; changing selected space does not reorder or renumber those choices

#### Scenario: Invalid descriptor lookup
- **WHEN** a duplicate ID/store/location, foreign descriptor or missing SpaceID is supplied
- **THEN** label projection fails closed and does not disclose a raw name or UUID

#### Scenario: Original retained file scope
- **WHEN** the current registry selection or order differs from a retained artifact's source order
- **THEN** hidden file labels follow the immutable original archive source order and never invent historical registry attribution

#### Scenario: Visible originals and accessibility
- **WHEN** the user shows amounts or navigates source controls through accessibility
- **THEN** visible descriptor names remain exact, stable control identifiers distinguish the same source, and the current local book has a selected semantic trait

### Requirement: Empty native export scope stays editable
A person SHALL be able to select a local book after deselecting all export books while disclosure is permitted and the session is idle. Empty scope SHALL disable every creation command. Changing selection SHALL NOT capture or dispatch a file.
#### Scenario: The final book is deselected
- **WHEN** an idle person deselects the final book
- **THEN** the scope switch remains enabled and creation commands remain disabled
- **AND** selecting a book again enables creation without creating a file or changing financial records

### Requirement: Unconfirmed export outcome has an accurate recovery explanation
A native export whose delivery outcome cannot be recorded SHALL explain that file delivery is unconfirmed and direct the person to check the original file. It SHALL NOT claim a permission or lock failure from an outcome-recording failure. It SHALL preserve original artifact identity and bytes and SHALL NOT recapture or deliver automatically.
#### Scenario: Delivery outcome write fails
- **WHEN** outcome retention fails before save or after save with a lost acknowledgment
- **THEN** the UI explains the unconfirmed delivery and retains Check original file
- **AND** original lookup recovers its saved outcome or unknown state without another capture or platform dispatch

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

### Requirement: Private restore review identifies retained backup facts
Before confirmation, the native private restore review SHALL show the captured backup date and each source book's accepted event, trash, draft, pending command review and analysis counts from the immutable archive. These facts SHALL describe retained source history and SHALL NOT imply execution authority or activation. Hidden destination names SHALL have stable neutral ordinals.

#### Scenario: Equal opening balances with different retained contents
- **WHEN** a person reviews a captured archive before private restoration
- **THEN** the review shows capture date and all retained family counts, including zero
- **AND** the facts come from that archive rather than the live financial book

#### Scenario: Hidden multi-book review
- **WHEN** amounts are hidden and the review contains several destinations
- **THEN** each destination has a distinct neutral ordinal without exposing its entered name

### Requirement: Restore review facts meet the normal text contrast floor
Regular text for backup date, counts, currency and opening balance SHALL meet the DESIGN.md4.5:1 normal contrast floor on the actual review surface. These immutable read-only values SHALL remain legible without requiring Increase Contrast.

#### Scenario: Standard light private restore review
- **WHEN** the person reviews a private restore in standard light appearance
- **THEN** regular date, count, currency and opening-balance values meet at least4.5:1 contrast against their surface
