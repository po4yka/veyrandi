# J-159 — Add a new connector in the repository

Status: Planned.

## Goal and linked features

A second independent financial source uses the same host without changing core ledger rules. Features: F-241, F-244, F-250, F-251.

## Preconditions

The host contract, import owners and shared conformance suite have been implemented.

## Main path

1. Verify source access, read rights, terms, region and backend requirements.
2. Add adapter source, manifest, synthetic fixtures and source-specific cases.
3. Register the adapter and run shared contract checks.
4. Review origins, privacy, dependencies and evidence; include the adapter in an app build.

## Result

A second independent financial source uses the same host without changing core ledger rules.

## Recovery and alternatives

Missing access, rights, scope or unsupported data blocks release of that route; a required new shared capability gets its own contract change.

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
