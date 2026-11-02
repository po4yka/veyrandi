## ADDED Requirements
### Requirement: Native subscription facts remain readable
Read-only native subscription values, dates, currency, lifecycle context and necessary explanations SHALL meet the DESIGN.md regular-text4.5:1 contrast floor on their actual rendered canvas. This SHALL preserve exact values, privacy, layout and accepted financial meaning.

#### Scenario: Light paused subscription retains readable exact facts
- **WHEN** a real accepted annual180EUR subscription is paused with normalized15EUR/month and recorded0/scheduled0
- **THEN** each exact value leaf and necessary explanation meets4.5:1 on the light canvas
- **AND** accepted account cash remains500EUR after relaunch

#### Scenario: Hidden and unavailable facts preserve their meaning
- **WHEN** the same facts are hidden, missing or retained in an owner review
- **THEN** existing masked/unavailable/original/proposed meanings and combined identities remain unchanged
- **AND** the read-only foreground remains semantic primary rather than reducing regular text contrast
