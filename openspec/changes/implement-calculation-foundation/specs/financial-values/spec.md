# Spec Delta

## ADDED Requirements

### Requirement: Exact rational calculations
The domain SHALL retain finite decimal operands as exact rational values with a positive denominator, canonical sign and reduced representation. Arithmetic and comparisons MUST preserve exactness or fail explicitly. Zero denominators and division by zero MUST fail. Computational limits MUST NOT silently truncate values or impose a monetary product ceiling.

#### Scenario: Recurring fractions remain exact
- **WHEN** one third is added to one sixth
- **THEN** the reduced result is one half
- **AND** equivalent representations compare equally without decimal approximation

#### Scenario: Arithmetic limits fail explicitly
- **WHEN** a caller divides by zero or exceeds the documented internal representation limit
- **THEN** a typed failure is returned and accepted inputs remain unchanged

### Requirement: Explicit single-boundary quantization
Calculated division SHALL require an explicit scale and rounding policy. Quantization SHALL derive its result from the exact rational basis in one rounding step and retain the policy and whether rounding occurred. Fiat conversion SHALL default to half-even at target currency precision. Directed rounding and outward interval quantization MUST preserve their stated direction.

#### Scenario: Half-even quotient and signed ties
- **WHEN** 10/3, 1/8, 3/8 and -1/8 are quantized to two places using half-even
- **THEN** results are 3.33, 0.12, 0.38 and -0.12 respectively

#### Scenario: Near ties are not rounded twice
- **WHEN** an exact rational lies immediately below or above a half-unit boundary
- **THEN** quantization follows its exact side of that boundary
- **AND** a nonterminating intermediate decimal cannot change the accepted result

### Requirement: Units and exact intervals
The domain SHALL distinguish scalar, currency, duration, count and asset quantities. Addition and interval bounds MUST use compatible units. Ratios SHALL retain numerator and denominator units and may cancel only matching units. Ordered exact intervals SHALL retain their basis and produce outward rounded bounds, not statistical confidence claims.

#### Scenario: Units and interval bounds
- **WHEN** a caller adds EUR to USD or applies an hours-per-EUR ratio to USD
- **THEN** the operation fails with a unit or currency mismatch
- **AND** quantizing an interval from 1/3 to 2/3 outward to two places yields 0.33 to 0.67

### Requirement: Bounded analytic estimates
Analytic values SHALL reject nonfinite input and remain distinct from exact accepted money. Numerical estimates SHALL retain error or uncertainty metadata. A bracketed solver SHALL terminate under explicit iteration and tolerance limits, retain its final bracket, residual and method, and report invalid brackets, uncertain evaluations, stagnation and nonconvergence. It MUST NOT infer global uniqueness from a found root.

#### Scenario: Converged and unavailable roots
- **WHEN** a continuous function x squared minus 2 is solved on 1 to 2 under a valid tolerance
- **THEN** the solver returns a bounded estimate near 1.41421356237 with its numerical basis
- **AND** x squared plus 1 on the same bracket fails without a root result

#### Scenario: Uncertain and incomplete searches
- **WHEN** the evaluation uncertainty prevents selecting a sign, or the iteration limit is exhausted
- **THEN** the solver reports that failure with its final bracket
- **AND** a tangent root without a sign bracket is not claimed absent globally
