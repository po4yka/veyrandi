## ADDED Requirements

### Requirement: Native budget and goal detail text meets the rendered contrast floor
Budget and goal detail owners SHALL explicitly project financial fact values with semantic primary text and explanatory footnote captions with the canonical generated secondary-label role, preserving exact financial values and hidden variants. Their light-mode ordinary text SHALL meet the current4.5:1 contrast floor.

#### Scenario: Budget detail regular value and caption
- **WHEN** the accepted EUR150 expense-limit detail is opened in light appearance
- **THEN** its exact regular limit value and Expense limit caption pass the native contrast check
- **AND** its period, schedule, dates, hidden projection and accepted limit do not change

#### Scenario: Goal detail regular value and caption
- **WHEN** accepted EUR300 target with fundedEUR0 is opened in light appearance
- **THEN** the target, funded value and meaningful no-cash-assignment caption pass the native contrast check
- **AND** the same accepted goal identity and Core progress remain in effect

#### Scenario: Full Budget system contrast qualification
- **WHEN** the unchanged Budget contrast method reaches its full system audit after the original amount, caption and date checks
- **THEN** the original full audit SHALL pass with every issue unhandled and the original pixel floors unchanged
- **AND** a passing glyph measurement or native edge visual check alone does not complete this qualification

### Requirement: Native Budget bottom edge separates financial text from pinned controls
The Budget detail SHALL use the native hard bottom scroll-edge effect to separate scrolling financial text from pinned bottom tab controls, while preserving the original values, labels, dates, rows, navigation and accessibility leaves.

#### Scenario: Budget rows pass beneath native tabs
- **WHEN** accepted Budget period rows scroll beneath the native bottom tab controls
- **THEN** the native hard edge prevents the observed financial glyph bleed through those controls
- **AND** the native List, tab bar and all original accessibility leaves remain intact
- **AND** the unchanged full system contrast audit remains a separate qualification with every issue unhandled
