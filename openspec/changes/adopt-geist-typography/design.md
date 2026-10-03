# Design

## Context

See proposal.md for scope. SwiftPM owns shared UI and its resources. The current
shell has a native navigation title and an empty state. Two Xcode 27 rendering
profiles have reviewed references. No finance screens are implemented.

## Goals / Non-Goals

Provide an offline typeface and reusable semantic font selection. Preserve text
scaling, wrapping, symbols, and native navigation. Do not change the app layout,
add a design-system dependency, or introduce future platform targets.

## Decisions

- Use unchanged static TTF weights from the official Geist v1.7.2 release. Static
  names avoid uncertainty about custom variable-font weight selection. Include
  the original OFL text and pinned source/checksums in the resource notice.
- SwiftPM processes the UI resource directory. Register fonts with Core Text
  from Bundle.module before custom text is composed. App-only UIAppFonts entries
  cannot register files inside a package resource bundle for hosted tests.
- Own registration on MainActor and run it once. If registration cannot complete,
  preserve readable system text. Tests must detect a missing font resource.
- Map semantic SwiftUI text styles to base sizes and appropriate actual font
  weights. Use Font.custom with relativeTo, so Dynamic Type controls scaling.
  Product amounts use monospacedDigit when they need aligned columns. Native
  navigation, controls, and SF Symbols retain their system styles.
- Use Swift Testing in a UI test module. Exercise the public HomeView boundary
  before font assets exist, then verify all four registered faces and Cyrillic
  glyphs after rendering. Existing image and OCR tests verify visible application
  content and maximum text. Record candidates only after the expected old-image
  comparison failure. Review and compare both supported profiles.
- Recording failures are intentional. Use the supported Xcode option
  `-collect-test-diagnostics never` only in the recording command to avoid a
  ten-minute verbose Simulator diagnosis after those failures. The result
  inventory, OCR assertion, image review, and normal comparison gate remain
  required. Normal test execution retains default failure diagnostics.

## Risks / Trade-offs

- Font resources increase the installed size by their actual file size. There is
  no executable third-party code or runtime download.
- Typeface metrics change image references. Review candidates in both profiles.
- Font coverage is finite. Leave native glyph fallback enabled. This is text
  rendering behavior, not a stored-data compatibility path.
- VoiceOver speech and future financial layouts need their own feature checks.
