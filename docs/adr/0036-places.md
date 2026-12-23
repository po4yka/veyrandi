# 0036. Decisions in Places

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Places

- `.restricted` location access counts as denied. Every state keeps saved places and the list usable. (`Sources/VeyrandiApplication/Places/NativeLocationAccess.swift`)
- In hidden mode every place has one neutral name and no address or category. The newest record comes first, because the usual order ranks places by spending. (`Sources/VeyrandiApplication/Places/NativePlacesReport.swift`)
- A record of a place that the store does not hold counts as No map position. (`Sources/VeyrandiApplication/Places/NativePlacesReport.swift`)

### VeyrandiUI: Liquid Glass layout

- A map annotation is not a view in one glass container, so each pin label has its own glass. (`Sources/VeyrandiUI/Places/NativePlacesPage.swift`)

### VeyrandiUI: Location and places

- The current place asks for when-in-use access only when the person chooses it. It reads one position and stops. Apple Maps receives that position to name the place. The position is saved only when the record is saved. (`Sources/VeyrandiUI/LocationPicker/NativeCurrentPlace.swift`)
- A cancelled request reads no position and sends none to Apple Maps. (`Sources/VeyrandiUI/LocationPicker/NativeCurrentPlace.swift`)
- The system prompt has no time limit. The person reads the consent and the prompt holds the screen. (`Sources/VeyrandiUI/LocationPicker/NativeCurrentPlace.swift`)
- NativePlaceTimeLimit ends the wait at the limit. A stalled service must not hold the sheet, and a MapKit call can outlive its cancellation. (`Sources/VeyrandiUI/LocationPicker/NativeCurrentPlace.swift`)
- The work runs in its own task so the limit can end the wait. A cancelled caller stops the work at once, so a cancelled request never reads or sends a position. (`Sources/VeyrandiUI/LocationPicker/NativeCurrentPlace.swift`)
- The entry draft keeps the location choice. A new place is added only when the entry saves. A transfer has no location. (`Sources/VeyrandiUI/EntryContext/NativeEntryLocationRow.swift`)
- A cancelled task does not clear its own progress state. The caller resets resolving and locating so Done does not wait for it. (`Sources/VeyrandiUI/LocationPicker/NativeLocationLevel.swift`)
- A failed or slow search keeps the typed name, which saves without a map position. (`Sources/VeyrandiUI/LocationPicker/NativeLocationLevel.swift`)
- Access is asked only when the person chooses the current place action. Denied access removes the action. (`Sources/VeyrandiUI/LocationPicker/NativeLocationLevel.swift`)
- The access record loads with the book and exists only after the space is shared. (`Sources/VeyrandiUI/LocationPicker/NativeLocationLevel.swift`)
- NativePlaceSearch sends nothing to Apple Maps until the person types. (`Sources/VeyrandiUI/LocationPicker/NativeLocationLevel.swift`)
- The place card is an inset of the map, so MapKit keeps the pins and the attribution above it. (`Sources/VeyrandiUI/Places/NativePlacesPage.swift`)
- The automatic camera fits the coordinates, not the pin views: it leaves the same margin above the northern coordinate at each text size, and a pin stands above its coordinate. The label of the pin grows with the text size, so the map has a top inset that scales with the label. An inset of the full pin height makes the map too small in a compact height, where the pins then cover each other. (`Sources/VeyrandiUI/Places/NativePlacesPage.swift`)
- NativeLocationAccessMonitor never asks for access. Only the Location level of a record asks, when the person chooses the current place. (`Sources/VeyrandiUI/ReportSummary/NativePlacesSession.swift`)
