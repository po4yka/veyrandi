## ADDED Requirements

### Requirement: Native Budget contrast viewport

The Budget contrast fixture SHALL select the complete original period heading nearest the viewport center before bounded positioning. It SHALL preserve exact amount, complete caption and date glyph measurements, their existing contrast floors, and the unfiltered system contrast audit. Any system finding SHALL remain a failed check.

#### Scenario: A readable period heading is already visible

- **WHEN** a complete Budget period heading is already inside the fixture's clear central viewport
- **THEN** the fixture measures that original heading without scrolling another heading into its place
- **AND** the full system contrast audit remains enforced without handled issues

#### Scenario: Bounded positioning cannot complete

- **WHEN** native scrolling cannot place the selected complete heading inside the clear viewport
- **THEN** the fixture fails its unchanged containment assertion
- **AND** it does not lower the contrast floor or hide an accessibility leaf

#### Scenario: A later detail row crosses the audit window edge

- **WHEN** the selected original heading is clear but another detail text frame straddles the window or native chrome edge
- **THEN** the fixture derives a native scroll displacement from the actual text and chrome frames
- **AND** within the same maximum of ten positioning movements it retains the amount, caption and selected heading in clear content and obtains complete window-intersecting text frames
- **AND** it runs the original full contrast audit once, without filtering issues or hiding any accessibility leaf
- **AND** a failed geometry condition remains a failed test and is not credited as an audit result

#### Scenario: Native touch travel produces no content movement

- **WHEN** a positioning gesture leaves the selected heading and required-fact frames unchanged in the same window and content bounds, with the next intent in the same direction
- **THEN** the fixture adds the prior unrecognized physical travel to its next request within the existing bound
- **AND** it resets the carry after actual movement, direction change or coordinate-space change
- **AND** it selects the widest feasible interval in the existing negative-first policy and checks actual complete geometry after each movement
- **AND** all ten-movement, pixel-floor and unfiltered audit requirements remain unchanged
