# Anthropic model discovery

## Context

The catalog discards supported Claude models because the provider returns a capability object.

## Decisions

Read the support flag inside the structured output capability. Use the provider response shape in the catalog tests and app test transport.
