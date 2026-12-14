# 0051. Decisions in Story

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Calendar

- Day spending is nil for a day after today and when a missing rate leaves the sum incomplete. (`Sources/VeyrandiApplication/Story/NativeCalendarMonth.swift`)
- NativeCalendarMonth.make needs a report that covers the whole month. firstWeekday counts as Calendar does, with 1 for Sunday. (`Sources/VeyrandiApplication/Story/NativeCalendarMonth.swift`)
- A financial date is a calendar day of the zone of the person, not of UTC. (`Sources/VeyrandiApplication/Ledger/NativeStoryMonth.swift`)

### VeyrandiApplication: Month story

- busiestWeek is the covered week with the largest positive spending. The first one wins a tie. (`Sources/VeyrandiApplication/Story/NativeMonthStory.swift`)

### VeyrandiUI: Month story

- The story week records open directly. An Analytics period route reads the Analytics scope, whose weeks are calendar weeks of another period. (`Sources/VeyrandiUI/Story/NativeMonthStoryBody.swift`)
- The Cash flow report reads the Analytics scope, so the scope moves to the story month before the page opens. The change is in the action of the control, because a gesture does not run for a VoiceOver or keyboard activation. (`Sources/VeyrandiUI/Story/NativeMonthStoryBody.swift`)
