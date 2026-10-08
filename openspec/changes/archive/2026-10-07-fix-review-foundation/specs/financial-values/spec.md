## ADDED Requirements

### Requirement: Bounded exact decimal arithmetic
The domain SHALL accept a decimal only when it has at most 38 significant digits and its power-of-ten exponent is from -128 through 127. Addition, subtraction and multiplication SHALL return the exact result or fail explicitly. They MUST NOT round, wrap an exponent or drop a digit. Division by zero SHALL fail as an invalid value named "division by zero". Equal decimals SHALL have equal hash values, and the hash SHALL use the full value, not an approximation.

#### Scenario: Subtraction that needs more than 38 digits
- **WHEN** a caller subtracts 0.001 from 1000000000000000000000000000000000000000
- **THEN** the operation fails with a precision loss
- **AND** adding 0.001 to the same value fails the same way

#### Scenario: Multiplication that needs more than 38 digits
- **WHEN** a caller multiplies 12345678901234567890123 by 1234567890123456789
- **THEN** the operation fails with a precision loss and returns no rounded value

#### Scenario: Exponent below the supported range
- **WHEN** a caller multiplies 1e-65 (written with 65 fractional digits) by itself
- **THEN** the operation fails with a range error and returns no value
- **AND** multiplying that value by 1e65 returns exactly 1

#### Scenario: Input above the significant digit limit
- **WHEN** a caller parses 340282366920938463463374607431768211455
- **THEN** parsing fails with a precision loss
- **AND** the 38-digit value 99999999999999999999999999999999999999 parses and equals itself after a round trip

#### Scenario: Division by zero
- **WHEN** a caller divides 1 by 0
- **THEN** the operation fails as an invalid value named "division by zero"

#### Scenario: Hash uses the full value
- **WHEN** two 38-digit values differ only in the last digit
- **THEN** they are not equal and their hash values differ
- **AND** 1.50 and 1.5 are equal and have equal hash values

### Requirement: Pinned fiat currency catalog
The domain SHALL accept a currency only from a fiat code catalog pinned in the product, and SHALL derive its minor-unit precision from that catalog. The catalog SHALL contain circulating fiat codes with their ISO 4217 minor-unit exponent and withdrawn fiat codes that dated records can use. Metal, fund, test, composite and unit-of-account codes MUST be rejected, including XFO, XFU, XRE and XEU. A currency created from a code alone SHALL carry the catalog precision. A currency created from a code and a precision that differs from the catalog MUST fail. Acceptance MUST NOT depend on the operating system release.

#### Scenario: Catalog precision
- **WHEN** a caller creates currencies from the codes EUR, JPY, KWD and BHD
- **THEN** their minor units are 2, 0, 3 and 3

#### Scenario: Precision that differs from the catalog
- **WHEN** a caller creates EUR with 3 minor units or JPY with 2 minor units
- **THEN** creation fails as an invalid value named "currency precision"

#### Scenario: Excluded and historical codes
- **WHEN** a caller creates XAU, XDR, XXX, XFO, XFU, XRE, XEU, CLF or BTC
- **THEN** creation fails
- **AND** creating the withdrawn code DEM succeeds with 2 minor units

### Requirement: Exact proportional allocation
The domain SHALL allocate a money amount by weights with exact integer arithmetic, whole minor units and largest-remainder reconciliation. Ties between equal remainders SHALL resolve by ascending recipient ID byte order. A negative amount SHALL use the absolute allocation and then restore the sign. The parts SHALL sum to the whole. Allocation MUST NOT fail because the weight total or the product of units and weight has more than 38 digits, and SHALL fail only when a share cannot be represented.

#### Scenario: Extreme weights
- **WHEN** EUR 10 is allocated to three recipients with weights 1, 0.000000000000000000001 and 1000000000000000000
- **THEN** the parts are EUR 0, EUR 0 and EUR 10 for those recipients, in that order
- **AND** the parts sum to EUR 10

#### Scenario: Negative amount and zero-precision currency
- **WHEN** EUR -10 is split equally three ways, and JPY 100 is split equally three ways
- **THEN** the EUR parts are -3.34, -3.33 and -3.33 and the JPY parts are 34, 33 and 33, ordered by recipient ID
- **AND** each set of parts sums to its whole

#### Scenario: Three-digit currency and weighted tie
- **WHEN** KWD 1 is split equally three ways, and EUR 0.05 is split with weights 1 and 2
- **THEN** the KWD parts are 0.334, 0.333 and 0.333 and the EUR parts are 0.02 and 0.03

### Requirement: Consistent captured local events
The domain SHALL reject a captured local event when its instant disagrees with its stated local date in its time zone. When a local time is also present, the hour, minute and second of the instant in that zone MUST equal the local time. A captured event without an instant SHALL keep the local date and time as entered.

#### Scenario: Instant matches the local time
- **WHEN** a capture states 2026-10-03, 23:30:00, zone Asia/Tokyo and the instant 2026-10-03T14:30:00Z
- **THEN** the capture is accepted

#### Scenario: Instant crosses the local day
- **WHEN** the same capture states the instant 2026-10-03T15:30:00Z
- **THEN** the capture fails as an invalid value named "captured event time"

#### Scenario: Instant without local time
- **WHEN** a capture states 2026-10-03, zone Asia/Tokyo and the instant 2026-10-03T14:30:00Z, with no local time
- **THEN** the capture is accepted
- **AND** the same date with an instant that falls on 2026-10-04 in that zone fails

### Requirement: Bounded visible labels
The domain SHALL store a Space name and a count-unit identifier trimmed of surrounding whitespace and newlines. It MUST reject an empty result, any control or format character such as U+200B, a Space name longer than 100 characters and a count-unit identifier longer than 256 characters. Two identifiers that differ only by surrounding whitespace SHALL be the same unit.

#### Scenario: Space name
- **WHEN** a caller creates a Space named "  Home  "
- **THEN** its name is "Home"
- **AND** names made only of U+200B, only of whitespace, or longer than 100 characters fail as an invalid value named "space name"

#### Scenario: Count unit
- **WHEN** a caller creates count units "item " and "item", and a unit from U+200B only
- **THEN** the first two are equal and the third fails as an invalid value named "count unit"

### Requirement: One trash recovery window
The domain SHALL define the trash recovery window once, as 30 days. Every purge deadline SHALL derive from that value.

#### Scenario: Purge deadline
- **WHEN** a trash group records a removal instant
- **THEN** its purge deadline is that instant plus 30 days
- **AND** the lifecycle model exposes the same 30-day window

### Requirement: Fixed fiat conversion rounding
The domain SHALL round a calculated fiat conversion with half-even at the minor units of the destination currency, and SHALL retain the accepted exchange rate. A caller that needs another rounding boundary MUST quantize the exact conversion explicitly, and that result SHALL carry the explicit policy as evidence.

#### Scenario: Default conversion
- **WHEN** EUR 2 converts to USD with the accepted rate 1.005
- **THEN** the result is USD 2.01 under half-even at scale 2 and retains the rate

#### Scenario: Explicit boundary
- **WHEN** a caller converts EUR 2 at 1.005 exactly and quantizes the result toward zero at scale 0
- **THEN** the result is USD 2 and its evidence names the toward-zero scale-0 policy

### Requirement: Quantization resource bound
Quantization SHALL succeed whenever the numerator and the denominator each fit the 4,096-digit magnitude limit and the rounded decimal fits the decimal limits. The digit count of the numerator alone, scaled by the requested decimal places, MUST NOT cause failure.

#### Scenario: Large numerator with a representable result
- **WHEN** a caller quantizes (10^4064 + 1) / 10^4064 at scale 127 with half-even
- **THEN** the result is 1 and reports that a nonzero remainder was discarded

#### Scenario: Limit still explicit
- **WHEN** an operation needs a magnitude above 4,096 digits
- **THEN** it fails with a range error named "rational representation" and leaves its inputs unchanged

### Requirement: Money interval scale
An outward interval on a money quantity SHALL accept a scale from 0 through the minor units of its currency. A scale above the minor units MUST fail as a range error. Intervals on other units SHALL keep the scale range 0 through 127.

#### Scenario: Money interval scale
- **WHEN** a EUR interval is quantized outward at scale 2 and at scale 3, and a JPY interval at scale 0 and at scale 2
- **THEN** scale 2 for EUR and scale 0 for JPY succeed
- **AND** scale 3 for EUR and scale 2 for JPY fail as a range error named "interval scale"

### Requirement: Canonical rational results
Every rational result SHALL have a positive denominator, a numerator and denominator with no common factor, and zero as 0/1. Rationals with equal values SHALL be equal and have equal hash values.

#### Scenario: Canonical form after arithmetic
- **WHEN** 6/8 is built, then 1/4 is added to it, then the sum is multiplied by -2/3
- **THEN** the numerator is -2 and the denominator is 3
- **AND** the same value built another way is equal and has an equal hash value

### Requirement: Large-operand rational arithmetic
Exact rational addition, multiplication, division, greatest common divisor and comparison SHALL return the exact result for operands of up to 2,000 digits without cubic cost growth in the operand length.

#### Scenario: Fibonacci greatest common divisor
- **WHEN** the greatest common divisor of the Fibonacci numbers F(9000) and F(6000) is computed
- **THEN** it equals F(3000)
- **AND** the computation finishes within the test time limit
