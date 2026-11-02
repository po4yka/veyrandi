## ADDED Requirements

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
