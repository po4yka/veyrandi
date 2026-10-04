## ADDED Requirements

### Requirement: Return exchange policy preservation
Portfolio return calculations SHALL apply the exchange selection policy retained in their common context, including allowed source, maximum age and manual precedence, at each requested conversion date. A disallowed observation SHALL not provide a complete result.

#### Scenario: Stale foreign return observation
- **WHEN** a portfolio return needs a foreign conversion and the only observation exceeds the context maximum age
- **THEN** the result exposes missing conversion coverage instead of using the stale observation.

### Requirement: Aligned allocation provenance
Portfolio allocation SHALL require matching exchange policies in all supplied valuation contexts and retain their merged input basis in the returned result, including unavailable results.

#### Scenario: Different valuation exchange policy
- **WHEN** a valuation's exchange policy differs from the allocation context
- **THEN** allocation fails alignment rather than accepting an incompatible value.

#### Scenario: Valuation inputs retained
- **WHEN** allocation uses valuations with captured position and quote revisions
- **THEN** its returned context retains those revisions.
