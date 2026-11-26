# 0035. Decisions in OverviewContent

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Amount display

- The percent style places the sign for the locale. Russian keeps the narrow no-break space of DESIGN.md. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewInsightSection.swift`)
- The Double is an animation hint only. The shown text stays exact. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewInsightSection.swift`)
- The share has two decimals and shows as a whole percent. Russian keeps the narrow no-break space. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewTripsSection.swift`)

### VeyrandiUI: Hidden amounts

- A hidden input exposes only the replacement that the person types into the focused field. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewPrivateField.swift`)

### VeyrandiUI: Money rounding

- share quantizes the spent amount over the plan once, to six decimals for the track and two for the whole percent. It is nil when the trip has no positive plan. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewTripsSection.swift`)

### VeyrandiUI: Overview content

- The session publishes only durable accepted content. Forms keep their own drafts after a rejection. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewContentSession.swift`)

### VeyrandiUI: Trips

- A batch change leaves the records of closed trips where they are. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewContentSession.swift`)
- assign(records:to:) links records to one trip, or to none, in one save. A record keeps at most one trip. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewContentSession.swift`)
- linkAcceptedEntry accepts only the record identity that the current accepted command receipt proves. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewContentSession.swift`)
- An editor owns its input until the scoped store acknowledges the save. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewTripEditor.swift`)
- The editor keeps links that were added since the last explicit review. It does not restore a link that the person removed. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewTripEditor.swift`)
- A category plan in another currency than the new trip budget leaves the trip when extras are saved. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewTripEditor.swift`)
- The travel total is an estimate with its rate date. With no rate it shows a gap, never a rate of one (F-052). The records keep their own currency. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewTripSharing.swift`)
- The track decides the overspend. The percent and the track then agree. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewTripsSection.swift`)
- Settle up records the payments that the people made between them. It writes no transaction. (`Sources/VeyrandiUI/OverviewContent/NativeTripBalanceSection.swift`)
- The List of the page hosts the trip sheets. On a Section a modifier applies to its header, rows, and footer, and the sheet closes itself. (`Sources/VeyrandiUI/OverviewContent/NativeTripBalanceSection.swift`)
- The first person is you. A person who paid or settled cannot be removed. (`Sources/VeyrandiUI/OverviewContent/NativeTripPeopleEditors.swift`)
- The editor reads the saved trip again after each change, so a later edit starts from the saved state. (`Sources/VeyrandiUI/OverviewContent/NativeTripPeopleEditors.swift`)
- A record without a payer choice was paid by you. (`Sources/VeyrandiUI/OverviewContent/NativeTripPeopleEditors.swift`)
- The editor reads the saved trip again after each change, so a later edit starts from the saved state. (`Sources/VeyrandiUI/OverviewContent/NativeTripPeopleEditors.swift`)

### VeyrandiUI: Work-time fact

- The hours fraction is geometry only. The hours figure comes from the exact values. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewHoursFraction.swift`)
- A share above one fills the track and a negative share fills nothing. nil means the net pay or exchange rate is missing, which differs from the valid zero of a purchase that takes no hours. (`Sources/VeyrandiUI/OverviewContent/NativeOverviewHoursFraction.swift`)
- Owner decision 2026-10-16: the Planning entry opens the same page as the Overview insight. The comparison uses the viewer's own jobs and pay. (`Sources/VeyrandiUI/OverviewContent/NativeWorkComparisonLink.swift`)
