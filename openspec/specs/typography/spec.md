# typography Specification

## Purpose
Provide the selected product typeface on iPhone and iPad while preserving native
text scaling, readable content, and operation without a network connection.

## Requirements

### Requirement: Local Geist content

Hero figures and summary sentences SHALL use locally bundled Geist: a hero figure
uses Geist Bold, a summary sentence uses Geist SemiBold, and summary chip text uses
Geist Medium. Other product content, including the home empty-state title and
description, SHALL use the system font with semantic text styles. Regular, Medium,
SemiBold, and Bold SHALL be available without a network request. The original
license SHALL ship with the font resources.

#### Scenario: Open the home screen offline

- **WHEN** the app opens without a network connection
- **THEN** the home title and description use the system font
- **AND** all four Geist weights and the original license are bundled

#### Scenario: Display text

- **WHEN** a hero figure or a summary sentence is composed
- **THEN** it uses the matching Geist face from the installed resources
- **AND** the face scales with its native text style

### Requirement: Semantic text scaling

Every product text style SHALL scale with its native semantic text style and keep
the weight of that style. Product text SHALL wrap at large accessibility sizes.
System navigation and symbols SHALL retain native behavior. Unsupported glyphs
SHALL use native text fallback rather than missing-character boxes where a system
glyph is available.

#### Scenario: Largest accessibility size

- **WHEN** the home renders at the largest accessibility text size
- **THEN** the full empty-state title remains readable and the text scales

#### Scenario: Cyrillic content

- **WHEN** a hero figure or a summary sentence contains Cyrillic text
- **THEN** the bundled Geist font supplies its Cyrillic glyphs

#### Scenario: Repeated presentation

- **WHEN** a product screen renders repeatedly
- **THEN** font registration remains valid and text stays visible

### Requirement: Resilient font registration
The product SHALL register every bundled font face, and a face that is already registered SHALL count as available. It SHALL NOT stop at the first face that fails to register. A missing resource bundle SHALL leave the system font in use and SHALL NOT end the process.

#### Scenario: Face registered by another component
- **WHEN** one Geist face is already registered in the process
- **THEN** registration still makes all four faces available and display styles use Geist

#### Scenario: Missing resource bundle
- **WHEN** the UI resource bundle is absent from the host
- **THEN** a display style falls back to the system font and the process keeps running
