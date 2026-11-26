# Credential changes during AI-assisted entry

## Why

A reviewed capture can reach a different API account after a key replacement.

## What Changes

Bind cloud capture, token counting, and Ask AI requests to the approved credential. Check the credential at request execution and allow the user to review the current route after a change.

## Capabilities

### Modified Capabilities

- `ledger-models` covers credential changes during ai-assisted entry.

## Impact

Provider integration and regression tests.
