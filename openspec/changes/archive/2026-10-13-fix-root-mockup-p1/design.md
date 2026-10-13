# Design

## Context

The artifact is one offline HTML file. DESIGN.md and the development-workflow
specification retain ownership of app behavior. See proposal.md for the scope.
The working tree has user-owned changes to the budget fixture and pace chart.

## Goals / Non-Goals

Goals: safe review URLs, consistent exact fixtures, and observable offline actions.
The app, providers, persistence, and P2 design proposals remain outside this change.

## Decisions

- Validate every URL field against supported values. Check dictionary keys with
  own-property lookup. Escape review metadata as a second boundary.
- Store ledger money as decimal strings and aggregate integer minor units. Use
  the same records for the count, rows, days, weeks, and category summaries.
- Use semantic buttons and bounded dialogs for review routes. Show explicit
  preview or unavailable results for actions that require a real service or save.
  Keep prototype state in memory. Hidden presentation conceals values before
  template output, including labels and dialog content.
- Use Node's built-in test/runtime facilities through the existing Python test
  discovery. No dependency is needed. Test public templates and dispatched events.
- Workers own separate local copies. The parent integrates patches and stages
  only task changes against HEAD, leaving the original budget changes unstaged.

## Risks / Trade-offs

- A runtime harness cannot establish browser layout, native VoiceOver, material,
  or touch behavior. Record these as unrun in the handoff.
- Full financial tasks exceed a mockup. Use explicit previews that preserve
  source totals and never report a durable save.
- Production TDD is not applicable. Regression TDD applies at the artifact's
  URL, rendered-template, and event boundaries; record observed red and green.
