## ADDED Requirements

### Requirement: Host card text recognition preserves rendered evidence

Host card checks SHALL recognize actual rendered images and full-resolution line crops using the fixture language and accurate recognition. They MUST preserve all expected, forbidden, geometry, and narrow-layout assertions. Recognition errors MUST fail without retry, fallback, substituted text, or skipped assertions. This contract does not mandate the withdrawn modern API migration.

#### Scenario: Read a complete rendered card

- **WHEN** an English or Russian host card fixture is rendered
- **THEN** text recognition checks the actual image and its expanded line crops
- **AND** the original exact-value, hidden-disclosure, and strict image-edge assertions run

#### Scenario: Recognition cannot run

- **WHEN** recognition throws
- **THEN** the test fails with that error instead of substituting expected text or reporting success

#### Scenario: Narrow card retains its sentence

- **WHEN** the long category fixture renders at the original narrow and wide widths
- **THEN** the original whole-sentence, exact amount, and relative-height assertions remain enforced

#### Scenario: Optional export is not normal host acceptance

- **WHEN** filtered checks pass with image export enabled but normal no-export checks fail
- **THEN** evidence identifies the conditional pass and retains the normal failure
- **AND** the host recognition fix remains open
