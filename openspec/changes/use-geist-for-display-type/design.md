# Design

## Context

See proposal.md. `VeyrandiTypography.font(_:)` returns a custom Geist font for each
content style, relative to a native text style. Only `HomeView` uses it today. Two
Xcode 27 screenshot profiles hold reviewed home references.

## Goals / Non-Goals

Match the owner decision of 2026-10-06 with the smallest API change. Keep resource
registration, Dynamic Type, and native fallback. Do not build summary sentence or
hero components in this change; screens that need them come with their own
specifications.

## Decisions

- Content styles return system fonts: title as Title 2 bold, headline, body,
  callout as Callout medium, and caption. These keep the earlier weights and text
  styles, so only the face changes.
- Display styles `hero` (Geist Bold, 34, Large Title), `summary` (Geist SemiBold,
  22, Title 2), and `summaryChip` (Geist Medium, 17, Body) use `Font.custom` with
  `relativeTo`. If registration fails, they fall back to the system text style.
- `VeyrandiTypography.specification(of:)` returns the face (nil for the system
  font), the native text style, and the weight of each style. Tests use it at the
  public boundary; SwiftUI `Font` gives no inspection API. It is `nonisolated`
  because it reads only constant mappings.
- Registration runs when a display font is first requested. The Core Text test
  requests display fonts before it checks the registered faces and Cyrillic glyphs.
- Snapshot references change because the home text uses the system font. Observe
  the comparison failure first, record candidates for each profile, inspect all
  five images of each profile, then pass comparison mode.

## Risks / Trade-offs

- The home references change in both profiles; review must confirm that only the
  face changed. Mitigation: compare candidates with the earlier references.
- `specification(of:)` is test support in a public API. It is small and read-only.

## TDD applicability

TDD applies to the public typography boundary in `VeyrandiTypographyTests`.
