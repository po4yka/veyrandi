# Design

## Context

The host app writes one dated system surface snapshot; extensions only read it. `SystemSurfaceDisplay.disclosure(_:audience:)` returns locked when the app lock is on and generic in each other case, so every widget shows days, counts, and dates only. The completed change `fix-native-audit` set this rule and removed the detailed-output preference; it is not archived, so the canonical requirement still has the earlier text. The requirement "Privacy-projected system surface snapshot" stays as it is: with hidden mode on, the snapshot holds no amount; with the app lock on, it holds no content.

## Goals / Non-Goals

**Goals:**

- A widget shows the amounts and names of its block, as DESIGN.md section 16 specifies for the figure, the caption, and the content.
- The system redaction is the control on a locked device. Hidden mode and the app lock keep their priority.

**Non-Goals:**

- No change to the trip Live Activity, to notifications, or to the Siri snippet. The owner decision covers widgets only.
- No detailed-output preference in Settings.
- No new widget and no interactive widget.

## Decisions

- **Change the disclosure rule and the snapshot content together.** For a widget audience, the disclosure is shown unless the app lock or hidden mode applies. The snapshot then carries the amounts and names that section 16 lists, and nothing more. Alternative rejected: a second snapshot for detailed content, because one writer and one snapshot are the contract.
- **Use the system redaction for the locked device.** A widget marks its amounts and names privacy sensitive on the Lock Screen and in StandBy. Alternative rejected: read the redaction reasons in each view, because the system already redacts privacy-sensitive content.
- **Hidden mode stays a snapshot fact.** The snapshot holds no amount in hidden mode, so a widget cannot show one.
- **Test boundary:** the disclosure function for each state, the snapshot projection in hidden mode, and a Simulator capture of an accessory on a locked and an unlocked Lock Screen. The widget extension has no unit-test target; its views are checked on the Simulator and by the analysis lane.

- **Each surface has the same rule, and the audience type is removed.** A full-color small widget with no background can be in StandBy by day or in CarPlay, and a widget cannot tell them apart. A generic CarPlay rule would also make StandBy generic, so the two show the same content with the privacy mark. With one rule, no code reads the audience.
- **The whole ready content has the privacy mark on each surface.** `SurfaceWidgetView` marks it when the disclosure is shown; Today View shows a Home Screen widget on a locked device. Alternative rejected: a mark on each amount and each name only, because one missed name would show on a locked device.
- **The Budget widget shows the name of its budget in the header.** The scenario "Home Screen budget" requires the budget name, and the widget showed only the block name.

## Risks / Trade-offs

- **Accepted by the owner on 2026-11-24:** hidden mode and the app lock reach a widget at its next render. The audit finding of `fix-native-audit` is that a reload request has no delivery confirmation, so the system can show an earlier render with amounts on an unlocked device until it renders the widget again. The app removes the snapshot file and requests the reload at once (`SystemSurfaceSnapshotWriter.invalidate()`); the system mask covers the locked device. `evidence.md` holds the analysis.

- The system covers privacy-sensitive content only while the device is locked and the person keeps the system setting that hides it. A person who allows widget data on the locked Lock Screen sees the amounts there. This follows the owner decision.
- The Always-On display shows a dimmed Lock Screen. Check the redaction there on a device; the Simulator does not prove it.
- The snapshot now holds financial values at rest outside the main store. Check its file protection and its location in the privacy review.
- `fix-native-audit` removed details from widgets after an audit finding. Read that finding before the build, and return to the owner if it names a risk that the system mask does not cover.

## Open Questions

- Does the trip Live Activity follow the widget rule later? This is an owner decision, and it does not block this change.
