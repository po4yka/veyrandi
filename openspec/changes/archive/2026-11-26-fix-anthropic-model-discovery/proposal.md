# Anthropic model discovery

## Why

The catalog discards supported Claude models because the provider returns a capability object.

## What Changes

Read the support flag inside the structured output capability. Use the provider response shape in the catalog tests and app test transport.

## Capabilities

### Modified Capabilities

- `ledger-models` covers anthropic model discovery.

## Impact

Provider integration and regression tests.
