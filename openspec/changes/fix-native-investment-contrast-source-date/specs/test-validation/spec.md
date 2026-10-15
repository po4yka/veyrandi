## ADDED Requirements

### Requirement: Captured financial date contrast fixtures
A financial date contrast fixture SHALL capture the accepted displayed source label before exact glyph measurement. It MUST require its semantic identity and nonempty value, and MUST NOT replace an earlier accepted date with a fresh wall-clock day. Existing contrast floors SHALL remain unchanged.

#### Scenario: Measurement crosses midnight
- **WHEN** a saved position date was captured before midnight and its contrast is measured afterward
- **THEN** the fixture measures that accepted displayed date rather than searching for the new current date

#### Scenario: Missing or changed semantic date label
- **WHEN** the date row is unavailable or lacks its expected semantic prefix
- **THEN** the fixture fails before OCR instead of treating another row or the current clock as the source
