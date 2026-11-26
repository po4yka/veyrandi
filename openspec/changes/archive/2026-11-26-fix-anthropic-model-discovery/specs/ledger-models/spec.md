## ADDED Requirements

### Requirement: Anthropic model discovery

The model list SHALL include eligible Anthropic models whose structured output capability reports support.

#### Scenario: Catalog contains models with different capabilities

- **WHEN** Anthropic lists models with supported, unsupported, and missing structured output capabilities
- **THEN** only the supported models are available for selection.
