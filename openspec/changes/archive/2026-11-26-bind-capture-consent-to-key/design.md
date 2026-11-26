# Credential changes during AI-assisted entry

## Context

A reviewed capture can reach a different API account after a key replacement.

## Decisions

Bind cloud capture, token counting, and Ask AI requests to the approved credential. Check the credential at request execution and allow the user to review the current route after a change.
