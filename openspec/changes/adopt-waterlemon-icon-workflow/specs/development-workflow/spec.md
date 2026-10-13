## ADDED Requirements

### Requirement: Project icon skill preserves intent and design

The repository SHALL expose one icon skill with all 24 Waterlemon styles,
illustration and app-icon modes, and current Veyrandi design rules. Linepop for
illustrations and Nimble for app icons SHALL be fallbacks after
identity discovery. Subject and palette choices SHALL survive style selection.
In-app illustrations SHALL remain flat; app-icon concepts MAY use purposeful
material, lighting, texture, and depth. Production source layers SHALL distinguish
inherent artwork treatment from effects supplied by the native renderer. The
default palette of the color token source and sparse sticker presentation SHALL
remain application design defaults.

#### Scenario: Select a material style
- **WHEN** a contributor selects a style based on gloss, texture, or glass
- **THEN** its reference explains a distinct material recipe for app icons and a flat illustration adaptation
- **AND** requested subject anatomy and palette roles remain intact

### Requirement: Icon exports identify and validate their source

The exporter MUST require an explicit PNG source and SHALL never discover a
global latest image. It MUST decode and validate a square image, preserve alpha,
and produce a 1024-pixel PNG, small previews, and a technical manifest in a unique
directory. Names SHALL preserve Unicode safely and input text SHALL remain data.

#### Scenario: Export an explicit image
- **WHEN** a valid square PNG is supplied while unrelated newer images exist
- **THEN** the output derives only from the supplied image and records its hash
- **AND** existing files remain unchanged, including under concurrent exports

#### Scenario: Export Unicode names with an ASCII process environment
- **WHEN** a valid source and Unicode subject are supplied with an ASCII locale or stdout encoding
- **THEN** export succeeds and returns the artifact path as UTF-8
- **AND** the manifest preserves the subject as UTF-8

#### Scenario: Reject invalid input or failed conversion
- **WHEN** a source is missing, corrupt, not PNG, nonsquare, or conversion fails
- **THEN** the command fails without publishing a completed artifact
- **AND** missing conversion tools fail explicitly

### Requirement: Archived skill sources remain verifiable

Skill validation SHALL accept archive sources with a filename, version, and
SHA-256, a nonempty recorded license status, and the existing per-file and tree
hashes. An archive with unstated terms SHALL record `NOASSERTION`. Existing
source-type checks SHALL remain active.

#### Scenario: Validate an archive source
- **WHEN** a locked archive skill has valid source metadata and matching content
- **THEN** validation passes without requiring a license file for that source type
- **AND** malformed metadata or modified content fails validation

#### Scenario: Reject absent license provenance
- **WHEN** an archive source has absent, blank, or non-string license metadata
- **THEN** validation fails without requiring a separate license file

### Requirement: Icon quality needs observed visual evidence

The skill MUST require rendered review after technical export and limit repairs
to two targeted attempts. Its app-icon workflow SHALL use a real editable Icon
Composer document when editable preparation is in scope, support iOS 27 controls,
and inspect iOS 26 previews without
raising the app deployment floor. Import folders and previews SHALL not be
reported as editable documents or as production integration.

#### Scenario: Complete icon exploration
- **WHEN** a contributor prepares an editable temporary app-icon document
- **THEN** the document is saved, reopened, and inspected in default, dark, clear,
  and tinted appearances at small sizes
- **AND** absent tools or unobserved checks remain explicit gaps

### Requirement: Icon concepts follow application identity discovery

Before new artwork generation the skill SHALL derive a brief from the application
purpose, audience, value, differentiation, voice, visual identity, and relevant
source assets. It SHALL distinguish confirmed facts, assumptions, and consequential
unknowns, preserving explicit user choices and avoiding disclosure of private data.

#### Scenario: Begin an unspecified app icon
- **WHEN** a request names an application without prescribing an icon concept
- **THEN** the skill inspects its current identity sources and relevant visual assets
- **AND** explains how the brief informs symbol, material, and composition before generation

#### Scenario: Refine a specified concept
- **WHEN** the user specifies a single concept, edit, or review
- **THEN** discovery and exploration stay proportional to that scope
- **AND** a review-only request generates no new artwork

### Requirement: Candidate selection uses observed comparisons

For an open icon exploration the skill SHALL generate genuinely different
concepts, compare actual outputs under matched conditions, shortlist candidates,
and recommend a direction with reasons. Three initial concepts and two finalists
SHALL be adjustable defaults, not mandatory quotas. Selection SHALL preserve
human choice when reserved and SHALL distinguish recommendation from approval.

#### Scenario: Compare and refine candidates
- **WHEN** initial candidate renders are available
- **THEN** the skill compares identity fit, silhouette, small-size recognition,
  distinctiveness, material coherence, and appearance resilience
- **AND** retains traceable candidate sources and targeted refinements
- **AND** missing renders or unobserved appearances remain explicit gaps

#### Scenario: Prepare the selected material concept
- **WHEN** a rendered app-icon concept is selected for editable preparation
- **THEN** its source layers separate authored material from native presentation effects
- **AND** a concept image or import folder is not reported as an editable native document
