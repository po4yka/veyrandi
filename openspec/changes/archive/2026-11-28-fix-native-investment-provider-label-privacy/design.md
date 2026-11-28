# Design

## Context

Committed e6105a94 retains the pre-existing raw provider name in NativeInvestmentDetail.priceOriginFacts, despite hidden amounts. NativeInvestmentPriceReviewFacts already uses the localized neutral provider label. The scope is only the Detail leaf and its public display policy.

## Goals / Non-Goals

Goals: prevent raw provider identifier disclosure in visible text and derived accessibility content, preserve the exact visible identifier and stored quote, and test both supported locales.

Non-goals: new source adapters, provider cleanup, source credential or financial authority changes, common quote refactoring, layout or control color changes.

## Decisions

Use `NativeInvestmentPriceOriginLabel.text(_:hidden:locale:)` as the public projection. A behavior-preserving extraction first returns the raw provider identifier in both modes, exactly like current Detail. The public test constructs a valid Core PriceBasis with an adversarial provider identifier and expects the existing localized neutral label when hidden. Root runs the actual runtime red before the hidden branch is implemented. Manual price stays localized, and reveal returns the unchanged original identifier. Detail uses Text(verbatim:) with the projected text and existing primary style, so accessibility cannot retain an independent raw label.

## Risks / Trade-offs

The extraction is intentionally not a completed privacy fix until its red is observed and the masking branch passes. The tests establish display policy only, not native rendering or a live provider connection. Locale tests resolve through the package catalog; no joined translated fragments or new keys are needed.
