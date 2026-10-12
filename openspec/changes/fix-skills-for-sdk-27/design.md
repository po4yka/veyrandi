# Design

## Sources

Each correction has evidence from the installed SDK (iPhoneOS27.0.sdk and MacOSX27.0.sdk swift
interfaces and headers), the Apple documentation JSON, the iOS 27 and Xcode 27 release notes, or a
typecheck. The audit reports are in the ignored folder `.local-output/sdk27-audit/`.

## Vendored skills

`docs/skills.md` allows recorded local changes to vendored skills. The corrections stay in the
vendored files, so an agent reads one correct text. The new section "Local SDK 27 corrections"
lists the change for each skill and the rule for an upstream update: keep a correction only when
upstream has not fixed it. The lock keeps the upstream revision and records the new hashes.

## Rejected finding

G1-31 (`AxisValueLabelCollisionResolution.greedy`) was wrong: the SDK declares a static property
`greedy`, so the skill text was correct and did not change.

## Limits

A typecheck proves names, signatures, availability, and isolation. It does not prove runtime
behavior. Device and Simulator behavior (VoiceOver service output, speech capture end, chart
gestures, photo metadata removal, predicate support in the SQLite store) stays unverified, and the
skills say so.
