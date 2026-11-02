# Design

## Context

The existing fixture creates a holding with its default captured financial date, saves it and relaunches before contrast checks. The helper later uses DateFormatter with a new Date() to choose expected date glyphs. Those two instants can refer to different financial days.

## Goals / Non-Goals

Goals: measure the actual accepted date leaf without replacing its source date with current time.

Non-goals: changing app dates, view formatting, fixture amounts, contrast floors, OCR criteria or scrolling behavior.

## Decisions

Use the existing native.investment.positionDate row and existing bounded geometry helper to make it fully visible. Capture its label once. Require the English semantic prefix `Position date, `, unwrap the remainder and require nonempty text. Use the captured date as the expected OCR value alongside the unchanged known amount and quantity expectations. No Date() or DateFormatter remains in the helper. This is test-only fixture correction; new production TDD does not apply. Root still runs the exact native flow before claiming fixture acceptance.

## Risks / Trade-offs

A changed or absent AX semantic prefix fails explicitly; no label or value assertion is bypassed. This helper belongs to the existing English fixture, not a new Russian or physical-device result. Pixel and native behavior are unobserved in this reconstruction.
