## ADDED Requirements

### Requirement: Debt, bill and business money entry precision
User-entered money in debt, split-bill and business records SHALL have no more fractional digits than its currency allows. This covers the debt principal, each debt settlement principal, interest, fee and actual amount, the debt payoff minimum and dated fees, the debt opening fees, the split-bill total, each bill share amount, each business allocation share and a fixed manual tax amount. A higher-precision amount SHALL fail with precision loss when the record is made. Calculated intermediate values keep exact rationals.

#### Scenario: Sub-minor debt principal
- **WHEN** a debt definition with a principal of 1000.005 USD is made
- **THEN** construction fails with precision loss

#### Scenario: Sub-minor bill amounts
- **WHEN** a split bill total, a bill share amount, a business allocation share or a fixed manual tax amount has a third fraction digit in USD
- **THEN** construction fails with precision loss

#### Scenario: Sub-minor settlement and payoff amounts
- **WHEN** a debt settlement principal, interest, fee or actual amount, a payoff minimum, a payoff dated fee or the debt opening fees has a third fraction digit in USD
- **THEN** construction fails with precision loss

#### Scenario: Minor-unit amounts
- **WHEN** the same records are made with two fraction digits in USD
- **THEN** all are accepted unchanged
