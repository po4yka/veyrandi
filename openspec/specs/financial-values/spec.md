# financial-values Specification

## Purpose
Provide exact monetary values, financial days and typed identity for all shared business records.

## Requirements

### Requirement: Checked exact monetary values
The domain SHALL preserve exact decimal values and reject malformed, nonfinite or unrepresentable input and arithmetic. Fiat currency metadata SHALL define entry precision. Currency mismatches MUST fail rather than combine unlike money. Calculated fiat conversion SHALL use half-even rounding and proportional shares SHALL reconcile by largest remainder with stable-ID ties.

#### Scenario: Exact values and finite limits
- **WHEN** a caller parses 0.10 and 0.20 and adds them
- **THEN** the result is exactly 0.30
- **AND** malformed, out-of-range and precision-losing values fail explicitly

#### Scenario: Conversion and allocation
- **WHEN** 1.005 and 1.015 are rounded to two places and EUR 10 is split equally three ways
- **THEN** results are 1.00 and 1.02, and stable recipients receive 3.34, 3.33 and 3.33

### Requirement: Date-only and scoped identity
The domain SHALL use validated Gregorian financial days, independent captured date roles, typed IDs, one-space references and checked revisions. A device-zone change MUST NOT change an existing financial day. Lifecycle metadata SHALL distinguish active, archived and recoverable trash records.

#### Scenario: Invalid day or stale scope
- **WHEN** a caller supplies February 30, a reference from another space, or an overflowing revision
- **THEN** the operation fails without a valid replacement value
