## ADDED Requirements

### Requirement: Statistical compatibility
Core SHALL require matched metric, population, geography, vintage, gross/net, unit, period, coverage and declared price/normalization basis or an explicitly permitted transformation. Source activation and retrieval remain separate. Missing contract inputs MUST NOT be inferred from user language or country.

#### Scenario: Incompatible metric
- **WHEN** household gross income is compared with an individual net-income distribution without an approved transform
- **THEN** the comparison is unavailable with a reason.

### Requirement: Conservative distribution position
Core SHALL calculate empirical weighted strict-below/equal/above shares and approved threshold bands without invented interpolation or tail extrapolation. Weights are nonnegative with positive total. Population reach requires a matched population and preserves rank uncertainty with outward display bounds.

#### Scenario: Ties and grouped quantiles
- **WHEN** empirical values are 10,20,20,30 with equal weights and selected value 20
- **THEN** strictly below is 0.25, equal is 0.50 and above is 0.25; grouped 25%-50% thresholds remain a band.

### Requirement: Local evidence matching suggestions
Core SHALL group scoped stable external identities and preserve explicit match, different and correction decisions. Amount/date/merchant fingerprints produce review candidates only. Pending evidence MUST NOT become an accepted actual or overwrite a user correction.

#### Scenario: Fingerprint candidate
- **WHEN** two observations share amount/date but have different stable external identities
- **THEN** the result is a candidate rather than automatic deduplication or a posted movement.
