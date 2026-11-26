# Correct provider keys and model selection

## Why

A failed settings write can break an existing connection. Invalid or outdated catalog data can expose a key or offer a model that cannot run the request.

## What Changes

Protect the current connection during key changes. Check the destination and provider response. Match the selected model to the active account and the request format in both AI features.

## Capabilities

### Modified Capabilities

- `ledger-models` covers user-funded AI connections and model selection.

## Impact

AI settings, Keychain, model catalogs, provider requests, and assisted entry.
