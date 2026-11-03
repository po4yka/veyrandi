## ADDED Requirements

### Requirement: Device and live-provider evidence for AI entry

AI-assisted entry and the own-key providers SHALL count as verified only after device evidence for voice and camera capture and live evidence for each provider are recorded. The evidence SHALL NOT contain a key, a sign-in code, or a response body.

#### Scenario: Live provider check

- **WHEN** the owner runs a capture and an Ask AI request with a real Anthropic key
- **THEN** the evidence names the model, the date, and the result, and contains no key

#### Scenario: Device voice check

- **WHEN** voice entry runs on a physical iPhone in English and Russian
- **THEN** the evidence names the speech module, the locale, and the permission prompts
