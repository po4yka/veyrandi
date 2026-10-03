---
name: ios-privacy
description: Review data collection, storage, permissions, networking, diagnostics, SDK privacy declarations, and required-reason APIs in Cost Of Life (CoL). Use when a feature or dependency changes data access or transmission.
---

# Cost Of Life (CoL) privacy

The initial shell has no data collection, tracking, network client, or protected
resource access. Read `docs/architecture.md` for the current data and release
boundaries. Review the actual feature and dependencies before adding declarations.

For each new data flow, record the value, purpose, source, storage, retention,
recipient, and user control. Collect the smallest data needed for the feature.
Use synthetic data for examples and tests. Keep diagnostics free of credentials,
raw user content, and stable identifiers. Future secrets belong in Keychain.

Check `App/PrivacyInfo.xcprivacy`, Info.plist usage descriptions, entitlements,
required-reason API usage, and each added SDK against Apple's current rules.
Update the declarations with the behavior. A privacy manifest describes use; it
does not grant permission or replace a consent flow. Request a protected resource
at the point where the user needs the feature and test denied or revoked access.

Keep team IDs, certificates, profiles, and local account configuration out of Git.
Cloud sync, analytics, payments, and release upload require an explicit product
need and authorization for the associated external action.

Run `./tools/check.sh` and the affected behavior tests. Inspect declaration values
and the final diff. Report changed data flows and tests, and distinguish local
checks from unverified App Store declarations or live service behavior.
