## ADDED Requirements

### Requirement: SwiftUI is the only design source

Veyrandi screens SHALL be designed, reviewed, and accepted in SwiftUI code. The repository SHALL NOT keep HTML, CSS, or JavaScript screen mockups, and no check SHALL read one. `DESIGN.md`, `docs/design/spec/`, and the OpenSpec specs SHALL state the design rules. SwiftUI previews, snapshot tests, and Simulator captures SHALL give the visual evidence.

#### Scenario: Explore design options for a screen

- **WHEN** a contributor compares design options for a screen
- **THEN** each option is a SwiftUI variant in a preview or an isolated prototype
- **AND** no HTML artifact is made for it

#### Scenario: Review a changed screen

- **WHEN** a reviewer checks a changed screen
- **THEN** the evidence is a SwiftUI preview, a snapshot, or a Simulator capture
- **AND** `DESIGN.md` and the specs are the reference, not an earlier mockup

#### Scenario: Repository check after the removal

- **WHEN** the repository check runs
- **THEN** no screen mockup exists under `docs/design/` and no check or test reads one
- **AND** the image review pages under `artwork/` and `docs/brand-research/` stay, because they are not screen mockups

## MODIFIED Requirements

### Requirement: Financial presentation examples remain exact

Example data, SwiftUI previews, and snapshot fixtures MUST use synthetic examples selected from current financial
contracts. Expected money values SHALL use exact decimal strings or independently
checked values. Binary floating-point calculations SHALL NOT establish financial
correctness. Affected failure, incomplete-data, and hidden states MUST preserve
their contract meaning.

#### Scenario: Transfer with a fee

- **WHEN** an example or a preview shows a same-currency transfer and a fee
- **THEN** principal moves between accounts without becoming income or expense
- **AND** account totals reconcile and expense contains the fee once

#### Scenario: Missing rate or unaccepted proposal

- **WHEN** an example or a preview lacks a required conversion rate or shows a plan, renewal, or AI proposal
- **THEN** a missing rate produces an incomplete combined total
- **AND** an unaccepted intention or proposal leaves the accepted balance unchanged

#### Scenario: Save fails or values are hidden

- **WHEN** an example or a preview represents a failed save or hidden financial presentation
- **THEN** a failed save retains the draft and does not claim a durable financial effect
- **AND** hidden presentation conceals affected amounts and derived financial cues

#### Scenario: Correct a wage-equivalent source

- **WHEN** net pay changes from EUR 3200.00 to EUR 6400.00 for 160 paid hours
- **THEN** a EUR 1600.00 purchase shows 40 work hours and a 0.25 pay multiple (25 percent) consistently in its card, detail, bar, and accessible text
- **AND** missing or nonpositive pay is unavailable, and hidden mode conceals derived values

#### Scenario: Cancel or reject a profile replacement

- **WHEN** a user opens replacement of an active API profile and cancels or submits an invalid replacement
- **THEN** the previous profile and route remain active without exposing its credential
- **AND** a valid confirmed replacement changes the profile once

#### Scenario: Search current and historical records

- **WHEN** a user searches a saved note, payee, tag, category, original currency amount, or either transfer amount with a date filter
- **THEN** matching accessible records from the selected date scope appear and open their details
- **AND** hidden mode disables amount matching, and unrelated spaces remain excluded

## REMOVED Requirements

### Requirement: Project routing for HTML artifacts

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Native handoff separates design from acceptance

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup device chrome follows one measured profile

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockups review Liquid Glass states and fidelity

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup tab bar follows the native iOS 27 tab bar

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Failed validation retains its first diagnostic result

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Ask AI progress line gathers what was established

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Draft tag gives way to the provenance footer

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Ask AI answers state their provenance

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Ask AI composer takes a spoken question

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup shader-effect examples follow the state-bound motion contract

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup processing uses the reference library within an offline workflow

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup document runs show the scan sweep

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup AI mark is the Thinking Orb

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Current-space mockup record journeys

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Ask AI suggestions come from the scope

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Ask AI runs entry is a lead link

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup review request opens with a data envelope

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup AI route facts and Apply motion

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Voice sheet is a stage with heard highlights

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup states the route promise once per surface

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup AI runs share one processing indicator

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Browser checks own their profiles and process lifetime

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup geometry uses a verified pinned test runtime

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Ask AI answers cite claims with chips and keep the share strip in Evidence

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Ask AI citation rows and Evidence sheet

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Voice transcript phase has a header row and one path caption

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup Voice transcript keeps its other captions and layouts

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup review summary is a summary sentence

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.

### Requirement: Mockup review summary counts and card styles

**Reason**: The HTML mockups are retired by `retire-html-mockups`. SwiftUI code is the only design source, so this requirement no longer has a subject.

**Migration**: Native behavior stays in its owning capability (for example `analysis-services`, `processing-indicators`, `app-shell`) and in `DESIGN.md`. Screen work follows the requirement "SwiftUI is the only design source". Git history keeps the old text.
