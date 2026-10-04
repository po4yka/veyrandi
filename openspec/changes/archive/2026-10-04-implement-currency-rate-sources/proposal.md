# Proposal

## Why
The app needs rates from every researched source through a device-only interface that a later UI can use. Core has exact exchange selection but no network adapters or rate query use case.

## What Changes
- Add exact source observations, capabilities, query and conversion results with retained evidence.
- Add Application and Integrations modules with injectable HTTP, credential and cache boundaries.
- Implement ECB, CBR, NBG, Frankfurter, ExchangeRate-API open and keyed routes, Open Exchange Rates, currencyapi, exchangerate.host, Federal Reserve H.10, US Treasury and TBC.
- Support latest, date and bounded range requests where each source permits them; distinguish unsupported endpoints, missing credentials, provider errors, stale data and incomplete coverage.
- Keep source rights and activation explicit. No shared publisher secrets, financial amounts in requests, UI, purchases, provider enrolment, sync or ledger writes.

## Capabilities
### New Capabilities
- `currency-rate-sources`: Direct-device rate acquisition, exact normalization and UI-ready reads.
### Modified Capabilities
None. Existing financial selection and integration authority contracts remain in force.

## Impact
Core receives rate evidence values. Application owns rate queries and interfaces. Integrations owns native HTTP and provider adapters. SwiftPM and XcodeGen add two libraries and their tests without production dependencies. Documentation records usage, source capabilities and live acceptance limits.
