## ADDED Requirements

### Requirement: Native quote review retains original and proposed valuation facts
A native manual-price correction SHALL retain the exact original investment owner from its captured trusted read in the prepared review. Before confirmation it SHALL show original and proposed quote amount, original currency, financial date and source, plus the original selected quote and the proposed selection. It SHALL not recover original facts from live data or regenerate the command on retry. Hidden mode SHALL mask sensitive values and names before visible and spoken output.

#### Scenario: An existing selected quote is corrected
- **WHEN** a captured selected manual EUR 20 quote is corrected to EUR 25
- **THEN** confirmation shows EUR 20 as original and EUR 25 as proposed with their dates, manual source and selection context
- **AND** the same quote identity and trusted basis remain captured, original owner facts remain unchanged before acceptance, and no cash, quantity or full cost changes

#### Scenario: A new quote replaces a different selected quote
- **WHEN** a new manual quote is reviewed while a different captured quote is selected
- **THEN** it does not invent an original same-identity quote, and explicitly shows the previously selected quote and proposed selection from the retained source and owner
