## ADDED Requirements

### Requirement: Host card text recognition preserves rendered evidence

Host card checks SHALL recognize actual rendered images and full-resolution line crops with a fixed recognition revision, fixture language, and accurate recognition. They MUST preserve all expected, forbidden, geometry, and narrow-layout assertions. Missing supported compute selection and recognition errors MUST fail without retry, fallback, or skipped assertions.

#### Scenario: Read a complete rendered card

- **WHEN** an English or Russian host card fixture is rendered
- **THEN** text recognition checks the actual image and its expanded line crops
- **AND** the existing exact-value, hidden-disclosure, and image-edge assertions run

#### Scenario: Recognition cannot run

- **WHEN** a required compute selection is unavailable or ambiguous, or recognition throws
- **THEN** the test fails with the error rather than substituting expected text or reporting success

#### Scenario: Narrow card retains its sentence

- **WHEN** the long category fixture renders at the existing narrow and wide widths
- **THEN** the original whole-sentence, exact amount, and relative-height assertions remain enforced
