# Semantic analysis platform context

## Why

A single iOS compiler log does not provide active macOS test declarations to SourceKit. Platform-only tests need real compiler evidence for their active platform.

## What Changes

Create a fresh host test build and route macOS conditional sources to verified host compiler invocations. Keep complete iOS compiler evidence and every selected source.

## Capabilities

### Modified Capabilities

- `development-workflow`: correct validation tool context and ownership.

## Impact

Local validation tools and their public Python regression tests only. No app, financial schema, signing, device or production dependency changes.
