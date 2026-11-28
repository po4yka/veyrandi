# 0056. Decisions in ThinkingOrbs

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Debug strings

- The gallery uses verbatim English strings, so the shipped string catalog holds no DEBUG strings. (`Sources/VeyrandiUI/ThinkingOrbs/ThinkingOrbGallery.swift`)

### VeyrandiUI: Thinking orb

- Ready marks cannot overlap each other, so one fill cannot change their compositing. A depth-order dependency stays for every pair of overlapping bounds. (`Sources/VeyrandiUI/ThinkingOrbs/OrbBatching.swift`)
- The bounds padding is half a point, which covers one antialiased pixel on both 2x and 3x displays. (`Sources/VeyrandiUI/ThinkingOrbs/OrbBatching.swift`)
- The connecting state caps its lines at 64, so a future profile with more node drift or density cannot exceed the draw budget. (`Sources/VeyrandiUI/ThinkingOrbs/OrbGeometry+Connecting.swift`)
- OrbGeometry.frame is deterministic: normalized geometry, sorted back to front. It reads no display, clock, random seed, or workflow state. (`Sources/VeyrandiUI/ThinkingOrbs/OrbGeometry.swift`)
- The view clock supplies monotonic seconds. OrbPlayback owns no timer. (`Sources/VeyrandiUI/ThinkingOrbs/OrbPlayback.swift`)
- A view can draw a new state before its change handler runs. That frame starts at phase zero. (`Sources/VeyrandiUI/ThinkingOrbs/OrbPlayback.swift`)
- OrbVoiceLevel rises to 1 when a word arrives and falls to rest when none arrives. Audio never reaches it. Only the time of the last word does. (`Sources/VeyrandiUI/ThinkingOrbs/OrbVoiceLevel.swift`)
- ThinkingOrb is decorative. The caller must provide a separate readable status and must deactivate work that another presentation or workflow covers. (`Sources/VeyrandiUI/ThinkingOrbs/ThinkingOrb.swift`)
- One layout keeps one orb identity, so a layout change does not reset the orb phase. (`Sources/VeyrandiUI/ThinkingOrbs/ThinkingOrbStatusRow.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`orb-playback-timer`](../rules.md#source-rules).
