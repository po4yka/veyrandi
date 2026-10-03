# F-048 — Charts, heatmaps, and money flow

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Use several visual forms to answer different financial questions while keeping exact amounts available in text.

## Scope

- Offer category rings, ranked categories, bubble-style summaries, spending trends, and annual stacked bars.
- Show income-to-category money flow with proportional Sankey bands and group drill-down.
- Provide daily spending heatmaps and calendar totals with selectable records.
- Show saving-rate gauges, account trends, and text legends or equivalent tables.
- Compare saving rates with clearly labeled informational benchmarks.

## Acceptance

- A selected chart segment opens matching records and its amount agrees with the filtered report.
- Empty, negative, incomplete, or very small data sets use an explicit state; color and band width are not the only way to read amounts.

## Dependencies and decisions

Needs reports and saving definitions. Decide benchmark meaning and source, chart selection, flow balancing, denominators, calendar timezone, missing-data display, accessible summaries, and Reduce Motion behavior.
