# Design

## Context

The iOS app owns its UIKit lifecycle. The package already supports native macOS 26. The Mac app has a separate entry point and uses the existing SwiftData ledger, account setup and expense preparation.

## Goals / Non-Goals

Support one local personal account and its original currency. Keep cloud accounts, migration, mobile extensions and distribution outside the first desktop build.

## Decisions

Use an XcodeGen macOS target with App Sandbox. Open one store in Application Support with a stable local identity. Share the observable ledger and serialize writes at app scope. Keep navigation and form fields local to each window. Read balances from the ledger at today's financial date. Parse amounts with the shared locale and currency precision rules. Show the ISO code with each amount. Use system controls and localized English and Russian strings.

## Risks / Trade-offs

A second window can submit while a write is in progress. Disable duplicate submission and use the accepted read basis. A visible inactive app can expose records and draft values. Cover the entire window while inactive and offer an explicit hide action across windows. Validate the app with a separate synthetic local book.
