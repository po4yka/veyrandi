## ADDED Requirements

### Requirement: Native Budget contrast viewport

The Budget contrast fixture SHALL select the complete original period heading nearest the viewport center before bounded positioning. It SHALL preserve exact amount, complete caption and date glyph measurements, their existing contrast floors, and the complete system contrast audit. Every finding SHALL remain a failed check unless its complete conditional-adjudication requirement below is proved.

#### Scenario: A readable period heading is already visible

- **WHEN** a complete Budget period heading is already inside the fixture's clear central viewport
- **THEN** the fixture measures that original heading without scrolling another heading into its place
- **AND** the full system contrast audit retains every finding and enforces the conditional-adjudication requirement below

#### Scenario: Bounded positioning cannot complete

- **WHEN** native scrolling cannot place the selected complete heading inside the clear viewport
- **THEN** the fixture fails its unchanged containment assertion
- **AND** it does not lower the contrast floor or hide an accessibility leaf

#### Scenario: A later detail row crosses the audit window edge

- **WHEN** the selected original heading is clear but another detail text frame straddles the window or native chrome edge
- **THEN** the fixture derives a native scroll displacement from the actual text and chrome frames
- **AND** within the same maximum of ten positioning movements it retains the amount, caption and selected heading in clear content and obtains complete window-intersecting text frames
- **AND** it runs the complete contrast audit once, without hiding any accessibility leaf; only the conditional-adjudication requirement below permits provisional handling
- **AND** a failed geometry condition remains a failed test and is not credited as an audit result

#### Scenario: Native touch travel produces no content movement

- **WHEN** a positioning gesture leaves the selected heading and required-fact frames unchanged in the same window and content bounds, with the next intent in the same direction
- **THEN** the fixture adds the prior unrecognized physical travel to its next request within the existing bound
- **AND** it resets the carry after actual movement, direction change or coordinate-space change
- **AND** it selects the widest feasible interval in the existing negative-first policy and checks actual complete geometry after each movement
- **AND** the ten-movement bound, original pixel floors and complete issue retention remain unchanged


### Requirement: Conditional adjudication of an occluded native Budget financial leaf
The complete system contrast audit SHALL run once and retain every original finding, associated element or nil, full hierarchy and original pixels. Only a finite, nonempty financial metric label or value leaf wholly occluded by the actual native bottom tab bar MAY be conditionally handled. Admission SHALL require a unique retained period UUID, metric label/value identity, exact associated leaf and native row/header ownership. It SHALL additionally match the expected numeric value for that metric from the original accepted fresh Budget fixture; hidden, unavailable, nil or unknown values SHALL remain ineligible. The reported suffix SHALL select its own exact frame and expected text. A metric label alone SHALL NOT establish financial eligibility.

#### Scenario: An occluded financial label or value receives positive native revalidation
- **WHEN** an associated contrast finding exactly matches one identified financial metric label or value completely inside the native tab-bar frame
- **THEN** the handler may record that identity as a provisional candidate
- **AND** the test uses actual public VoiceOver from one already visible original header, with no later target tap or drag and at most forty forward steps
- **AND** actual period-header, metric-label and exact-value speech proves that same period and row
- **AND** the system reveals the complete same row, label and value clear of native chrome
- **AND** the unchanged NativeExactValuePixels exact-value OCR and polarity-qualified contrast algorithm always prove at least4.5:1 on the same visible value glyph
- **AND** the test additionally uses exact native label OCR and the polarity-qualified contrast algorithm to prove at least4.5:1 for every admitted label
- **AND** only completion of every admitted candidate qualifies this conditional boundary; handler admission alone never passes
- **AND** the original VoiceOver state is restored before returning to the caller and before app termination on success or failure

#### Scenario: Multiple reported leaves belong to one financial row
- **WHEN** separate label and value findings refer to the same retained period and metric
- **THEN** traversal may visit that canonical row once but each reported ID remains a separate admitted finding
- **AND** every admitted leaf's original identity and required glyph proof must be revalidated before any finding in that row is marked verified
- **AND** missing label proof, missing value proof or incomplete reported-ID coverage fails the whole test

#### Scenario: A known unreported financial row occurs before an admitted row
- **WHEN** actual VoiceOver encounters another financial metric in the already identified period before an admitted row
- **THEN** only exact metric-label and expected-value speech may preserve that period through the unreported row
- **AND** current native observations must bind a unique canonical period, metric, header, row, label and value to the original fixture's expected numeric value, with the complete row and both leaves visible clear of native chrome
- **AND** the value step must recheck that same unique binding, expected text, window, viewport and tab bar
- **AND** the unreported row never counts as an admitted finding or verified proof and never bypasses any admitted leaf's own native VoiceOver, OCR or4.5:1 glyph proof
- **AND** unknown or mismatched speech, a wrong period, a duplicate, incomplete or lost binding invalidates the active period and pending row
- **AND** a visible or partial audit finding still remains ineligible for conditional handling

#### Scenario: A finding is outside the narrow admission boundary
- **WHEN** a finding is visible, partially occluded, nil-associated, non-contrast, unidentified, ambiguous or mismatched to its retained financial row
- **THEN** it remains unhandled and the original SDK failure remains a failed test
- **AND** no accessibility leaf, native tab bar, color role, original glyph floor or issue is hidden or removed

#### Scenario: Revalidation does not complete
- **WHEN** native speech, stable identity, complete visible geometry, supported VoiceOver access, exact OCR or the glyph floor cannot be proved for any admitted candidate
- **THEN** the whole test fails and retains the original issue and failed revalidation evidence
- **AND** the result is never described as the original all-issues-unhandled SDK audit passing


### Requirement: Native glyph contrast measurement supports either foreground polarity
NativeExactValuePixels SHALL retain exact native OCR, sRGB RGBA conversion, luminance, dominant-background selection, most-frequent eligible glyph-core selection, the12-pixel opaque core requirement and the ordinary-text4.5:1 floor. Eligible foreground cores SHALL differ in luminance from that background by more than0.05 in either direction. The ratio SHALL be (max(foreground,background)+0.05)/(min(foreground,background)+0.05). This measurement correction SHALL NOT normalize failed native audits into success.

#### Scenario: Synthetic opposite-polarity controls
- **WHEN** the native helper reads opaque sRGB black-on-white and white-on-black cores containing at least12 identical glyph pixels
- **THEN** both ratios equal21:1
- **AND** the same known low-contrast gray pair in both directions remains below4.5:1
- **AND** the synthetic controls are not installed-app or VoiceOver proof

#### Scenario: Existing ordinary Light readings remain unchanged
- **WHEN** the corrected helper measures the original retained Light Budget value, complete caption and date glyphs
- **THEN** original foreground candidate selection and measured ratios remain unchanged
- **AND** every original floor and failed-audit outcome remains enforced
