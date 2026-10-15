## ADDED Requirements

### Requirement: Exact bounded power-of-ten scaling
Core SHALL provide exact scaling of a retained decimal by a power of ten. The requested shift SHALL be between -255 and 255, and the resulting value SHALL still satisfy the existing 38-significant-digit and -128 through 127 exponent bounds. The operation SHALL use exact coefficient and scale arithmetic, without rounding, binary conversion or a decimal-division fallback. Application ownership percent conversion SHALL use this operation for the exact two-place shift in both directions.

#### Scenario: Retain the smallest supported ownership fraction
- **GIVEN** the exact supported ownership fraction 10 raised to -128
- **WHEN** Application projects it into editable percent and accepts that unchanged percent
- **THEN** the percent is exactly 10 raised to -126 and the original fraction is reproduced exactly

#### Scenario: Keep existing exact decimal bounds
- **WHEN** a caller shifts a 38-significant-digit value, a negative value or zero within supported bounds
- **THEN** the result remains exact
- **AND** a nonzero result below exponent -128, above exponent 127 or an unbounded requested shift fails explicitly
