## ADDED Requirements

### Requirement: Own provider keys for AI

Settings SHALL offer OpenAI, Anthropic, and OpenRouter routes that use the person's own key. A key SHALL be stored in the Keychain of the device only after a free check passes, SHALL never be shown again in full, and a rejected replacement SHALL keep the previous key. OpenRouter SHALL also accept sign-in with OAuth PKCE and a state check.

#### Scenario: Rejected replacement

- **WHEN** a stored OpenAI key is replaced with a key that OpenAI rejects
- **THEN** the previous key stays and the page says that the key was not accepted

#### Scenario: Forged sign-in callback

- **WHEN** the callback state differs from the started sign-in
- **THEN** no code is exchanged and no key is stored

### Requirement: Model choice per provider

The model list SHALL come from the provider and keep only models with structured output. The person SHALL choose one model per provider, and a provider SHALL be usable only with a key and a model.

#### Scenario: Default model

- **WHEN** an Anthropic key is accepted and the list contains claude-haiku-5-5
- **THEN** claude-haiku-5-5 is chosen and can be changed to another listed model

### Requirement: Cloud route without silent switching

Ask AI and AI-assisted entry SHALL use the chosen provider and model, with the person's own account as payer and every recipient named. A request reviewed for one route SHALL NOT run on another route, and a provider failure SHALL NOT switch routes.

#### Scenario: OpenRouter recipients

- **WHEN** the model is anthropic/claude-haiku-5-5 on OpenRouter
- **THEN** the recipients are openrouter and upstream:anthropic, and routing denies data collection with no fallback

#### Scenario: Route changed after review

- **WHEN** the route changes after Ask AI prepared a request
- **THEN** the request fails with route changed and is not sent

### Requirement: Provider failures stay visible

Truncated, refused, or error answers SHALL NOT become a complete result. A rate limit with a short hint SHALL retry once; key, credit, and spend failures SHALL NOT retry.

#### Scenario: Credit used up

- **WHEN** OpenAI answers 429 with insufficient_quota
- **THEN** the request fails once with credit used up and Veyrandi does not switch routes
