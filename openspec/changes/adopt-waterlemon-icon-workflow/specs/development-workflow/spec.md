## ADDED Requirements

### Requirement: Project icon skill preserves intent and design

The repository SHALL expose one `ios-app-icons` skill with all 24 Waterlemon styles,
illustration and app-icon modes, and current Veyrandi design rules. Linepop SHALL
remain the illustration fallback. App-icon styles SHALL be selected from the
identity brief rather than assigned automatically. Subject and palette choices
SHALL survive style selection.
In-app illustrations SHALL remain flat; app-icon concepts MAY use purposeful
material, lighting, texture, and depth. Production source layers SHALL distinguish
inherent artwork treatment from effects supplied by the native renderer. Harbor
and sparse sticker presentation SHALL remain application design defaults.

#### Scenario: Select a material style
- **WHEN** a contributor selects a style based on gloss, texture, or glass
- **THEN** its reference explains a distinct material recipe for app icons and a flat illustration adaptation
- **AND** requested subject anatomy and palette roles remain intact

### Requirement: Icon exports identify and validate their source

The exporter MUST require an explicit PNG source and SHALL never discover a
global latest image. It MUST decode and validate a square image of at least 1024 pixels, preserve alpha,
and produce a 1024-pixel PNG, small previews, and a technical manifest in a unique
directory. Names SHALL preserve Unicode safely and input text SHALL remain data.
The CLI SHALL emit its completed artifact path as UTF-8 even under an ASCII locale.
App-icon exports MUST require an explicit style rather than infer one from target.
An explicit custom style SHALL identify a noncatalog direction without assigning
an unrelated profile; its concrete treatment SHALL remain in the prompt handoff.

#### Scenario: Export an explicit image
- **WHEN** a valid square PNG is supplied while unrelated newer images exist
- **THEN** the output derives only from the supplied image and records its hash
- **AND** existing files remain unchanged, including under concurrent exports

#### Scenario: Reject invalid input or failed conversion
- **WHEN** a source is missing, corrupt, not PNG, nonsquare, smaller than 1024 pixels, or conversion fails
- **THEN** the command fails without publishing a completed artifact
- **AND** missing conversion tools fail explicitly

#### Scenario: App-icon style is unspecified
- **WHEN** an app-icon export omits --style
- **THEN** it fails with an actionable explicit-style message before creating output
- **AND** illustration exports without --style retain the Linepop default

#### Scenario: Export a noncatalog graphic direction
- **WHEN** an app-icon source uses a custom graphic treatment and --style custom
- **THEN** the exporter preserves custom as the intended style in its manifest
- **AND** it does not relabel the source as a catalog profile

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
and recommend a qualifying direction with reasons. Counts SHALL remain adjustable,
not mandatory quotas; no qualifying candidate SHALL mean no winner. Selection SHALL preserve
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

### Requirement: Reference-backed art direction precedes finish

The skill SHALL translate relevant application evidence and supplied references
into ranked visual priorities and concrete symbol, material, composition, and
background choices. It SHALL carry suitable reference images into a supported
generation input with explicit roles, preserving privacy and source identity.
Open exploration SHALL compare distinct graphic constructions and actual small
one-color studies before material refinement. Fixed edits and review-only requests
SHALL retain their narrower scope.

#### Scenario: Supplied references guide generation
- **WHEN** the user supplies visual references for open icon exploration
- **THEN** the brief identifies what to transfer and which marks remain reference-only
- **AND** usable selected references are passed as visual inputs, or an input limitation is disclosed
- **AND** UI palette defaults do not silently constrain the entire launcher concept batch

#### Scenario: Graphic studies do not qualify
- **WHEN** no actual graphic study meets identity, small-size readability, and distinction criteria
- **THEN** the skill rejects the batch before finish or winner selection
- **AND** any replacement round stays within the authorized brief and stated generation budget

### Requirement: Icon comparison measures the intended artwork

Comparison SHALL inspect the complete tile, optical weight, and intended small
sizes using actual candidate pixels. One-color evidence SHALL use authored
geometry, verified foreground alpha, or inspected separately authored studies;
threshold artifacts SHALL NOT establish silhouette correctness. Surround tests,
artwork appearance variants, and observed native rendering SHALL be distinguished.

#### Scenario: Opaque pale tile on a dark surround
- **WHEN** the same opaque pale candidate is displayed on a dark background
- **THEN** the result is identified as a surround test rather than a Dark appearance
- **AND** unobserved native mask and appearance checks remain gaps

#### Scenario: Repair targets a fundamental defect
- **WHEN** the failing criterion concerns the concept, composition, or material strategy
- **THEN** the skill revisits that decision instead of preserving it as a repair invariant
- **AND** local repairs preserve verified strengths and are retained only for observed benefit at intended size
