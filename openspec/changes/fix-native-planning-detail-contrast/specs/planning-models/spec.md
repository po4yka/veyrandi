## ADDED Requirements

### Requirement: Native budget and goal detail text meets the rendered contrast floor
Budget and goal detail owners SHALL explicitly project financial fact values with semantic primary text and explanatory footnote captions with the canonical generated secondary-label role, preserving exact financial values and hidden variants. Their light-mode ordinary text SHALL meet the current4.5:1 contrast floor.

#### Scenario: Budget detail regular value and caption
- **WHEN** the accepted EUR150 expense-limit detail is opened in light appearance
- **THEN** its exact regular limit value and Expense limit caption pass the native contrast check
- **AND** its period, schedule, dates, hidden projection and accepted limit do not change

#### Scenario: Budget detail native hard edge in ordinary Dark appearance
- **WHEN** the same fresh accepted EUR150 expense-limit fixture is opened on iPhone or iPad after actual native Settings selects Dark
- **THEN** the original amount canvas must be observed as dark before review
- **AND** the exact limit, complete Expense limit caption and original period header remain clear under the unchanged bounded native geometry checks
- **AND** the complete system contrast audit retains every original finding and screenshot under the same narrow conditional-adjudication requirement as ordinary Light; every noncandidate remains unhandled
- **AND** full original screenshots and hierarchy support visual review of the native hard edge, original values and pinned tab controls
- **AND** every admitted Dark leaf requires the same exact native value proof and own reported-label proof after the separately qualified polarity correction; ordinary Light/Dark evidence does not claim native Increase Contrast qualification
- **AND** the original native system appearance is restored

#### Scenario: Goal detail regular value and caption
- **WHEN** accepted EUR300 target with fundedEUR0 is opened in light appearance
- **THEN** the target, funded value and meaningful no-cash-assignment caption pass the native contrast check
- **AND** the same accepted goal identity and Core progress remain in effect

#### Scenario: Full Budget system contrast qualification
- **WHEN** the unchanged Budget contrast method reaches its full system audit after the original amount, caption and date checks
- **THEN** the full audit SHALL enforce all findings under the conditional-adjudication requirement below, with the original pixel floors unchanged
- **AND** a passing glyph measurement or native edge visual check alone does not complete this qualification

### Requirement: Native Budget bottom edge separates financial text from pinned controls
The Budget detail SHALL use the native hard bottom scroll-edge effect to separate scrolling financial text from pinned bottom tab controls, while preserving the original values, labels, dates, rows, navigation and accessibility leaves.

#### Scenario: Budget rows pass beneath native tabs
- **WHEN** accepted Budget period rows scroll beneath the native bottom tab controls
- **THEN** the native hard edge prevents the observed financial glyph bleed through those controls
- **AND** the native List, tab bar and all original accessibility leaves remain intact
- **AND** the full system contrast audit remains a separate qualification under the conditional-adjudication requirement below


### Requirement: Conditional adjudication of an occluded native Budget financial leaf
The complete system contrast audit SHALL run once and retain every original finding, associated element or nil, full hierarchy and original pixels. Under this financial-text requirement, only a finite, nonempty financial metric label or value leaf wholly occluded by the actual native bottom tab bar MAY be conditionally handled. The separate owner-approved visible Edit requirement below is the only additional boundary. Admission SHALL require a unique retained period UUID, metric label/value identity, exact associated leaf and native row/header ownership. It SHALL additionally match the expected numeric value for that metric from the original accepted fresh Budget fixture; hidden, unavailable, nil or unknown values SHALL remain ineligible. The reported suffix SHALL select its own exact frame and expected text. A metric label alone SHALL NOT establish financial eligibility.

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
- **WHEN** a financial finding is visible, partially occluded, nil-associated, non-contrast, unidentified, ambiguous or mismatched to its retained financial row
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


### Requirement: Budget native audit cleanup survives test aborts
The Budget tests SHALL register appearance cleanup before changing the appearance. Native VoiceOver traversal SHALL both restore on ordinary scope exit before caller appearance restoration and register fallback cleanup before enabling VoiceOver. Repeated restoration SHALL retain the original state and SHALL NOT change it again after successful verification.

#### Scenario: Native audit stops before normal scope cleanup
- **WHEN** XCTest stops a Budget audit before its ordinary Swift cleanup runs
- **THEN** registered cleanup remains responsible for original VoiceOver and appearance restoration
- **AND** original cleanup failures remain test failures


### Requirement: Conditional proof for the visible Budget Edit on the approved profile
Only the ordinary-text English Dark Budget detail on the qualified 13-inch M5 iPad Simulator with iOS 27 MAY provisionally handle a contrast finding on its unique enabled, hittable Button `native.budget.edit` with exact label `Edit`. Its finite nonempty original issue frame SHALL exactly match the observed Button, lie completely inside the app window and the actual Budget navigation bar, and be clear of sibling controls. The selected original Budget row SHALL be unique and bind its retained UUID, title, original EUR150 limit and schedule before the detail opens. The complete original audit SHALL run once and retain every issue, original hierarchy and original pixels. All existing financial admission and revalidation requirements remain unchanged.

#### Scenario: The exact reported native Edit receives complete positive proof
- **WHEN** the approved profile reports that exact identified visible Edit contrast finding
- **THEN** only that finding may become provisional; duplicate reports, nil elements, wrong identities or element types, other issue types and unsupported profiles remain unhandled
- **AND** every original financial finding completes its unchanged native VoiceOver, exact glyph and complete visible-row proof before any Edit mutation
- **AND** exact native OCR of the original reported Edit pixels and the unchanged polarity-qualified glyph algorithm prove at least 4.5:1
- **AND** a centered physical 44 by 44 point square lies inside the actual window and native navigation bar and clear of other controls
- **AND** each of its four distinct inner-corner taps opens the same native Budget editor; native Cancel and explicit discard return to the unchanged original facts and the unique original Budget row UUID each time
- **AND** a fresh public VoiceOver selection produces exactly normalized `Edit Button` speech after a distinct observed non-Edit anchor; actual native VO activation opens that same original editor without a direct-tap fallback
- **AND** the editor retains the original name, EUR currency, limit and complete schedule
- **AND** native input makes one known limit correction, Save acknowledges the exact corrected values, and process relaunch reopens the same unique original Budget UUID with the corrected limit and unchanged name, currency, schedule and dates
- **AND** every provisional ID needs complete proof and successful original VoiceOver restoration before appearance restoration; both lexical and registered cleanup remain required

#### Scenario: Physical or semantic proof is missing
- **WHEN** any inner corner misses, another control activates, the editor is premature or missing, speech is wrong or stale, the Budget changes, any original fact is missing, Save or persistence is not acknowledged, cleanup fails, or the original glyph floor fails
- **THEN** the whole test fails and retains the original SDK finding and failed proof
- **AND** AX height 36 alone is neither proof of a physical 44 point target nor proof of a production defect
- **AND** no style, font, native layout, original financial policy, timeout, runtime-warning gate or contrast floor is changed to pass
- **AND** any actual missed physical corner requires a separately reviewed production target correction, not weaker assertions

#### Scenario: A finding is outside the separately approved visible Edit boundary
- **WHEN** the issue is visible on another control, partially visible, nil-associated, duplicated, unidentified, non-contrast, or outside ordinary English Dark M5/iOS27
- **THEN** it remains unhandled unless it independently meets the unchanged tab-occluded financial-text requirement
- **AND** a conditional result is never described as an all-issues-unhandled SDK pass or proof of a platform defect


#### Scenario: The profile matches the retained 13-inch device
- **WHEN** the original visible Edit finding is evaluated on the ordinary English Dark iPad17,4 Simulator with iOS27, scale2 and actual window1032×1376
- **THEN** the exact profile may qualify only if every other unchanged admission and positive-proof condition also passes
- **AND** iPad17,2, an11-inch window, or any other model/window tuple remains unhandled
