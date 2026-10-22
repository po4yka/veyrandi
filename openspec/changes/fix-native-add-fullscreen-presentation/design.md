## Context

See proposal.md for the approved presentation change. The current shell owns one optional modal route and supplies the same environment above its presenter. Add already owns its navigation, raw entry, defaults, drafts, save and close policy. Record editing also hosts AddSheet(initialEvent:) in a sheet; it is a separate current use case.

## Decisions

Use a native full-screen cover for toolbar Add and retain the native sheet for Settings. Both presenters derive their active state from the existing single route. A presenter may clear only its matching route when it dismisses. Do not add a second stored selection, timer or asynchronous route copy. Retain the existing dismissal callback and origin/destination checks for accessibility focus return.

Keep AddSheet's business logic, privacy projections, keyboard behavior and draft safeguards unchanged. Its detent state remains used by the existing record-edit sheet. The toolbar full-screen cover does not use medium/large detents; the controlled native comparison confirmed that this does not require altering the inner content. Keep the original record-edit presentation intact.

The owner-approved full-screen flow replaces the earlier medium chooser on both iPhone and iPad. Existing native controls remain. Do not invent a custom background, navigation bar, transition, replacement data source or audit exception. The HTML reference and handoff must reflect this approved presentation. Give toolbar Add a separate full-window host inherited by its chooser, manual form and reopened draft. Preserve existing Settings, record-edit and other overlay geometry. Keep the current Date input and its actions; hidden controls must not create host overflow. The browser reference does not qualify native zoom or keyboard behavior.

## Public TDD boundary

Retain the actual closed red results from the three original installed-app sheet/menu audit methods before changing production code. Verify that the application sources and graph match that failed build. Add complete full-window navigation geometry and original screen/tree retention to the same methods, then pass every original audit type and later Settings, More and space-menu action. The new viewport assertion is a green acceptance criterion; do not claim a fresh viewport red that did not run. Inspect English normal and largest Russian states on iPhone and iPad.

Run the existing real entry save, draft/discard, Close/focus, adaptive and privacy checks selected from the current test inventory. They must use isolated synthetic stores and keep exact persisted values and failure/recovery assertions. No missing route, skipped audit or diagnostic fixture counts as Veyrandi acceptance.

## App-switcher privacy boundary

Keep the original scene privacy implementation until a valid installed-app regression demonstrates a production defect. The earlier diagnostic used an edge gesture that could remain inside the keyboard. SpringBoard exposed an app-switcher AX container and full-window card without opening the visible switcher. Those captures do not establish a privacy regression.

The fixture must enter the switcher with one gesture from one point above the screen edge, then require a positive native card smaller than the system viewport in both dimensions. A failed system precondition retains the original screen, AX and frames and stops inspection. This readiness check must not depend on cover text or pixels. Keep every original cover assertion, paging and containment check.

Run the original root and Settings controls before the new Add case against unchanged privacy production. The Add positive control requires the complete whitespace-delimited word Manual, allowing an adjacent icon OCR token. Hidden unfinished input must then produce the existing name-only opaque pixel cover through two actual inactive/resume cycles and retain its exact draft after explicit Show amounts. A nil-anchor lifetime correction remains an unproven candidate outside production pending that baseline.

## System decoration in a real iPad card

The corrected M5 root control exposes a SpringBoard icon over the bottom center of the native card. All 1239 differing pixels belong to that external icon. The full system image and original card prove its ownership. The AX tree does not expose a separate switcher-icon frame; the Dock icon cannot substitute for it.

Keep the zero-deviation, full-opacity and exact name-only assertions. For the observed M5 light portrait geometry only, permit a system decoration through an exact reviewed pixel template at its fixed card-relative position. Match the complete template without tolerance, rescaling, searching, or an exempt rectangle. Every other inspected pixel must still equal the solid cover. A changed or shifted template, a nearby/interior mark, or transparency must fail. Other geometries retain their existing checks and cannot inherit this profile's acceptance.

This checks all visible application pixels. Pixels physically occluded by an opaque system decoration cannot be observed in the screenshot. Keep the native full-system/card originals and template provenance. Icon or OS-layout changes require fresh review rather than automatic re-recording. No privacy production change is justified by this fixture defect.

## Validation and risks

A presenter-specific binding could clear another modal route or lose focus return; keep the single route and verify both Add and Settings dismissal. Full-screen presentation can affect privacy cover and adaptive navigation; run the relevant installed-app checks and the full Simulator gate. Source acceptance requires check.sh, full analyze.sh and an unsigned build. Keep unrelated existing failures explicit rather than relaxing their gates.

No schema or stored-format change is needed. No migration, compatibility adapter, entitlement or network change is part of this view-host update.
