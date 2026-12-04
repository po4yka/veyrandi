---
name: ios-privacy
description: Review data collection, storage, permissions, networking, diagnostics, SDK privacy declarations, and required-reason APIs in Veyrandi. Use when a feature or dependency changes data access or transmission.
---

# Veyrandi privacy

Read `docs/architecture.md` for data and release boundaries. Inspect the actual
feature and dependencies before adding declarations; a planning document does
not establish current data access.

For each new data flow, record the value, purpose, source, storage, retention,
recipient, and user control. Collect the smallest data needed for the feature.
Use synthetic data for examples and tests. Keep diagnostics free of credentials,
raw user content, and stable identifiers. Keep secrets in Keychain.

Treat derived values, trends, category labels, and feedback as possible disclosures,
even when exact money is hidden. Inspect visible text, spoken values and hints,
previews, screenshots, and implemented external surfaces. Check hidden and locked
states with [ios-accessibility](../ios-accessibility/SKILL.md#validation-matrix).
Numeric log values can reveal finances; default redaction does not prove privacy.

For shared data or AI proposals, verify the active space, account, recipient, and
permitted scope before disclosure or application. Check role changes and loss of
access against the feature contract. Pending, saved, partial, canceled, and error
feedback must describe the actual result without exposing another space's data.
Recovery routes preserve only data the user is permitted to access.

Use invented fixtures for private and shared flows, including denied access and
partial failure. Keep real imports, identifiers, and private source material out
of fixtures, screenshots, and logs. Review copied or exported test artifacts too.

Find the declaration files with `rg --files -g '*.xcprivacy' -g '*.entitlements'`.
Each target has its own: `App/PrivacyInfo.xcprivacy` with `App/Veyrandi.entitlements`,
`Widgets/PrivacyInfo.xcprivacy` with `Widgets/VeyrandiWidgets.entitlements`, and
`Share/PrivacyInfo.xcprivacy` with `Share/VeyrandiShare.entitlements`. Check the files of
each target that the change touches, the Info.plist usage descriptions,
required-reason API usage, and each added SDK against Apple's current rules.
Update the declarations with the behavior. A privacy manifest describes use; it
does not grant permission or replace a consent flow. Request a protected resource
at the point where the user needs the feature and test denied or revoked access.

## App Group container

The widgets, the intents, and the Share extension read and write the App Group
container (`group.dev.po4yka.veyrandi`). Data that the app writes there is an export
to those extensions. The host app writes the snapshot
(`App/SystemSurfaces/SystemSurfaceSnapshotWriter.swift`); the widget side only reads it
(`Widgets/Shared/SystemSurfaceSnapshotReader.swift`). The Share extension and the
Capture a bank message action leave text in the inbox that `NativeMessageCaptureStore`
(`Sources/VeyrandiApplication/Capture/NativeMessageCapture.swift`) owns. Review each
change to what the container holds in these steps. Each step ends in a named file or
a named finding:

1. List each value that the change writes to the container. Name its file and the
   type that encodes it.
2. Name the file protection of each write. The snapshot uses
   `.completeFileProtectionUntilFirstUserAuthentication`, because a widget reads it on
   a locked device. Each entry file of the message queue uses
   `.completeFileProtectionUnlessOpen`, because an intent adds an entry on a locked
   device (ADR 0012). A file that only the unlocked app reads and writes uses
   `.completeFileProtection`. Use the strictest of these that the readers and writers
   allow, and write the reason for a weaker level.
3. Show that hidden mode and the app lock apply before the snapshot leaves the app. Name
   the test or the writer code that replaces each amount, or write the finding that
   none exists. The rules are the "Widgets, previews, and snapshots" row of the table in
   [section 12](../../../docs/design/spec/12-setup-spaces-and-privacy.md) and the Lock
   Screen and Privacy items in
   [section 16](../../../docs/design/spec/16-widgets.md). By default the Lock Screen
   shows no amount and no name until the person permits them in Settings.
4. Name the entitlement file of each extension that reads or writes the container.
   Check that each lists the same group.
5. Write one finding for each value that an extension can read but needs not show.

Keep team IDs, certificates, profiles, and local account configuration out of Git.
Cloud sync, analytics, payments, and release upload require an explicit product
need and authorization for the associated external action. MetricKit reports and
performance signposts are diagnostics; sending a report off the device is
collection. See [field metrics](../ios-performance/references/launch-and-field-metrics.md#field-metrics-metrickit).

Select checks through [local acceptance](../../../docs/testing.md#select-local-checks)
and reuse adequate coverage under [test value](../../../docs/testing.md#test-value).
Inspect affected declaration values and the diff. Report data flows, actual
checks, and unverified App Store declarations or live service behavior.
