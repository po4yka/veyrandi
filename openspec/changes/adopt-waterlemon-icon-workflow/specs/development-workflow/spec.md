## ADDED Requirements

### Requirement: Project icon skill preserves intent and design

The repository SHALL expose one `ios-app-icons` skill with all 24 Waterlemon styles,
illustration and app-icon modes, and current Veyrandi design rules. Defaults
SHALL be Linepop for illustrations and Nimble for app icons. Subject and palette
choices SHALL survive style adaptation. Artwork SHALL use solid shapes and
colors; Harbor and sparse sticker presentation SHALL be design defaults.

#### Scenario: Select a material style
- **WHEN** a contributor selects a style based on gloss, texture, or glass
- **THEN** its reference explains the flat adaptation and retains its shape character
- **AND** requested subject anatomy and palette roles remain intact

### Requirement: Icon exports identify and validate their source

The exporter MUST require an explicit PNG source and SHALL never discover a
global latest image. It MUST decode and validate a square image of at least 1024 pixels, preserve alpha,
and produce a 1024-pixel PNG, small previews, and a technical manifest in a unique
directory. Names SHALL preserve Unicode safely and input text SHALL remain data.

#### Scenario: Export an explicit image
- **WHEN** a valid square PNG is supplied while unrelated newer images exist
- **THEN** the output derives only from the supplied image and records its hash
- **AND** existing files remain unchanged, including under concurrent exports

#### Scenario: Reject invalid input or failed conversion
- **WHEN** a source is missing, corrupt, not PNG, nonsquare, smaller than 1024 pixels, or conversion fails
- **THEN** the command fails without publishing a completed artifact
- **AND** missing conversion tools fail explicitly

### Requirement: Archived skill sources remain verifiable

Skill validation SHALL accept archive sources with a filename, version, and
SHA-256 plus the existing per-file and tree hashes. Each archive entry SHALL
record a license value; SPDX `NOASSERTION` records an archive that states none. Existing source-type checks
SHALL remain active.

#### Scenario: Validate an archive source
- **WHEN** a locked archive skill has valid source metadata and matching content
- **THEN** validation passes without requiring a LICENSE file for that source type,
  but it requires the recorded license value
- **AND** malformed metadata, a missing license value, or modified content fails validation

### Requirement: Icon quality needs observed visual evidence

The skill MUST require rendered review after technical export and limit repairs
to two targeted attempts. Its app-icon workflow SHALL use a real editable Icon
Composer document, support iOS 27 controls, and inspect iOS 26 previews without
raising the app deployment floor. Import folders and previews SHALL not be
reported as editable documents or as production integration.

#### Scenario: Complete icon exploration
- **WHEN** a contributor creates temporary app-icon artwork
- **THEN** the document is saved, reopened, and inspected in default, dark, clear,
  and tinted appearances at small sizes
- **AND** absent tools or unobserved checks remain explicit gaps
