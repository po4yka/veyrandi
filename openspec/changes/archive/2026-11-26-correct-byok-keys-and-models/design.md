# Design

## Decisions

Use one credential identity for the secret, settings, and catalog. Update the active reference after the new secret is ready. Check account and model identity when accepting asynchronous results. Use the documented provider response shape and share the OpenAI model rules between discovery and request construction. Check model availability for both generation and token counting.
