# Proposal

## Why

Overview currently shows a cash-flow card and account rows. It does not deliver the dashboard, charts, six tiles, independent summaries, or customization shown in the accepted design and the owner's four screenshots of 2026-10-15.

## What Changes

- Implement the complete native Overview from accepted local data, with one month control, Over time and Flow, daily selection and exact source routes.
- Implement Week, Top spending, Net worth, Liabilities, Assets and first-goal tiles, Accounts, Upcoming, Categories, Trips and events, and a work-equivalent insight.
- Persist person/space block order, visibility and chart mode. Add working trip/event creation, event linking, and work-equivalent inputs where no durable owner exists yet.
- Provide real detail and edit routes, empty and incomplete results, hidden values, EN/RU and adaptive iPhone/iPad layouts.
- Apply the current DESIGN.md accessibility defaults: vertical chart-mode choices, quieter chart annotation and amounts below row text at accessibility sizes.
- Keep provider access, financial execution, cloud sync and other root redesigns outside this screen change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: native Overview presentation, data sources and durable person/space preferences.

## Impact

Core dashboard kinds, Application projections and scoped noncash content, Persistence, SwiftUI views, App composition, localization and tests. No production dependency, account action, database migration or published-data compatibility layer. The requested PR includes commits and a branch push, but no merge or deployment.
