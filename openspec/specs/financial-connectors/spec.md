# financial-connectors Specification

## Purpose
Define how external financial sources connect to Veyrandi, including authorization, cancellation, and failure, so that one original request owns each completion.

## Requirements

### Requirement: Single original concurrent authorization completion
Concurrent identical completion requests MUST dispatch their source adapter once and return the same canonical original receipt. Coordination MUST compare the full pending receipt, callback and completion operation identity. A request with conflicting identity MUST fail without joining another request or disclosing its result. Each joining caller MUST pass current store authority checks before waiting and before receiving a receipt.

#### Scenario: Identical concurrent original completions
- **WHEN** two callers complete the same retained attempt with the same callback and operation while the adapter response is suspended
- **THEN** the adapter is called once, both callers receive the same original receipt, and the financial book is unchanged

#### Scenario: Conflicting in-flight request
- **WHEN** another completion reuses an in-flight operation or attempt with a different pending receipt or callback
- **THEN** it fails without another dispatch or access to the owner's receipt

#### Scenario: Owner completion during duplicate authority admission
- **WHEN** the owner completes while a matching caller is awaiting its checked current source read
- **THEN** that caller receives the original canonical result without another dispatch

#### Scenario: Current authority changes before joined disclosure
- **WHEN** a matching caller enters after an accepted source generation change
- **THEN** its stale basis fails without receiving the owner's authorization result

### Requirement: Cancellation and failure preserve original completion ownership
An initiating caller's cancellation MUST prevent acceptance of its cancelled dispatched work. A cancelled duplicate waiter MUST NOT cancel the owner. Explicit local connection cancellation MUST remain available while authorization awaits, and a cancelled generation MUST reject the late completion. Transient ownership MUST clear after completion failure without erasing a durable receipt.

#### Scenario: Local cancellation while a response waits
- **WHEN** local cancellation is accepted while the original adapter response is suspended
- **THEN** the late response cannot reactivate its old generation

#### Scenario: Owner or duplicate caller cancellation
- **WHEN** the initiating caller or a matching duplicate waiter is cancelled
- **THEN** the owner cannot accept after its own cancellation, while cancellation of only the waiter does not cancel the original dispatch

#### Scenario: Explicit original retry after failure
- **WHEN** an original completion fails and the caller explicitly retries
- **THEN** a saved receipt reconciles without redispatch, or the original unsaved operation can retry after fresh checks
