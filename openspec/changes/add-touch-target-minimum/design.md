# Design

## Decisions

Take the values from Apple's guidelines: the Accessibility page table gives
44 × 44 pt default and 28 × 28 pt minimum control sizes for iOS and iPadOS, and
the Buttons page states a hit region of at least 44 × 44 pt. Keep one owner for
the rule: `ios-accessibility`. The mockup check A10 links to it and does not
restate the minimum differently.

A glyph can be smaller than its hit region, so the rule applies to the region,
not the drawn symbol. A control between 28 and 44 pt needs a stated reason, which
keeps native compact controls possible without a silent exception.

## Validation

Run the skill verifier, the integrity tests, and the repository gate. Production
TDD does not apply; no app or tool behavior changes.
