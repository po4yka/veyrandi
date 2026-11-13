# Proposal

## Why

Complete local capture needs a checked, durable source of read-only connector provenance. Integrate the already prepared provider-neutral authorization and binding foundation before the separate Data integration.

## What Changes

- Add validated bundled adapter registration, capability discovery, explicit read authorization and same-currency local account binding.
- Retain original local operations and acknowledgements in a real per-book store, with exact authority and revision checks.
- Sample trusted current clocks after awaited work and immediately before save; expired read grants do not become active.
- Publish immutable checked evidence without credential handles or active grants.
- Keep production registration empty. Concrete adapters, native Connections UI, transport, paging, financial import, remote revocation and adapter credential cleanup remain separate work.

## Capabilities

### New Capabilities

- `financial-connectors`: Narrow provider-neutral registration, read authorization, durable binding and evidence boundary. This reuses the capability from the existing `define-financial-connector-plugins` proposal without importing its wider ingestion or UI tasks.

### Modified Capabilities

None. Existing `service-models` region and authority contracts remain unchanged.

## Impact

Only eleven new Application/Persistence connector source files and twelve dedicated public test files. No new target, dependency, App composition, native view, catalog, build graph or Core change. Data capture, private restore and book cleanup integration are not part of this stage. Current unreleased formats change directly; no migration or compatibility layer is added.
