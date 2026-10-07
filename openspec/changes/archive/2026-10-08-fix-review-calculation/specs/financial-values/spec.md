## ADDED Requirements

### Requirement: Operand checks independent of data completeness
The calculation executor SHALL check the kind and the declared unit of every present operand of an operation before it returns a missing result for another operand. A program that is invalid for its present operands MUST fail in the same way whether or not other data is missing. A conversion whose amount is not money or whose rate operand is not a rate SHALL fail as an invalid value. It SHALL fail as a currency mismatch only when the amount currency differs from the rate source currency.

#### Scenario: Invalid operand beside a missing input
- **WHEN** a program adds a label literal to an input field that is missing
- **THEN** execution fails with an invalid value for the quantity operand
- **AND** the same program fails the same way when the input field is present

#### Scenario: Declared sum unit with a missing sibling
- **WHEN** a strict sum declares unit USD, one operand is EUR 5 and another operand is missing
- **THEN** execution fails with a currency mismatch and returns no unavailable result

#### Scenario: Conversion operand of the wrong kind
- **WHEN** a conversion receives a scalar amount, or a label as the rate
- **THEN** execution fails as an invalid value, not as a currency mismatch
- **AND** EUR 10 with a USD to GBP rate still fails as a currency mismatch

#### Scenario: Valid program with a missing operand
- **WHEN** a valid addition has one known EUR operand and one missing operand
- **THEN** the result is unavailable and names the missing gap

### Requirement: Missing data never becomes known data
A missing input field SHALL resolve to a missing result. Core MUST NOT expose a missing input field as a known label or any other known value. A `.missing` literal in a program SHALL be accepted only when every gap it names is a gap recorded in the calculation basis. A literal gap outside the basis MUST fail as an invalid value after the space scope check.

#### Scenario: Declared missing field
- **WHEN** a program reads a field that the input declares as missing with a reason
- **THEN** the result is unavailable with that field gap
- **AND** no step receives a label that contains the reason text

#### Scenario: Literal gap that the basis does not record
- **WHEN** a program outputs a missing literal whose gap is not in the basis
- **THEN** execution fails as an invalid value
- **AND** a literal gap that the basis records still gives an unavailable result

#### Scenario: Literal gap from another space
- **WHEN** a missing literal names a record of another space
- **THEN** execution fails with a scope mismatch

### Requirement: Stable program error precedence
Program graph validation SHALL report a reference to an unknown step as a missing reference before it checks that every instruction is reachable from the output. The reported error MUST NOT depend on how many instructions are unreachable.

#### Scenario: Unknown step with an unreachable instruction
- **WHEN** instructions a and b exist, the output is step a, and a reads an unknown step z
- **THEN** validation fails with a missing reference for z
- **AND** adding a third unreachable instruction gives the same missing reference

#### Scenario: Unreachable instruction without a dangling reference
- **WHEN** instruction b is not used by the output and no step reference is unknown
- **THEN** validation fails with an invalid value for an unreachable step

### Requirement: Bounded calculation failure text
The unavailable reason and the partial coverage list of a calculation result SHALL show at most ten gap descriptions in stable sorted order, followed by one entry that gives the number of further gaps. The complete gap set MUST stay in the calculation basis and in the trace of each step.

#### Scenario: Many gaps
- **WHEN** a strict sum has 25 missing inputs
- **THEN** the unavailable reason lists ten sorted descriptions and states that 15 more gaps exist
- **AND** the basis still holds all 25 gaps

#### Scenario: Few gaps
- **WHEN** a partial sum omits three inputs
- **THEN** the coverage lists all three descriptions in sorted order and no count entry

### Requirement: Direct exchange quote precedence
When observations remain after the freshness, source and manual rules, selection SHALL prefer the latest date, then a direct quote over an inverted quote of the same date and manual status, then the lowest observation ID. Observations of the same date, manual status and orientation whose multipliers differ MUST still fail as a conflict. An inverted observation MUST NOT conflict with the selected direct observation of the same date.

#### Scenario: Rounded reciprocal quote on the same date
- **WHEN** USD to EUR is 0.92 and EUR to USD is 1.087, both dated on the cutoff, and USD is converted to EUR
- **THEN** the direct 0.92 observation is selected and its multiplier is exactly 0.92
- **AND** no conflict is reported

#### Scenario: Newer inverted quote
- **WHEN** a direct quote is dated one day before an inverted quote
- **THEN** the newer inverted quote is selected

#### Scenario: Disagreeing quotes of one orientation
- **WHEN** two direct quotes on the same date have the rates 0.8 and 0.9
- **THEN** selection fails as a conflict
- **AND** two equal quotes select the one with the lower observation ID

### Requirement: Exchange selection policy boundaries
The exchange policy SHALL accept an observation that is exactly the maximum age old and SHALL reject an older one, a future-dated one, and one whose source differs from the allowed source. The allowed source is a hard filter: it applies to manual overrides in the same way as to automatic quotes. With manual preference on, a manual override SHALL win over a newer automatic quote that the policy accepts. Currencies with the same code SHALL be the same currency for selection.

#### Scenario: Age at the limit
- **WHEN** the maximum age is 3 days and observations are 3 and 4 days old
- **THEN** the 3-day observation is eligible and the 4-day observation is not

#### Scenario: Future observation
- **WHEN** the only observation is dated after the cutoff
- **THEN** selection returns no rate and conversion is unavailable

#### Scenario: Allowed source excludes a manual override
- **WHEN** the allowed source is "ECB" and the only observation is a manual override with source "Manual"
- **THEN** selection returns no rate
- **AND** a manual override whose source is "ECB" is eligible

#### Scenario: Manual precedence
- **WHEN** a manual override is older than an automatic quote and manual preference is on
- **THEN** the manual override is selected
- **AND** with manual preference off the newer automatic quote is selected

#### Scenario: Same currency code
- **WHEN** a rate pair is built with the USD currency from its code and the money uses the USD constant
- **THEN** the rate matches and EUR 10 converts to the exact destination amount

### Requirement: Order-independent calculation context
A financial calculation context SHALL hold rates sorted by observation ID and each captured input with its fields sorted by field name. Two contexts built from the same facts in any order SHALL be equal and have equal hash values. Capturing the same record twice SHALL give the same context as capturing it once.

#### Scenario: Rates in a different order
- **WHEN** two contexts receive the same two rates in opposite order
- **THEN** the contexts are equal
- **AND** merging engine captures of the two contexts does not fail

#### Scenario: Unsorted fields
- **WHEN** a record with fields b and a is captured once and then again
- **THEN** both contexts are equal and hold the fields in the order a, b

### Requirement: Checked input capture and result projection
Input capture SHALL fail with a scope mismatch when the record metadata space differs from the reference space. Projecting an exact kernel result into an input field SHALL require the current read basis and SHALL fail with a conflict when the result was computed on another read.

#### Scenario: Metadata of another space
- **WHEN** a capture pairs a reference of space A with metadata of space B
- **THEN** capture fails with a scope mismatch

#### Scenario: Stale kernel result
- **WHEN** a result from store generation 5 is projected with a current basis of generation 7
- **THEN** projection fails with a conflict and creates no input field
- **AND** a result from the current basis projects as before

### Requirement: Ledger authority in engine reads
A funding or forecast read built from a ledger SHALL take accounts, units, events and balances from the ledger. A caller-supplied value for those collections is replaced. The read MUST keep every other caller-supplied record.

#### Scenario: Caller balance and events
- **WHEN** a caller supplies a balance of 999 and an unrelated event for a ledger whose balance is 100
- **THEN** the funding read holds the ledger balance of 100 and the ledger events
- **AND** a forecast read replaces supplied units, events and starting balances in the same way and keeps supplied obligations and assumptions

### Requirement: Scalable calculation resolution
Input and gap lookup during execution, rate selection for one conversion, and planning validation SHALL do work that grows at most near-linearly with the number of records, and not with the product of operands and records. Results MUST equal those of a small input set under the same rules.

#### Scenario: Large input set
- **WHEN** a sum has 2,000 operands over 2,000 captured inputs and 500 gaps
- **THEN** execution returns the same total and gap set as a direct count of the inputs
- **AND** it completes within the suite time limit

#### Scenario: Many rates
- **WHEN** a context holds 5,000 rates for 50 pairs and converts 5,000 amounts
- **THEN** each conversion uses the latest accepted rate of its pair
- **AND** the run completes within the suite time limit

#### Scenario: Many obligations and components
- **WHEN** planning validation receives 300 obligations, 2,000 components and 1,000 active coverage links
- **THEN** it returns one calendar item per obligation with the same values as a per-obligation check
- **AND** it completes within the suite time limit

### Requirement: Single-direction coverage components
An active paid coverage link SHALL reference an actual component whose movements all have the sign that matches the obligation direction: outflow for a payable obligation and inflow for a receivable obligation. A balanced component with movements of both signs, such as a card principal repayment or an own-account transfer, MUST be rejected as an invalid coverage direction. Whether a debt-owned obligation may be covered by such a component is an open question for the Planning area.

#### Scenario: Balanced debt principal component
- **WHEN** an active coverage link references a component with movements of -40 and +40 for a payable obligation
- **THEN** planning validation fails with an invalid value for the coverage actual direction

#### Scenario: Matching direction
- **WHEN** an active coverage link references an outflow component for a payable obligation
- **THEN** planning validation accepts it
